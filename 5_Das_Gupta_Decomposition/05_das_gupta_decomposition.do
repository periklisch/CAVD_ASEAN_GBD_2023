/****************************************************************************************
 CAVD in ASEAN, 1990–2023
 Das Gupta decomposition of changes in deaths and DALYs

 Purpose:
   Decompose changes in absolute CAVD deaths and DALYs between 1990 and 2023 into:
     1. population growth / total population size
     2. population ageing / age structure
     3. age-specific rate change

 Method:
   Das Gupta-style symmetric decomposition. For each country/territory and measure,
   absolute burden is expressed as:

       Burden = total population size * sum(age share_i * age-specific rate_i)

   The difference between 1990 and 2023 is decomposed by averaging the marginal
   contribution of each factor across all 3! = 6 possible replacement orders.

   Factors:
       N = total population size
       S = age structure / age shares
       R = age-specific CAVD death or DALY rates

   Scenario notation:
       B000 = burden using N1990, S1990, R1990
       B100 = burden using N2023, S1990, R1990
       B010 = burden using N1990, S2023, R1990
       B001 = burden using N1990, S1990, R2023
       B110 = burden using N2023, S2023, R1990
       B101 = burden using N2023, S1990, R2023
       B011 = burden using N1990, S2023, R2023
       B111 = burden using N2023, S2023, R2023

 Required rows:
   - measure_name: Deaths; DALYs (Disability-Adjusted Life Years)
   - metric_name: Number; Rate
   - sex_name: Both
   - year: 1990; 2023
   - age_name: age-specific groups only, excluding All ages and Age-standardized

 NB:
   - Population is inferred from age-specific Number and Rate:
       population = number / rate * 100000
   - This is based on point estimates, not draw-level uncertainty.
****************************************************************************************/

clear all
set more off

* ================================
* 1. Set paths
* ================================

local input_csv        "IHME-GBD_2023_DATA-f87e0225-1.csv"
local output_csv       "cavd_asean_decomposition_1990_2023_DAS_GUPTA.csv"
local output_round_csv "cavd_asean_decomposition_1990_2023_DAS_GUPTA_rounded.csv"

* ================================
* 2. Import and keep required rows
* ================================
import delimited "`input_csv'", clear varnames(1) stringcols(_all)

* Convert numeric fields after string import.
destring year age_id val, replace force
recast double val

keep if sex_name == "Both"
keep if inlist(year, 1990, 2023)
keep if inlist(measure_name, "Deaths", "DALYs (Disability-Adjusted Life Years)")
keep if inlist(metric_name, "Number", "Rate")
drop if inlist(age_name, "All ages", "Age-standardized")

* Standardise labels for manuscript output.
replace location_name = "Vietnam" if location_name == "Viet Nam"
replace location_name = "Laos" if location_name == "Lao People's Democratic Republic"

gen str20 measure_std = measure_name
replace measure_std = "DALYs" if measure_name == "DALYs (Disability-Adjusted Life Years)"

keep location_name measure_std age_id age_name year metric_name val

* Reshape Number and Rate into columns.
replace metric_name = lower(metric_name)
reshape wide val, i(location_name measure_std age_id age_name year) j(metric_name) string

rename valnumber number
rename valrate   rate
recast double number rate

* Infer population and convert rate per 100,000 to rate per person.
* Check for zero or missing rates before population inference.
assert rate > 0 & !missing(rate) if !missing(number)
gen double pop = number / rate * 100000
gen double r   = rate / 100000

* ================================
* 3. Create age structure by location-measure-year
* ================================
bysort location_name measure_std year: egen double total_pop = total(pop)
gen double age_share = pop / total_pop

* Check that age shares approximately sum to 1 within location-measure-year.
bysort location_name measure_std year: egen double age_share_sum = total(age_share)
assert abs(age_share_sum - 1) < 1e-8

drop age_share_sum

* Reshape 1990 and 2023 into columns.
reshape wide number rate pop r total_pop age_share, ///
    i(location_name measure_std age_id age_name) j(year)

* ================================
* 4. Construct all 2 x 2 x 2 counterfactual burdens by age group
* ================================
* Babc means:
*   a = 0/1 for total population size: 1990/2023
*   b = 0/1 for age structure:         1990/2023
*   c = 0/1 for age-specific rate:     1990/2023

gen double B000_age = total_pop1990 * age_share1990 * r1990
gen double B100_age = total_pop2023 * age_share1990 * r1990
gen double B010_age = total_pop1990 * age_share2023 * r1990
gen double B001_age = total_pop1990 * age_share1990 * r2023
gen double B110_age = total_pop2023 * age_share2023 * r1990
gen double B101_age = total_pop2023 * age_share1990 * r2023
gen double B011_age = total_pop1990 * age_share2023 * r2023
gen double B111_age = total_pop2023 * age_share2023 * r2023

* ================================
* 5. Collapse to country/ASEAN level
* ================================
collapse ///
    (sum) B000=B000_age ///
          B100=B100_age ///
          B010=B010_age ///
          B001=B001_age ///
          B110=B110_age ///
          B101=B101_age ///
          B011=B011_age ///
          B111=B111_age ///
          observed_1990_number_sum=number1990 ///
          observed_2023_number_sum=number2023 ///
    (firstnm) population_1990=total_pop1990 ///
              population_2023=total_pop2023, ///
    by(location_name measure_std)

rename measure_std measure_name

* ================================
* 6. Das Gupta symmetric decomposition
* ================================
gen double burden_1990    = B000
gen double burden_2023    = B111
gen double absolute_change = burden_2023 - burden_1990

* Population size / population growth contribution:
* Average N contribution across six orders:
*   N-S-R: B100 - B000
*   N-R-S: B100 - B000
*   S-N-R: B110 - B010
*   S-R-N: B111 - B011
*   R-N-S: B101 - B001
*   R-S-N: B111 - B011
gen double population_growth_effect = ///
    (2*(B100 - B000) + (B110 - B010) + (B101 - B001) + 2*(B111 - B011)) / 6

* Age structure / population ageing contribution:
* Average S contribution across six orders:
*   N-S-R: B110 - B100
*   N-R-S: B111 - B101
*   S-N-R: B010 - B000
*   S-R-N: B010 - B000
*   R-N-S: B111 - B101
*   R-S-N: B011 - B001
gen double population_ageing_effect = ///
    ((B110 - B100) + 2*(B111 - B101) + 2*(B010 - B000) + (B011 - B001)) / 6

* Age-specific rate contribution:
* Average R contribution across six orders:
*   N-S-R: B111 - B110
*   N-R-S: B101 - B100
*   S-N-R: B111 - B110
*   S-R-N: B011 - B010
*   R-N-S: B001 - B000
*   R-S-N: B001 - B000
gen double age_specific_rate_change_effect = ///
    (2*(B111 - B110) + (B101 - B100) + (B011 - B010) + 2*(B001 - B000)) / 6

* Percent contributions.
gen double pct_pop_growth  = 100 * population_growth_effect / absolute_change
gen double pct_pop_ageing  = 100 * population_ageing_effect / absolute_change
gen double pct_rate_change = 100 * age_specific_rate_change_effect / absolute_change

gen double pct_population_change = 100 * (population_2023 - population_1990) / population_1990

* Internal check: Das Gupta components should sum to total change.
gen double effect_sum = population_growth_effect + population_ageing_effect + age_specific_rate_change_effect
gen double residual = absolute_change - effect_sum
assert abs(residual) < 1e-6

* Make output easier to read.
order location_name measure_name burden_1990 burden_2023 absolute_change ///
      population_growth_effect population_ageing_effect age_specific_rate_change_effect ///
      pct_pop_growth pct_pop_ageing pct_rate_change ///
      population_1990 population_2023 pct_population_change ///
      observed_1990_number_sum observed_2023_number_sum ///
      B000 B100 B010 B001 B110 B101 B011 B111 effect_sum residual

sort location_name measure_name

export delimited using "`output_csv'", replace

* ================================
* 7. Rounded manuscript-friendly output
* ================================
preserve
    keep location_name measure_name burden_1990 burden_2023 absolute_change ///
         population_growth_effect population_ageing_effect age_specific_rate_change_effect ///
         pct_pop_growth pct_pop_ageing pct_rate_change ///
         population_1990 population_2023 pct_population_change

    foreach v of varlist burden_1990 burden_2023 absolute_change ///
        population_growth_effect population_ageing_effect age_specific_rate_change_effect ///
        population_1990 population_2023 {
        replace `v' = round(`v', 0.1)
    }

    foreach v of varlist pct_pop_growth pct_pop_ageing pct_rate_change pct_population_change {
        replace `v' = round(`v', 0.1)
    }

    rename pct_pop_growth  pop_growth_pct_change
    rename pct_pop_ageing  pop_ageing_pct_change
    rename pct_rate_change rate_change_pct_change
    rename pct_population_change population_pct_change

    label variable pop_growth_pct_change  "Population growth percent of total change"
    label variable pop_ageing_pct_change  "Population ageing percent of total change"
    label variable rate_change_pct_change "Age-specific rate change percent of total change"
    label variable population_pct_change  "Population percent change from 1990 to 2023"

    export delimited using "`output_round_csv'", replace
restore

* ================================
* 8. Display ASEAN headline results
* ================================
list location_name measure_name burden_1990 burden_2023 absolute_change ///
     population_growth_effect population_ageing_effect age_specific_rate_change_effect ///
     pct_pop_growth pct_pop_ageing pct_rate_change ///
     if location_name == "Association of Southeast Asian Nations", noobs abbreviate(24)

display as result "Done. Das Gupta decomposition output saved as: `output_csv'"
display as result "Rounded output saved as: `output_round_csv'"
