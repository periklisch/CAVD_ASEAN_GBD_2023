/********************************************************************
SDI-BENCHMARKED INEQUALITY ANALYSIS
Calcific Aortic Valve Disease (CAVD) in ASEAN, 2023
********************************************************************/

clear all
set more off

/********************************************************************
1. Import CAVD outcomes
********************************************************************/

import delimited "IHME-GBD_2023_DATA-04823486-1.csv", clear

gen country = location_name
replace country = "Laos" if location_name=="Lao People's Democratic Republic"
replace country = "Vietnam" if location_name=="Viet Nam"

gen measure_std = lower(measure_name)
replace measure_std = "dalys" if measure_name=="DALYs (Disability-Adjusted Life Years)"

gen metric_std = lower(metric_name)

gen keep_country = 0
replace keep_country = 1 if location_name=="Brunei Darussalam"
replace keep_country = 1 if location_name=="Cambodia"
replace keep_country = 1 if location_name=="Indonesia"
replace keep_country = 1 if location_name=="Lao People's Democratic Republic"
replace keep_country = 1 if location_name=="Malaysia"
replace keep_country = 1 if location_name=="Myanmar"
replace keep_country = 1 if location_name=="Philippines"
replace keep_country = 1 if location_name=="Singapore"
replace keep_country = 1 if location_name=="Thailand"
replace keep_country = 1 if location_name=="Timor-Leste"
replace keep_country = 1 if location_name=="Viet Nam"

keep if keep_country==1
keep if year==2023
keep if sex_name=="Both"
keep if age_name=="Age-standardized"
keep if metric_std=="rate"
keep if inlist(measure_std,"deaths","dalys")

keep location_id location_name country year measure_std val lower upper

save "cavd_sdi_outcomes_2023_clean.dta", replace

/********************************************************************
2. Import SDI file
********************************************************************/

import delimited "IHME_GBD_2023_SDI_1950_2023_Y2025M10D12.csv", clear

keep if year_id==2023
keep if sex=="Both"
keep if age_group_name=="All Ages"

rename year_id year
rename mean_value sdi
rename lower_value sdi_lower
rename upper_value sdi_upper

keep location_id location_name year sdi sdi_lower sdi_upper
duplicates drop location_id year, force

save "sdi_2023_clean.dta", replace

/********************************************************************
3. Merge outcomes and SDI
********************************************************************/

use "cavd_sdi_outcomes_2023_clean.dta", clear

merge m:1 location_id year using "sdi_2023_clean.dta"

tab _merge
keep if _merge==3
drop _merge

save "cavd_sdi_merged_2023.dta", replace
export delimited using "cavd_sdi_merged_2023.csv", replace

/********************************************************************
4. Fit ASEAN SDI trend and calculate observed-minus-fitted deviation
********************************************************************/

use "cavd_sdi_merged_2023.dta", clear

preserve
keep if measure_std=="deaths"
sort sdi
lowess val sdi, gen(fitted_asdr) nograph bwidth(.8)
gen observed_asdr = val
gen asdr_deviation = observed_asdr - fitted_asdr
keep country location_id year sdi observed_asdr fitted_asdr asdr_deviation lower upper
rename lower asdr_lower
rename upper asdr_upper
save "sdi_asdr_fit_2023.dta", replace
export delimited using "sdi_asdr_fit_2023.csv", replace
restore

preserve
keep if measure_std=="dalys"
sort sdi
lowess val sdi, gen(fitted_daly_rate) nograph bwidth(.8)
gen observed_daly_rate = val
gen daly_deviation = observed_daly_rate - fitted_daly_rate
keep country location_id year sdi observed_daly_rate fitted_daly_rate daly_deviation lower upper
rename lower daly_lower
rename upper daly_upper
save "sdi_daly_fit_2023.dta", replace
export delimited using "sdi_daly_fit_2023.csv", replace
restore

use "sdi_asdr_fit_2023.dta", clear
merge 1:1 location_id year using "sdi_daly_fit_2023.dta"
tab _merge
keep if _merge==3
drop _merge

sort sdi
format sdi observed_asdr fitted_asdr asdr_deviation observed_daly_rate fitted_daly_rate daly_deviation %9.3f

list country sdi observed_asdr fitted_asdr asdr_deviation ///
     observed_daly_rate fitted_daly_rate daly_deviation, noobs

export delimited ///
    country sdi observed_asdr fitted_asdr asdr_deviation ///
    observed_daly_rate fitted_daly_rate daly_deviation ///
    using "Table_5_SDI_benchmark_2023.csv", replace

save "Table_5_SDI_benchmark_2023.dta", replace

/********************************************************************
5. Figures
********************************************************************/

twoway ///
(scatter observed_asdr sdi if country=="Brunei Darussalam", mcolor(navy) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Cambodia", mcolor(red) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Indonesia", mcolor(green) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Laos", mcolor(orange) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Malaysia", mcolor(purple) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Myanmar", mcolor(brown) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Philippines", mcolor(pink) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Singapore", mcolor(gs6) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Thailand", mcolor(olive) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Timor-Leste", mcolor(teal) msymbol(circle) msize(medium)) ///
(scatter observed_asdr sdi if country=="Vietnam", mcolor(midblue) msymbol(circle) msize(medium)) ///
(lowess observed_asdr sdi, lcolor(maroon%70) lwidth(medium) bwidth(.8)), ///
xtitle("Socio-demographic Index (SDI)") ///
ytitle("Age-standardised death rate per 100,000") ///
title("Figure 3A. SDI versus CAVD death rate in ASEAN, 2023", size(medium)) ///
legend(order(1 "Brunei" ///
2 "Cambodia" ///
3 "Indonesia" ///
4 "Laos" ///
5 "Malaysia" ///
6 "Myanmar" ///
7 "Philippines" ///
8 "Singapore" ///
9 "Thailand" ///
10 "Timor-Leste" ///
11 "Viet Nam" ///
12 "LOWESS trend") ///
cols(1) ///
position(3) ///
size(vsmall) ///
region(lstyle(none))) ///
xscale(range(0.48 0.90)) ///
graphregion(color(white)) ///
plotregion(color(white))

graph export "Figure_3A_SDI_ASDR_final.png", replace width(4200)


twoway ///
(scatter observed_daly_rate sdi if country=="Brunei Darussalam", mcolor(navy) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Cambodia", mcolor(red) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Indonesia", mcolor(green) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Laos", mcolor(orange) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Malaysia", mcolor(purple) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Myanmar", mcolor(brown) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Philippines", mcolor(pink) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Singapore", mcolor(gs6) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Thailand", mcolor(olive) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Timor-Leste", mcolor(teal) msymbol(circle) msize(medium)) ///
(scatter observed_daly_rate sdi if country=="Vietnam", mcolor(midblue) msymbol(circle) msize(medium)) ///
(lowess observed_daly_rate sdi, lcolor(maroon%70) lwidth(medium) bwidth(.8)), ///
xtitle("Socio-demographic Index (SDI)") ///
ytitle("Age-standardised DALY rate per 100,000") ///
title("Figure 3B. SDI versus CAVD DALY rate in ASEAN, 2023", size(medium)) ///
legend(order(1 "Brunei" ///
2 "Cambodia" ///
3 "Indonesia" ///
4 "Laos" ///
5 "Malaysia" ///
6 "Myanmar" ///
7 "Philippines" ///
8 "Singapore" ///
9 "Thailand" ///
10 "Timor-Leste" ///
11 "Viet Nam" ///
12 "LOWESS trend") ///
cols(1) ///
position(3) ///
size(vsmall) ///
region(lstyle(none))) ///
xscale(range(0.48 0.90)) ///
graphregion(color(white)) ///
plotregion(color(white))

graph export "Figure_3B_SDI_DALY_final.png", replace width(4200)

graph hbar asdr_deviation, ///
    over(country, sort(asdr_deviation) label(labsize(small))) ///
    yline(0) ///
    ytitle("Observed minus fitted ASDR") ///
    title("Figure 3C. Deviation from fitted CAVD death rate, 2023", size(medium)) ///
    graphregion(color(white)) ///
    plotregion(color(white))

graph export "Figure_3C_ASDR_deviation_2023.png", replace width(3200)

graph hbar daly_deviation, ///
    over(country, sort(daly_deviation) label(labsize(small))) ///
    yline(0) ///
    ytitle("Observed minus fitted DALY rate") ///
    title("Figure 3D. Deviation from fitted CAVD DALY rate, 2023", size(medium)) ///
    graphregion(color(white)) ///
    plotregion(color(white))

graph export "Figure_3D_DALY_deviation_2023.png", replace width(3200)
