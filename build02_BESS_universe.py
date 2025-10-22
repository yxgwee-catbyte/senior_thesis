# -*- coding: utf-8 -*-
"""
Read me:
Build02 takes the cleaned EIA860M data from build01 with operating bess and does the following:
    
1. Find the corresponding FIPS code for each county 
--> Input for build03 filtering for relevant Corelogic properties

2. Count the number of BESS per state and per county 
--> Decide which states to include in sample

3. Create table of final BESS from selected states 
--> Input into ArcGIS Pro Build05 Geocoding BESS and Properties

Change log:
Nov 25 2024: Start file, copy code from universe_power_plants_data_cleaning
that is now outdated because it uses the EIA smaller sample.

"""

import pandas as pd
import numpy as np
import re
import plotly.figure_factory as ff
import os

thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
build01_output_path = thesis_path + 'Build01_Outputs/'
build02_output_path = thesis_path + 'Build02_Outputs/'
os.makedirs(build02_output_path, exist_ok = True)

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

# retrieve key from dictionary given value
def get_key(dictionary, value):
    return [key for key, val in dictionary.items() if val == value][0]

#### Part 1: Merge with county FIPS crosswalk ####

# Load the cleaned EIA860M data
df = pd.read_csv(build01_output_path + 'eia860M_operating_bess.csv')

# load county FIPs code crosswalk
county_fips_crosswalk = pd.read_csv(thesis_path + 'ZIP-COUNTY-FIPS_2017-06.csv')

### Clean county_fips_crosswalk ###
# Filter out PR, VI, and GU
county_fips_crosswalk = county_fips_crosswalk[county_fips_crosswalk['STATE'] != 'VI']                                              
county_fips_crosswalk = county_fips_crosswalk[county_fips_crosswalk['STATE'] != 'PR']
county_fips_crosswalk = county_fips_crosswalk[county_fips_crosswalk['STATE'] != 'GU']
county_fips_crosswalk = county_fips_crosswalk[county_fips_crosswalk['STATE'] != 'HI']

# drop unnecessary columns
county_fips_crosswalk = county_fips_crosswalk.drop(columns=['CLASSFP'])

# drop duplicate rows
county_fips_crosswalk = county_fips_crosswalk.drop_duplicates()

# rename STCOUNTYFP to FIPS
county_fips_crosswalk = county_fips_crosswalk.rename(columns={'STCOUNTYFP': 'FIPS'})

# replace state abbreviations with full state names
# county_fips_crosswalk['STATE'] = county_fips_crosswalk['STATE'].apply(lambda x: state_abbrev_to_full[x])

# Capitalize all county and state names
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.upper()
county_fips_crosswalk['STATE'] = county_fips_crosswalk['STATE'].str.upper()
df['County'] = df['County'].str.upper()
df['State'] = df['State'].str.upper()

# remove . in county names eg St. Louis City vs St Louis City
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace('.', '', regex = True)
df['County'] = df['County'].str.replace('.', '', regex = True)

# remove - in county names eg Valdez-Cordova vs Valdez Cordova
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace('-', ' ', regex = True)
df['County'] = df['County'].str.replace('-', ' ', regex = True)

# Fix weird typoscounty_fips_crosswalk = county_fips_crosswalk[county_fips_crosswalk['STATE'] != 'GU']
# Function to replace 'WIGHT' with 'ISLE OF WIGHT' but not the WIGHT in 'ISLE OF WIGHT'
def replace_wight(text):
    return re.sub(r'(?<!ISLE OF )WIGHT', 'ISLE OF WIGHT', text)

# Apply the replace_wight function to the County column
df['County'] = df['County'].apply(lambda x: replace_wight(x) if not pd.isna(x) else x)

# remove the word county, borough, census area, municipality in county names
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace(' COUNTY', '', regex = True)
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace(' PARISH', '', regex = True)
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace(' CITY AND BOROUGH', '', regex = True)
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace(' BOROUGH', '', regex = True)
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace(' CENSUS AREA', '', regex = True)
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].str.replace(' MUNICIPALITY', '', regex = True)

# remove all spaces for county in case of inconsistent spacing
df['County'] = df['County'].apply(lambda x: x.replace(' ', ''))
county_fips_crosswalk['COUNTYNAME'] = county_fips_crosswalk['COUNTYNAME'].apply(lambda x: x.replace(' ', ''))

# drop duplicates (same fips matches to multiple zip codes)
county_fips_crosswalk = county_fips_crosswalk.drop_duplicates(['STATE', 'FIPS', 'COUNTYNAME'])
county_fips_crosswalk = county_fips_crosswalk.drop(columns = ['ZIP'])

# create state abbreviation 
# county_fips_crosswalk['STATE_ABBREV'] = county_fips_crosswalk['STATE'].apply(lambda x : get_key(state_abbrev_to_full, x))

county_fips_crosswalk.to_csv(build02_output_path + 'county_fips_crosswalk.csv',
                             index = False)

# Merge county_fips_crosswalk with df to get FIPS column in df
df = pd.merge(left = df, 
              right = county_fips_crosswalk, 
              left_on=['State', 'County'], 
              right_on=['STATE', 'COUNTYNAME'], 
              how='left')

# drop unnecessary columns
df = df.drop(columns=['COUNTYNAME', 'STATE'])

# 626 operating BESS with corresponding FIPS code
df.to_csv(build02_output_path + 'eia860M_fips_operating_bess.csv', index = False)

#### Part 2: Count the number of BESS per state and per county ####
bess_counts_state = df.groupby("State").size().reset_index(name="Count")
bess_counts_state = bess_counts_state.sort_values(['Count'], ascending=[False])

# Group by State, County, FIPS and count the number of BESS
bess_counts_county = df.groupby(['State', 'County', 'FIPS']).size().reset_index(name='Count')

# Sort by BESS count in descending order
bess_counts_county = bess_counts_county.sort_values(['State','County','Count'], 
                                                    ascending=[True, True, False])

#### Part 3: Filter for final set of states ####
# Filter for states where the count is >= 30
states_with_30_or_more = bess_counts_state[bess_counts_state["Count"] >= 30]["State"]

# Filter the original DataFrame for these states
filtered_df = df[df["State"].isin(states_with_30_or_more)]

filtered_df.to_csv(build02_output_path + 'eia860M_operating_bess_top_five_states.csv', 
                   index = False)