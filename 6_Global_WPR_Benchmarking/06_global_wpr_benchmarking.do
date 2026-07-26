/**************************************************************************************************
GBD 2023 non-rheumatic calcific aortic valve disease comparator analysis
**************************************************************************************************/

clear all
set more off

*==============================*
* 0. Path
*==============================*

* Run this do-file from the folder containing the input CSVs, or edit this path.
global root "."

global gbd_regional "$root/IHME-GBD_2023_DATA-fa75dfde-2.csv"
global gbd_country  "$root/IHME-GBD_2023_DATA-c552b56e-1.csv"
global sdi_file     "$root/SDI.csv"

global outdir  "$root/gbd_cavd_outputs_revised"
global tables  "$outdir/tables"
global figures "$outdir/figures"

capture mkdir "$outdir"
capture mkdir "$tables"
capture mkdir "$figures"

*==============================*
* 1. Helper code               *
*==============================*

capture program drop prep_gbd
program define prep_gbd
    * Assumes GBD data are already imported.
    quietly {
        destring population_group_id measure_id location_id sex_id age_id cause_id metric_id year val upper lower, replace force

        keep if population_group_name == "All Population"
        keep if sex_name == "Both"
        keep if cause_name == "Non-rheumatic calcific aortic valve disease"
        keep if inlist(measure_name, "Deaths", "Incidence", "Prevalence", "DALYs (Disability-Adjusted Life Years)")

        gen str12 measure_short = ""
        replace measure_short = "Deaths"     if measure_name == "Deaths"
        replace measure_short = "Incidence"  if measure_name == "Incidence"
        replace measure_short = "Prevalence" if measure_name == "Prevalence"
        replace measure_short = "DALYs"      if measure_name == "DALYs (Disability-Adjusted Life Years)"

        gen byte measure_order = .
        replace measure_order = 1 if measure_short == "Prevalence"
        replace measure_order = 2 if measure_short == "Incidence"
        replace measure_order = 3 if measure_short == "Deaths"
        replace measure_order = 4 if measure_short == "DALYs"
        label define measure_order 1 "Prevalence" 2 "Incidence" 3 "Deaths" 4 "DALYs", replace
        label values measure_order measure_order
    }
end

capture program drop make_rank_labels
program define make_rank_labels
    * Expects variables rank and country_plot to exist.
    capture label drop ranklbl
    label define ranklbl 0 "", replace
    quietly count
    local N = r(N)
    sort rank
    forvalues i = 1/`N' {
        local rnk = rank[`i']
        local lbl = country_plot[`i']
        label define ranklbl `rnk' "`lbl'", add
    }
    label values rank ranklbl
end

*==============================*
* 2. Part A: Global/WPR/ASEAN  *
*==============================*

import delimited using "$gbd_regional", clear varnames(1) stringcols(_all) bindquote(strict)
prep_gbd

keep if inlist(location_name, "Global", "Western Pacific Region", "Association of Southeast Asian Nations")
 
gen byte loc_order = .
replace loc_order = 1 if location_name == "Global"
replace loc_order = 2 if location_name == "Western Pacific Region"
replace loc_order = 3 if location_name == "Association of Southeast Asian Nations"
label define loc_order 1 "Global" 2 "Western Pacific Region" 3 "ASEAN", replace
label values loc_order loc_order

gen str35 comparator = location_name
replace comparator = "ASEAN" if location_name == "Association of Southeast Asian Nations"

tempfile regional_all
save `regional_all', replace

*---------- A1. Age-standardized rates: 1990, 2023, percent change, EAPC ----------*
use `regional_all', clear
keep if age_name == "Age-standardized" & metric_name == "Rate"
keep location_id location_name comparator loc_order measure_short measure_order year val lower upper
sort loc_order measure_order year
tempfile regional_asr_long
save `regional_asr_long', replace

preserve
    keep if inlist(year, 1990, 2023)
    reshape wide val lower upper, i(location_id location_name comparator loc_order measure_short measure_order) j(year)
    gen pct_change_1990_2023 = 100 * (val2023 - val1990) / val1990
    tempfile regional_asr_change
    save `regional_asr_change', replace
restore

use `regional_asr_long', clear
gen ln_val = ln(val)
statsby beta = _b[year] se = _se[year], by(location_id location_name comparator measure_short) clear: regress ln_val year

* 34 annual observations from 1990 to 2023, so df = 34 - 2 = 32.
gen eapc = 100 * (exp(beta) - 1)
gen eapc_lci = 100 * (exp(beta - invttail(32, 0.025) * se) - 1)
gen eapc_uci = 100 * (exp(beta + invttail(32, 0.025) * se) - 1)

merge 1:1 location_id location_name comparator measure_short using `regional_asr_change', nogen
sort loc_order measure_order
order loc_order location_id location_name comparator measure_order measure_short val1990 lower1990 upper1990 val2023 lower2023 upper2023 pct_change_1990_2023 eapc eapc_lci eapc_uci
format val1990 val2023 lower1990 upper1990 lower2023 upper2023 %9.3f
format pct_change_1990_2023 eapc eapc_lci eapc_uci %9.2f
export delimited using "$tables/Table_A_regional_age_standardized_rates.csv", replace

*---------- A2. All-age absolute numbers: 1990, 2023, percent change ----------*
use `regional_all', clear
keep if age_name == "All ages" & metric_name == "Number"
keep location_id location_name comparator loc_order measure_short measure_order year val lower upper
keep if inlist(year, 1990, 2023)
reshape wide val lower upper, i(location_id location_name comparator loc_order measure_short measure_order) j(year)
gen pct_change_1990_2023 = 100 * (val2023 - val1990) / val1990
sort loc_order measure_order
order loc_order location_id location_name comparator measure_order measure_short val1990 lower1990 upper1990 val2023 lower2023 upper2023 pct_change_1990_2023
format val1990 val2023 lower1990 upper1990 lower2023 upper2023 %12.1f
format pct_change_1990_2023 %9.2f
export delimited using "$tables/Table_A_regional_all_age_numbers.csv", replace

*---------- A3. Main Part A figures: indexed ASR trends, 1990 = 100 ----------*
use `regional_asr_long', clear
bysort location_id measure_short (year): egen base1990 = max(cond(year == 1990, val, .))
gen index1990 = 100 * val / base1990

tempfile regional_index_long
save `regional_index_long', replace

foreach m in Prevalence Incidence Deaths DALYs {
    local slug = lower("`m'")
    twoway ///
        (line index1990 year if measure_short == "`m'" & comparator == "Global", ///
            lwidth(medthick) lpattern(solid) lcolor(navy)) ///
        (line index1990 year if measure_short == "`m'" & comparator == "Western Pacific Region", ///
            lwidth(medthick) lpattern(dash) lcolor(maroon)) ///
        (line index1990 year if measure_short == "`m'" & comparator == "ASEAN", ///
            lwidth(thick) lpattern(solid) lcolor(forest_green)), ///
        title("`m': age-standardized rate index") ///
        subtitle("Global, Western Pacific Region, and ASEAN, 1990-2023") ///
        xtitle("Year") ytitle("Index, 1990 = 100") ///
        ylabel(, angle(0)) ///
        legend(order(1 "Global" 2 "Western Pacific Region" 3 "ASEAN") rows(1) position(6)) ///
        graphregion(color(white)) plotregion(color(white)) ///
        xsize(8.5) ysize(5.5)
    graph export "$figures/Figure_A_INDEX_`slug'.png", replace width(3000)
}

*---------- A4. Optional sensitivity/supplement: raw ASR trends ----------*
use `regional_asr_long', clear
foreach m in Prevalence Incidence Deaths DALYs {
    local slug = lower("`m'")
    twoway ///
        (line val year if measure_short == "`m'" & comparator == "Global", ///
            lwidth(medthick) lpattern(solid) lcolor(navy)) ///
        (line val year if measure_short == "`m'" & comparator == "Western Pacific Region", ///
            lwidth(medthick) lpattern(dash) lcolor(maroon)) ///
        (line val year if measure_short == "`m'" & comparator == "ASEAN", ///
            lwidth(thick) lpattern(solid) lcolor(forest_green)), ///
        title("`m': age-standardized rate") ///
        subtitle("Global, Western Pacific Region, and ASEAN, 1990-2023") ///
        xtitle("Year") ytitle("Age-standardized rate per 100,000") ///
        ylabel(, angle(0)) ///
        legend(order(1 "Global" 2 "Western Pacific Region" 3 "ASEAN") rows(1) position(6)) ///
        graphregion(color(white)) plotregion(color(white)) ///
        xsize(8.5) ysize(5.5)
    graph export "$figures/Figure_A_RAW_`slug'.png", replace width(3000)
}
