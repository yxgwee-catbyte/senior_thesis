"""
build10 aggregates the total capacity (MW) of each BESS
in the regression data
"""

import pandas as pd
import numpy as np
import os
import geopandas as gpd

# load files
thesis_path = "C:/Users/Yi Xin Gwee/Penn Dropbox/Yi Xin Gwee/Senior_Thesis/"
build01_output_path = thesis_path + 'Build01_Outputs/'
build09_output_path = thesis_path + 'Build09_Outputs/'
build10_output_path = thesis_path + 'Build10_Outputs/'
os.makedirs(build10_output_path, exist_ok = True)

# bess in regression
reg_date = "Mar10"
bess_df = pd.read_csv(build09_output_path + f'178_bess_from_regression_{reg_date}.csv')

# universe of all BESS generators in 'Operating' sheet
eia860m_df = pd.read_csv(build01_output_path + 'eia860M_bess_generators.csv')
print(eia860m_df.columns)

'''
1) Aggregate capacity of each unique BESS in EIA-860M operating BESS data
'''
# excude 'Nameplate Energy Capacity (MWh)', 'DC Net Capacity (MW)' with too many missing values
capacity_df = eia860m_df[['Plant ID', 'Generator ID', 'Nameplate Capacity (MW)', 'Net Summer Capacity (MW)',
                          'Net Winter Capacity (MW)']]

# remove duplicate generators
capacity_df = capacity_df.drop_duplicates(['Plant ID', 'Generator ID'])

# replace nan capacity values with 0
capacity_df = capacity_df.fillna(0)

for col in capacity_df.columns:
    if (col != 'Plant ID') and (col != 'Generator ID'):
        capacity_df[col] = capacity_df[col].apply(lambda x: 0 if x == ' ' else x)
        capacity_df[col] = capacity_df[col].astype(float)

capacity_df = capacity_df.sort_values(by = ['Plant ID'])

plant_capacity_df = capacity_df.groupby("Plant ID", as_index = False).sum()
plant_capacity_df.to_csv(build10_output_path + 'aggregated_capacity_EIA860M_BESS.csv',
                         index = False)

'''
2) Find the capacity of each BESS in regression data
'''
bess_df = bess_df.merge(right = plant_capacity_df, 
                        left_on = 'plant_id',
                        right_on = 'Plant ID',
                        how = 'left')

bess_df = bess_df.drop(columns = ['Plant ID'])

ca_counties = bess_df[bess_df['state'] == 'CA']['county'].value_counts()

ma_counties = bess_df[bess_df['state'] == 'MA']['county'].value_counts()

ma_counties.sum()
ny_counties = bess_df[bess_df['state'] == 'NY']['county'].value_counts()

bess_df.to_csv(build10_output_path + f'aggregated_capacity_178_BESS_from_regression_{reg_date}.csv',
               index = False)
