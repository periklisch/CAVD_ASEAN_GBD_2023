/****************************************************************************************
 Overall burden analysis: CAVD in each ASEAN country and overall ASEAN, 1990 and 2023
****************************************************************************************/

**======0. Importing GBD CSV File to STATA=======****
clear all
set more off

import delimited "IHME-GBD_2023_DATA-cb6e6052-1.csv", clear

describe

* Quick checks: the corrected file should contain BOTH All ages and Age-standardized
tab age_name
tab metric_name
tab age_name metric_name

save "overall_burden_country_and_asean_1990_2023.dta", replace

**=======1. Table 1A: Incidence and prevalence of CAVD in ASEAN, 1990 and 2023=====****
* Includes overall ASEAN aggregate + individual ASEAN countries
* Counts = all-age numbers; rates = age-standardised rates

use "overall_burden_country_and_asean_1990_2023.dta", clear

* Keep relevant rows
keep if sex_name=="Both"
keep if inlist(year, 1990, 2023)
keep if inlist(measure_name, "Incidence", "Prevalence")
keep if (metric_name=="Number" & age_name=="All ages") | ///
        (metric_name=="Rate"   & age_name=="Age-standardized")

* Create shorter country labels
gen country = location_name
replace country = "ASEAN" if location_name=="Association of Southeast Asian Nations"
replace country = "Laos" if location_name=="Lao People's Democratic Republic"
replace country = "Vietnam" if location_name=="Viet Nam"

* Keep only useful variables
keep country year measure_name metric_name age_name val

* Create variable names for wide table
gen variable = ""

replace variable = "incidence_n_1990"      if measure_name=="Incidence"  & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "incidence_asr_1990"    if measure_name=="Incidence"  & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "incidence_n_2023"      if measure_name=="Incidence"  & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "incidence_asr_2023"    if measure_name=="Incidence"  & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

replace variable = "prevalence_n_1990"     if measure_name=="Prevalence" & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "prevalence_asr_1990"   if measure_name=="Prevalence" & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "prevalence_n_2023"     if measure_name=="Prevalence" & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "prevalence_asr_2023"   if measure_name=="Prevalence" & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

drop if variable==""
keep country variable val

* Reshape to wide format
reshape wide val, i(country) j(variable) string

* Rename variables
rename valincidence_n_1990 incidence_n_1990
rename valincidence_asr_1990 incidence_asr_1990
rename valincidence_n_2023 incidence_n_2023
rename valincidence_asr_2023 incidence_asr_2023
rename valprevalence_n_1990 prevalence_n_1990
rename valprevalence_asr_1990 prevalence_asr_1990
rename valprevalence_n_2023 prevalence_n_2023
rename valprevalence_asr_2023 prevalence_asr_2023

* Percentage changes
gen incidence_n_pct_change    = 100 * (incidence_n_2023    - incidence_n_1990)    / incidence_n_1990
gen incidence_asr_pct_change  = 100 * (incidence_asr_2023  - incidence_asr_1990)  / incidence_asr_1990
gen prevalence_n_pct_change   = 100 * (prevalence_n_2023   - prevalence_n_1990)   / prevalence_n_1990
gen prevalence_asr_pct_change = 100 * (prevalence_asr_2023 - prevalence_asr_1990) / prevalence_asr_1990

* Format numbers
format incidence_n_1990 incidence_n_2023 prevalence_n_1990 prevalence_n_2023 %12.1fc
format incidence_asr_1990 incidence_asr_2023 prevalence_asr_1990 prevalence_asr_2023 %9.2f
format incidence_n_pct_change incidence_asr_pct_change prevalence_n_pct_change prevalence_asr_pct_change %9.1f

* Put ASEAN at the top
gen sort_order = 1
replace sort_order = 0 if country=="ASEAN"
sort sort_order country

* Display table
list country ///
     incidence_n_1990 incidence_n_2023 incidence_n_pct_change incidence_asr_1990 incidence_asr_2023 incidence_asr_pct_change ///
     prevalence_n_1990 prevalence_n_2023 prevalence_n_pct_change prevalence_asr_1990 prevalence_asr_2023 prevalence_asr_pct_change, noobs

* Export table
export delimited country ///
     incidence_n_1990 incidence_n_2023 incidence_n_pct_change incidence_asr_1990 incidence_asr_2023 incidence_asr_pct_change ///
     prevalence_n_1990 prevalence_n_2023 prevalence_n_pct_change prevalence_asr_1990 prevalence_asr_2023 prevalence_asr_pct_change ///
     using "Table_1A_incidence_prevalence_with_ASEAN_CORRECTED_ASR.csv", replace


**===========2. Table 1B: Deaths and DALYs due to CAVD in ASEAN, 1990 and 2023============**
* Includes overall ASEAN aggregate + individual ASEAN countries
* Counts = all-age numbers; rates = age-standardised rates

use "overall_burden_country_and_asean_1990_2023.dta", clear

* Keep relevant rows
keep if sex_name=="Both"
keep if inlist(year, 1990, 2023)
keep if inlist(measure_name, "Deaths", "DALYs (Disability-Adjusted Life Years)")
keep if (metric_name=="Number" & age_name=="All ages") | ///
        (metric_name=="Rate"   & age_name=="Age-standardized")

* Create shorter country labels
gen country = location_name
replace country = "ASEAN" if location_name=="Association of Southeast Asian Nations"
replace country = "Laos" if location_name=="Lao People's Democratic Republic"
replace country = "Vietnam" if location_name=="Viet Nam"

* Keep only useful variables
keep country year measure_name metric_name age_name val

* Create variable names for reshaping
gen variable = ""

replace variable = "deaths_n_1990"      if measure_name=="Deaths" & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "deaths_asr_1990"    if measure_name=="Deaths" & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "deaths_n_2023"      if measure_name=="Deaths" & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "deaths_asr_2023"    if measure_name=="Deaths" & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

replace variable = "dalys_n_1990"       if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "dalys_asr_1990"     if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "dalys_n_2023"       if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "dalys_asr_2023"     if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

drop if variable==""
keep country variable val

* Reshape to wide format
reshape wide val, i(country) j(variable) string

* Rename variables
rename valdeaths_n_1990 deaths_n_1990
rename valdeaths_asr_1990 deaths_asr_1990
rename valdeaths_n_2023 deaths_n_2023
rename valdeaths_asr_2023 deaths_asr_2023

rename valdalys_n_1990 dalys_n_1990
rename valdalys_asr_1990 dalys_asr_1990
rename valdalys_n_2023 dalys_n_2023
rename valdalys_asr_2023 dalys_asr_2023

* Percentage changes
gen deaths_n_pct_change   = 100 * (deaths_n_2023   - deaths_n_1990)   / deaths_n_1990
gen deaths_asr_pct_change = 100 * (deaths_asr_2023 - deaths_asr_1990) / deaths_asr_1990
gen dalys_n_pct_change    = 100 * (dalys_n_2023    - dalys_n_1990)    / dalys_n_1990
gen dalys_asr_pct_change  = 100 * (dalys_asr_2023  - dalys_asr_1990)  / dalys_asr_1990

* Format numbers
format deaths_n_1990 deaths_n_2023 dalys_n_1990 dalys_n_2023 %12.1fc
format deaths_asr_1990 deaths_asr_2023 dalys_asr_1990 dalys_asr_2023 %9.2f
format deaths_n_pct_change deaths_asr_pct_change dalys_n_pct_change dalys_asr_pct_change %9.1f

* Put ASEAN at the top
gen sort_order = 1
replace sort_order = 0 if country=="ASEAN"
sort sort_order country

* Display table
list country ///
     deaths_n_1990 deaths_n_2023 deaths_n_pct_change deaths_asr_1990 deaths_asr_2023 deaths_asr_pct_change ///
     dalys_n_1990 dalys_n_2023 dalys_n_pct_change dalys_asr_1990 dalys_asr_2023 dalys_asr_pct_change, noobs

* Export table
export delimited country ///
     deaths_n_1990 deaths_n_2023 deaths_n_pct_change deaths_asr_1990 deaths_asr_2023 deaths_asr_pct_change ///
     dalys_n_1990 dalys_n_2023 dalys_n_pct_change dalys_asr_1990 dalys_asr_2023 dalys_asr_pct_change ///
     using "Table_1B_deaths_dalys_with_ASEAN_CORRECTED_ASR.csv", replace


**===========3. Sanity checks against SDI benchmark values============**
* These should match Table 5/Figure 3 observed values if the same GBD export was used.

use "overall_burden_country_and_asean_1990_2023.dta", clear

gen country = location_name
replace country = "ASEAN" if location_name=="Association of Southeast Asian Nations"
replace country = "Laos" if location_name=="Lao People's Democratic Republic"
replace country = "Vietnam" if location_name=="Viet Nam"

list country measure_name year age_name metric_name val ///
    if inlist(country, "Brunei Darussalam", "Singapore", "Thailand") ///
    & year==2023 ///
    & sex_name=="Both" ///
    & age_name=="Age-standardized" ///
    & metric_name=="Rate" ///
    & inlist(measure_name, "Deaths", "DALYs (Disability-Adjusted Life Years)"), noobs


**===========4. Supplementary Table S1: Table 1 estimates with 95% uncertainty intervals============**
* Purpose:
* - Main Table 1 shows point estimates only.
* - Supplementary Table S1 shows corresponding GBD 95% uncertainty intervals.
* - Counts use All ages + Number.
* - Rates use Age-standardized + Rate.
*
* Outputs:
* - Supplementary_Table_S1A_Table1A_incidence_prevalence_95UI.csv
* - Supplementary_Table_S1B_Table1B_deaths_dalys_95UI.csv

use "overall_burden_country_and_asean_1990_2023.dta", clear

* Create shorter country labels
gen country = location_name
replace country = "ASEAN" if location_name=="Association of Southeast Asian Nations"
replace country = "Laos" if location_name=="Lao People's Democratic Republic"
replace country = "Vietnam" if location_name=="Viet Nam"

* Sort order for final tables
gen sort_order = .
replace sort_order = 0  if country=="ASEAN"
replace sort_order = 1  if country=="Brunei Darussalam"
replace sort_order = 2  if country=="Cambodia"
replace sort_order = 3  if country=="Indonesia"
replace sort_order = 4  if country=="Laos"
replace sort_order = 5  if country=="Malaysia"
replace sort_order = 6  if country=="Myanmar"
replace sort_order = 7  if country=="Philippines"
replace sort_order = 8  if country=="Singapore"
replace sort_order = 9  if country=="Thailand"
replace sort_order = 10 if country=="Timor-Leste"
replace sort_order = 11 if country=="Vietnam"

* Keep rows needed for Table 1/Supplementary Table S1
keep if sex_name=="Both"
keep if inlist(year, 1990, 2023)
keep if inlist(measure_name, "Incidence", "Prevalence", "Deaths", "DALYs (Disability-Adjusted Life Years)")
keep if (metric_name=="Number" & age_name=="All ages") | ///
        (metric_name=="Rate"   & age_name=="Age-standardized")

keep country sort_order year measure_name metric_name age_name val lower upper

* Format each value as: estimate (lower-upper)
* Counts: 1 decimal place. Rates: 3 decimals if <0.1, 2 decimals if <10, 1 decimal if >=10.
gen is_count = metric_name=="Number"
gen is_rate  = metric_name=="Rate"

gen val_s   = ""
gen lower_s = ""
gen upper_s = ""

replace val_s   = string(val,   "%12.1fc") if is_count
replace lower_s = string(lower, "%12.1fc") if is_count
replace upper_s = string(upper, "%12.1fc") if is_count

replace val_s   = string(val,   "%9.3f") if is_rate & abs(val)<0.1
replace lower_s = string(lower, "%9.3f") if is_rate & abs(val)<0.1
replace upper_s = string(upper, "%9.3f") if is_rate & abs(val)<0.1

replace val_s   = string(val,   "%9.2f") if is_rate & abs(val)>=0.1 & abs(val)<10
replace lower_s = string(lower, "%9.2f") if is_rate & abs(val)>=0.1 & abs(val)<10
replace upper_s = string(upper, "%9.2f") if is_rate & abs(val)>=0.1 & abs(val)<10

replace val_s   = string(val,   "%9.1f") if is_rate & abs(val)>=10
replace lower_s = string(lower, "%9.1f") if is_rate & abs(val)>=10
replace upper_s = string(upper, "%9.1f") if is_rate & abs(val)>=10

gen ui = strtrim(val_s) + " (" + strtrim(lower_s) + "-" + strtrim(upper_s) + ")"

* ---------- Supplementary Table S1A: incidence and prevalence with 95% UI ----------
preserve
keep if inlist(measure_name, "Incidence", "Prevalence")

gen variable = ""
replace variable = "incidence_cases_1990_95UI" if measure_name=="Incidence"  & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "incidence_cases_2023_95UI" if measure_name=="Incidence"  & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "incidence_ASIR_1990_95UI"  if measure_name=="Incidence"  & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "incidence_ASIR_2023_95UI"  if measure_name=="Incidence"  & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

replace variable = "prevalence_cases_1990_95UI" if measure_name=="Prevalence" & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "prevalence_cases_2023_95UI" if measure_name=="Prevalence" & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "prevalence_ASPR_1990_95UI"  if measure_name=="Prevalence" & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "prevalence_ASPR_2023_95UI"  if measure_name=="Prevalence" & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

drop if variable==""
keep country sort_order variable ui val
reshape wide ui val, i(country sort_order) j(variable) string

* Percent changes are calculated from point estimates only.
gen incidence_cases_pct_change   = 100*(valincidence_cases_2023_95UI   - valincidence_cases_1990_95UI)   / valincidence_cases_1990_95UI
gen incidence_ASIR_pct_change    = 100*(valincidence_ASIR_2023_95UI    - valincidence_ASIR_1990_95UI)    / valincidence_ASIR_1990_95UI
gen prevalence_cases_pct_change  = 100*(valprevalence_cases_2023_95UI  - valprevalence_cases_1990_95UI)  / valprevalence_cases_1990_95UI
gen prevalence_ASPR_pct_change   = 100*(valprevalence_ASPR_2023_95UI   - valprevalence_ASPR_1990_95UI)   / valprevalence_ASPR_1990_95UI
format *_pct_change %9.1f

rename uiincidence_cases_1990_95UI  incidence_cases_1990_95UI
rename uiincidence_cases_2023_95UI  incidence_cases_2023_95UI
rename uiincidence_ASIR_1990_95UI   incidence_ASIR_1990_95UI
rename uiincidence_ASIR_2023_95UI   incidence_ASIR_2023_95UI
rename uiprevalence_cases_1990_95UI prevalence_cases_1990_95UI
rename uiprevalence_cases_2023_95UI prevalence_cases_2023_95UI
rename uiprevalence_ASPR_1990_95UI  prevalence_ASPR_1990_95UI
rename uiprevalence_ASPR_2023_95UI  prevalence_ASPR_2023_95UI

sort sort_order
export delimited country ///
    incidence_cases_1990_95UI incidence_cases_2023_95UI incidence_cases_pct_change incidence_ASIR_1990_95UI incidence_ASIR_2023_95UI incidence_ASIR_pct_change ///
    prevalence_cases_1990_95UI prevalence_cases_2023_95UI prevalence_cases_pct_change prevalence_ASPR_1990_95UI prevalence_ASPR_2023_95UI prevalence_ASPR_pct_change ///
    using "Supplementary_Table_S1A_Table1A_incidence_prevalence_95UI.csv", replace
restore

* ---------- Supplementary Table S1B: deaths and DALYs with 95% UI ----------
preserve
keep if inlist(measure_name, "Deaths", "DALYs (Disability-Adjusted Life Years)")

gen variable = ""
replace variable = "deaths_cases_1990_95UI" if measure_name=="Deaths" & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "deaths_cases_2023_95UI" if measure_name=="Deaths" & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "deaths_ASMR_1990_95UI"  if measure_name=="Deaths" & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "deaths_ASMR_2023_95UI"  if measure_name=="Deaths" & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

replace variable = "dalys_cases_1990_95UI" if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Number" & age_name=="All ages"          & year==1990
replace variable = "dalys_cases_2023_95UI" if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Number" & age_name=="All ages"          & year==2023
replace variable = "dalys_ASDALY_1990_95UI" if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Rate"   & age_name=="Age-standardized" & year==1990
replace variable = "dalys_ASDALY_2023_95UI" if measure_name=="DALYs (Disability-Adjusted Life Years)" & metric_name=="Rate"   & age_name=="Age-standardized" & year==2023

drop if variable==""
keep country sort_order variable ui val
reshape wide ui val, i(country sort_order) j(variable) string

* Percent changes are calculated from point estimates only.
gen deaths_cases_pct_change  = 100*(valdeaths_cases_2023_95UI  - valdeaths_cases_1990_95UI)  / valdeaths_cases_1990_95UI
gen deaths_ASMR_pct_change   = 100*(valdeaths_ASMR_2023_95UI   - valdeaths_ASMR_1990_95UI)   / valdeaths_ASMR_1990_95UI
gen dalys_cases_pct_change   = 100*(valdalys_cases_2023_95UI   - valdalys_cases_1990_95UI)   / valdalys_cases_1990_95UI
gen dalys_ASDALY_pct_change  = 100*(valdalys_ASDALY_2023_95UI  - valdalys_ASDALY_1990_95UI)  / valdalys_ASDALY_1990_95UI
format *_pct_change %9.1f

rename uideaths_cases_1990_95UI deaths_cases_1990_95UI
rename uideaths_cases_2023_95UI deaths_cases_2023_95UI
rename uideaths_ASMR_1990_95UI  deaths_ASMR_1990_95UI
rename uideaths_ASMR_2023_95UI  deaths_ASMR_2023_95UI
rename uidalys_cases_1990_95UI  dalys_cases_1990_95UI
rename uidalys_cases_2023_95UI  dalys_cases_2023_95UI
rename uidalys_ASDALY_1990_95UI dalys_ASDALY_1990_95UI
rename uidalys_ASDALY_2023_95UI dalys_ASDALY_2023_95UI

sort sort_order
export delimited country ///
    deaths_cases_1990_95UI deaths_cases_2023_95UI deaths_cases_pct_change deaths_ASMR_1990_95UI deaths_ASMR_2023_95UI deaths_ASMR_pct_change ///
    dalys_cases_1990_95UI dalys_cases_2023_95UI dalys_cases_pct_change dalys_ASDALY_1990_95UI dalys_ASDALY_2023_95UI dalys_ASDALY_pct_change ///
    using "Supplementary_Table_S1B_Table1B_deaths_dalys_95UI.csv", replace
restore
