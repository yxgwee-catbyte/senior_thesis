'''
READ ME:
Build01 only handles EIA 860M data. The EIA 860M is monthly data from July 2015 to
July 2024 on individual operational generators in the US. So I need to aggregate 
this more granular generator data to get the higher level plant level information.

This code:
    1) Downloads the excel files from the EIA website into the folder EIA_860M_Data
    2) Uses parallel computing to process each monthly file to filter for BESS, 
    drop irrelevant columns, and add the columns Reported Month and Reported Year based
    on the file name.
    3) The combined dataframe is bess_development_df. Filtering for BESS with operational status,
    I want to find the operational month and year of the FIRST generator of each unique BESS plant
    as it is proxy for the operational date of the plant itself. 

The final output: operating_bess_df with 626 unique BESS plants with operational month and year.

Change log:
Nov 25 2024: I am not merging the cleaned EIA 860M data with the universe of BESS.
Instead, I am treating these 626 unique BESS plants as the universe of BESS.
'''


import requests
from bs4 import BeautifulSoup
import os
import re
import multiprocessing
from joblib import Parallel, delayed
from tqdm import tqdm
import pandas as pd

thesis_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/'
eia_860M_path = 'C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/EIA_860M_Data/'
build01_output_path = thesis_path + 'Build01_Outputs/'
os.makedirs(build01_output_path, exist_ok = True)

month_conversion_dict = {
    'january': 1,
    'february': 2,
    'march': 3,
    'april': 4,
    'may': 5,
    'june': 6,
    'july': 7,
    'august': 8,
    'september': 9,
    'october': 10,
    'november': 11,
    'december': 12
}

#### Part 1: Webscraping #####

# Download the EIA 860M XLS files from the EIA website
# The EIA 860M data provides monthly data on power generators in each power plant
def download_xls_files():
    url = "https://www.eia.gov/electricity/data/eia860m/"
    response = requests.get(url)
    soup = BeautifulSoup(response.content, 'html.parser')

    # Create a directory to store the downloaded files
    if not os.path.exists(eia_860M_path):
        os.makedirs(eia_860M_path)

    # Find all links to XLS files
    xls_links = soup.find_all('a', href=re.compile(r'\.xlsx?$'))

    for link in xls_links:
        file_url = 'https://www.eia.gov' + link['href']
        file_name = os.path.basename(file_url)

        print(f"Downloading: {file_name}")
        file_content = requests.get(file_url).content

        # Save the file
        with open(os.path.join(eia_860M_path, file_name), 'wb') as file:
            file.write(file_content)
        print(f"Downloaded: {file_name}")

    print("Download completed.")
    
if __name__ == "__main__" and not os.path.exists(eia_860M_path):
    download_xls_files()

#### Part 1: Parallel Processing of monthly EIA860M data #####
# Original code didn't get saved on Cursor AI cries so I redid it here

# function to apply in parallel to clean each EIA860M file
def process_file(filename):
    if 'generator' in filename:
        # only reading 1st sheet in file "Operating"
        df = pd.read_excel(eia_860M_path + filename)
        # Clean columns
        # Set the first row as the header
        if pd.isna(df.iloc[0,0]):
            df.columns = df.iloc[1]
            df = df[2:]
            df = df.reset_index(drop=True)
        else:
            df.columns = df.iloc[0]
            df = df[1:]
            df = df.reset_index(drop=True)
        
        # Remove unnecessary columns (planned cols irrelevant)
        if 'Google Map' in df.columns: # newer files have google map and bing map columns
            df = df.drop(columns = ['Google Map', 'Bing Map',
                                'Planned Retirement Month', 
                                'Planned Retirement Year',
                                'Planned Derate Year',
                                'Planned Derate Month',
                                'Planned Derate of Summer Capacity (MW)',
                                'Planned Uprate Year',
                                'Planned Uprate Month',
                                'Planned Uprate of Summer Capacity (MW)'
                                ])
        else:
            df = df.drop(columns = ['Planned Retirement Month', 
                                'Planned Retirement Year',
                                'Planned Derate Year',
                                'Planned Derate Month',
                                'Planned Derate of Summer Capacity (MW)',
                                'Planned Uprate Year',
                                'Planned Uprate Month',
                                'Planned Uprate of Summer Capacity (MW)'
                                ])
            
        # check for weird spaces in column names that will mess up everything
        for col_name in df.columns:
            if '\n \n' in col_name:
                new_col_name = col_name.replace('\n \n','')
                df = df.rename(columns = {col_name: new_col_name})
            elif '\n' in col_name:
                new_col_name = col_name.replace('\n','')
                df = df.rename(columns = {col_name: new_col_name})

        # filter for batteries only 
        df = df[df['Technology'] == 'Batteries']
        
        # create new columns Reported Month, Reported Year 
        # to track when data was reported on EIA860M
        
        # Extract month name and year from the filename
        match = re.search(r'([a-zA-Z]+)_generator(\d{4})', filename)
        month_str = match.group(1).lower()
        year = int(match.group(2))

        # Convert the month name to its corresponding number using the dictionary
        month_num = month_conversion_dict.get(month_str, None)
        
        # create new columns
        df['Reported Month'] = month_num
        df['Reported Year'] = year
        return df

# test_df = process_file("august_generator2015.xlsx")

# find number of available CPU cores
num_cores = multiprocessing.cpu_count()
# tqdm is a module that allows you to see the progress of the parallelization
inputs = tqdm(os.listdir(eia_860M_path))

# original code from this website:
# https://medium.com/@mjschillawski/quick-and-easy-parallelization-in-python-32cb9027e490
if __name__ == "__main__":
    bess_df_list = Parallel(n_jobs=num_cores)(delayed(process_file)(i) for i in inputs)
    # combine all the EIA860M files from 2015 to 2024
    bess_development_df = pd.concat(bess_df_list)

# save all generators for BESS recorded in EIA860M from July 2015 to July 2024
bess_development_df.to_csv(build01_output_path + 'eia860M_bess_generators.csv' , 
                           index = False)


#### Part 3: Infer operating date of unique BESS plants ####

# filter for operating batteries only
operating_bess_df = bess_development_df[bess_development_df['Status'] == '(OP) Operating']

# clean coordinates
operating_bess_df['Latitude'] = pd.to_numeric(operating_bess_df['Latitude'], errors='coerce')
operating_bess_df['Longitude'] = pd.to_numeric(operating_bess_df['Longitude'], errors='coerce')

operating_bess_df = operating_bess_df.dropna(subset = ['Longitude', 'Latitude'])

# standardize coordinates (6 decimal points is the gold standard for precision)
operating_bess_df['Latitude'] = operating_bess_df['Latitude'].round(6)
operating_bess_df['Longitude'] = operating_bess_df['Longitude'].round(6)


# Same generators from the same plant appear together

# Don't drop duplicates based on latitude and longitude as they are slightly off.
# The same generator in the same plant may have longitudes or latitudes that differ by a few decimal points
# e.g. KRS I Anahola Solar row 18646: (long, lat) = (-159.3031, 22.131667)
# but  KRS I Anahola Solar row 18646: (long, lat) = (-159.303056, 22.131667)

# drop duplicate generators in the same plant
operating_bess_df = operating_bess_df.drop_duplicates(subset = [ 'Plant ID', 'Generator ID', 
                                                        'Operating Month', 'Operating Year'])

# For each unique plant ID, sort by earliest operating year then month
operating_bess_df = operating_bess_df.sort_values(by = ['Plant ID',                                                          
                                                        'Operating Year',
                                                        'Operating Month'], 
                                                  ascending = [True, True, True])

'''
# Check if the dates are appearing in the right order
# key Plant IDs to be careful of: 50064 and 56984
# check_df = operating_bess_df[['Plant ID', 'Operating Month', 'Operating Year']]
# check_df = check_df[check_df.duplicated(subset = ['Plant ID'], keep = False)]
'''

# remove duplicated plants and only keep first instance to infer when the first battery started operation
# Serves as a proxy for when the BESS plant opened
operating_bess_df = operating_bess_df.drop_duplicates(subset = ['Plant ID'],
                                                      keep = 'first')

# some BESS have the same coordinates even though their plant ID and Plant Name are different!
# possible reason: a new power plant got built to replace the previous plant in the same location
duplicated_subset = operating_bess_df[operating_bess_df.duplicated(subset=['Longitude', 'Latitude',
                                                                           'Operating Month', 'Operating Year'], 
                                                                   keep=False)]

operating_bess_df = operating_bess_df.sort_values(by = ['Longitude', 'Latitude',
                                                        'Operating Year', 'Operating Month'], 
                                                  ascending = [True, True, 
                                                               True, True])

# remove duplicated coordinates and keep the earliest operating date (first time the neighborhood got exposed to a BESS plant)
operating_bess_df = operating_bess_df.drop_duplicates(subset = ['Longitude', 'Latitude'],
                                                      keep = 'first')

# Filter out PR, VI, GU, HI because I don't have property data for them
# or their energy/zoning laws might be very different from the mainland
operating_bess_df = operating_bess_df[operating_bess_df['Plant State'] != 'HI']
operating_bess_df = operating_bess_df[operating_bess_df['Plant State'] != 'PR']
operating_bess_df = operating_bess_df[operating_bess_df['Plant State'] != 'VI']
operating_bess_df = operating_bess_df[operating_bess_df['Plant State'] != 'GU']

# Number of rows in operating_bess_df = 626
# This implies that there are 626 unique BESS in the US. 
# But the EIA data as of June 2024 only has 247 BESS.
# Reasons for discrepancy:
# This discrepancy is caused by the EIA only reporting the 247 BESS that are operational up
# until November 2023. Some of the additional 379 BESS most probably became operational 
# between December 2023 to July 2024.
# The EIA also took the intersection between the EIA860M and EIA923.

operating_bess_df.columns

operating_bess_df = operating_bess_df.drop(columns = ['Sector', 'Generator ID', 
                                                      'Nameplate Capacity (MW)',  
                                                      'Net Summer Capacity (MW)',
                                                      'Energy Source Code',
                                                      'Prime Mover Code','Status',
                                                      'Reported Month', 'Reported Year',
                                                      'Net Winter Capacity (MW)', 
                                                      'Balancing Authority Code', 
                                                      'Unit Code',
                                                      'Nameplate Energy Capacity (MWh)', 
                                                      'DC Net Capacity (MW)',
                                                      'Sector Name'])

operating_bess_df = operating_bess_df.rename(columns = {'Plant State':'State'})

operating_bess_df.to_csv(build01_output_path + 'eia860M_operating_bess.csv', 
                         index = False)