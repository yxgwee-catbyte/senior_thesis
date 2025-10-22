"""
Read Me:
Build03 filters for the relevant Corelogic properties data
1. Extract the top 5 states states with >= 30 BESS
2. Within each state file, filter for counties with BESS only
3. Make data as small as possible: filter for residential properties only,
remove unnecessary columns (think carefully about what columns I need and 
read Corelogic documentation on column meanings)
4. Include new column for county name
5. Save csv file without index

Change log:
Nov 26 2024: Change BESS sample to 446 BESS from EIA-860M for the 
states of CA, TX, MA, NY, AZ

"""

import pandas as pd
import numpy as np
import re
import os
import multiprocessing
from joblib import Parallel, delayed
from tqdm import tqdm


thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
build02_output_path = thesis_path + 'Build02_Outputs/'
build03_output_path = thesis_path + 'Build03_Outputs/'
os.makedirs(build03_output_path, exist_ok = True)

state_abbrev_to_full = {
    'AL': 'ALABAMA', 'AK': 'ALASKA', 'AZ': 'ARIZONA', 'AR': 'ARKANSAS', 'CA': 'CALIFORNIA',
    'CO': 'COLORADO', 'CT': 'CONNECTICUT', 'DE': 'DELAWARE', 'FL': 'FLORIDA', 'GA': 'GEORGIA',
    'HI': 'HAWAII', 'ID': 'IDAHO', 'IL': 'ILLINOIS', 'IN': 'INDIANA', 'IA': 'IOWA',
    'KS': 'KANSAS', 'KY': 'KENTUCKY', 'LA': 'LOUISIANA', 'ME': 'MAINE', 'MD': 'MARYLAND',
    'MA': 'MASSACHUSETTS', 'MI': 'MICHIGAN', 'MN': 'MINNESOTA', 'MS': 'MISSISSIPPI',
    'MO': 'MISSOURI', 'MT': 'MONTANA', 'NE': 'NEBRASKA', 'NV': 'NEVADA', 'NH': 'NEW HAMPSHIRE',
    'NJ': 'NEW JERSEY', 'NM': 'NEW MEXICO', 'NY': 'NEW YORK', 'NC': 'NORTH CAROLINA',
    'ND': 'NORTH DAKOTA', 'OH': 'OHIO', 'OK': 'OKLAHOMA', 'OR': 'OREGON', 'PA': 'PENNSYLVANIA',
    'RI': 'RHODE ISLAND', 'SC': 'SOUTH CAROLINA', 'SD': 'SOUTH DAKOTA', 'TN': 'TENNESSEE',
    'TX': 'TEXAS', 'UT': 'UTAH', 'VT': 'VERMONT', 'VA': 'VIRGINIA', 'WA': 'WASHINGTON',
    'WV': 'WEST VIRGINIA', 'WI': 'WISCONSIN', 'WY': 'WYOMING','DC': 'DISTRICT OF COLUMBIA'
}

# dictionary copy and pasted from variable_note.txt
property_codes_dict = {00: 'MISCELLANEOUS',
10: 'SINGLE FAMILY RESIDENCE',
11: 'CONDOMINIUM',
20: 'COMMERCIAL',
21: 'DUPLEX',
22: 'APARTMENT',
23: 'HOTEL, MOTEL',
24: 'COMMERCIAL CONDOMINIUM',
25: 'RETAIL',
26: 'SERVICE',
27: 'OFFICE BUILDING',
28: 'WAREHOUSE',
29: 'FINANCIAL INSTITUTION',
30: 'HOSPITAL',
31: 'PARKING',
32: 'AMUSEMENT-RECREATION',
50: 'INDUSTRIAL',
51: 'INDUSTRIAL LIGHT',
52: 'INDUSTRIAL HEAVY',
53: 'TRANSPORT',
54: 'UTILITIES',
70: 'AGRICULTURAL',
80: 'VACANT',
90: 'EXEMPT'}

residential_types_list = ['SINGLE FAMILY RESIDENCE','CONDOMINIUM',
                          'DUPLEX', 'APARTMENT', 'COMMERCIAL CONDOMINIUM']

### GLOBAL FUNCTIONS ###

# retrieve key from dictionary given value
def get_key(dictionary, value):
    return [key for key, val in dictionary.items() if val == value][0]

# Load files
bess_df = pd.read_csv(build02_output_path + 'eia860M_operating_bess_top_five_states.csv')

county_fips_crosswalk = pd.read_csv(build02_output_path + 'county_fips_crosswalk.csv')


# Identify which states and counties have BESS

# find unique pairs of state and county in bess_df
unique_state_county_pairs = bess_df[['State', 'County', 'FIPS']].drop_duplicates()

# Create a dictionary where state is the key and value is a list of counties
state_county_dict = {}
state_fips_county_dict = {}
for _, row in unique_state_county_pairs.iterrows():
    state_abbrev = row['State']
    fips_code = row['FIPS']
    county_name = row['County']
    fips_county = [fips_code, county_name]

    if state_abbrev in state_county_dict:
        state_county_dict[state_abbrev].append(fips_code)
        state_fips_county_dict[state_abbrev].append(fips_county)
    else:
        state_county_dict[state_abbrev] = [fips_code]
        state_fips_county_dict[state_abbrev] = [fips_county]

print(state_county_dict)
        
### Find corelogic transactions in each county with BESS ###

# Specify the folder path where your .dta files are located
corelogic_folder_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Yixin/Voter registration to Deeds merge/Deeds data'

def read_and_filter_stata(file_path, fips_codes):
    df = pd.read_stata(file_path)
    # drop unnecessary columns
    df = df.drop(columns = ['delivery_vacant_indicator', # vacancy doesn't matter here
                            # all these housing values are determined by the county/tax authorities not market
                            # we are only interested in sale_amount
                            'calculated_total_value',
                            'assessed_total_value', 
                            'market_total_value', 
                            'appraised_total_value', 
                            # number of bedrooms just blank, anyways we have total_bedrooms_all_buildings
                            'total_number_of_1_bedrooms',
                            'total_number_of_2_bedrooms', 
                            'total_number_of_3_bedrooms',
                            # blank dates, misleading sale_date not the same as sales_recording_date
                            'foreclosure_stage_code_n', 
                            'sale_date' 
                            ])
    
    # filter for properties that are residential
    residential_properties_df = df[df['residential_indicator_n'] == 1]

    # filter for properties with the right kind of property codes
    residential_properties_df['property_type'] = residential_properties_df['property_indicator_code'].\
    apply(lambda x : '' if pd.isna(x) else property_codes_dict[x])

    # filter for properties with the correct property types
    # remove properties with AGRICULTURAL or UTILITIES as property type that somehow
    # still got categorized as residential properities
    residential_type_flag = residential_properties_df['property_type'].\
    isin(residential_types_list)
    
    residential_properties_df = residential_properties_df[residential_type_flag]
    
    filtered_df = residential_properties_df[residential_properties_df['fips_code'].isin(fips_codes)]
    
    # find county name for each fips code in Corelogic data
    filtered_df = pd.merge(left = filtered_df, 
                           right = county_fips_crosswalk, 
                           left_on = ['situs_state', 'fips_code'], 
                           right_on = ['STATE', 'FIPS'], 
                           how='left')
    
    filtered_df = filtered_df.drop(columns = ['FIPS','STATE'])
    
    print("Check length of filtered df: " + str(len(filtered_df)))
    return filtered_df

# Test function with RI or WY
# test_ri_df = read_and_filter_stata("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Yixin/Voter registration to Deeds merge/Deeds data/property_RI.dta", [44007])

# Function to process each file to be applied in parallel
def process_file(filename):
    if filename.endswith('.dta'):
        for state_abbrev, fips_codes in state_county_dict.items():
            if state_abbrev in filename:
                file_path = os.path.join(corelogic_folder_path, filename)
                print(f"Processing file: {filename} for state: {state_abbrev}")
                try:
                    filtered_df = read_and_filter_stata(file_path, fips_codes)
                    print(f"Processed {len(filtered_df)} rows for {state_abbrev}")
                    if not filtered_df.empty:
                        filtered_df.to_csv(build03_output_path + state_abbrev + '_properties.csv',
                                           index = False)
                    return state_abbrev + ': ' + str(len(filtered_df))
                except Exception as e:
                    print(f"Error processing {filename}: {str(e)}")

# find number of available CPU cores
num_cores = multiprocessing.cpu_count()
# tqdm is a module that allows you to see the progress of the parallelization
inputs = tqdm(os.listdir(corelogic_folder_path))

# original code from this website:
# https://medium.com/@mjschillawski/quick-and-easy-parallelization-in-python-32cb9027e490
if __name__ == "__main__":
    filtered_df_list = Parallel(n_jobs=num_cores)(delayed(process_file)(i) for i in inputs)
    print(filtered_df_list)

