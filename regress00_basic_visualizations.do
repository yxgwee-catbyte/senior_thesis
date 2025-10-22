* File paths
global dropbox = "/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis"
global inputs_folder = "$dropbox/Build08_Outputs"
global outputs_folder = "$dropbox/Regress00_Outputs"
global plant_distance_folder = "$outputs_folder/larger_radius_plant_level_distance"
global plant_year_folder = "$outputs_folder/large_radius_plant_level_years_from_treatment"
global smaller_radius_plants_folder = "$outputs_folder/smaller_radius_plant_level_distance"

* Load data for regression diagnosis
import delimited "$inputs_folder/Regression_Data_CA_TX_MA_NY_AZ.csv", clear

***************************
*** 0: DATA CLEANING ***
***************************
* forgot to drop duplicates in Corelogic data cleaning in build03,04
* drop all duplicates except first observation
duplicates drop

* filter away anomalous houses
keep if property_type == "SINGLE FAMILY RESIDENCE"
keep if total_bedrooms_all_buildings <= 10
keep if total_bath_all_buildings <= 10

* Filter for 5 years pre treatment and 3 years post treatment
keep if years_from_treatment >= -5 & years_from_treatment <= 3

* create binary flag for transaction that happens pre or post treatment
* 1 = operational, 0 = not operational
gen operational = (years_from_treatment >= 0)

* need to change to 0.75 (Feb 28 2025)
gen near  = (nearest_bess_dist_miles <= 0.5)

* keep BESS with more than 50 transactions associated with it
bysort plant_id: drop if _N<50

* remove Arizona since there is only 1 BESS left after all the filtering
drop if state == "AZ"

* drop Texas since there are only 8 BESS left
drop if state == "TX"

* Count number of unique BESS
* 222 BESS with 4 miles radius
distinct plant_id	 

*******************************************************************
*** 2: VISUALIZATION OF BEDROOMS/BATHROOMS VS PRICE ***
*******************************************************************
scatter log_inflation_adjusted_price total_bedrooms_all_buildings, ytitle("log house price") xtitle("Number of bedrooms")|| lfit log_inflation_adjusted_price total_bedrooms_all_buildings

graph export "$outputs_folder/bedrooms_price_plot.png", as(png) replace

scatter log_inflation_adjusted_price total_bath_all_buildings, ytitle("log house price") xtitle("Number of bathrooms")|| lfit log_inflation_adjusted_price total_bath_all_buildings

graph export "$outputs_folder/bathrooms_price_plot.png", as(png) replace

scatter log_inflation_adjusted_price transaction_year, ytitle("log house price") xtitle("Transaction Year")|| lfit log_inflation_adjusted_price transaction_year

graph export "$outputs_folder/year_price_plot.png", as(png) replace

*observed a positive linear relationship between number of bedrooms/bathrooms and price AND transaction year and price so it is safe to treat them as continuous variables in the regressions

* Note: Section 3 onwards is useless!
*********************************************************************************
*** 3: VISUALIZATION OF YEAR VS PRICE PRE POST (Houses within 4 miles) ***
*********************************************************************************
label values near near
label def near 0 "Beyond 0.5 miles", modify
label def near 1 "Within 0.5 miles", modify

/* Graph that is hard to see
scatter log_inflation_adjusted_price years_from_treatment if near, ms(Oh) mcolor(red) || scatter log_inflation_adjusted_price years_from_treatment if !near, ms(X) mcolor(blue)  || lfit log_inflation_adjusted_price years_from_treatment if near, lcolor(red) || lfit log_inflation_adjusted_price years_from_treatment if !near, lcolor(blue) ytitle("log house price") legend(order(1 "Within 1.5 miles" 2 "Beyond 1.5 miles"))
*/

* Overall
twoway scatter log_inflation_adjusted_price years_from_treatment, by(near) ytitle("log house price") xtitle("Years from treatment")|| lfit log_inflation_adjusted_price years_from_treatment, by(near, legend(off))

graph export "$outputs_folder/price_year_by_near.png", as(png) replace

*  State by state
levelsof state, local(state_stack)
foreach n in `state_stack' {
	twoway scatter log_inflation_adjusted_price years_from_treatment if state == "`n'", ytitle("log house price") xtitle("Years from treatment in `n'") || lfit log_inflation_adjusted_price years_from_treatment if state == "`n'", by(near, legend(off))
	
	graph export "$outputs_folder/`n'_price_year_by_near.png", as(png) replace
} 

* BESS by BESS
levelsof plant_id, local(bess_stack)
foreach n in `bess_stack' {
	twoway scatter log_inflation_adjusted_price years_from_treatment if plant_id == `n', ytitle("log house price") xtitle("Years from treatment for BESS `n'") || lfit log_inflation_adjusted_price years_from_treatment if plant_id == `n', by(near, legend(off))
	
	graph export "$plant_year_folder/bess_`n'_price_year_by_near.png", as(png) replace
} 


*********************************************************************************
*** 4: VISUALIZATION OF DISTANCE VS PRICE PRE POST (Houses within 4 miles) ***
*********************************************************************************
* Naive diff-in-diff table
tabulate operational near, summarize(log_inflation_adjusted_price) means

/*
operationa |        near
         l | Beyond 0.  Within 0. |     Total
-----------+----------------------+----------
         0 | 12.828059  12.807801 | 12.827705
         1 | 13.297332   13.32172 | 13.297721
-----------+----------------------+----------
     Total | 13.007062   12.99285 | 13.006821

	 
delta = (Ynear,post - Ynear,pre) - (Yfar,post - Yfar,pre) 
= (13.32172 - 12.807801) - (13.297332 - 12.828059)
= 4.46%
*/

label values operational operational
label def operational 0 "Pre-operation", modify
label def operational 1 "Post-operation", modify

* Overall
twoway scatter log_inflation_adjusted_price nearest_bess_dist_miles, ytitle("log house price") xtitle("Distance from nearest BESS (miles)")|| lfit log_inflation_adjusted_price nearest_bess_dist_miles, by(operational, legend(off))

graph export "$outputs_folder/fourmiles_price_dist_by_operational.png", as(png) replace

*  State by state
levelsof state, local(state_stack)
foreach n in `state_stack' {
	twoway scatter log_inflation_adjusted_price nearest_bess_dist_miles if state == "`n'", ytitle("log house price") xtitle("Distance from nearest BESS (miles) in `n'") || lfit log_inflation_adjusted_price nearest_bess_dist_miles if state == "`n'", by(operational, legend(off))
	
	graph export "$outputs_folder/`n'_fourmiles_price_dist_by_operational.png", as(png) replace
} 

* BESS by BESS
levelsof plant_id, local(bess_stack)
foreach n in `bess_stack' {
	twoway scatter log_inflation_adjusted_price nearest_bess_dist_miles if plant_id == `n', ytitle("log house price") xtitle("Distance from nearest BESS (miles) for BESS `n'") || lfit log_inflation_adjusted_price nearest_bess_dist_miles if plant_id == `n', by(operational, legend(off))
	
	graph export "$plant_distance_folder/bess_`n'_fourmiles_price_dist_by_operational.png", as(png) replace
} 

* all plots look like a flat line lol

*********************************************************************************
*** 5: VISUALIZATION OF DISTANCE VS PRICE PRE POST (Houses within 1.5 miles) ***
********************************************************************************
keep if nearest_bess_dist_miles <= 1.5

* keep BESS with more than 50 transactions associated with it
bysort plant_id: drop if _N<50

* 178 BESS
distinct plant_id

* Naive diff-in-diff table
tabulate operational near, summarize(log_inflation_adjusted_price) means

/*
operationa |        near
         l | Beyond 0.  Within 0. |     Total
-----------+----------------------+----------
 Pre-opera | 12.872085  12.816779 | 12.867053
 Post-oper | 13.330714  13.326147 | 13.330329
-----------+----------------------+----------
     Total | 13.047042   13.00103 | 13.042973

	 
delta = (Ynear,post - Ynear,pre) - (Yfar,post - Yfar,pre) 
= (13.326147 - 12.816779) - (13.330714 - 12.872085)
= 
*/

label values operational operational
label def operational 0 "Pre-operation", modify
label def operational 1 "Post-operation", modify

* Overall
twoway scatter log_inflation_adjusted_price nearest_bess_dist_miles, ytitle("log house price") xtitle("Distance from nearest BESS (miles)")|| lfit log_inflation_adjusted_price nearest_bess_dist_miles, by(operational, legend(off))

graph export "$outputs_folder/onehalfmiles_price_dist_by_operational.png", as(png) replace

*  State by state
levelsof state, local(state_stack)
foreach n in `state_stack' {
	twoway scatter log_inflation_adjusted_price nearest_bess_dist_miles if state == "`n'", ytitle("log house price") xtitle("Distance from nearest BESS (miles) in `n'") || lfit log_inflation_adjusted_price nearest_bess_dist_miles if state == "`n'", by(operational, legend(off))
	
	graph export "$outputs_folder/`n'_onehalfmiles_price_dist_by_operational.png", as(png) replace
} 

* BESS by BESS
levelsof plant_id, local(bess_stack)
foreach n in `bess_stack' {
	twoway scatter log_inflation_adjusted_price nearest_bess_dist_miles if plant_id == `n', ytitle("log house price") xtitle("Distance from nearest BESS (miles) for BESS `n'") || lfit log_inflation_adjusted_price nearest_bess_dist_miles if plant_id == `n', by(operational, legend(off))
	
	graph export "$smaller_radius_plants_folder/bess_`n'_price_dist_by_operational.png", as(png) replace
} 

* all plots look like a flat line lol