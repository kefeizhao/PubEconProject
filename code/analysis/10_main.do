*==============================================================================
* 10_main.do -- first stage, reduced form, 2SLS, OLS and Anderson-Rubin sets
*
* Y = left-right self-placement (1-10); D = Female x E_pc; Z = Female x C_p x W_c
* Fixed effects: province x cohort, province x sex, cohort x sex, province x year,
* survey x sex. Clusters: 50 provinces.
* Samples:  pre  = 8 CIS pre-election surveys (2008-2026)
*           bar  = 185 FID barometers (2009-2026)
*           pool = both
* Specs:    main = ages 19-24, cohorts with W_c > 0
*           Population: cohorts exposed as teenagers (W_c > 0, born 1992-2003). No unexposed
*           comparison group: identification is within the exposed population.
*           main = ages 19-24, W_c > 0
*           b25  = ages 25-30, W_c > 0 (the same population later in life)
*           ext  = ages 19-30, W_c > 0 (both)
* Output: $SO/main_results.csv
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30) & cohort_modal <= 2003
local FE fe_pc fe_pf fe_cf fe_py fe_sf

tempname H
postfile `H' str6 sample str6 spec N G kfe b se p fs_b fs_se F rf_b rf_se rf_p ols_b ols_se ymean ar_lo ar_hi ar_closed ///
    using "$SO/main_results.dta", replace
foreach smp in pre bar pool {
    if "`smp'" == "pre"  local cond "source == 1"
    if "`smp'" == "bar"  local cond "source == 2"
    if "`smp'" == "pool" local cond "inlist(source, 1, 2)"
    foreach spec in main b25 ext {
        if "`spec'" == "main" local s2 "inrange(age, 19, 24) & W_modal > 0"
        if "`spec'" == "b25"  local s2 "inrange(age, 25, 30) & W_modal > 0"
        if "`spec'" == "ext"  local s2 "inrange(age, 19, 30) & W_modal > 0"
        ivfe ideol D_modal Z_modal if `cond' & `s2', fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
        post `H' ("`smp'") ("`spec'") (r(N)) (r(G)) (r(kfe)) (r(b)) (r(se)) (r(p)) (r(fs_b)) (r(fs_se)) (r(F)) ///
            (r(rf_b)) (r(rf_se)) (r(rf_p)) (r(ols_b)) (r(ols_se)) (r(ymean)) (r(ar_lo)) (r(ar_hi)) (r(ar_closed))
        display as result "`smp' `spec': N=" r(N) "  2SLS " %7.4f r(b) " (" %6.4f r(se) ")  F=" %5.1f r(F) ///
            "  RF " %7.4f r(rf_b) " (" %6.4f r(rf_se) ")  AR [" %6.3f r(ar_lo) ", " %6.3f r(ar_hi) "]"
    }
}
postclose `H'
use "$SO/main_results.dta", clear
export delimited using "$SO/main_results.csv", replace
list sample spec N b se F ar_lo ar_hi, noobs abbreviate(12)
