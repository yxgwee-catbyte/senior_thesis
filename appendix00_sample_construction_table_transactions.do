* Check for duplicates and count number of transactions in CA
use "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Yixin\Voter registration to Deeds merge\Deeds data\property_CA.dta", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build03_Outputs\CA_properties.csv", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build04_Outputs\CA_properties_cleaned_address.csv", clear
duplicates report
/*
duplicates tag full_address, gen(dup_id)
list if dup_id == 233, nolabel sepby(full_address)
*/

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build05_Outputs\CA_Properties_Nearest_BESS.csv", clear
duplicates report
/*
duplicates tag full_address, gen(dup_id)
list if dup_id == 233, nolabel sepby(full_address)
*/

* Check for duplicates and count number of transactions in MA
use "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Yixin\Voter registration to Deeds merge\Deeds data\property_MA.dta", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build03_Outputs\MA_properties.csv", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build04_Outputs\MA_properties_cleaned_address.csv", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build05_Outputs\MA_Properties_Nearest_BESS.csv", clear
duplicates report

* Check for duplicates and count number of transactions in NY
use "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Yixin\Voter registration to Deeds merge\Deeds data\property_NY.dta", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build03_Outputs\NY_properties.csv", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build04_Outputs\NY_properties_cleaned_address.csv", clear
duplicates report

import delimited "C:\Users\Yi Xin Gwee\Penn Dropbox\Yi Xin Gwee\Senior_Thesis\Build05_Outputs\NY_Properties_Nearest_BESS.csv", clear
duplicates report