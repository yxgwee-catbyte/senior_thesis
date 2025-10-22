"""
Filter for full_address column only from build04 outputs

ArcGIS Pro doesn't have a filter option in its geocoding tool

I forgot to filter in build04 and don't wanna just tag on this extra
code below in case I get confused

This is to avoid having to manually remove columns in ArcGIS Pro
which takes a long time to do and load.

I didn't use build04a for the states of CA and TX because I didn't
realize how stupidly slow ArcGIS Pro can be. But I am using build05a
for subsequent states like MA.
"""

import pandas as pd
import numpy as np
import os

# file paths
thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
build04_output_path = thesis_path + 'Build04_Outputs/'
build04a_output_path = thesis_path + 'Build04a_Outputs/'
os.makedirs(build04a_output_path, exist_ok = True)

# Massachusetts
ma_df = pd.read_csv(build04_output_path + 'MA_properties_cleaned_address.csv')
ma_full_addresses = ma_df[['full_address']]

ma_full_addresses.to_csv(build04a_output_path + 'MA_Addresses_For_Geocoding.csv',
                         index = False)

# New York
ny_df = pd.read_csv(build04_output_path + 'NY_properties_cleaned_address.csv')
ny_full_addresses = ny_df[['full_address']]

ny_full_addresses.to_csv(build04a_output_path + 'NY_Addresses_For_Geocoding.csv',
                         index = False)

# Arizona
AZ_df = pd.read_csv(build04_output_path + 'AZ_properties_cleaned_address.csv')
AZ_full_addresses = AZ_df[['full_address']]
AZ_full_addresses.to_csv(build04a_output_path + 'AZ_Addresses_For_Geocoding.csv',
                         index = False)