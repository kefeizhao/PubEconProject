*==============================================================================
* merge_exposure.do -- attach teen exposure E_pc, W_c and province attributes
* Needs in memory: prov, year, age, pr_older, cohort_modal, cohort_naive
* Adds: E_modal E_naive E_prob, W_modal W_naive W_prob, Cz C cablez province region
*==============================================================================
gen int _c_older   = year - age - 1
gen int _c_younger = year - age
foreach c in modal naive older younger {
    if inlist("`c'", "modal", "naive") local cv cohort_`c'
    else local cv _c_`c'
    gen int cohort = `cv'
    quietly merge m:1 prov cohort using "$SD/exposure_pc.dta", keep(master match) nogenerate keepusing(E)
    quietly replace E = 0 if missing(E)        // cohorts outside 1980-2007 had no teen years in 2010-16
    rename E E_`c'
    drop cohort
    gen byte W_`c' = 0
    forvalues a = 13/18 {
        quietly replace W_`c' = W_`c' + inrange(`cv' + `a', 2010, 2016)
    }
}
gen double E_prob = pr_older * E_older + (1 - pr_older) * E_younger
gen double W_prob = pr_older * W_older + (1 - pr_older) * W_younger
drop E_older E_younger W_older W_younger _c_older _c_younger
quietly merge m:1 prov using "$SD/province.dta", keep(master match) nogenerate keepusing(province region C Cz cablez)
label variable E_modal "E_pc at the modal cohort: teen-average fast lines per 100 (2010-16 window)"
label variable E_naive "E_pc at cohort = year - age"
label variable E_prob  "E_pc, probability-weighted over the two possible birth years"
label variable W_modal "W_c: teen years (13-18) inside 2010-16, modal cohort"
label variable W_naive "W_c at cohort = year - age"
label variable W_prob  "W_c, probability-weighted"
label variable Cz      "C_p standardised: rivals' share of fixed broadband, 2007"
label variable C       "C_p: rivals' share of fixed broadband, 2007"
label variable cablez  "Cable share of fixed broadband 2007, standardised"
