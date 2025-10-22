"""
regress01a: diagnosing individual regression results
"""

# import packages
import pandas as pd
import numpy as np
import os

# file paths
thesis_path = "C:/Users/Yi Xin Gwee/Penn Dropbox/Yi Xin Gwee/Senior_Thesis/"
build10_path = thesis_path + 'Build10_Outputs/'
regress01_path = thesis_path + "Regress01_Outputs/"
regress01a_output_path = thesis_path + 'Regress01a_Outputs/'
os.makedirs(regress01a_output_path, exist_ok = True)

# load files
date_saved = "Mar10" # change date depending file name

# manually save xml file as xlsx file beforehand!
reg_df = pd.read_excel(regress01_path + f"individual_regression_results_{date_saved}.xlsx")

bess_df = pd.read_csv(build10_path + "aggregated_capacity_178_BESS_from_regression_Mar10.csv")

# tidy up dataframe
df = reg_df.copy()
df.columns = df.iloc[0,:]
df.columns
df = df.rename(columns={df.columns[0]: 'Covariates'})
df = df.iloc[1:,:]
df = df.dropna(how='all')

# rename nan in Covariates column to be covariate_SE
df['Covariates'] = df['Covariates'].fillna(df['Covariates'].shift(1) + '_SE')

df = df.set_index('Covariates')

# find BESS without regression coefficients
no_coeff_columns = []
if 'nearXoperational' in df.index:
    no_coeff_columns = df.loc['nearXoperational'].isna()
else: 
    no_coeff_columns = df.loc['1.near#1.operational'].isna()
no_coeff_df = df.loc[:, no_coeff_columns]

# filter for regressions with statistically significant coefficient for 1.near#1.operational
filtered_columns = []
if 'nearXoperational' in df.index:
    filtered_columns = df.loc['nearXoperational'].astype(str).str.contains(r'\*+', regex=True)
else: 
    filtered_columns = df.loc['1.near#1.operational'].astype(str).str.contains(r'\*+', regex=True)

filtered_df = df.loc[:, filtered_columns]

# filter for negative coefficient
negative_columns = []
if 'nearXoperational' in df.index:
    negative_columns = df.loc['nearXoperational'].astype(str).str.contains(r'\-', regex=True)
else:
    negative_columns = df.loc['1.near#1.operational'].astype(str).str.contains(r'\-', regex=True)

negative_df = filtered_df.loc[:, negative_columns]

# filter for positive coefficient
positive_columns = ~negative_columns
positive_df = filtered_df.loc[:, positive_columns]

# BESS with NO coefficients
no_coeff_bess_list = [int(i) for i  in no_coeff_df.loc['Plant ID']]
no_coeff_df = bess_df[bess_df['plant_id'].isin(no_coeff_bess_list)]
no_coeff_df = no_coeff_df.sort_values(by = ['state',
                                            'operating_year', 
                                            'operating_month', 
                                            ])
no_coeff_df.to_csv(regress01a_output_path + f'no_coeff_bess_{date_saved}.csv', 
                     index = False)

# BESS with disamenity effect
disamenity_bess_list = [int(i) for i  in negative_df.loc['Plant ID']]
disamenity_df = bess_df[bess_df['plant_id'].isin(disamenity_bess_list)]
disamenity_df= disamenity_df.sort_values(by = ['state',
                                            'operating_year', 
                                            'operating_month', 
                                            ])
disamenity_df.to_csv(regress01a_output_path + f'disamenity_bess_{date_saved}.csv', 
                     index = False)

# BESS with amenity effect
amenity_bess_list = [int(i) for i  in positive_df.loc['Plant ID']]
amenity_df = bess_df[bess_df['plant_id'].isin(amenity_bess_list)]
amenity_df= amenity_df.sort_values(by = ['state',
                                            'operating_year', 
                                            'operating_month', 
                                            ])
amenity_df.to_csv(regress01a_output_path + f'amenity_bess_{date_saved}.csv', 
                     index = False)