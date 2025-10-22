"""
build04 cleans the addresses of the filtered Corelogic data
to be used for geocoding in build05 and to uniquely identify
each property with its full_address
"""
import pandas as pd
import os
import multiprocessing
from joblib import Parallel, delayed
from tqdm import tqdm


thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
build03_output_path = thesis_path + 'Build03_Outputs/'
build04_output_path = thesis_path + 'Build04_Outputs/'
os.makedirs(build04_output_path, exist_ok = True)

states_with_zero_start_zip = ['CONNECTICUT', 'MASSACHUSETTS', 'MAINE', 'NEW HAMPSHIRE', 
                              'NEW JERSEY', 'PUERTO RICO', 'RHODE ISLAND', 
                              'VERMONT', 'VIRGIN ISLANDS']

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

### GLOBAL FUNCTIONS ###
# retrieve key from dictionary given value
def get_key(dictionary, value):
    return [key for key, val in dictionary.items() if val == value][0]

## functions for cleaning addresses
# cast column as type string
def cast_column_strings(df, col_name):
    # if nan value, make nan value an empty string
    # else cast value as string to make sure data types are consistent
    df[col_name] = df[col_name].apply(lambda x: '' if pd.isna(x) else str(x))

# Add 0 in front of ZIP codes for the following states
# Connecticut, Massachusetts, Maine, New Hampshire, New Jersey, Puerto Rico, 
# Rhode Island, Vermont, Virgin Islands
def add_zero_zip_code(df, col_name):
    df[col_name] = df[col_name].apply(lambda x: '0' + str(x))
    
# create a new column with the full address
def concat_address(df):
    df['full_address'] = (df['situs_street_address'] + ', ' +
        df['situs_city'] + ', ' +
        df['situs_state'] + ' ' +
        df['situs_zip5'])

'''
# detects special characters in string
def is_weird(string):
    if re.search(r'[-–—]', string) != None or '#' in string or '/' in string:
        return True
    else:
        False

# create new column flagging out weird address with special characters        
def flag_weird_address(df, col):
    df['weird_address_flag'] = df[col].apply(lambda x: is_weird(x))
    
    
def remove_special_characters(df, col):
    # remove unit number e.g. #F67 at the end of address
    df['cleaned_street_address'] = df[col].apply(lambda x: re.sub(r'#.*', '', x).strip())
    # remove weird dashes (hyphen, en dash, em dash)- in address
    df['cleaned_street_address'] = df['cleaned_street_address'].apply(lambda x: re.sub(r'[-–—]', '', x))
    # remove weird slashes / in address
    df['cleaned_street_address'] = df['cleaned_street_address'].apply(lambda x: x.replace('/', ''))
'''    

# standardized format: address, city, state, zipcode
properties_address_info_cols = ['situs_street_address', 'situs_city',
                                    'situs_state', 'situs_zip_code']

def clean_address(df):
    # cast all columns as strings
    for col in properties_address_info_cols:
        cast_column_strings(df, col)
    
    # add zero in front of states with zip codes starting with zero like 
    # Rhode Island and New Hampshire
    US_STATE = df['situs_state'].iloc[0]
    if state_abbrev_to_full[US_STATE] in states_with_zero_start_zip:
        add_zero_zip_code(df, 'situs_zip_code')
        
    # some ZIP codes are 5 digits while others are 9 digits, standardize to 5 digits
    df['situs_zip5'] = df['situs_zip_code'].apply(lambda x: x[0:5])
    
    # create column full_address in the format 123 Main Street, Anytown, CA 98765
    concat_address(df)
    
    print(US_STATE + ' address cleaning done!')
    
    df.to_csv(build04_output_path + US_STATE + '_properties_cleaned_address.csv', 
              index = False)
    return US_STATE

# test_df = pd.read_csv("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Corelogic_Data/RI_properties.csv")

# cleaned_test_df = clean_address(test_df)

# function to be applied in parallel
def process_file(filename):
    file_path = os.path.join(build03_output_path, filename)
    df = pd.read_csv(file_path)
    
    # drop redundant column that is all 1s
    df = df.drop(columns = ['residential_indicator_n'])
    return clean_address(df)

# Redo for MA (found that 0 failed to be appended to ZIP)
# realized that I didn't make list of states with zero at the front of ZIP uppercase
process_file('MA_properties.csv')

### Parallel computing ###
# find number of available CPU cores
num_cores = multiprocessing.cpu_count()
# tqdm is a module that allows you to see the progress of the parallelization
inputs = tqdm(os.listdir(build03_output_path))

# original code from this website:
# https://medium.com/@mjschillawski/quick-and-easy-parallelization-in-python-32cb9027e490
if __name__ == "__main__":
    cleaned_df_list = Parallel(n_jobs=num_cores)(delayed(process_file)(i) for i in inputs)

        
    

    