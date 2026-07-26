/********************************************************************
TEMPORAL TRENDS + EAPC ANALYSIS
Calcific Aortic Valve Disease (CAVD) in ASEAN, 1990-2023
********************************************************************/

clear all
set more off

/********************************************************************
1. SET WORKING DIRECTORY
********************************************************************/

import delimited "IHME-GBD_2023_DATA-6338a39f-1.csv", clear

/********************************************************************
The raw annual GBD export MUST contain:
- age_name == "Age-standardized"
- metric_name == "Rate"
- sex_name == "Both"
- years 1990-2023
********************************************************************/
tab age_name
tab metric_name
tab sex_name
summ year

/********************************************************************
3. CREATE CLEAN VARIABLES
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
4. KEEP ONLY RELEVANT DATA
********************************************************************/

keep if sex_name=="Both"
keep if age_name=="Age-standardized"
keep if metric_std=="rate"
keep if inrange(year, 1990, 2023)

keep if inlist(measure_std, ///
    "incidence", ///
    "prevalence", ///
    "deaths", ///
    "dalys")

* Check that we are now working with true age-standardised rates
assert age_name=="Age-standardized"
assert metric_std=="rate"
assert sex_name=="Both"


/********************************************************************
5. KEEP USEFUL VARIABLES ONLY AND REMOVE DUPLICATES
********************************************************************/

keep country year measure_std val lower upper

collapse (mean) val lower upper, by(country year measure_std)


/********************************************************************
5A. QUICK CHECK AGAINST CORRECTED TABLE 1
Expected ASEAN age-standardised rates:
1990 incidence ~1.44, prevalence ~15.99, deaths ~0.15, DALYs ~2.94
2023 incidence ~2.33, prevalence ~27.38, deaths ~0.25, DALYs ~5.26
********************************************************************/

list country year measure_std val if country=="ASEAN" & inlist(year,1990,2023), ///
    sepby(measure_std) noobs

/********************************************************************
6. SAVE CLEAN DATASET
********************************************************************/

save "cavd_annual_trends_age_standardized_clean.dta", replace

export delimited using ///
    "cavd_annual_trends_age_standardized_clean.csv", replace

/********************************************************************
7. CALCULATE EAPC
EAPC = 100 * (exp(beta) - 1)
beta obtained from:
ln(rate) = alpha + beta*(year)
********************************************************************/

use "cavd_annual_trends_age_standardized_clean.dta", clear

drop if val<=0

gen ln_rate = ln(val)

tempfile eapc_results

postfile eapc_handle ///
    str50 country ///
    str20 measure ///
    double beta ///
    double se ///
    double eapc ///
    double lb ///
    double ub ///
    using `eapc_results', replace

levelsof country, local(countries)

foreach c of local countries {

    levelsof measure_std if country=="`c'", ///
        local(measures)

    foreach m of local measures {

        quietly regress ln_rate year ///
            if country=="`c'" ///
            & measure_std=="`m'"

        local beta = _b[year]
        local se   = _se[year]

        local eapc = 100*(exp(`beta') - 1)
        local lb   = 100*(exp(`beta' - 1.96*`se') - 1)
        local ub   = 100*(exp(`beta' + 1.96*`se') - 1)

        post eapc_handle ///
            ("`c'") ///
            ("`m'") ///
            (`beta') ///
            (`se') ///
            (`eapc') ///
            (`lb') ///
            (`ub')
    }
}

postclose eapc_handle

/********************************************************************
8. CREATE TABLE 2: EAPC WITH 95% CONFIDENCE INTERVALS
This is the MAIN Table 2 for the manuscript.

These 95% CIs are derived from the standard error of the
log-linear regression coefficient. They reflect uncertainty in the
fitted temporal trend and do not propagate full GBD posterior uncertainty.
********************************************************************/

use `eapc_results', clear

reshape wide beta se eapc lb ub, ///
    i(country) ///
    j(measure) string

format eapcincidence eapcprevalence eapcdeaths eapcdalys %9.2f
format lbincidence lbprevalence lbdeaths lbdalys %9.2f
format ubincidence ubprevalence ubdeaths ubdalys %9.2f

gen sort_order = 1
replace sort_order = 0 if country=="ASEAN"
sort sort_order country

* Create manuscript-ready formatted cells
gen incidence_eapc_95ci = string(eapcincidence, "%9.2f") + " (" + ///
    string(lbincidence, "%9.2f") + " to " + string(ubincidence, "%9.2f") + ")"

gen prevalence_eapc_95ci = string(eapcprevalence, "%9.2f") + " (" + ///
    string(lbprevalence, "%9.2f") + " to " + string(ubprevalence, "%9.2f") + ")"

gen deaths_eapc_95ci = string(eapcdeaths, "%9.2f") + " (" + ///
    string(lbdeaths, "%9.2f") + " to " + string(ubdeaths, "%9.2f") + ")"

gen dalys_eapc_95ci = string(eapcdalys, "%9.2f") + " (" + ///
    string(lbdalys, "%9.2f") + " to " + string(ubdalys, "%9.2f") + ")"

list country ///
     incidence_eapc_95ci ///
     prevalence_eapc_95ci ///
     deaths_eapc_95ci ///
     dalys_eapc_95ci, ///
     noobs

* Export a manuscript-ready CSV with clean column headers
file open table2 using "Table_2_EAPC_CAVD_1990_2023_WITH_95CI.csv", write replace
file write table2 "Country/Territory,Incidence EAPC (95% CI),Prevalence EAPC (95% CI),Deaths EAPC (95% CI),DALYs EAPC (95% CI)" _n

forvalues i = 1/`=_N' {
    local c = country[`i']
    local inc = incidence_eapc_95ci[`i']
    local prev = prevalence_eapc_95ci[`i']
    local death = deaths_eapc_95ci[`i']
    local daly = dalys_eapc_95ci[`i']
    file write table2 `"`c',`inc',`prev',`death',`daly'"' _n
}

file close table2

* Also save the full numeric dataset for reproducibility
save "Table_2_EAPC_CAVD_1990_2023_WITH_95CI_full_numeric.dta", replace
export delimited ///
    country ///
    eapcincidence lbincidence ubincidence ///
    eapcprevalence lbprevalence ubprevalence ///
    eapcdeaths lbdeaths ubdeaths ///
    eapcdalys lbdalys ubdalys ///
    using "Table_2_EAPC_CAVD_1990_2023_WITH_95CI_full_numeric.csv", ///
    replace


/********************************************************************
9. FIGURES 1A-1D
********************************************************************/

use "cavd_annual_trends_age_standardized_clean.dta", clear
drop if country=="ASEAN"

foreach m in incidence prevalence deaths dalys {

    preserve
    keep if measure_std=="`m'"

    local ttl = ""
    local yttl = ""

    if "`m'"=="incidence" {
        local ttl "Age-standardised incidence rate of CAVD in ASEAN, 1990-2023"
        local yttl "Incidence rate per 100,000"
        local outfile "Figure_1A_incidence_trends_lineplot.png"
    }

    if "`m'"=="prevalence" {
        local ttl "Age-standardised prevalence rate of CAVD in ASEAN, 1990-2023"
        local yttl "Prevalence rate per 100,000"
        local outfile "Figure_1B_prevalence_trends_lineplot.png"
    }

    if "`m'"=="deaths" {
        local ttl "Age-standardised death rate of CAVD in ASEAN, 1990-2023"
        local yttl "Death rate per 100,000"
        local outfile "Figure_1C_death_rate_trends_lineplot.png"
    }

    if "`m'"=="dalys" {
        local ttl "Age-standardised DALY rate of CAVD in ASEAN, 1990-2023"
        local yttl "DALY rate per 100,000"
        local outfile "Figure_1D_DALY_rate_trends_lineplot.png"
    }

    twoway ///
    (line val year if country=="Brunei Darussalam", lwidth(medthick)) ///
    (line val year if country=="Cambodia", lwidth(medthick)) ///
    (line val year if country=="Indonesia", lwidth(medthick)) ///
    (line val year if country=="Laos", lwidth(medthick)) ///
    (line val year if country=="Malaysia", lwidth(medthick)) ///
    (line val year if country=="Myanmar", lwidth(medthick)) ///
    (line val year if country=="Philippines", lwidth(medthick)) ///
    (line val year if country=="Singapore", lwidth(medthick)) ///
    (line val year if country=="Thailand", lwidth(medthick)) ///
    (line val year if country=="Timor-Leste", lwidth(medthick)) ///
    (line val year if country=="Vietnam", lwidth(medthick)), ///
    title("`ttl'", size(medium)) ///
    xtitle("Year") ///
    ytitle("`yttl'") ///
    xlabel(1990(5)2023) ///
    legend(order(1 "Brunei Darussalam" 2 "Cambodia" 3 "Indonesia" 4 "Laos" ///
    5 "Malaysia" 6 "Myanmar" 7 "Philippines" 8 "Singapore" ///
    9 "Thailand" 10 "Timor-Leste" 11 "Viet Nam") ///
    cols(1) position(3) ring(1) size(small)) ///
    graphregion(color(white)) ///
    plotregion(color(white))

    graph export "`outfile'", replace width(3000)

    restore
}
/********************************************************************
END OF DO FILE
********************************************************************/
