"""
build08 creates the final dataframe used for the 
regressions to be performed later in regress01, regress02, etc.
"""

# packages
import pandas as pd
import numpy as np
import os
import math
import re

# file paths
thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
build04_output_path = thesis_path + 'Build04_Outputs/'
build05_output_path = thesis_path + 'Build05_Outputs/'
build07a_output_path = thesis_path + 'Build07a_Outputs/'
build08_hpi_inputs_path = thesis_path + 'Build08_HPI_Inputs/'
build08_output_path = thesis_path + 'Build08_Outputs/'
os.makedirs(build08_output_path, exist_ok = True)

# global variables
FULL_TIMELINE_FLAG = 'full_timeline'

### functions ###
'''
Standardize column names
'''
# Function to convert to snake_case
def to_snake_case(name):
    name = re.sub(r'\s+', '_', name)  # Replace spaces with underscores
    return name.lower()  # Convert to lowercase

'''
Merge with BESS data
'''
def merge_bess_data(geocoded_df, bess_df):
    # make column names in geocoded_df lower case and snake case
    geocoded_df.columns = [to_snake_case(col) for col in geocoded_df.columns]

    if 'technology' not in geocoded_df.columns:
        merged_df = geocoded_df.merge(bess_df, 
                                      on = ['plant_id', 'plant_name'],
                                      how = 'left', 
                                      validate = 'm:1')
    else:
        # drop bess info columns as they will be repeated in merge
        reset_df = geocoded_df.drop(columns = ['entity_id', 'entity_name', 'state', 
                                    'technology', 'operating_month',
                                    'operating_year', 'county', 'latitude_1',
                                    'longitude_1', 'fips'])
        
        merged_df = reset_df.merge(bess_df, 
                                   on = ['plant_id', 'plant_name'],
                                   how = 'left', 
                                   validate = 'm:1')
    return merged_df

'''
Distance of house from BESS
'''
def create_miles_col(df, meters_dist_col):
    # 1 mile = 1609.34 meters
    meters_to_miles_factor = 1/1609.34
    
    # create miles column
    df['nearest_bess_dist_miles'] = df[meters_dist_col] * meters_to_miles_factor
    return df

def create_distance_bins(miles_dist):
    if 0 < miles_dist <= 0.5:
        return "0-0.5 miles bin"
    elif 0.5 < miles_dist <= 1:
        return "0.5-1 miles bin"
    elif 1 < miles_dist <= 1.5:
        return "1-1.5 miles bin"
    elif 1.5 < miles_dist <= 2:
        return "1.5-2 miles bin"
    elif 2 < miles_dist <= 2.5:
        return "2-2.5 miles bin"
    elif 2.5 < miles_dist <= 3:
        return "2.5-3 miles bin"
    elif 3 < miles_dist <= 3.5:
        return "3-3.5 miles bin"
    elif 3.5 < miles_dist <= 4:
        return "3.5-4 miles bin"
    else:
        return "Beyond 4 miles"
    
def clean_df(df, meters_dist_col):
    # standardize column names
    df = df.rename(columns = {'long': 'longitude', 'lat': 'latitude'})
     
    # drop unnecessary columns
    # keep State and County so we know roughly where the BESS is
    df = df.drop(columns = ['merge_src', 'technology', 'fips',
                            'longitude','latitude']) # coordinates of house
    
    if df['state'].iloc[0] == 'CA':
        df = df.drop(columns = ['bess_longitude', 'bess_latitude', # coordinate of BESS
            'nearest_bess_fid', 'bess_objectid']) 
    else:
        df = df.drop(columns = ['bess_longitude', 'bess_latitude', # coordinate of BESS
                                'near_fid'])
    
    # convert distances from meters to miles
    df = df.rename(columns = {'nearest_bess_dist': meters_dist_col}) # for CA
    df = df.rename(columns = {'near_dist': meters_dist_col}) # for TX, MA, NY, AZ
    miles_df = create_miles_col(df, meters_dist_col)
    miles_df['dist_bin'] = miles_df['nearest_bess_dist_miles'].apply(lambda x: create_distance_bins(x))
    return miles_df

'''
Repeated Sales
'''
def flag_repeated_sales(geocoded_df, state_file_path):
    # Check the number of duplicated full_address
    repeats_counts = geocoded_df['full_address'].value_counts()
    duplicates = repeats_counts[repeats_counts > 1]
    num_duplicates = duplicates.sum()
    print(state_file_path[0:2] + ' state number of repeated sales:')
    print(num_duplicates)
    
    # flag if transaction is duplicated
    geocoded_df['repeated_sale_flag'] = geocoded_df.duplicated(keep=False).astype(int)
    return geocoded_df

'''
Merge with CoreLogic
'''
def corelogic_merge(geocoded_df, corelogic_df_path):
    corelogic_df = pd.read_csv(build04_output_path + corelogic_df_path)
    merged_df = corelogic_df.merge(geocoded_df, 
                                  on = 'full_address',
                                  how = 'inner')
    merged_df = merged_df.drop(columns = ['nearest_bess_dist_meters', 'clip',
                                  'property_indicator_code', 'situs_zip_code',
                                  'situs_street_address'])
    return merged_df

'''
Time of transaction wrt operational date
'''
# Clean dates to determine if a transaction happened before or 
# after the BESS became operational

def clean_transaction_operation_timing(merged_df, report_df):
    # convert to datetime
    merged_df['sale_recording_date'] = pd.to_datetime(merged_df['sale_recording_date'],
                                                  format = '%Y-%m-%d')
    # Concatenate and convert to datetime
    # set day as 1st day of the month as default
    merged_df['operational_date'] = pd.to_datetime(merged_df['operating_year'].astype(str) + '-' + merged_df['operating_month'].astype(str) + '-01',
                                               format = '%Y-%m-%d')
    
    merged_df = merged_df.dropna(subset = ['sale_recording_date', 
                                   'operational_date'])
    
    # record in sample construction table
    report_df.loc['Transaction Date and BESS Operational Date Present'] = [merged_df.shape[0]] 
    
    # keep houses where BESS built before last transaction date
    last_transaction = max(merged_df['sale_recording_date'])
    timing_df = merged_df[merged_df['operational_date'] < last_transaction]
    # record in sample construction table
    report_df.loc['Associated BESS Built Before Last Transaction Date in Dataset'] = [timing_df.shape[0]] 
    
    # Calculate the number of months difference
    # If months < 0, the transaction happened before the BESS became operational
    # If months >= 0, the transaction happened during/after the BESS became operational
    timing_df['months_from_treatment'] = (
        (timing_df['sale_recording_date'].dt.year - timing_df['operational_date'].dt.year) * 12 +
        (timing_df['sale_recording_date'].dt.month - timing_df['operational_date'].dt.month))

    # sort df to help me visualize what is happening
    timing_df = timing_df.sort_values(by = ['plant_id', 'dist_bin', 'months_from_treatment'], 
                              ascending = [True, True, True])

    # Collapse from months to years to facilitate diff-in-diff regression later
    timing_df['years_from_treatment'] = np.floor(timing_df['months_from_treatment'] / 12).astype(int)
    
    return timing_df

'''
Prices of transactions
'''
def clean_prices(timing_df, cpi_df_path, report_df):
    #### adjust for inflation (adjust to year 2021 dollars)
    # why 2021? Align with Census Tract income data that is in 2021 dollars
    # clean cpi_df
    cpi_df = pd.read_excel(build08_hpi_inputs_path + cpi_df_path,
                           sheet_name = 1)
    cpi_df['observation_date'] = pd.to_datetime(cpi_df['observation_date'])
    cpi_df['cpi_year'] = cpi_df['observation_date'].dt.year
    cpi_col_name = cpi_df.columns[1]
    cpi_df = cpi_df.rename(columns = {cpi_col_name: 'cpi'})
    cpi_df = cpi_df.drop(columns = ['observation_date'])
    cpi_df['cpi'] = cpi_df['cpi'].astype(float)
    cpi_df['cpi_factor'] = cpi_df['cpi']/100
    cpi_df = cpi_df.dropna()

    # drop na prices in corelogic
    timing_df = timing_df.dropna(subset = ['sale_amount'])
    
    # record in sample construction table
    report_df.loc['Sale Price Present'] = [timing_df.shape[0]] 

    # Find inflation-adjusted prices
    timing_df['transaction_year'] = timing_df['sale_recording_date'].dt.year
    timing_df = timing_df.merge(cpi_df, 
                        how = 'left', 
                        left_on = 'transaction_year',
                        right_on = 'cpi_year')

    timing_df['inflation_adjusted_price'] = timing_df['sale_amount'] * timing_df['cpi_factor']

    pricing_df = timing_df.drop(columns = ['cpi', 'cpi_year'])

    # take natural log of inflation-adjusted prices
    pricing_df['log_inflation_adjusted_price'] = pricing_df['inflation_adjusted_price'].apply(lambda x:math.log(x))
    return pricing_df

'''
SUTVA Assumption

SUTVA is violated if a homeowner moves from the treatment ring that
is closer to the BESS to the control group that is farther from the BESS
after the BESS becomes operational
                
While there is the possibility that the homeowner moves from the treatment to 
control rings once they heard news of a BESS being built but we don't
have information on when the news of BESS construction is released.
while the EIA-860M has information on the BESS at various stages of development, it is unclear 
when exactly news was disseminated and the reporting of the stages is inconsistent.
'''
def remove_duplicate_owners(df):
    df = df.sort_values(by=['plant_id', 'owner_1_full_name', 'owner_2_full_name', 'nearest_bess_dist_miles'])
    to_remove = []
    
    for _, group in df.groupby(['plant_id', 'owner_1_full_name', 'owner_2_full_name']):
        for i in range(len(group) - 1):
            closer_row = group.iloc[i]
            # if more than 2 duplicates, iterate through every farther house
            for j in range(i + 1, len(group)):
                farther_row = group.iloc[j]
                
                if closer_row['nearest_bess_dist_miles'] < farther_row['nearest_bess_dist_miles'] and \
                   closer_row['sale_recording_date'] < farther_row['sale_recording_date'] and \
                   farther_row['sale_recording_date'] >= farther_row['operational_date']:
                       to_remove.append(farther_row.name)
    
    final_df = df.drop(set(to_remove))
    return final_df

'''
It's the final countdown...
'''
# Putting everything together to get the regression data!
def clean_state_df(state_file_path, 
                   corelogic_df_path, 
                   cpi_df_path, 
                   output_df_path,
                   report_df, 
                   flag):
    # load file
    raw_df = pd.read_csv(build05_output_path + state_file_path)
    print(f"Reading {state_file_path}")
    
    # drop duplicate rows that happened because I forgot to drop duplicate
    # addresses from repeated transactions before geocoding
    raw_df = raw_df.drop_duplicates()
    
    # load bess dataset
    bess_df = pd.read_csv(thesis_path + "Build07a_Outputs/bess_census_tracts_income_race.csv")
    # make column names in bess_df lower case and snake case
    bess_df.columns = [to_snake_case(col) for col in bess_df.columns]
    # make column names less confusing
    bess_df = bess_df.rename(columns = {'longitude': 'bess_longitude', 
                                        'latitude': 'bess_latitude'})

    # merge BESS information (for TX and MA specifically)
    bess_merged_df = merge_bess_data(raw_df, bess_df)
    
    # Clean dataframes to drop columns and include miles distance bins
    cleaned_df = clean_df(bess_merged_df, 'nearest_bess_dist_meters')
    
    '''
    KEY PART OF CODE: Corelogic Merge!
    '''
    # merge build05 and build04 outputs to get property information on geocoded houses
    merged_df = corelogic_merge(cleaned_df, corelogic_df_path)
    # record in sample construction table
    report_df.loc['Successfully Geocoded'] = [merged_df.shape[0]] 
    
    # filter away houses where the BESS matched to it is from a different state
    # this might have happened as some of the ArcGIS Pro matches are wrong
    correct_geocode_df =  merged_df[merged_df['situs_state'] == merged_df['state']]
    # record in sample construction table
    report_df.loc['Without Geocoding Anomalies'] = [correct_geocode_df.shape[0]] 
    
    # flag repeated sales
    flagged_repeats_df = flag_repeated_sales(correct_geocode_df, state_file_path)
    
    # Filter for houses within 4 miles of a BESS
    filtered_dist_df = flagged_repeats_df[flagged_repeats_df['nearest_bess_dist_miles'] <= 4]
    # record in sample construction table
    report_df.loc['Within 4 Miles of BESS'] = [filtered_dist_df.shape[0]] 
    
    # keep single family houses only
    filtered_homes_df = filtered_dist_df[filtered_dist_df['property_type'] == "SINGLE FAMILY RESIDENCE"]
    # record in sample construction table
    report_df.loc['Single Family Residences'] = [filtered_homes_df.shape[0]] 
    
    # keep houses with reasonable number of bedrooms/baths
    filtered_homes_df = filtered_homes_df[filtered_homes_df['total_bedrooms_all_buildings'] <= 10]
    filtered_homes_df = filtered_homes_df[filtered_homes_df['total_bath_all_buildings'] <= 10]
    # record in sample construction table
    report_df.loc['<= 10 Bedrooms and Baths'] = [filtered_homes_df.shape[0]] 
    
    # clean timing data
    print("Cleaning timing data")
    timing_df = clean_transaction_operation_timing(filtered_homes_df, report_df)
    
    # keep transactions within 5 years before and after treatment
    if flag != 'full_timeline':
        timing_df = timing_df[(timing_df["years_from_treatment"] >= -5) & (timing_df["years_from_treatment"] <= 5)]
        # record in sample construction table
        report_df.loc['Transacted Within 5 Years Before or 5 Years After Treatment'] = [timing_df.shape[0]] 
    else:
        report_df.loc['Transacted all Years of Treatment'] = [timing_df.shape[0]] 
    
    # cleaning pricing data
    print("Cleaning price data")
    pricing_df = clean_prices(timing_df, cpi_df_path, report_df)
    
    # remove houses that could potentially violate SUTVA
    print("Dealing with SUTVA Violations")
    final_df = remove_duplicate_owners(pricing_df)
    # record in sample construction table
    report_df.loc['Satisfy SUTVA'] = [final_df.shape[0]] 
    
    final_df.to_csv(build08_output_path + output_df_path, 
                 index = False)
    
    report_df.to_csv(build08_output_path + 'sample_construction_table_' + output_df_path, 
                     index = True)
    
    print('Done with ' + output_df_path)
    return final_df

states_list = ['MA','AZ','NY','CA','TX']
df_dict = {}
for i in states_list:
    # Create an empty DataFrame with a single column
    report_df = pd.DataFrame(columns=['Transaction Count'])
    # key = state abbreviation, value = dataframe for state
    if FULL_TIMELINE_FLAG != 'full_timeline':
        df_dict[i] = clean_state_df(f"{i}_Properties_Nearest_BESS.csv",
                                  f'{i}_properties_cleaned_address.csv',
                                  f'{i}_HPI_2021_Base.xlsx',
                                  f'{i}_regression_df.csv',
                                  report_df,
                                  FULL_TIMELINE_FLAG)
    else: 
        df_dict[i] = clean_state_df(f"{i}_Properties_Nearest_BESS.csv",
                                  f'{i}_properties_cleaned_address.csv',
                                  f'{i}_HPI_2021_Base.xlsx',
                                  f'{i}_regression_df_{FULL_TIMELINE_FLAG}.csv',
                                  report_df,
                                  FULL_TIMELINE_FLAG)
    print(i + ' is done!')

final_df = pd.concat(list(df_dict.values())).reset_index(drop = True)

if FULL_TIMELINE_FLAG != 'full_timeline':
    final_df.to_csv(build08_output_path + 'Regression_Data_CA_TX_MA_NY_AZ.csv',
                   index = False)
else: 
    final_df.to_csv(build08_output_path + 'FULL_TIMELINE_Regression_Data_CA_TX_MA_NY_AZ.csv',
                   index = False)

def understand_operation_transaction_years(final_df):
    print('Mean year of BESS becoming operational')
    print(np.mean(final_df['operating_year']))
    
    print('First year of BESS becoming operational')
    print(min(final_df['operating_year']))
    
    print('First operational date')
    print(min(final_df['operational_date']))
    
    print('Last operational date')
    print(max(final_df['operational_date']))
    
    print('First transaction date')
    print(min(final_df['sale_recording_date']))
    
    print('Last transaction date')
    last_transaction = max(final_df['sale_recording_date'])
    print(last_transaction)

for i in list(df_dict.values()):
    understand_operation_transaction_years(i)
