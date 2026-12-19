*==============================================================================
* 11_checks.do -- identification checks and secondary results
*   (1) cohort-by-cohort reduced form (event study); pre-rollout cohorts (1978-90, or $ES0-90) tested
*       jointly (cluster-robust Wald and wild cluster bootstrap, 999 Rademacher draws)
*       and through two one-restriction summaries (their mean and linear trend)
*   (2) same-age placebo: rollout moved to 2002-08, unexposed cohorts only
*   (3) youth surveys 2002-09: anticipation placebo (future exposure, measured before it happened)
*   (4) men and women separately
*   (5) other outcomes and robustness (pooled main sample)
* Output: $SO/event_study.csv, $SO/checks.csv
*==============================================================================
local FE fe_pc fe_pf fe_cf fe_py fe_sf
tempname C E
postfile `C' str8 sample str70 name b se p N F using "$SO/checks.dta", replace
postfile `E' str6 sample int cohort b se n using "$SO/event_study.dta", replace

use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30) & cohort_modal <= 2003   // no cohorts whose teen years all fall after 2016
gen byte W_fake = 0
forvalues a = 13/18 {
    quietly replace W_fake = W_fake + inrange(cohort_modal + `a', 2002, 2008)
}
gen double Z_fake = female * Cz * W_fake
egen long fe_rcf = group(region cohort_modal female)
tempfile base
save `base'

*------------------------------------------------------------------ (1) event study
* pre: pre-election surveys, cohorts 1978-2003; pool: pooled, cohorts 1978-2003;
* poolx (FID4553 run only): pooled, cohorts $ES0-2003, i.e. every pre-rollout cohort the
* barometers since 2000 observe at ages 19-30 in at least two interview years.
* Base cohort 1991 throughout; pre-rollout cohorts (c0-1990) tested jointly, and summarised
* by their mean and by the OLS slope of the coefficients on cohort.
local ES_SAMPLES "pre pool"
if $ES0 < 1978 local ES_SAMPLES "pre pool poolx"
foreach smp in `ES_SAMPLES' {
    use `base', clear
    if "`smp'" == "pre" keep if source == 1
    local c0 = cond("`smp'" == "poolx", $ES0, 1978)
    keep if inrange(cohort_modal, `c0', 2003)
    local zs
    forvalues c = `c0'/2003 {
        if `c' == 1991 continue
        quietly gen double Zc`c' = female * Cz * (cohort_modal == `c')
        local zs `zs' Zc`c'
    }
    local npre = 1991 - `c0'
    local cbar = (`c0' + 1990) / 2
    local ssq = 0
    local pre
    local mean_expr
    local trend_expr
    forvalues c = `c0'/1990 {
        local pre `pre' Zc`c'
        local mean_expr `mean_expr' `=cond(`c' > `c0', "+", "")' Zc`c'
        local w = `c' - `cbar'
        local ssq = `ssq' + (`w')^2
        if `w' != 0 local trend_expr `trend_expr' `=cond(`w' < 0, "-", "+")' `=abs(`w')'*Zc`c'
    }
    olsfe ideol `zs', fe(`FE') cluster(prov) wild(`pre') reps(999)
    local wp = e(wild_p)
    quietly test `pre'
    post `C' ("`smp'") ("event study: cohorts `c0'-90 jointly zero, cluster-robust Wald") (.) (.) (r(p)) (e(N)) (r(F))
    display as result "`smp': joint test of `npre' pre-rollout cohorts F = " %5.2f r(F) "  p = " %5.3f r(p) "  wild bootstrap p = " %5.3f `wp'
    post `C' ("`smp'") ("event study: cohorts `c0'-90 jointly zero, wild cluster bootstrap") (.) (.) (`wp') (e(N)) (.)
    quietly lincom (`mean_expr') / `npre'
    post `C' ("`smp'") ("event study: mean coefficient of cohorts `c0'-90") (r(estimate)) (r(se)) (r(p)) (e(N)) (.)
    quietly lincom (`trend_expr') / `ssq'
    post `C' ("`smp'") ("event study: linear trend across cohorts `c0'-90 (per cohort)") (r(estimate)) (r(se)) (r(p)) (e(N)) (.)
    tempname bb VV
    matrix `bb' = e(b)
    matrix `VV' = e(V)
    forvalues c = `c0'/2003 {
        if `c' == 1991 {
            post `E' ("`smp'") (`c') (0) (0) (.)
            continue
        }
        quietly count if e(sample) & cohort_modal == `c'
        post `E' ("`smp'") (`c') (`bb'[1, colnumb(`bb', "Zc`c'")]) (sqrt(`VV'[rownumb(`VV', "Zc`c'"), colnumb(`VV', "Zc`c'")])) (r(N))
    }
}

*------------------------------------------------------------------ (2) same-age placebo (fake rollout 2002-08)
use `base', clear
local p1 "source == 1 & inlist(study, 2750, 2915) & inrange(age, 19, 24)"
local p2 "source == 1 & inlist(study, 2750, 2915) & inrange(age, 19, 30)"
local p3 "source == 2 & year <= 2012 & W_modal == 0 & inrange(age, 19, 24)"
local p4 "year <= 2012 & W_modal == 0 & inrange(age, 19, 30)"
local n1 "placebo 2002-08: pre-election 2008/11, ages 19-24"
local n2 "placebo 2002-08: pre-election 2008/11, ages 19-30"
local n3 "placebo 2002-08: barometers 2009-12, ages 19-24, W = 0"
local n4 "placebo 2002-08: all surveys to 2012, ages 19-30, W = 0"
local g1 "pre"
local g2 "pre"
local g3 "bar"
local g4 "pool"
forvalues i = 1/4 {
    olsfe ideol Z_fake if `p`i'', fe(`FE') cluster(prov) wild(Z_fake) reps(999)
    post `C' ("`g`i''") ("`n`i''") (_b[Z_fake]) (_se[Z_fake]) (2 * ttail(e(df_r), abs(_b[Z_fake] / _se[Z_fake]))) (e(N)) (.)
    post `C' ("`g`i''") ("  same, wild cluster bootstrap p") (.) (.) (e(wild_p)) (e(N)) (.)
    display as result "`n`i'': " %7.4f _b[Z_fake] " (" %6.4f _se[Z_fake] ")  N = " e(N)
}

*------------------------------------------------------------------ (3) youth surveys: anticipation placebo
use "$SD/youth.dta", clear
gen double Z_modal = female * Cz * W_modal
egen long fe_pc = group(prov cohort_modal)
egen long fe_pf = group(prov female)
egen long fe_cf = group(cohort_modal female)
egen long fe_py = group(prov year)
egen long fe_sf = group(study female)
quietly count if W_modal > 0 & !missing(ideol)
display "youth respondents in later-exposed cohorts (W > 0): " r(N)
foreach hi in 29 19 {
    olsfe ideol Z_modal if inrange(age, 15, `hi'), fe(`FE') cluster(prov) wild(Z_modal) reps(999)
    post `C' ("youth") ("anticipation placebo, youth surveys 2002-09, ages 15-`hi'") (_b[Z_modal]) (_se[Z_modal]) ///
        (2 * ttail(e(df_r), abs(_b[Z_modal] / _se[Z_modal]))) (e(N)) (.)
    post `C' ("youth") ("  same, wild cluster bootstrap p") (.) (.) (e(wild_p)) (e(N)) (.)
    display as result "youth, ages 15-`hi': " %7.4f _b[Z_modal] " (" %6.4f _se[Z_modal] ")  N = " e(N)
}
* young gender gap by youth-survey year (ages 19-24), for the motivation series
preserve
keep if inrange(age, 19, 24) & !missing(ideol)
collapse (mean) ideol (count) n = ideol, by(year female)
reshape wide ideol n, i(year) j(female)
gen gap = ideol1 - ideol0
list year ideol0 ideol1 gap n0 n1, noobs
export delimited using "$SO/youth_gap_by_year.csv", replace
restore

*------------------------------------------------------------------ (4) men and women separately (pooled main sample)
use `base', clear
local main "inrange(age, 19, 24) & W_modal > 0"
foreach g in 0 1 {
    local lab = cond(`g' == 1, "women", "men")
    ivfe ideol E_modal Zlev if `main' & female == `g', fe(prov fe_c fe_py fe_s) cluster(prov) ar
    post `C' ("pool") ("by sex (exposure x C_p x W, no sex interaction): `lab'") (r(b)) (r(se)) (r(p)) (r(N)) (r(F))
    display as result "`lab': " %7.4f r(b) " (" %6.4f r(se) ")  F = " %5.1f r(F) "  AR [" %6.3f r(ar_lo) ", " %6.3f r(ar_hi) "]"
}

*------------------------------------------------------------------ (5) other outcomes and robustness (pooled main)
foreach y in ideol_dk right_ideol left_ideol {
    ivfe `y' D_modal Z_modal if `main', fe(`FE') cluster(prov)
    post `C' ("pool") ("outcome: `y'") (r(b)) (r(se)) (r(p)) (r(N)) (r(F))
    display as result "`y': " %7.4f r(b) " (" %6.4f r(se) ")"
}
ivfe ideol D_modal Z_modal if `main', fe(`FE' fe_rcf) cluster(prov)
post `C' ("pool") ("+ region x cohort x sex FE") (r(b)) (r(se)) (r(p)) (r(N)) (r(F))
ivfe ideol D_modal Z_modal if `main' & mode == "F2F", fe(`FE') cluster(prov)
post `C' ("pool") ("face-to-face interviews only") (r(b)) (r(se)) (r(p)) (r(N)) (r(F))
ivfe ideol D_modal Z_modal if `main' & year < 2026, fe(`FE') cluster(prov)
post `C' ("pool") ("excluding 2026") (r(b)) (r(se)) (r(p)) (r(N)) (r(F))
ivfe ideol D_prob Z_prob if `main', fe(`FE') cluster(prov)
post `C' ("pool") ("probability-weighted exposure") (r(b)) (r(se)) (r(p)) (r(N)) (r(F))

postclose `C'
postclose `E'
use "$SO/checks.dta", clear
export delimited using "$SO/checks.csv", replace
list, noobs abbreviate(14)
use "$SO/event_study.dta", clear
export delimited using "$SO/event_study.csv", replace
