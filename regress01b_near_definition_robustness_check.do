***************************
*** CHANGE LOG ***
***************************
* Mar 17 2025: Robustness checks for different definitions of near
***************************
*** SET UP ***
***************************
* install packages
* ssc install distinct
* ssc install reghdfe
* ssc install outreg2
* ssc install estout

* File paths
global dropbox = "/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis"
global inputs_folder = "$dropbox/Build08_Outputs"
global outputs_folder = "$dropbox/Regress01b_Outputs"

* Date of regression ran
global date_saved = "Mar10"
global date_robustness = "Mar17"

* Load data for regression
import delimited "$inputs_folder/Regression_Data_CA_TX_MA_NY_AZ.csv", clear

***************************
*** 1: DATA CLEANING ***
***************************
* Filter for treatment and control groups
* distance threshold TBD
* keep if dist_bin == "0-0.5 miles bin" | dist_bin == "0.5-1 miles bin"
keep if nearest_bess_dist_miles <= 1.5
distinct plant_id
tabulate state
* CA = 89489, MA = 23822, NY = 9432

* drop all duplicates except first observation
duplicates list
duplicates drop
tabulate state

* Count number of transactions associated with each BESS
tabulate plant_id

* create binary flag for transaction that happens pre or post treatment
* 1 = operational, 0 = not operational
gen operational = (years_from_treatment >= 0)

* create binary flag for whether a BESS has another power plant with it
gen other_renewable = strpos(plant_name, "Solar") > 0 | strpos(plant_name, "Wind") > 0 | strpos(plant_name, "Hybrid") > 0

* Count number of transactions associated with each BESS and period pair
tabulate plant_id years_from_treatment

* keep BESS with more than 100 transactions associated with it
* bysort plant_id: drop if _N < 100

* keep BESS with more than 50 transactions associated with it
bysort plant_id: drop if _N < 50
tabulate state
* CA = 89289, MA = 23481, NY = 9135

/*
* Drop BESS with less than 10 transactions in any of the 4 categories
* 1) Near Operational 2) Far operational 3) Near non-operational 4) Far non-operational
* identify BESS with 0 transactions in any combination of BESS, Period, and Near and save unique BESS in a servant dataset
preserve
contract plant_id operational near, freq(transactions_count) zero
keep if transactions_count < 10
duplicates drop plant_id, force
save "$outputs_folder/below10_transactions_bess_operational_near", replace
restore

* drop BESS where less than 10 transactions appear in any of the 4 Operational-Near combinations
merge m:1 plant_id using "$outputs_folder/below10_transactions_bess_operational_near"
drop if _merge == 3  // Drop plant_id that exist in both datasets (i.e., those with less than 10 transactions any of the 4 categories)
drop _merge transactions_count // remove unnecessary columns

* Count number of transactions associated with each BESS
tabulate plant_id operational
*/

* Count number of unique BESS
distinct plant_id

* Count number of unique BESS by state
* if drop < 100: CA = 69, MA = 65, TX = 8, NY = 21, AZ = 1
* if drop < 50: CA = 74, MA = 81, TX = 8, NY = 23, AZ = 1
bysort state: distinct plant_id

* remove Arizona since there is only 1 BESS left after all the filtering
drop if state == "AZ"

* drop Texas since there are only 8 BESS left
drop if state == "TX"

* Count number of unique BESS
* 178 BESS left with <50 transactions filter
* 121,905 transactions
distinct plant_id
tabulate state
* CA = 89289, MA = 23481, NY = 9135

* Dummy variable for treated houses
* 1 = treatment ring 0 = control ring
* IMPORTANT CHANGE
gen near_halfmile = (nearest_bess_dist_miles <= 0.5)
gen near_onemile = (nearest_bess_dist_miles <= 1)

save "${outputs_folder}/${date_robustness}_CA_MA_NY_NearDefinitions_Regression_Data", replace

* generate numerical variable from string
encode situs_city, gen(n_city)
encode countyname, gen(n_county)

***************************
*** 2: Half mile near ***
***************************
gen near_halfmileXoperational = near_halfmile * operational

estimates clear
* core diff-in-diff
* reghdfe log_inflation_adjusted_price nearXoperational i.operational i.plant_id i.near,absorb(i.plant_id#i.near i.plant_id#i.operational) cluster(i.plant_id)
reghdfe log_inflation_adjusted_price near_halfmileXoperational,absorb(i.plant_id##i.near_halfmile i.plant_id##i.operational) cluster(i.plant_id)
eststo basic_reg, title("Baseline Stacked-by-event")
quietly estadd local city_year_fe "No", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* add controls
reghdfe log_inflation_adjusted_price near_halfmileXoperational total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near_halfmile i.plant_id##i.operational) cluster(i.plant_id)
eststo basic_reg_controls, title("With Controls")
quietly estadd local city_year_fe "No", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* city FE & plant FE
reghdfe log_inflation_adjusted_price near_halfmileXoperational total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near_halfmile i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo city_plant_fe_reg, title("With Controls and City x Year FE")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

esttab, nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

* save as Microsoft word doc
* prehead option makes the table landscape
esttab using "${outputs_folder}/regress01b_HalfMileNear_results_${date_robustness}.rtf", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01) prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

* save as LaTex file
esttab using "${outputs_folder}/regress01b_HalfMileNear_results_${date_robustness}.tex", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

eststo clear

***************************
*** 3: One mile near ***
***************************
gen near_onemileXoperational = near_onemile * operational

estimates clear
* core diff-in-diff
* reghdfe log_inflation_adjusted_price nearXoperational i.operational i.plant_id i.near,absorb(i.plant_id#i.near i.plant_id#i.operational) cluster(i.plant_id)
reghdfe log_inflation_adjusted_price near_onemileXoperational,absorb(i.plant_id##i.near_onemile i.plant_id##i.operational) cluster(i.plant_id)
eststo basic_reg, title("Baseline Stacked-by-event")
quietly estadd local city_year_fe "No", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* add controls
reghdfe log_inflation_adjusted_price near_onemileXoperational total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near_onemile i.plant_id##i.operational) cluster(i.plant_id)
eststo basic_reg_controls, title("With Controls")
quietly estadd local city_year_fe "No", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* city FE & plant FE
reghdfe log_inflation_adjusted_price near_onemileXoperational total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near_onemile i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo city_plant_fe_reg, title("With Controls and City x Year FE")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

esttab, nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

* save as Microsoft word doc
* prehead option makes the table landscape
esttab using "${outputs_folder}/regress01b_OneMileNear_results_${date_robustness}.rtf", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01) prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

* save as LaTex file
esttab using "${outputs_folder}/regress01b_OneMileNear_results_${date_robustness}.tex", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

eststo clear