This readme outlines the purpose of each build and regress file.

All build files are for data cleaning.
build01: Find the location and operational date of 626 BESS in the US from EIA-860M data.
build02: Filter to 400+ BESS in the 5 states CA,TX,NY,MA,AZ with 30 or more BESS
build03: Filter for CoreLogic residential properties in states and counties with BESS
build04: Clean addresses of filtered CoreLogic houses
build05: Geocode BESS and CoreLogic houses in ArcGIS Pro
build06: Geocode unmatched CoreLogic houses with R tidygeocoder package
build07: Create regression data
build08: Incorporate Census data to understand the demographics of neighborhoods with BESS for heterogeneity checks
build09: Aggregate information on the capacity of BESS plant from generator-level EIA-860M data and whether the BESS plant is accompanied by a solar/wind farm for heterogeneity checks

All regression files perform regressions.
regress01: Conduct buffer estimation to identify the distance threshold that separates the treatment and control groups
regress02: Near-far specification where the treatment group is an inner ring and the control group is an outer ring of houses around the same BESS (add heterogeneity checks after finishing build08,09)
regress03: Near-near specification where the treatment group is an inner ring of houses around an operational BESS and the control group is an outer ring of houses around a planned BESS (add heterogeneity checks after finishing build08,09)