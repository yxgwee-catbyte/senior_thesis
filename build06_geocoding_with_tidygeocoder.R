# Read me: In build06, after doing the 1st round of geocoding in ArcGIS Pro in Build05, 
# the addresses that couldn't get matched are rematched again with the Census API.

#install.packages('tidygeocoder')

# Load necessary packages
library(tidygeocoder)
library(dplyr)

### Census Geocoding Service ###

#Function to geocode using Census API
census_geocode <- function(df){
  geocoded_data <- df %>% geocode(address = USER_full_address,
                                  country = NULL,
                                  method = "census",
                                  limit = 1,)
  filtered_data <- geocoded_data[!is.na(geocoded_data$lat) & !is.na(geocoded_data$long), ]
  return(filtered_data)
}

# function to split dataframe into sub-dataframes with 10,000 rows each
split_dataframe <- function(df, max_rows = 10000) {
  # Determine the number of splits required
  num_splits <- ceiling(nrow(df) / max_rows)
  
  # Split the dataframe
  split_list <- split(df, rep(1:num_splits, each = max_rows, length.out = nrow(df)))
  
  return(split_list)
}

# state by state geocoding function
geocode_state <- function(file_path){
  state_data <- read.csv(file_path)
  state_data <- state_data['USER_full_address', drop = FALSE]
  state_list <- split_dataframe(state_data)
  state_matches_df <- data.frame()
  for(i in seq_along(state_list)){
    df <- state_list[[i]]
    matches_df <- census_geocode(df)
    state_matches_df <- bind_rows(state_matches_df, matches_df)
    Sys.sleep(10)
  }
  return(state_matches_df)
}

### That Arizona sky Burnin' in your eyes###
rematched_AZ_df <- geocode_state("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build05_Outputs/Unmatched_Addresses/AZ_Unmatched_Addresses.csv")

# Selecting columns USER_full_address, lat, long and saving as a new data frame
census_AZ_df <- rematched_AZ_df[, c('USER_full_address', 'lat', 'long')]

# Save the rematched data to a new CSV file
write.csv(census_AZ_df, 
          "C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build06_Outputs/census_rematched_AZ_addresses.csv", 
          row.names = FALSE)

### When you get caught between the moon and New York City ###
rematched_NY_df <- geocode_state("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build05_Outputs/Unmatched_Addresses/NY_Unmatched_Addresses.csv")

# Selecting columns USER_full_address, lat, long and saving as a new data frame
census_NY_df <- rematched_NY_df[, c('USER_full_address', 'lat', 'long')]

# Save the rematched data to a new CSV file
write.csv(census_NY_df, 
          "C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build06_Outputs/census_rematched_NY_addresses.csv", 
          row.names = FALSE)

### Feel I'm goin' back to Massachusetts ###
rematched_MA_df <- geocode_state("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build05_Outputs/Unmatched_Addresses/MA_Unmatched_Addresses.csv")

# Selecting columns USER_full_address, lat, long and saving as a new data frame
census_MA_df <- rematched_MA_df[, c('USER_full_address', 'lat', 'long')]

# Save the rematched data to a new CSV file
write.csv(census_MA_df, 
          "C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build06_Outputs/census_rematched_MA_addresses.csv", 
          row.names = FALSE)

### This aren't Texas, aren't no hold up ###
rematched_TX_df <- geocode_state("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build05_Outputs/Unmatched_Addresses/TX_Unmatched_Addresses.csv")

# Selecting columns USER_full_address, lat, long and saving as a new data frame
census_TX_df <- rematched_TX_df[, c('USER_full_address', 'lat', 'long')]

# Save the rematched data to a new CSV file
write.csv(census_TX_df, 
          "C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build06_Outputs/census_rematched_TX_addresses.csv", 
          row.names = FALSE)

### California Girls are unforgettable ###
rematched_CA_df <- geocode_state("C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build05_Outputs/Unmatched_Addresses/CA_Unmatched_Addresses.csv")

# Selecting columns USER_full_address, lat, long and saving as a new data frame
census_CA_df <- rematched_CA_df[, c('USER_full_address', 'lat', 'long')]

# Save the rematched data to a new CSV file
write.csv(census_CA_df, 
          "C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/Build06_Outputs/census_rematched_CA_addresses.csv", 
          row.names = FALSE)


### Code that doesn't work but let's not delete them in case ###
edited_geocode_state <- function(file_path){
  state_data <- read.csv(file_path)
  state_data <- state_data['USER_full_address', drop = FALSE]
  state_list <- split_dataframe(state_data)
  state_matches_df <- data.frame()
  for(i in seq_along(state_list)){
    df <- state_list[[i]]
    tryCatch(
    {matches_df <- census_geocode(df)
    state_matches_df <- bind_rows(state_matches_df, matches_df)
    Sys.sleep(10)
    }, 
    error = function(e){
      cat("Error:", conditionMessage(e), "\n")
      write.csv(state_matches_df, '"C:/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis/ArcGIS_outputs/unmatched_TX_addresses/census_rematched_TX_addresses1.csv')
      break
    })
  }
  return(state_matches_df)
}


# ### Geocodio Geocoding Service ###
# 
# Iterate through each address and geocode
# results <- c()
# for(i in ak_data_subset$full_address){
#   coordinates <- geo(address = i,
#       #street = cleaned_street_address,
#       #city = situs_city,
#       #county = COUNTYNAME,
#       #state = situs_state,
#       #postalcode = situs_zip_code,
#       country = NULL,
#       method = "geocodio",
#       timeout = 600,
#       limit = 1)
#   results <- c(results, coordinates)
# }
# 
# # attempting to batch process a list of addresses results in an error
# # need paid version of Geocodio to geocode a list of addresses
#
# geocoded_data <- ak_data_subset %>%
#   geocode(address = full_address,
#           #street = cleaned_street_address,
#           #city = situs_city,
#           #county = COUNTYNAME,
#           #state = situs_state,
#           #postalcode = situs_zip_code,
#           country = NULL,
#           method = "geocodio",
#           timeout = 600,
#           limit = 1,) # you can also use other providers, like "census" or "arcgis"
# addresses_list <- ak_data_subset$full_address
# 
# geocoded_data <- geo(address = addresses_list,
#           #street = cleaned_street_address,
#           #city = situs_city,
#           #county = COUNTYNAME,
#           #state = situs_state,
#           #postalcode = situs_zip_code,
#           country = NULL,
#           method = "geocodio",
#           timeout = 600,
#           limit = 1,) 