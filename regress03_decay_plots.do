*ssc install coefplot 
* File paths
global dropbox = "/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis"
global build08_folder = "$dropbox/Build08_Outputs"
global inputs_folder = "$dropbox/Regress01_Outputs"
global outputs_folder = "$dropbox/Regress03_Outputs"

* Date of regression ran
global date_input = "Mar10"
global date_saved = "Mar17"

****************************************************************************************
*********** A: Year from treatment regression 5 years pre and post ***************
****************************************************************************************
* Load data for regression
use "${inputs_folder}/${date_input}_CA_MA_NY_Final_Regression_Data", clear

* generate numerical variable from string
encode situs_city, gen(n_city)
encode countyname, gen(n_county)

gen scaled_years_from_treatment = years_from_treatment + 6

/*
* dummies from period 1 to 11. Period 1 is scaled_years_from_treatment = 1, period 11 is scaled_years_from_treatment = 11
tabulate scaled_years_from_treatment, generate(dummy_period)

levelsof scaled_years_from_treatment, local(periods)

*help foreach
foreach n in `periods' { 
di "`n'"
gen period`n'Xnear = near * dummy_period`n' 
}
* converted interaction terms into a single variable scaled_years_from_treatment X near
reghdfe log_inflation_adjusted_price period1Xnear period2Xnear period3Xnear period4Xnear period5Xnear period7Xnear period8Xnear period9Xnear period10Xnear period11Xnear total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near i.plant_id##i.scaled_years_from_treatment i.n_city##transaction_year) cluster(i.plant_id) 
*/

* UPDATED VERSION
reghdfe log_inflation_adjusted_price ib(6).scaled_years_from_treatment##i.near total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near i.plant_id##i.scaled_years_from_treatment i.n_city##transaction_year) cluster(i.plant_id) 

set scheme s2color, permanently
coefplot ., baselevels omitted xline(6) yline(0) keep(*.scaled_years_from_treatment#1.near) vert xlabel(1 "-5" 2 "-4" 3"-3" 4 "-2" 5 "-1" 6 "0" 7 "1" 8 "2" 9 "3" 10 "4" 11 "5") xtitle("Years From Treatment") ytitle("Near minus Far House Price (%)") note("Note: The year when the utility-scale BESS becomes operational (Year 0) is the reference year.")

graph export "${outputs_folder}/${date_saved}_YearsTreatment_Price_PlantCityFE_5YearsPrePost_Regression.png", as(png) replace

sort plant_id
quietly by plant_id:  gen dup = cond(_N==1,0,_n)
drop if dup > 1
keep plant_id
sort plant_id
save "${outputs_folder}/${date_saved}_Unique_178_BESS", replace
****************************************************************************************
*********** B: Year from treatment regression FULL TIMELINE ***************
****************************************************************************************
* Load data for regression
import delimited "${build08_folder}/FULL_TIMELINE_Regression_Data_CA_TX_MA_NY_AZ.csv", clear

* filter for 1.5 miles
keep if nearest_bess_dist_miles <= 1.5
tab state

* remove Arizona
drop if state == "AZ"

* drop Texas
drop if state == "TX"

gen near = (nearest_bess_dist_miles <= 0.75)

tab years_from_treatment

keep if (years_from_treatment >= -10) & (years_from_treatment <= 10)
tab state

distinct plant_id

sort plant_id

* filter for 178 BESS used in every other regression to maintain consistency
joinby plant_id using "${outputs_folder}/${date_saved}_Unique_178_BESS", unmatched( master )
* keep if both in master and using data
keep if _merge == 3

* generate numerical variable from string
encode situs_city, gen(n_city)
encode countyname, gen(n_county)

gen scaled_years_from_treatment = years_from_treatment + 11


reghdfe log_inflation_adjusted_price ib(11).scaled_years_from_treatment##i.near total_bath_all_buildings total_bedrooms_all_buildings, absorb(i.plant_id##i.near i.plant_id##i.scaled_years_from_treatment i.n_city##transaction_year) cluster(i.plant_id)

coefplot ., baselevels omitted xline(11) yline(0) keep(*.scaled_years_from_treatment#1.near) vert xlabel(1 "-10" 2 "-9" 3 "-8" 4 "-7" 5 "-6" 6 "-5" 7 "-4" 8 "-3" 9 "-2" 10 "-1" 11 "0" 12 "1" 13 "2" 14 "3" 15 "4" 16 "5" 17 "6" 18 "7" 19 "8" 20 "9" 21 "10") xtitle("Years From Treatment") ytitle("Near minus Far House Price (%)") note("Note: The year when the utility-scale BESS becomes operational (Year 0) is the reference year.")


graph export "${outputs_folder}/${date_saved}_YearsTreatment_Price_PlantCityFE_10YearsPrePost_Regression.png", as(png) replace

tab state

/*
*******************************************************
*********** 1: Distance bins regression ***************
*******************************************************
* FE diff-in-diff with controls and operational binary flag

gen ten_dist_bin = .
replace ten_dist_bin = 1 if nearest_bess_dist_miles <= 0.15
replace ten_dist_bin = 2 if (nearest_bess_dist_miles > 0.15) & (nearest_bess_dist_miles <= 0.3)
replace ten_dist_bin = 3 if (nearest_bess_dist_miles > 0.3) & (nearest_bess_dist_miles <= 0.45)
replace ten_dist_bin = 4 if (nearest_bess_dist_miles > 0.45) & (nearest_bess_dist_miles <= 0.60)
replace ten_dist_bin = 5 if (nearest_bess_dist_miles > 0.60) & (nearest_bess_dist_miles <= 0.75)
replace ten_dist_bin = 6 if (nearest_bess_dist_miles > 0.75) & (nearest_bess_dist_miles <= 0.9)
replace ten_dist_bin = 7 if (nearest_bess_dist_miles > 0.9) & (nearest_bess_dist_miles <= 1.05)
replace ten_dist_bin = 8 if (nearest_bess_dist_miles > 1.05) & (nearest_bess_dist_miles <= 1.2)
replace ten_dist_bin = 9 if (nearest_bess_dist_miles > 1.2) & (nearest_bess_dist_miles <= 1.35)
replace ten_dist_bin = 10 if (nearest_bess_dist_miles > 1.35) & (nearest_bess_dist_miles <= 1.5)

* layering on regressions
* most naive
reghdfe log_inflation_adjusted_price ib(10).ten_dist_bin##i.operational
* essentially the same as the most naive above
reghdfe log_inflation_adjusted_price ib(10).ten_dist_bin i.operational ib(10).ten_dist_bin##i.operational 
* essentially the same as above
reghdfe log_inflation_adjusted_price ib(10).ten_dist_bin##i.operational, absorb(ib(10).ten_dist_bin i.operational)

* without census tract FE, without plant level FE
reghdfe log_inflation_adjusted_price ib(10).ten_dist_bin##i.operational total_bedrooms_all_buildings total_bath_all_buildings i.other_renewable, absorb(ib(10).ten_dist_bin i.operational)

* FINAL REGRESSION VERSION 1
* with plant level FE
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(10).ten_dist_bin##i.operational, absorb(ib(10).ten_dist_bin i.operational i.plant_id##transaction_year) cluster(i.plant_id)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.15" 2 "0.3" 3"0.45" 4 "0.6" 5 "0.75" 6 "0.9" 7 "1.05" 8 "1.2" 9 "1.35" 10 "1.5") xtitle("Distance Bin (Miles)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/10Distbin_Price_PlantLevelFE_Regression.png", as(png) replace

* VERSION 2
* with city level FE
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(10).ten_dist_bin##i.operational, absorb(ib(10).ten_dist_bin i.operational i.n_city##transaction_year) cluster(i.n_city)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.15" 2 "0.3" 3"0.45" 4 "0.6" 5 "0.75" 6 "0.9" 7 "1.05" 8 "1.2" 9 "1.35" 10 "1.5") xtitle("Distance Bin (Miles)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/10Distbin_Price_CityFE_Regression.png", as(png) replace

*********************************************************************
*********** 1a: Nine distance bins regression ***************
*********************************************************************
gen nine_dist_bin = .
replace nine_dist_bin = 1 if nearest_bess_dist_miles <= 0.3
replace nine_dist_bin = 2 if (nearest_bess_dist_miles > 0.3) & (nearest_bess_dist_miles <= 0.45)
replace nine_dist_bin = 3 if (nearest_bess_dist_miles > 0.45) & (nearest_bess_dist_miles <= 0.60)
replace nine_dist_bin = 4 if (nearest_bess_dist_miles > 0.60) & (nearest_bess_dist_miles <= 0.75)
replace nine_dist_bin = 5 if (nearest_bess_dist_miles > 0.75) & (nearest_bess_dist_miles <= 0.9)
replace nine_dist_bin = 6 if (nearest_bess_dist_miles > 0.9) & (nearest_bess_dist_miles <= 1.05)
replace nine_dist_bin = 7 if (nearest_bess_dist_miles > 1.05) & (nearest_bess_dist_miles <= 1.2)
replace nine_dist_bin = 8 if (nearest_bess_dist_miles > 1.2) & (nearest_bess_dist_miles <= 1.35)
replace nine_dist_bin = 9 if (nearest_bess_dist_miles > 1.35) & (nearest_bess_dist_miles <= 1.5)

* FINAL REGRESSION VERSION 1
* with plant level FE
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(9).nine_dist_bin##i.operational, absorb(ib(9).nine_dist_bin i.operational i.plant_id##transaction_year) cluster(i.plant_id)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.3" 2"0.45" 3 "0.6" 4 "0.75" 5 "0.9" 6 "1.05" 7 "1.2" 8 "1.35" 9 "1.5") xtitle("Distance Bin (Miles)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/9Distbin_Price_PlantLevelFE_Regression.png", as(png) replace

***************************************************************************
*********** 2: Year from treatment regression OLD ***************
***************************************************************************
* OLD
* with plant level FE
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(5).scaled_years_from_treatment##i.near, absorb(i.scaled_years_from_treatment i.near i.plant_id##transaction_year) cluster(i.plant_id)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "-5" 2 "-4" 3"-3" 4 "-2" 5 "-1" 6 "1" 7 "2" 8 "3" 9 "4" 10 "5") xtitle("Years From Treatment") ytitle("Near minus Far House Price (%)") note("Note: The year when the BESS becomes operational (year 0) is the reference year.")
graph export "${outputs_folder}/YearsTreatment_Price_PlantLevelFE_Regression.png", as(png) replace


* OLD
* with city FE
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(5).scaled_years_from_treatment##i.near, absorb(i.scaled_years_from_treatment i.near i.n_city##transaction_year) cluster(i.n_city)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "-5" 2 "-4" 3"-3" 4 "-2" 5 "-1" 6 "1" 7 "2" 8 "3" 9 "4" 10 "5") xtitle("Years From Treatment") ytitle("Near minus Far House Price (%)") note("Note: The year when the BESS becomes operational (year 0) is the reference year.")
graph export "${outputs_folder}/YearsTreatment_Price_CityFE_Regression.png", as(png) replace
*/

/* I don't think i can do heterogeneous trait in percentiles and price as a regression
* EV charging station paper used some fancy regression to do these heterogeneity plots
* the interaction term ib(10).ten_white_bin##i.near or ib(10).ten_white_bin##i.operational don't convey the comparison I really want to make
* I need a three way interaction ib(10).ten_white_bin##i.near##i.operational
*********************************************************************
*********** 2: White share Census Tract regression ***************
*********************************************************************
gen white_share = white/total_population
summarize white_share
gen ten_white_bin = .
replace ten_white_bin = 1 if white_share <= 0.1
replace ten_white_bin = 2 if (white_share > 0.1) & (white_share <= 0.2)
replace ten_white_bin = 3 if (white_share > 0.2) & (white_share <= 0.3)
replace ten_white_bin = 4 if (white_share > 0.3) & (white_share <= 0.4)
replace ten_white_bin = 5 if (white_share > 0.4) & (white_share <= 0.5)
replace ten_white_bin = 6 if (white_share > 0.5) & (white_share <= 0.6)
replace ten_white_bin = 7 if (white_share > 0.6) & (white_share <= 0.7)
replace ten_white_bin = 8 if (white_share > 0.7) & (white_share <= 0.8)
replace ten_white_bin = 9 if (white_share > 0.8) & (white_share <= 0.9)
replace ten_white_bin = 10 if (white_share > 0.9) & (white_share <= 1)

tabulate ten_white_bin

* FINAL REGRESSION
* Use plant level FE, doesn't make sense to include census tract FE since white share is tied to census tract
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(10).ten_white_bin##i.near, absorb(ib(10).ten_white_bin i.near i.plant_id##transaction_year) cluster(i.plant_id)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.1" 2 "0.2" 3"0.3" 4 "0.4" 5 "0.5" 6 "0.6" 7 "0.7" 8 "0.8" 9 "0.9" 10 "1") xtitle("Census Tract White Share (%)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/WhiteSharebin_Price_Regression.png", as(png) replace

*********************************************************************
*********** 3: Income Census Tract regression ***************
*********************************************************************
xtile income_deciles = median_household_income, nq(10)
tabulate income_deciles

* FINAL REGRESSION
* Use plant level FE, doesn't make sense to include census tract FE since white share is tied to census tract
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(10).income_deciles##i.operational, absorb(ib(10).income_deciles i.operational i.plant_id##transaction_year) cluster(i.plant_id)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.1" 2 "0.2" 3"0.3" 4 "0.4" 5 "0.5" 6 "0.6" 7 "0.7" 8 "0.8" 9 "0.9" 10 "1") xtitle("Census Tract Household Income Percentile (%)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/IncomePercentile_Price_Regression.png", as(png) replace

*********************************************************************
*********** 4: House Price Deciles regression ***************
*********************************************************************
xtile price_deciles = sale_amount, nq(10)
tabulate price_deciles

* FINAL REGRESSION
* dropped controls to make coefplot easier
reghdfe log_inflation_adjusted_price ib(10).price_deciles##i.operational, absorb(ib(10).price_deciles i.operational i.plant_id##transaction_year) cluster(i.plant_id)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.1" 2 "0.2" 3"0.3" 4 "0.4" 5 "0.5" 6 "0.6" 7 "0.7" 8 "0.8" 9 "0.9" 10 "1") xtitle("House Price Percentile (%)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/HousePricePercentile_Price_PlantLevelFE_Regression.png", as(png) replace

reghdfe log_inflation_adjusted_price ib(10).price_deciles##i.operational, absorb(ib(10).price_deciles i.operational i.census_tract##transaction_year) cluster(i.census_tract)
coefplot, vertical drop(_cons) yline(0) xlabel(1 "0.1" 2 "0.2" 3"0.3" 4 "0.4" 5 "0.5" 6 "0.6" 7 "0.7" 8 "0.8" 9 "0.9" 10 "1") xtitle("House Price Percentile (%)") ytitle("Change in Housing Price (%)")
graph export "${outputs_folder}/HousePricePercentile_Price_CensusTractFE_Regression.png", as(png) replace
*/