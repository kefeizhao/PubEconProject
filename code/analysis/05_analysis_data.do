*==============================================================================
* 05_analysis_data.do -- stack pre-election surveys and barometers; build the
* treatment, the instrument, outcomes and fixed-effect identifiers
* Output: $SD/analysis.dta
*==============================================================================
use "$SD/preelection.dta", clear
append using "$SD/barometers.dta"
label define source 1 "Pre-election survey" 2 "FID barometer" 3 "FID youth survey", replace
label values source source
display "rows: " _N
tab source

* treatment and instrument: D = Female x E_pc, Z = Female x C_p x W_c
gen double D_modal = female * E_modal
gen double Z_modal = female * Cz * W_modal
gen double D_prob  = female * E_prob
gen double Z_prob  = female * Cz * W_prob
gen double D_naive = female * E_naive
gen double Z_naive = female * Cz * W_naive
gen double Zlev    = Cz * W_modal                     // instrument for E within one sex
label variable D_modal "Female x E_pc (endogenous regressor)"
label variable Z_modal "Female x C_p x W_c (instrument)"
label variable Zlev    "C_p x W_c (instrument for E within one sex)"
label variable D_prob  "Female x E_prob (endogenous, probability-weighted cohort)"
label variable Z_prob  "Female x C_p x W_prob (instrument, probability-weighted cohort)"
label variable D_naive "Female x E_naive (endogenous, cohort = year - age)"
label variable Z_naive "Female x C_p x W_naive (instrument, cohort = year - age)"
label variable prov    "Province, INE code"

* secondary outcomes
gen byte right_ideol = ideol >= 6 if !missing(ideol)
gen byte left_ideol  = ideol <= 3 if !missing(ideol)
label variable right_ideol "Left-right 6-10"
label variable left_ideol  "Left-right 1-3"

* fixed-effect identifiers (survey = CIS study number; unique across sources)
egen long fe_pc = group(prov cohort_modal)
egen long fe_pf = group(prov female)
egen long fe_cf = group(cohort_modal female)
egen long fe_py = group(prov year)
egen long fe_sf = group(study female)
egen long fe_c  = group(cohort_modal)
egen long fe_s  = group(study)
label variable fe_pc "FE: province x cohort"
label variable fe_pf "FE: province x sex"
label variable fe_cf "FE: cohort x sex"
label variable fe_py "FE: province x year"
label variable fe_sf "FE: survey x sex"
compress
save "$SD/analysis.dta", replace

* sample sizes used below
display "main sample (ages 19-24, W>0, ideology answered):"
tab source if inrange(age, 19, 24) & W_modal > 0 & !missing(ideol)
display "extended sample (ages 19-30, ideology answered):"
tab source if inrange(age, 19, 30) & !missing(ideol)
