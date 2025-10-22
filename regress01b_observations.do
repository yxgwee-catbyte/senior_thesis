ssc install summdate

* File paths
global dropbox = "/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis"
global inputs_folder = "$dropbox/Build08_Outputs"
global outputs_folder = "$dropbox/Regress01_Outputs"

* Load data for regression
use "${outputs_folder}/Feb28_CA_MA_NY_Final_Regression_Data.dta", clear

* filter for Terra Gen Valley Center BESS or Escondido BESS
keep if plant_id == 66502 | plant_id == 60570

* Convert to datetime format
gen transaction_date = date(sale_recording_date, "YMD")
format transaction_date %td

* Find latest transaction
summarize transaction_date, meanonly
display "Latest transaction date: " string(r(max), "%td")

* only 3 transactions during and after the Terra Gen fire
tab transaction_date if (transaction_date >= date("18sep2023", "DMY") & plant_id == 66502)

* ZERO transactions during and after the Escondido fire
tab transaction_date if (transaction_date >= date("5sep2024", "DMY") & plant_id == 60570)

* transactions for valley center BESS
summdate transaction_date if plant_id == 66502

* transactions for Escondido BESS
summdate transaction_date if plant_id == 60570