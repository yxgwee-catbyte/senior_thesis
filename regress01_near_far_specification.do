***************************
*** CHANGE LOG ***
***************************
* Feb 10 2025: Drop BESS with <100 transactions
* Feb 21 2025: Drop BESS with <50 transactions, added date_saved local variable
* Feb 24 2025: Control for whether the BESS is accompanied by another power plant
* Feb 26 2025: Increase years from treatment to 5 years post (instead of 3 years)
* Feb 28 2025: Change definition of near to 0.75 miles!!!
* Mar 10 2025: Finalize regression specifications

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
global outputs_folder = "$dropbox/Regress01_Outputs"

* Date of regression ran
global date_saved = "Mar10"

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

* Dummy variable for treated houses
* 1 = treatment ring 0 = control ring
* IMPORTANT CHANGE
gen near = (nearest_bess_dist_miles <= 0.75)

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

save "${outputs_folder}/${date_saved}_CA_MA_NY_Final_Regression_Data", replace

***************************
*** 2: REGRESSION ***
***************************
* FE diff-in-diff with controls and operational binary flag
* generate numerical variable from string
encode situs_city, gen(n_city)
encode countyname, gen(n_county)

gen nearXoperational = near * operational

estimates clear
* core diff-in-diff
* reghdfe log_inflation_adjusted_price nearXoperational i.operational i.plant_id i.near,absorb(i.plant_id#i.near i.plant_id#i.operational) cluster(i.plant_id)
reghdfe log_inflation_adjusted_price nearXoperational,absorb(i.plant_id##i.near i.plant_id##i.operational) cluster(i.plant_id)
eststo basic_reg, title("Baseline Stacked-by-event")
quietly estadd local city_year_fe "No", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* add controls
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near i.plant_id##i.operational) cluster(i.plant_id)
eststo basic_reg_controls, title("With Controls")
quietly estadd local city_year_fe "No", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* city FE & plant FE
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo city_plant_fe_reg, title("With Controls and City x Year FE")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

esttab, nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

* save as Microsoft word doc
* prehead option makes the table landscape
esttab using "${outputs_folder}/regress01_results_${date_saved}.rtf", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01) prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

* save as LaTex file
esttab using "${outputs_folder}/regress01_results_${date_saved}.tex", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Transaction Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

eststo clear

* Run regressions for each unique value in the variable plant_id
levelsof plant_id, local(bess_stack)

foreach n in `bess_stack' { 
display ""
display "======== Regression for level: `n' ============================"
* capture noisily is needed as some plants can't run regressions (too few observations in near/far or pre/post)
capture noisily{ 
	* note: doesn't make sense to include i.plant_id as there will be no variation to these values when the regression is plant by plant
reghdfe log_inflation_adjusted_price nearXoperational i.near i.operational total_bedrooms_all_buildings total_bath_all_buildings if plant_id == `n', absorb(i.n_city##i.transaction_year)  
cd "$outputs_folder"
outreg2 using individual_regression_results_${date_saved}, append label addtext(Plant ID, `n') dec(3) excel
}
if (_rc != 0) {
	display "Skipped level: `n' due to insufficient observations or another error."
}
}

/*
* just county FE
reghdfe log_inflation_adjusted_price i.near##i.operational i.near i.operational total_bath_all_buildings total_bedrooms_all_buildings i.other_renewable, absorb(i.n_county##transaction_year) cluster(i.plant_id)
eststo county_fe_reg, title("County FE")
quietly estadd local near_plantid_fe "No", replace
quietly estadd local operational_plantid_fe "No", replace
quietly estadd local county_year_fe "Yes", replace
quietly estadd local city_year_fe "No", replace
quietly estadd local census_tract_year_fe "No", replace

* county FE & plant FE
reghdfe log_inflation_adjusted_price i.near##i.operational i.near i.operational total_bath_all_buildings total_bedrooms_all_buildings i.other_renewable, absorb(i.plant_id i.n_county##transaction_year) cluster(i.plant_id)
eststo county_plant_fe_reg, title("County & Plant FE")
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace
quietly estadd local county_year_fe "Yes", replace
quietly estadd local city_year_fe "No", replace
quietly estadd local census_tract_year_fe "No", replace

* census tract FE
reghdfe log_inflation_adjusted_price i.near##i.operational total_bath_all_buildings total_bedrooms_all_buildings i.other_renewable, absorb(i.near##i.plant_id i.operational##i.plant_id i.census_tract_name##transaction_year) cluster(i.plant_id)
eststo censustract_fe_reg, title("Census tract FE")
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace
quietly estadd local county_year_fe "No", replace
quietly estadd local city_year_fe "No", replace
quietly estadd local census_tract_year_fe "Yes", replace
*/


/* * Older regressions with very few degrees of freedom
* Most basic FE diff-in-diff w/o controls and operational binary flag
* reghdfe log_inflation_adjusted_price i.near##i.operational, absorb(i.near##i.plant_id i.operational##i.plant_id) cluster(i.plant_id)

* no interaction between city and transaction year
reghdfe log_inflation_adjusted_price i.near##i.operational i.total_bedrooms_all_buildings i.total_bath_all_buildings, absorb(i.near##i.plant_id i.operational##i.plant_id i.n_city i.transaction_year) cluster(i.plant_id)

* no interaction between census tract and transaction year
reghdfe log_inflation_adjusted_price i.near##i.operational i.total_bedrooms_all_buildings i.total_bath_all_buildings, absorb(i.near##i.plant_id i.operational##i.plant_id i.census_tract_name i.transaction_year) cluster(i.plant_id)

* interact city and transaction year FEs to capture time trends specific to each city
reghdfe log_inflation_adjusted_price i.near##i.operational i.total_bedrooms_all_buildings i.total_bath_all_buildings, absorb(i.near##i.plant_id i.operational##i.plant_id i.n_city##i.transaction_year) cluster(i.plant_id)

* interact census tract and transaction year FEs to capture time trends specific to each city
reghdfe log_inflation_adjusted_price i.near##i.operational i.total_bedrooms_all_buildings i.total_bath_all_buildings, absorb(i.near##i.plant_id i.operational##i.plant_id i.census_tract_name##i.transaction_year) cluster(i.plant_id)
*/

/* * Drop BESS with 0 transactions in any period
* identify BESS with 0 transactions in any combination of BESS, Period, and Near and save unique BESS in a servant dataset
preserve
contract plant_id years_from_treatment near, freq(transactions_count) zero
keep if transactions_count == 0
duplicates drop plant_id, force
save "$outputs_folder/zero_transactions_bess_period_near", replace
restore

* drop BESS where 0 transactions appear in any of Period-Near combinations
* e.g. BESS with plant_id = 260 had 0 transactions when years_from_treatment == -5 and Near == 1 so that BESS got dropped completely from the master dataset
merge m:1 plant_id using "$outputs_folder/zero_transactions_bess_period_near"
drop if _merge == 3  // Drop plant_id that exist in both datasets (i.e., those with zero transactions)
drop _merge transactions_count // remove unnecessary columns

* Count number of transactions associated with each BESS
tabulate plant_id years_from_treatment
distinct plant_id // 39 BESS left
save "$outputs_folder/CA_TX_MA_Final_Regression_Data", replace
*/

/* * Regressions that breaks down year by year
Lack statistical power with operational binary flag, 
forget about breaking it down year by year as more BESS observations have to be dropped
for years where there are no transactions

* Regression that breaks down year by year
* make years_from_treatment non-negative to avoid error
/*
-5 --> 0
-4 --> 1
-3 --> 2
-2 --> 3
-1 --> 4
0 --> 5
1 --> 6
2 --> 7
3 --> 8
*/
gen years_from_treatment2 = years_from_treatment + 5

* year 4 is 1 year pre-treatment and it is chosen as the reference category
reghdfe log_inflation_adjusted_price i.near##ib(4).years_from_treatment2, absorb(i.near##i.plant_id ib(4).years_from_treatment2##i.plant_id) cluster(i.plant_id)

reghdfe log_inflation_adjusted_price i.near##ib(4).years_from_treatment2 i.total_bedrooms_all_buildings i.total_bath_all_buildings, absorb(i.near##i.plant_id ib(4).years_from_treatment2##i.plant_id i.n_city##i.transaction_year) cluster(i.plant_id)

* restrict sample to years_from_treatment -1, 0, 1
* year 5 is 0 year post-treatment and it is chosen as the reference category
reghdfe log_inflation_adjusted_price i.near##ib(5).years_from_treatment2 if years_from_treatment <= 1 & years_from_treatment >= -1, absorb(i.near##i.plant_id ib(5).years_from_treatment2##i.plant_id) cluster(i.plant_id)

* restrict sample to years_from_treatment -2, -1, 0, 1, 2
* year 3 is 2 years pre-treatment and it is chosen as the reference category
reghdfe log_inflation_adjusted_price i.near##ib(3).years_from_treatment2 if years_from_treatment <= 2 & years_from_treatment >= -2, absorb(i.near##i.plant_id ib(3).years_from_treatment2##i.plant_id) cluster(i.plant_id)

*reghdfe log_inflation_adjusted_price treatXpre3 treatXpre2 treatXpost0 treatXpost1 treatXpost2 treatXpost3 controls, absorb(i.treat##i.stack i.year##i.stack) cluster(i.stack)
*/
