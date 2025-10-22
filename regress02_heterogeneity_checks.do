* File paths
global dropbox = "/Users/Yi Xin Gwee/Dropbox (Penn)/Senior_Thesis"
global inputs_folder = "$dropbox/Regress01_Outputs"
global outputs_folder = "$dropbox/Regress02_Outputs"

* Date of regression ran
global date_input = "Mar10"
global date_saved = "Mar10"

* Load data for regression
use "${inputs_folder}/${date_input}_CA_MA_NY_Final_Regression_Data", clear

* generate numerical variable from string
encode situs_city, gen(n_city)
encode countyname, gen(n_county)

gen nearXoperational = near * operational
*******************************************************
*** Census Tract Income Heterogeneity Check ***
*******************************************************
* FE diff-in-diff with controls and operational binary flag
summarize median_household_income
centile (median_household_income), centile (25 50 75)
* 25th percentile = 70455, median = 95000, 75th percentile = 111840

* create categorical variable for quartiles
xtile income_quartile = median_household_income, nq(4)

estimates clear
* 1st Quartile of income distribution
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if income_quartile == 1, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo firstquartileincome_reg, title("1st Quartile")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 2nd Quartile of income distribution
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if income_quartile == 2, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo secondquartileincome_reg, title("2nd Quartile")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace


* 3rd Quartile of income distribution
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if income_quartile == 3, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo thirdquartileincome_reg, title("3rd Quartile")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace


* 4th Quartile of income distribution
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if income_quartile == 4, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo fourthquartileincome_reg, title("4th Quartile")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace


esttab, nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Year FE" "Near x Plant ID FE" "Operational x Plant ID FE"  "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

* save as Microsoft word doc
* prehead option makes the table landscape
esttab using "${outputs_folder}/regress02_results_income4quartiles_${date_saved}.rtf", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01) prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

eststo clear

*******************************************************
*** White share ***
*******************************************************
gen white_percent = white/total_population

estimates clear
* 0-25% White Share
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if white_percent <= 0.25, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo firstwhite_reg, title("0-25%")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 25%-50% White Share
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if (white_percent > 0.25 & white_percent <= 0.5), absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo secondwhite_reg, title("25%-50%")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 50%-75% White Share
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if (white_percent > 0.5 & white_percent <= 0.75), absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo thirdwhite_reg, title("50%-75%")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 75%-100% White Share
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if (white_percent > 0.75 & white_percent <= 1), absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo fourthwhite_reg, title("75%-100%")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

esttab, nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

* save as Microsoft word doc
* prehead option makes the table landscape
esttab using "${outputs_folder}/regress02_results_WhiteShare_${date_saved}.rtf", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01) prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

eststo clear

*******************************************************
*** Price of Houses Heterogeneity Check ***
*******************************************************
summarize sale_amount
centile (sale_amount), centile (25 50 75)
* 25th percentile = 375000, median = 580000, 75th percentile = 850000

* create categorical variable for quartiles
xtile price_quartile = sale_amount, nq(4)

estimates clear
* 1st Quartile of price distribution
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if price_quartile == 1, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo firstquartile_price_reg, title("1st Quartile of House Price Distribution")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 2nd quartile
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if price_quartile == 2, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo secondquartile_price_reg, title("2nd Quartile of House Price Distribution")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 3rd quartile
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if price_quartile == 3, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo thirdquartile_price_reg, title("3rd Quartile of House Price Distribution")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

* 4th quartile
reghdfe log_inflation_adjusted_price nearXoperational total_bath_all_buildings total_bedrooms_all_buildings if price_quartile == 4, absorb(i.plant_id##i.near i.plant_id##i.operational i.n_city##transaction_year) cluster(i.plant_id)
eststo fourthquartile_price_reg, title("4th Quartile of House Price Distribution")
quietly estadd local city_year_fe "Yes", replace
quietly estadd local near_plantid_fe "Yes", replace
quietly estadd local operational_plantid_fe "Yes", replace

esttab, nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01)

* save as Microsoft word doc
* prehead option makes the table landscape
esttab using "${outputs_folder}/regress02_results_price4quartiles_${date_saved}.rtf", replace nodepvar label s(city_year_fe near_plantid_fe operational_plantid_fe N r2, label("City x Year FE" "Near x Plant ID FE" "Operational x Plant ID FE" "Observations" "R-squared")) se star(* 0.10 ** 0.05 *** 0.01) prehead(`"{\rtf1\mac\deff0 {\fonttbl\f0\fnil Times New Roman;}"' `"{\info {\author .}{\company .}{\title .}{\creatim\yr2022\mo4\dy7\hr11\min21}}"' `"\deflang1033\plain\fs24"' `"{\footer\pard\qc\plain\f0\fs24\chpgn\par}"' `"\lndscpsxn\pgwsxn16840\pghsxn11901"' `"{"')

eststo clear
