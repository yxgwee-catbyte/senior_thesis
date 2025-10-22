"""
Readme: Build09 deals with BESS fires only
1) Plot a timeline of BESS failures in the US
2) Check if failed BESS appear in regression data
3) Check if failed BESS appear in out of service BESS
"""

# import packages
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
import os
# from fuzzywuzzy import fuzz, process

reg_date = 'Mar10'

# load files
thesis_path = "C:/Users/Yi Xin Gwee/Penn Dropbox/Yi Xin Gwee/Senior_Thesis/"
build01_output_path = thesis_path + 'Build01_Outputs/'
build09_output_path = thesis_path + 'Build09_Outputs/'
regress01_output_path = thesis_path + 'Regress01_Outputs/'
os.makedirs(build09_output_path, exist_ok = True)

failures_df = pd.read_csv(thesis_path + "BESS_Failures_Database.csv")

'''
======= Global Functions =======
'''
'''
def fuzzy_merge(df1, df2, key1, key2, threshold):
    matches = []
    
    for value in df1[key1].dropna():  # Ensure no NaN values
        result = process.extractOne(value, df2[key2].dropna())  # Get best match
        if result:  # Ensure result is not None
            best_match, score = result[:2]  # Extract match and score
            if score >= threshold:
                matches.append((value, best_match))
    
    # Convert matches to DataFrame
    match_df = pd.DataFrame(matches, columns=[key1, key2])

    # Perform the merge
    merged_df = df1.merge(match_df, on=key1, how='left').merge(df2, on=key2, how='left')
    
    return merged_df
'''
# Function to plot a timeline
def plot_timeline(df, title):
    fig, ax = plt.subplots(figsize=(25, 12))  # Create a separate figure

    max_capacity = df["Capacity (MW)"].max()
    y_base = 0  # Align all markers on the x-axis
    last_label_position = {}  # Keep track of the last label position for each x-coordinate

    for i, (date, location, capacity) in enumerate(zip(df["Event Date"], 
                                                       df["Location"],
                                                       df["Capacity (MW)"])):
        print(date)
        print(location)
        # Determine line height: scale capacity if available, otherwise use a default height
        if capacity == 0:
            line_height = max_capacity/15  # Default height for NaN cases
            line_color = "lightgray"  # Gray for missing capacity
        else:
            line_height = capacity  # * scale_factor
            line_color = "firebrick"  # Red for valid capacity

        # Draw vertical line
        ax.plot([date, date], [y_base, y_base + line_height], 
                color=line_color, linewidth=2)

        # Plot marker at baseline
        ax.scatter(date, y_base, marker="o", color="firebrick", zorder=3)

        # text_y_position = y_base + line_height + 0.5  # Add extra spacing above the line

        # If the event is less than 35 days from the last one, and the Capacity (MW) only differs by 5 MW,
        # we need to prevent the Location labels from overlapping
        if i > 0:  # Skip for the first event
            print("if i > 0")
            prev_date = df["Event Date"].iloc[i - 1]
            prev_prev_date = df["Event Date"].iloc[i - 2]
            print(prev_date)
            
            prev_capacity = df["Capacity (MW)"].iloc[i - 1]
            prev_prev_capacity = df["Capacity (MW)"].iloc[i - 2]
            print(prev_capacity)
            
            time_diff = (date - prev_date) / np.timedelta64(1, 'D')  # Time difference in days
            time2_diff = (date - prev_prev_date) / np.timedelta64(1, 'D')
            print(time_diff)
            
            capacity_diff = abs(capacity - prev_capacity)
            capacity2_diff = abs(capacity - prev_prev_capacity)
            print(capacity_diff)
            
            
            # Check if time_diff is less than 35 days and Capacity difference is 5 MW
            if (time_diff < 35) and (capacity_diff <= 5) and (time2_diff >= 45) and location != "NY, Warwick":
                print("checking conditions")
                text_x_position = date + np.timedelta64(20, 'D')  # Shift label to the right by 20 days
                text_y_position = y_base - (max_capacity/50) # add label below point marker
            elif (time2_diff < 45) and (capacity2_diff <= 5) and (time_diff < 35) and location != "NY, Warwick":
                text_x_position = date  # No shift
                text_y_position = y_base + line_height + (max_capacity/70) # Add event label above the line
            elif location == "NY, Warwick": 
                # exceptional case, 2 fires within a day of each other June 26 and 27
                text_x_position = pd.to_datetime("2023-06-26")
                text_y_position = y_base - (max_capacity/50)
            else:
                text_x_position = date  # No shiftlap
                text_y_position = y_base + line_height + (max_capacity/100) # Add event label above the line
        
        else:
            text_x_position = date  # No shift for the first event
            text_y_position = y_base + line_height + (max_capacity/100) # add even label above line for first event
         
        
        # Update the position of the label for this event
        if location == "NY, Warwick": # exceptional case of fires on 2 consecutive days
            ax.text(text_x_position, text_y_position, "NY, Warwick*", rotation = 0,
            ha="center", fontsize=8)
        elif location == "NY, Chaumont":
            ax.text(text_x_position, text_y_position, "NY, Chaumont", rotation = -12,
            ha="center", fontsize=8)
        else:
            ax.text(text_x_position, text_y_position, location, rotation = 0,
            ha="center", fontsize=8)
        
        # Store the label position for this event
        last_label_position[date] = text_y_position

    # Add legend outside the plot
    legend_elements = [
        plt.Line2D([0], [0], color='firebrick', lw=2, label='Actual Capacity (MW)'),
        plt.Line2D([0], [0], color='lightgray', lw=2, label='Missing Capacity (MW)')
    ]
    ax.legend(handles=legend_elements, loc='upper left', bbox_to_anchor=(1, 1))
    
    # Add note about NY, Warwick*
    plt.figtext(0.15, 0.02, "Footnote: NY, Warwick* indicates two failures that happened at the same BESS on two consecutive days.", fontsize=10, ha="left")
    
    # Formatting
    ax.set_title(title)
    ax.set_xlabel("Event Date")
    ax.set_ylabel("Capacity (MW) of Failed BESS")
    ax.xaxis.set_major_locator(mdates.MonthLocator(interval=2))  # Show every 2nd month
    ax.xaxis.set_major_formatter(mdates.DateFormatter("%b %Y"))  # Format as 'Jan 2023'
    ax.grid(axis="x", linestyle="--", alpha=0.7)
    plt.xticks(rotation=45)
    plt.savefig(build09_output_path + title + '.png')
    plt.show()  # Display each plot separately


'''
======= Clean failures_df =======
'''
# filter for US BESS failures
US_failures_df = failures_df[failures_df["Location"].str.contains(r"\b(US|USA)\b", na=False)]

# Convert to datetime format
US_failures_df["Event Date"] = pd.to_datetime(US_failures_df["Event Date"], format="%d/%m/%Y", 
                                              errors="coerce")

US_failures_df = US_failures_df.sort_values(by = ['Event Date'])

# format locations
US_failures_df['Location'] = US_failures_df['Location'].apply(lambda x: x.replace('US, ', ''))

US_failures_df['Location'] = US_failures_df['Location'].apply(lambda x: x.replace('USA, ', ''))

US_failures_df['Location'] = US_failures_df['Location'].replace('Wyoming, Yellowstone National Park',
                                                                'WY, Yellowstone National Park')

# create separate columns for state and city from location
US_failures_df['State'] = US_failures_df['Location'].apply(lambda x:x[0:2])
US_failures_df['City'] = US_failures_df['Location'].apply(lambda x:x[4:]).str.upper()
US_failures_df['Integrator'] = US_failures_df['Integrator'].str.upper()

# fill nan capacity with 0
US_failures_df['Capacity (MWh)'] = US_failures_df['Capacity (MWh)'].fillna(0)
US_failures_df['Capacity (MW)'] = US_failures_df['Capacity (MW)'].fillna(0)

'''
1) Timeline Plots
'''
# plot timeline
# Ensure Event Date is in datetime format
split_date = np.datetime64("2020-01-01")

# Split data into two timeframes
before_2020 = US_failures_df[US_failures_df["Event Date"] < split_date]
after_2020 = US_failures_df[US_failures_df["Event Date"] >= split_date]

# Generate the two separate plots
plot_timeline(before_2020, "BESS Failures in the US Before 2020")
plot_timeline(after_2020, "BESS Failures in the US After 2020")

'''
2) Failed BESS in regression data
'''
reg_df = pd.read_stata(regress01_output_path + f"{reg_date}_CA_MA_NY_Final_Regression_Data.dta")
print(reg_df.columns)

# clean bess_df
bess_df = reg_df[['plant_id', 'plant_name', 'entity_id', 'entity_name',
'state', 'operating_month', 'operating_year', 'county', 'situs_city', 'census_tract_name', 
'median_household_income', 'total_population', 'white']].drop_duplicates()

bess_df['entity_name'] = bess_df['entity_name'].str.upper()

bess_df['Location'] = bess_df['state'] + ', ' + bess_df['situs_city']

bess_df['match_key'] = bess_df['state'] + ', ' + bess_df['situs_city'] + ', ' + bess_df['entity_name']

'''
Side quest: Make data frame with 178 BESS from regression
Add all necessary info like coordinates too
'''
# Just save these unique 178 BESS in its own file instead of loading big regression dataset to find them
unique_bess_df = bess_df.drop(columns = ['situs_city', 'Location', 'match_key']).drop_duplicates()

operating_bess_df = pd.read_csv(build01_output_path + 'eia860M_operating_bess.csv')

operating_bess_df = operating_bess_df[['Plant ID', 'Latitude', 'Longitude']]

unique_bess_df = unique_bess_df.merge(operating_bess_df, 
                                      left_on = 'plant_id',
                                      right_on = 'Plant ID',
                                      how = 'left',
                                      validate = '1:1'
                                      )

unique_bess_df['white_share'] = unique_bess_df['white']/unique_bess_df['total_population']

unique_bess_df = unique_bess_df.drop(columns = ['Plant ID'])

unique_bess_df.to_csv(build09_output_path + f'178_bess_from_regression_{reg_date}.csv', index = False)

'''
Back to dealing with BESS failures
'''
# clean failures_df
ca_ny_ma_failures_df = US_failures_df[(US_failures_df['State'] == 'CA') | (US_failures_df['State'] == 'NY') | (US_failures_df['State'] == 'MA')]

ca_ny_ma_failures_df['Integrator'] = ca_ny_ma_failures_df['Integrator'].apply(lambda x: x if pd.notna(x) else '')

ca_ny_ma_failures_df['Match Key'] = ca_ny_ma_failures_df['Location'] + ', ' + ca_ny_ma_failures_df['Integrator'] 

ca_ny_ma_failures_df['Match Key'] = ca_ny_ma_failures_df['Match Key'].str.upper()

ca_ny_ma_failures_df['Location'] = ca_ny_ma_failures_df['Location'].str.upper()

ca_ny_ma_failures_df.to_csv(build09_output_path + 'CA_NY_MA_BESS_Failures.csv', index = False)

# find possible matches in bess_df and ca_ny_ma_failures_df
unique_failure_locations = ca_ny_ma_failures_df['Location'].unique()
matching_locations_df = bess_df[bess_df['Location'].isin(unique_failure_locations)]

matching_locations_df = matching_locations_df[['plant_id', 'plant_name', 'entity_name', 
                                               'Location', 'match_key']]

# for each BESS failure in ca_ny_ma_failures_df, 
# there are many candidates for a match in the matching_locations_df
potential_matches_df = pd.merge(ca_ny_ma_failures_df,
                                matching_locations_df, 
                                on = 'Location',
                                how = 'right')

potential_matches_df = potential_matches_df.sort_values(by = ['Location', 'Integrator', 'Event Date'])

potential_matches_df = potential_matches_df.rename(columns = {'Match Key': 'Failure Identifier', 
                                                              'match_key': 'BESS Identifier From Regression Data'})                            

bess_id_col = potential_matches_df.pop('plant_id')
potential_matches_df.insert(0, 'plant_id', bess_id_col)

bess_id_col = potential_matches_df.pop('BESS Identifier From Regression Data')
potential_matches_df.insert(0, 'BESS Identifier From Regression Data', bess_id_col)

failure_id_col = potential_matches_df.pop('Failure Identifier')
potential_matches_df.insert(0, 'Failure Identifier', failure_id_col)

potential_matches_df.to_csv(build09_output_path + 'potential_BESS_failures_in_regression_data.csv', index = False)

# Have to use human judgment and manual searches to determine match, fuzzy merge was too unreliable
# fuzzy_matches_df = fuzzy_merge(ca_ny_ma_failures_df, matching_locations_df, 'Match Key', 'match_key', 80)

'''
3) Failed BESS in out-of-service data
'''
eia860m_df = pd.read_csv(build01_output_path + 'eia860M_bess_generators.csv')
all_outofservice_df = eia860m_df[eia860m_df['Status'] != '(OP) Operating']
outofservice_df = all_outofservice_df.drop_duplicates(subset = ['Plant ID'])

ca_ny_ma_outofservice_df = outofservice_df[(outofservice_df['Plant State'] == 'CA') | (outofservice_df['Plant State'] == 'MA') | (outofservice_df['Plant State'] == 'NY')]

ca_ny_ma_outofservice_df.to_csv(build09_output_path + 'CA_NY_MA_OutOfService_BESS.csv', index = False)
# no point fuzzy matching even since I don't know what city the out-of-service BESS are from