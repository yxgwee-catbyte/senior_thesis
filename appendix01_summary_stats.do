*****************************************************
***************** Change Log ************************
*****************************************************
* Feb 28 2025: Create summary statistics for Corelogic
* with separate tables for treated and control groups

*****************************************************
***************** Set up ************************
*****************************************************
* File paths
global dropbox = "/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis"
global regress01_output_folder = "$dropbox/Regress01_Outputs"
global build10_output_folder = "$dropbox/Build10_Outputs"
global summary_stats_folder = "$dropbox/Summary_Stats_Outputs"

* Date of regression ran
global date_saved = "Feb28"

*****************************************************
***************** Corelogic ************************
*****************************************************
use "${regress01_output_folder}/${date_saved}_CA_MA_NY_Final_Regression_Data.dta", clear

rename sale_amount house_price
rename total_living_sqft_all_buildings living_sqft
rename total_bedrooms_all_buildings  bedrooms
rename total_bath_all_buildings bath

estimates clear
estpost summarize house_price transaction_year living_sqft bedrooms bath year_built if near == 1

esttab using "${summary_stats_folder}/treated_houses_summary_stats.rtf", cells("count mean(fmt(2)) sd(fmt(2)) min(fmt(2)) max(fmt(2))") nonumber nomtitle replace prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

estimates clear
estpost summarize house_price transaction_year living_sqft bedrooms bath year_built if near == 0

esttab using "${summary_stats_folder}/control_houses_summary_stats.rtf", cells("count mean(fmt(2)) sd(fmt(2)) min(fmt(2)) max(fmt(2))") nonumber nomtitle replace prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

*****************************************************
***************** BESS ************************
*****************************************************
import delimited "${build10_output_folder}/aggregated_capacity_178_BESS_from_regression_${date_saved}.csv", clear

rename nameplatecapacitymw nameplate_capacity_MW
rename netsummercapacitymw summer_capacity_MW
rename netwintercapacitymw winter_capacity_MW

estimates clear
estpost summarize operating_year nameplate_capacity_MW summer_capacity_MW winter_capacity_MW median_household_income white_share

esttab using "${summary_stats_folder}/bess_summary_stats.rtf", cells("count mean(fmt(2)) sd(fmt(2)) min(fmt(2)) max(fmt(2))") nonumber nomtitle replace prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')