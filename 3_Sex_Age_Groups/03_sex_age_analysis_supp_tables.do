/********************************************************************
SEX- AND AGE-SPECIFIC ANALYSES
Calcific Aortic Valve Disease (CAVD) in ASEAN, 1990 and 2023
********************************************************************/

clear all
set more off

* Portable package note:
* Run this do-file from the folder that contains its input CSV file(s).
capture confirm file "IHME-GBD_2023_DATA-f87e0225-1.csv"
if _rc {
    display as error "Input file not found: IHME-GBD_2023_DATA-f87e0225-1.csv. Change directory to this do-file folder and rerun."
    exit 601
}

/********************************************************************
1. SET WORKING DIRECTORY
********************************************************************/

/********************************************************************
2. IMPORT CSV
********************************************************************/

import delimited "IHME-GBD_2023_DATA-f87e0225-1.csv", clear

/********************************************************************
3. CLEAN VARIABLES
********************************************************************/

gen measure_std = lower(measure_name)

replace measure_std = "dalys" ///
    if measure_name=="DALYs (Disability-Adjusted Life Years)"

gen metric_std = lower(metric_name)

gen country = location_name

replace country = "ASEAN" ///
    if location_name=="Association of Southeast Asian Nations"

replace country = "Laos" ///
    if location_name=="Lao People's Democratic Republic"

replace country = "Vietnam" ///
    if location_name=="Viet Nam"

/********************************************************************
4. TABLE 3
Sex-specific age-standardised rates in ASEAN aggregate, 1990 and 2023
********************************************************************/

preserve

keep if country=="ASEAN"
keep if inlist(year,1990,2023)
keep if inlist(sex_name,"Male","Female","Both")
keep if age_name=="Age-standardized"
keep if metric_std=="rate"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep measure_std year sex_name val
collapse (mean) val, by(measure_std year sex_name)

gen sexyear = ""
replace sexyear = "male_1990"   if sex_name=="Male"   & year==1990
replace sexyear = "female_1990" if sex_name=="Female" & year==1990
replace sexyear = "both_1990"   if sex_name=="Both"   & year==1990
replace sexyear = "male_2023"   if sex_name=="Male"   & year==2023
replace sexyear = "female_2023" if sex_name=="Female" & year==2023
replace sexyear = "both_2023"   if sex_name=="Both"   & year==2023

keep measure_std sexyear val
reshape wide val, i(measure_std) j(sexyear) string

rename valmale_1990 male_1990
rename valfemale_1990 female_1990
rename valboth_1990 both_1990
rename valmale_2023 male_2023
rename valfemale_2023 female_2023
rename valboth_2023 both_2023

gen sort_order = .
replace sort_order = 1 if measure_std=="incidence"
replace sort_order = 2 if measure_std=="prevalence"
replace sort_order = 3 if measure_std=="deaths"
replace sort_order = 4 if measure_std=="dalys"
sort sort_order

format male_1990 female_1990 both_1990 male_2023 female_2023 both_2023 %9.2f

list measure_std male_1990 female_1990 both_1990 male_2023 female_2023 both_2023, noobs

export delimited ///
    measure_std male_1990 female_1990 both_1990 male_2023 female_2023 both_2023 ///
    using "Table_3_sex_specific_rates.csv", replace

save "Table_3_sex_specific_rates.dta", replace

restore

/********************************************************************
5. SUPPLEMENTARY TABLE S4
Country-specific sex differences in age-standardised rates, 2023
********************************************************************/

preserve

keep if country!="ASEAN"
keep if year==2023
keep if inlist(sex_name,"Male","Female")
keep if age_name=="Age-standardized"
keep if metric_std=="rate"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep country measure_std sex_name val
collapse (mean) val, by(country measure_std sex_name)

reshape wide val, i(country measure_std) j(sex_name) string

rename valMale male
rename valFemale female

gen mf_ratio = male / female

gen measure_order = .
replace measure_order = 1 if measure_std=="incidence"
replace measure_order = 2 if measure_std=="prevalence"
replace measure_order = 3 if measure_std=="deaths"
replace measure_order = 4 if measure_std=="dalys"

format male female mf_ratio %9.2f

sort country measure_order

list country measure_std male female mf_ratio, sepby(country) noobs

export delimited ///
    country measure_std male female mf_ratio ///
    using "Supplementary_Table_S4_country_sex_ratios_long.csv", replace

save "Supplementary_Table_S4_country_sex_ratios_long.dta", replace

* Create wide supplementary table, one row per country
* Keep only variables needed for reshape; otherwise STATA complains that
* measure_order is not constant within country.
keep country measure_std male female mf_ratio

reshape wide male female mf_ratio, i(country) j(measure_std) string

rename maleincidence incidence_male
rename femaleincidence incidence_female
rename mf_ratioincidence incidence_mf_ratio

rename maleprevalence prevalence_male
rename femaleprevalence prevalence_female
rename mf_ratioprevalence prevalence_mf_ratio

rename maledeaths deaths_male
rename femaledeaths deaths_female
rename mf_ratiodeaths deaths_mf_ratio

rename maledalys dalys_male
rename femaledalys dalys_female
rename mf_ratiodalys dalys_mf_ratio

format incidence_male incidence_female incidence_mf_ratio ///
       prevalence_male prevalence_female prevalence_mf_ratio ///
       deaths_male deaths_female deaths_mf_ratio ///
       dalys_male dalys_female dalys_mf_ratio %9.2f

sort country

list country ///
    incidence_male incidence_female incidence_mf_ratio ///
    prevalence_male prevalence_female prevalence_mf_ratio ///
    deaths_male deaths_female deaths_mf_ratio ///
    dalys_male dalys_female dalys_mf_ratio, noobs

export delimited ///
    country ///
    incidence_male incidence_female incidence_mf_ratio ///
    prevalence_male prevalence_female prevalence_mf_ratio ///
    deaths_male deaths_female deaths_mf_ratio ///
    dalys_male dalys_female dalys_mf_ratio ///
    using "Supplementary_Table_S4_country_sex_ratios_wide.csv", replace

save "Supplementary_Table_S4_country_sex_ratios_wide.dta", replace

restore

/********************************************************************
6. TABLE 4A
Age-specific rates per 100,000 in ASEAN aggregate, 1990 and 2023
********************************************************************/

preserve

keep if country=="ASEAN"
keep if sex_name=="Both"
keep if inlist(year,1990,2023)
keep if !inlist(age_name,"All ages","Age-standardized")
keep if metric_std=="rate"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep age_id age_name measure_std year val
collapse (mean) val, by(age_id age_name measure_std year)

gen variable = ""
replace variable = "incidence_1990"  if measure_std=="incidence"  & year==1990
replace variable = "incidence_2023"  if measure_std=="incidence"  & year==2023
replace variable = "prevalence_1990" if measure_std=="prevalence" & year==1990
replace variable = "prevalence_2023" if measure_std=="prevalence" & year==2023
replace variable = "deaths_1990"     if measure_std=="deaths"     & year==1990
replace variable = "deaths_2023"     if measure_std=="deaths"     & year==2023
replace variable = "dalys_1990"      if measure_std=="dalys"      & year==1990
replace variable = "dalys_2023"      if measure_std=="dalys"      & year==2023

keep age_id age_name variable val
reshape wide val, i(age_id age_name) j(variable) string

rename valincidence_1990 incidence_1990
rename valincidence_2023 incidence_2023
rename valprevalence_1990 prevalence_1990
rename valprevalence_2023 prevalence_2023
rename valdeaths_1990 deaths_1990
rename valdeaths_2023 deaths_2023
rename valdalys_1990 dalys_1990
rename valdalys_2023 dalys_2023

format incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
       deaths_1990 deaths_2023 dalys_1990 dalys_2023 %9.2f

sort age_id

list age_name incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
     deaths_1990 deaths_2023 dalys_1990 dalys_2023, noobs

export delimited ///
    age_name incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
    deaths_1990 deaths_2023 dalys_1990 dalys_2023 ///
    using "Table_4A_age_specific_rates.csv", replace

save "Table_4A_age_specific_rates.dta", replace

restore

/********************************************************************
7. TABLE 4B
Age-specific absolute numbers in ASEAN aggregate, 1990 and 2023
********************************************************************/

preserve

keep if country=="ASEAN"
keep if sex_name=="Both"
keep if inlist(year,1990,2023)
keep if !inlist(age_name,"All ages","Age-standardized")
keep if metric_std=="number"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep age_id age_name measure_std year val
collapse (mean) val, by(age_id age_name measure_std year)

gen variable = ""
replace variable = "incidence_1990"  if measure_std=="incidence"  & year==1990
replace variable = "incidence_2023"  if measure_std=="incidence"  & year==2023
replace variable = "prevalence_1990" if measure_std=="prevalence" & year==1990
replace variable = "prevalence_2023" if measure_std=="prevalence" & year==2023
replace variable = "deaths_1990"     if measure_std=="deaths"     & year==1990
replace variable = "deaths_2023"     if measure_std=="deaths"     & year==2023
replace variable = "dalys_1990"      if measure_std=="dalys"      & year==1990
replace variable = "dalys_2023"      if measure_std=="dalys"      & year==2023

keep age_id age_name variable val
reshape wide val, i(age_id age_name) j(variable) string

rename valincidence_1990 incidence_1990
rename valincidence_2023 incidence_2023
rename valprevalence_1990 prevalence_1990
rename valprevalence_2023 prevalence_2023
rename valdeaths_1990 deaths_1990
rename valdeaths_2023 deaths_2023
rename valdalys_1990 dalys_1990
rename valdalys_2023 dalys_2023

format incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
       deaths_1990 deaths_2023 dalys_1990 dalys_2023 %12.1fc

sort age_id

list age_name incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
     deaths_1990 deaths_2023 dalys_1990 dalys_2023, noobs

export delimited ///
    age_name incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
    deaths_1990 deaths_2023 dalys_1990 dalys_2023 ///
    using "Table_4B_age_specific_numbers.csv", replace

save "Table_4B_age_specific_numbers.dta", replace

restore


/********************************************************************
8. SUPPLEMENTARY TABLE S2
Table 3 sex-specific age-standardised rates with 95% uncertainty intervals
Values are estimate (95% UI)
********************************************************************/

preserve

keep if country=="ASEAN"
keep if inlist(year,1990,2023)
keep if inlist(sex_name,"Male","Female","Both")
keep if age_name=="Age-standardized"
keep if metric_std=="rate"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep measure_std year sex_name val lower upper
collapse (mean) val lower upper, by(measure_std year sex_name)

* Dynamic formatting for rates
foreach x in val lower upper {
    gen `x'_s = ""
    replace `x'_s = string(`x', "%9.4f") if abs(`x') < 0.01
    replace `x'_s = string(`x', "%9.3f") if abs(`x') >= 0.01 & abs(`x') < 0.1
    replace `x'_s = string(`x', "%9.2f") if abs(`x') >= 0.1 & abs(`x') < 1
    replace `x'_s = string(`x', "%9.1f") if abs(`x') >= 1
    replace `x'_s = strtrim(`x'_s)
}

gen est_ui = val_s + " (" + lower_s + "-" + upper_s + ")"

gen sexyear = ""
replace sexyear = "male_1990"   if sex_name=="Male"   & year==1990
replace sexyear = "female_1990" if sex_name=="Female" & year==1990
replace sexyear = "both_1990"   if sex_name=="Both"   & year==1990
replace sexyear = "male_2023"   if sex_name=="Male"   & year==2023
replace sexyear = "female_2023" if sex_name=="Female" & year==2023
replace sexyear = "both_2023"   if sex_name=="Both"   & year==2023

keep measure_std sexyear est_ui
reshape wide est_ui, i(measure_std) j(sexyear) string

rename est_uimale_1990 male_1990
rename est_uifemale_1990 female_1990
rename est_uiboth_1990 both_1990
rename est_uimale_2023 male_2023
rename est_uifemale_2023 female_2023
rename est_uiboth_2023 both_2023

gen sort_order = .
replace sort_order = 1 if measure_std=="incidence"
replace sort_order = 2 if measure_std=="prevalence"
replace sort_order = 3 if measure_std=="deaths"
replace sort_order = 4 if measure_std=="dalys"
sort sort_order

export delimited ///
    measure_std male_1990 female_1990 both_1990 male_2023 female_2023 both_2023 ///
    using "Supplementary_Table_S2_Table3_sex_specific_rates_95UI.csv", replace

save "Supplementary_Table_S2_Table3_sex_specific_rates_95UI.dta", replace

restore

/********************************************************************
9. SUPPLEMENTARY TABLE S3A
Table 4A age-specific rates with 95% uncertainty intervals
Values are estimate (95% UI)
********************************************************************/

preserve

keep if country=="ASEAN"
keep if sex_name=="Both"
keep if inlist(year,1990,2023)
keep if !inlist(age_name,"All ages","Age-standardized")
keep if metric_std=="rate"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep age_id age_name measure_std year val lower upper
collapse (mean) val lower upper, by(age_id age_name measure_std year)

foreach x in val lower upper {
    gen `x'_s = ""
    replace `x'_s = string(`x', "%9.4f") if abs(`x') < 0.01
    replace `x'_s = string(`x', "%9.3f") if abs(`x') >= 0.01 & abs(`x') < 0.1
    replace `x'_s = string(`x', "%9.2f") if abs(`x') >= 0.1 & abs(`x') < 1
    replace `x'_s = string(`x', "%9.1f") if abs(`x') >= 1
    replace `x'_s = strtrim(`x'_s)
}

gen est_ui = val_s + " (" + lower_s + "-" + upper_s + ")"

gen variable = ""
replace variable = "incidence_1990"  if measure_std=="incidence"  & year==1990
replace variable = "incidence_2023"  if measure_std=="incidence"  & year==2023
replace variable = "prevalence_1990" if measure_std=="prevalence" & year==1990
replace variable = "prevalence_2023" if measure_std=="prevalence" & year==2023
replace variable = "deaths_1990"     if measure_std=="deaths"     & year==1990
replace variable = "deaths_2023"     if measure_std=="deaths"     & year==2023
replace variable = "dalys_1990"      if measure_std=="dalys"      & year==1990
replace variable = "dalys_2023"      if measure_std=="dalys"      & year==2023

keep age_id age_name variable est_ui
reshape wide est_ui, i(age_id age_name) j(variable) string

rename est_uiincidence_1990 incidence_1990
rename est_uiincidence_2023 incidence_2023
rename est_uiprevalence_1990 prevalence_1990
rename est_uiprevalence_2023 prevalence_2023
rename est_uideaths_1990 deaths_1990
rename est_uideaths_2023 deaths_2023
rename est_uidalys_1990 dalys_1990
rename est_uidalys_2023 dalys_2023

sort age_id

export delimited ///
    age_name incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
    deaths_1990 deaths_2023 dalys_1990 dalys_2023 ///
    using "Supplementary_Table_S3A_Table4A_age_specific_rates_95UI.csv", replace

save "Supplementary_Table_S3A_Table4A_age_specific_rates_95UI.dta", replace

restore

/********************************************************************
10. SUPPLEMENTARY TABLE S3B
Table 4B age-specific absolute numbers with 95% uncertainty intervals
Values are estimate (95% UI)
********************************************************************/

preserve

keep if country=="ASEAN"
keep if sex_name=="Both"
keep if inlist(year,1990,2023)
keep if !inlist(age_name,"All ages","Age-standardized")
keep if metric_std=="number"
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

keep age_id age_name measure_std year val lower upper
collapse (mean) val lower upper, by(age_id age_name measure_std year)

foreach x in val lower upper {
    gen `x'_s = string(`x', "%12.1fc")
    replace `x'_s = strtrim(`x'_s)
}

gen est_ui = val_s + " (" + lower_s + "-" + upper_s + ")"

gen variable = ""
replace variable = "incidence_1990"  if measure_std=="incidence"  & year==1990
replace variable = "incidence_2023"  if measure_std=="incidence"  & year==2023
replace variable = "prevalence_1990" if measure_std=="prevalence" & year==1990
replace variable = "prevalence_2023" if measure_std=="prevalence" & year==2023
replace variable = "deaths_1990"     if measure_std=="deaths"     & year==1990
replace variable = "deaths_2023"     if measure_std=="deaths"     & year==2023
replace variable = "dalys_1990"      if measure_std=="dalys"      & year==1990
replace variable = "dalys_2023"      if measure_std=="dalys"      & year==2023

keep age_id age_name variable est_ui
reshape wide est_ui, i(age_id age_name) j(variable) string

rename est_uiincidence_1990 incidence_1990
rename est_uiincidence_2023 incidence_2023
rename est_uiprevalence_1990 prevalence_1990
rename est_uiprevalence_2023 prevalence_2023
rename est_uideaths_1990 deaths_1990
rename est_uideaths_2023 deaths_2023
rename est_uidalys_1990 dalys_1990
rename est_uidalys_2023 dalys_2023

sort age_id

export delimited ///
    age_name incidence_1990 incidence_2023 prevalence_1990 prevalence_2023 ///
    deaths_1990 deaths_2023 dalys_1990 dalys_2023 ///
    using "Supplementary_Table_S3B_Table4B_age_specific_numbers_95UI.csv", replace

save "Supplementary_Table_S3B_Table4B_age_specific_numbers_95UI.dta", replace

restore

/********************************************************************
11. FIGURE 2A
Sex-specific age-standardised rates in ASEAN, 1990 and 2023
********************************************************************/

preserve

keep if country=="ASEAN"
keep if inlist(year,1990,2023)
keep if inlist(sex_name,"Male","Female")
keep if age_name=="Age-standardized"
keep if metric_std=="rate"
keep if inlist(measure_std,"incidence","prevalence","deaths")

gen category = ""
replace category = "Incidence 1990"  if measure_std=="incidence"  & year==1990
replace category = "Incidence 2023"  if measure_std=="incidence"  & year==2023
replace category = "Prevalence 1990" if measure_std=="prevalence" & year==1990
replace category = "Prevalence 2023" if measure_std=="prevalence" & year==2023
replace category = "Deaths 1990"     if measure_std=="deaths"     & year==1990
replace category = "Deaths 2023"     if measure_std=="deaths"     & year==2023

keep category sex_name val

reshape wide val, i(category) j(sex_name) string

graph bar valMale valFemale, ///
    over(category, label(angle(45) labsize(small))) ///
    legend(order(1 "Male" 2 "Female")) ///
    ytitle("Rate per 100,000") ///
    title("Sex-specific CAVD rates in ASEAN, 1990 and 2023") ///
    graphregion(color(white)) ///
    plotregion(color(white))

graph export ///
    "Figure_2A_sex_specific_rates_FINAL.png", ///
    replace width(3200)

restore
************************************************************
**12. FIGURE 2B
***Age-specific rates in ASEAN, 1990 and 2023
***This creates four separate panels: incidence, prevalence, deaths, DALYs.
********************************************************************/

clear all
set more off

import delimited "IHME-GBD_2023_DATA-f87e0225-1.csv", clear

gen country = location_name
replace country = "ASEAN" if location_name=="Association of Southeast Asian Nations"

gen measure_std = lower(measure_name)
replace measure_std = "dalys" if measure_name=="DALYs (Disability-Adjusted Life Years)"

keep if country=="ASEAN"
keep if sex_name=="Both"
keep if metric_name=="Rate"
keep if inlist(year,1990,2023)
keep if inlist(measure_std,"incidence","prevalence","deaths","dalys")

gen keep_age = 0
replace keep_age = 1 if age_name=="<20 years"
replace keep_age = 1 if age_name=="20-54 years"
replace keep_age = 1 if age_name=="55-59 years"
replace keep_age = 1 if age_name=="60-64 years"
replace keep_age = 1 if age_name=="65-69 years"
replace keep_age = 1 if age_name=="70-74 years"
replace keep_age = 1 if age_name=="75-79 years"
replace keep_age = 1 if age_name=="80-84 years"
replace keep_age = 1 if age_name=="85+ years"
keep if keep_age==1

gen age_order = .
replace age_order = 1 if age_name=="<20 years"
replace age_order = 2 if age_name=="20-54 years"
replace age_order = 3 if age_name=="55-59 years"
replace age_order = 4 if age_name=="60-64 years"
replace age_order = 5 if age_name=="65-69 years"
replace age_order = 6 if age_name=="70-74 years"
replace age_order = 7 if age_name=="75-79 years"
replace age_order = 8 if age_name=="80-84 years"
replace age_order = 9 if age_name=="85+ years"

label define agelbl 1 "<20 years" 2 "20-54 years" 3 "55-59 years" ///
    4 "60-64 years" 5 "65-69 years" 6 "70-74 years" ///
    7 "75-79 years" 8 "80-84 years" 9 "85+ years"

label values age_order agelbl

collapse (mean) val, by(age_order measure_std year)

foreach m in incidence prevalence deaths dalys {

    preserve
    keep if measure_std=="`m'"

    local title ""
    local outfile ""

    if "`m'"=="incidence" {
        local title "Age-specific incidence rates of CAVD in ASEAN, 1990 and 2023"
        local outfile "Figure_2B_incidence.png"
    }
    if "`m'"=="prevalence" {
        local title "Age-specific prevalence rates of CAVD in ASEAN, 1990 and 2023"
        local outfile "Figure_2B_prevalence.png"
    }
    if "`m'"=="deaths" {
        local title "Age-specific death rates of CAVD in ASEAN, 1990 and 2023"
        local outfile "Figure_2B_deaths.png"
    }
    if "`m'"=="dalys" {
        local title "Age-specific DALY rates of CAVD in ASEAN, 1990 and 2023"
        local outfile "Figure_2B_DALYs.png"
    }

    twoway ///
    (connected val age_order if year==1990, sort lwidth(medthick) msymbol(circle)) ///
    (connected val age_order if year==2023, sort lwidth(medthick) msymbol(circle)), ///
    xlabel(1(1)9, valuelabel angle(45) labsize(small)) ///
    xtitle("") ///
    ytitle("Rate per 100,000") ///
    title("`title'", size(medium)) ///
    legend(order(1 "1990" 2 "2023") position(5) ring(0)) ///
    graphregion(color(white)) ///
    plotregion(color(white))

    graph export "`outfile'", replace width(3200)

    restore
}
