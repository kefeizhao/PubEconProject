*==============================================================================
* 19_period_split.do -- does teen exposure matter only once gender became salient?
*
* Hypothesis (extended model: teen imprint x gender salience). If what teenagers
* absorbed online only shows up in placement once the gender divide is salient, the
* effect of exposure should appear in interviews after the salience shift, not before.
* Prediction: beta_post < 0 and beta_post - beta_pre < 0.
*
* Design (one split, one date, two samples; all results reported):
*   split date  December 2018, the start of the persistent opening of the young gap
*               in the monthly barometers (13_amplification.do, windows.csv). That
*               dating used no exposure data. No other split date is tried.
*   samples     pooled pre-election surveys and barometers;
*               (i) ages 19-30, all cohorts; (ii) ages 19-24, W_c > 0 (the main sample)
*   estimates   2SLS before and after the split, each with its own fixed effects, AR
*               sets and first-stage F; and the difference, from one fully interacted
*               model (every FE interacted with the period) with province clusters,
*               so the covariance across periods is accounted for.
* Output: $SO/period_split.csv
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30)
gen byte post = (year * 100 + month) >= 201812
label variable post "Interview from December 2018"
tab source post

gen double D_pre  = D_modal * (1 - post)
gen double D_post = D_modal * post
gen double Z_pre  = Z_modal * (1 - post)
gen double Z_post = Z_modal * post
foreach f in pc pf cf py sf {
    egen long fx_`f' = group(fe_`f' post)
}
local FE  fe_pc fe_pf fe_cf fe_py fe_sf
local FEx fx_pc fx_pf fx_cf fx_py fx_sf

tempname H
postfile `H' str12 sample str5 period N F b se p ar_lo ar_hi using "$SO/period_split.dta", replace
foreach smp in ext main {
    if "`smp'" == "ext"  local s "inrange(age, 19, 30)"
    if "`smp'" == "main" local s "inrange(age, 19, 24) & W_modal > 0"
    local lab = cond("`smp'" == "ext", "19-30 all", "19-24 W>0")
    foreach per in 0 1 {
        local pname = cond(`per' == 0, "pre", "post")
        ivfe ideol D_modal Z_modal if `s' & post == `per', fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
        post `H' ("`lab'") ("`pname'") (r(N)) (r(F)) (r(b)) (r(se)) (r(p)) (r(ar_lo)) (r(ar_hi))
        display as result "`lab' `pname': N=" r(N) "  2SLS " %8.4f r(b) " (" %7.4f r(se) ")  p=" %5.3f r(p) ///
            "  F=" %5.1f r(F) "  AR [" %6.3f r(ar_lo) ", " %6.3f r(ar_hi) "]"
    }
    * joint, fully interacted model: difference post - pre
    ivfem ideol if `s', endog(D_pre D_post) instr(Z_pre Z_post) fe(`FEx') cluster(prov)
    display as text "joint model: b_pre " %8.4f _b[D_pre] "  b_post " %8.4f _b[D_post] "  first-stage F: `e(firstF)'"
    lincom D_post - D_pre
    post `H' ("`lab'") ("diff") (e(N)) (.) (r(estimate)) (r(se)) (r(p)) (.) (.)
}
postclose `H'
use "$SO/period_split.dta", clear
export delimited using "$SO/period_split.csv", replace
list, noobs sep(3) abbreviate(10)
