"""
build07a merges bess_coordinates_census_tracts.csv from build07 with
census tract income and race data and drops unnecessary columns.

ArcGIS Pro is trash at dropping fields and the merges crash my laptop because
there are too many fields
"""

# packages
import pandas as pd
import numpy as np
import os
import math
import re

# file paths
thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
build07_output_path = thesis_path + 'Build07_Outputs/'
build07a_output_path = thesis_path + 'Build07a_Outputs/'
os.makedirs(build07a_output_path, exist_ok = True)

# Load data
bess_df = pd.read_csv(build07_output_path + 'bess_coordinates_census_tracts.csv')
income_df = pd.read_csv(build07_output_path + 'income_census_tracts.csv')
race_df = pd.read_csv(build07_output_path + 'race_census_tracts.csv')

# clean bess_df
bess_df = bess_df.rename(columns = {'NAME': 'CENSUS_TRACT_NAME'})

# keep CENSUS_TRACT_NAME and GEOID_Data to uniquely identify census tracts
bess_df = bess_df.drop(columns = ['OBJECTID', 'Join_Count', 
                                  'TARGET_FID', 'STATEFP', 'COUNTYFP',
                                  'TRACTCE', 'GEOID', 'NAMELSAD', 'MTFCC',
                                  'FUNCSTAT', 'ALAND', 'AWATER', 
                                  'INTPTLAT', 'INTPTLON'])
# clean income_df
income_df = income_df.rename(columns = {'B19013e1' : 'median_household_income'})
income_df = income_df[['GEOID', 'median_household_income']]

# clean race_df
race_df = race_df.rename(columns = {'B02001e1': 'total_population',
                                    'B02001e2': 'white',
                                    'B02001e3': 'black',
                                    'B02001e5': 'asian',
                                    'B02001e4': 'indigenous'
                                    })
race_df = race_df[['GEOID', 'total_population', 
                   'white', 'black', 'asian', 'indigenous']]

# merge bess_df with income_df
merged_income_df = bess_df.merge(income_df, 
                                 left_on = 'GEOID_Data',
                                 right_on = 'GEOID',
                                 how = 'left')

# merge bess_df with race_df
final_merged_df = merged_income_df.merge(race_df, 
                                 left_on = 'GEOID_Data',
                                 right_on = 'GEOID',
                                 how = 'left')

# save merged_df
final_merged_df = final_merged_df.drop(columns = ['GEOID_Data', 
                                                  'GEOID_x', 
                                                  'GEOID_y'])

final_merged_df.to_csv(build07a_output_path + 'bess_census_tracts_income_race.csv',
                       index = False)