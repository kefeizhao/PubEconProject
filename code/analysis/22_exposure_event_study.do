*==============================================================================
* 22_exposure_event_study.do -- event study in the timing of exposure itself
*
* The cohort event study of 11_checks.do traces the INSTRUMENT (Female x C_p) cohort by
* cohort. This step traces EXPOSURE: the event is the arrival of fast broadband in the
* province, and event time is the age at which a cohort saw it arrive.
*
* Design:
*   Arrival year A_p: first year in which fast lines (FTTH + upgraded cable) reach 5 per
*     100 people in province p. At a first-line threshold (1 per 100) 47 of 50 provinces
*     arrive together in 2010, when cable was upgraded, so there is no staggered timing to
*     use; 5 per 100 is about the national median of 2010 (4.0). 10 per 100: sensitivity.
*   Event time, in cohort units: K = c - (A_p - 18) = 18 - (age at arrival).
*     K = -1: arrived at 19, no teen year (reference). K = 0,...,5: arrived at 18,...,13,
*     i.e. 1 to 6 teen years with fast broadband. Endpoints binned, not dropped:
*     K >= 6 (arrived before 13) and K <= -10 (arrived at 28 or later).
*   Sample: pooled pre-election surveys and barometers, left-right answered, ages 19-30,
*     cohorts $ES0-2003 (pre-event cohorts are needed, so unexposed cohorts enter here,
*     unlike the main estimates).
*   Regressors: Female x 1[K = k]; fixed effects as in the main model (province x cohort,
*     province x sex, cohort x sex, province x year, survey x sex); 50 province clusters.
*     beta_k: change in the women-minus-men gap at event time k relative to the cohort
*     that was 19 at arrival, net of everything men and women of a province-cohort share.
*   Hypothesis (A2): beta_k < 0 for k >= 0, growing in size up to k = 5.
*
* Estimators:
*   twfe: one coefficient per event time. Every province is eventually treated, so a
*     linear trend in event time is identified only through the binned endpoints (the
*     age-period-cohort problem); with staggered arrival each beta_k can also mix effects
*     of other event times across arrival groups (Sun and Abraham 2021).
*   iw: Sun-Abraham interaction-weighted. Female x 1[A_p = g] x 1[K = k] for each arrival
*     group g; control group = the last two arrival years, kept only for cohorts born
*     before its first exposed cohort (so it is untreated throughout the sample).
*     beta_k = sum_g w_gk beta_gk, w_gk = share of group g among treated women at time k.
* Tests: pre-event (k <= -2) jointly zero (cluster-robust Wald; wild cluster bootstrap,
*   999 draws, for twfe); mean of k = 0-5; slope across k = 0-5; the k >= 6 bin.
*
* Checkpoints: each piece (estimator x threshold) is saved to $SO/es_parts/ when it ends,
*   and a rerun skips the pieces already saved (set global ES_REDO 1 to redo them).
* Output: $SD/exposure_arrival.dta, $SO/exposure_arrival.csv, $SO/exposure_es.csv,
*         $SO/exposure_es_tests.csv, $FIG/fig_exposure_es.png
*==============================================================================
local FE fe_pc fe_pf fe_cf fe_py fe_sf
local THRS 5 10
capture mkdir "$SO/es_parts"

*------------------------------------------------------------------ 0. helpers
capture program drop es_name
program define es_name, rclass
    * variable-name suffix for event time k: m10 ... m2, p0 ... p6
    args k
    if `k' < 0 return local nm "m`=abs(`k')'"
    else       return local nm "p`k'"
end

capture program drop es_sample
program define es_sample
    * load the event-study sample for one threshold and attach A, K, Kb
    args thr
    use "$SD/analysis.dta", clear
    keep if inlist(source, 1, 2) & inrange(age, 19, 30) & inrange(cohort_modal, $ES0, 2003) & !missing(ideol)
    merge m:1 prov using "$SD/exposure_arrival.dta", keepusing(A_`thr') assert(match using) keep(match) nogenerate
    rename A_`thr' A
    gen int K  = cohort_modal - (A - 18)
    gen int Kb = max(min(K, 6), -10)
end

*------------------------------------------------------------------ 1. arrival year by province
import delimited using "$DER/cnmc/province_year_highspeed.csv", varnames(1) encoding("utf-8") asdouble clear
merge m:1 province using "$SD/province.dta", keepusing(prov) assert(match) nogenerate
keep prov province year highspeed_lines_per100
foreach thr of local THRS {
    bysort prov: egen int A_`thr' = min(cond(highspeed_lines_per100 >= `thr', year, .))
    label variable A_`thr' "First year with >= `thr' fast lines per 100 people"
}
bysort prov: keep if _n == 1
keep prov province A_*
foreach thr of local THRS {
    assert !missing(A_`thr')
}
save "$SD/exposure_arrival.dta", replace
export delimited using "$SO/exposure_arrival.csv", replace
tab A_5
tab A_10

*------------------------------------------------------------------ 2. TWFE event study (one piece per threshold)
foreach thr of local THRS {
    capture confirm file "$SO/es_parts/twfe_`thr'.dta"
    if !_rc & "$ES_REDO" != "1" {
        display as text "twfe, threshold `thr': saved piece found, skipped"
        continue
    }
    es_sample `thr'
    local xs
    local pre
    forvalues k = -10/6 {
        if `k' == -1 continue
        es_name `k'
        quietly gen double E_`r(nm)' = female * (Kb == `k')
        local xs `xs' E_`r(nm)'
        if `k' <= -2 local pre `pre' E_`r(nm)'
    }
    olsfe ideol `xs', fe(`FE') cluster(prov) wild(`pre') reps(999)
    local wp = e(wild_p)
    local N  = e(N)
    tempname P
    postfile `P' int thr str4 est str8 kind int k str60 name double(b se p) long n using "$SO/es_parts/twfe_`thr'.dta", replace
    forvalues k = -10/6 {
        if `k' == -1 {
            post `P' (`thr') ("twfe") ("coef") (`k') ("") (0) (0) (.) (.)
            continue
        }
        es_name `k'
        local v E_`r(nm)'
        quietly count if e(sample) & female == 1 & Kb == `k'
        post `P' (`thr') ("twfe") ("coef") (`k') ("") (_b[`v']) (_se[`v']) (2 * ttail(e(df_r), abs(_b[`v'] / _se[`v']))) (r(N))
    }
    quietly test `pre'
    post `P' (`thr') ("twfe") ("test") (.) ("pre-event k <= -2 jointly zero, cluster-robust Wald") (.) (.) (r(p)) (`N')
    post `P' (`thr') ("twfe") ("test") (.) ("pre-event k <= -2 jointly zero, wild cluster bootstrap") (.) (.) (`wp') (`N')
    quietly lincom (E_p0 + E_p1 + E_p2 + E_p3 + E_p4 + E_p5) / 6
    post `P' (`thr') ("twfe") ("test") (.) ("mean of k = 0-5 (1-6 teen years)") (r(estimate)) (r(se)) (r(p)) (`N')
    quietly lincom (-2.5*E_p0 - 1.5*E_p1 - 0.5*E_p2 + 0.5*E_p3 + 1.5*E_p4 + 2.5*E_p5) / 17.5
    post `P' (`thr') ("twfe") ("test") (.) ("slope across k = 0-5, per teen year") (r(estimate)) (r(se)) (r(p)) (`N')
    quietly lincom E_p6
    post `P' (`thr') ("twfe") ("test") (.) ("k >= 6 (arrived before 13)") (r(estimate)) (r(se)) (r(p)) (`N')
    postclose `P'
    display as result "twfe, threshold `thr': N = `N', pre-event wild bootstrap p = " %5.3f `wp'
}

*------------------------------------------------------------------ 3. Sun-Abraham interaction-weighted (one piece per threshold)
foreach thr of local THRS {
    capture confirm file "$SO/es_parts/iw_`thr'.dta"
    if !_rc & "$ES_REDO" != "1" {
        display as text "iw, threshold `thr': saved piece found, skipped"
        continue
    }
    es_sample `thr'
    quietly levelsof A, local(Avals)
    local nA : word count `Avals'
    local actrl : word `=`nA' - 1' of `Avals'              // control: the last two arrival years
    local clast = `actrl' - 18 - 1                         // last cohort before the control is exposed
    keep if cohort_modal <= `clast'
    quietly levelsof A if A < `actrl', local(groups)
    * one dummy per (arrival group, event time) cell that has women in it
    local xs
    forvalues k = -10/5 {
        if `k' == -1 continue
        es_name `k'
        local nm `r(nm)'
        foreach g of local groups {
            quietly count if female == 1 & A == `g' & Kb == `k'
            if r(N) == 0 continue
            quietly gen double I_`g'_`nm' = female * (A == `g') * (Kb == `k')
            local xs `xs' I_`g'_`nm'
        }
    }
    olsfe ideol `xs', fe(`FE') cluster(prov)
    local N = e(N)
    tempname P
    postfile `P' int thr str4 est str8 kind int k str60 name double(b se p) long n using "$SO/es_parts/iw_`thr'.dta", replace
    local tests
    local mean05
    forvalues k = -10/5 {
        if `k' == -1 {
            post `P' (`thr') ("iw") ("coef") (`k') ("") (0) (0) (.) (.)
            continue
        }
        es_name `k'
        local nm `r(nm)'
        * weights: share of each estimated group cell among treated women at event time k
        local tot 0
        local cells
        foreach g of local groups {
            capture confirm variable I_`g'_`nm'
            if _rc continue
            if _se[I_`g'_`nm'] == 0 continue                // omitted as collinear
            quietly count if e(sample) & I_`g'_`nm' == 1
            local n_`g' = r(N)
            local tot = `tot' + r(N)
            local cells `cells' `g'
        }
        if `tot' == 0 continue
        local expr
        foreach g of local cells {
            local w = string(`n_`g'' / `tot', "%12.10f")
            if "`expr'" == "" local expr `w'*I_`g'_`nm'
            else              local expr `expr' + `w'*I_`g'_`nm'
        }
        quietly lincom `expr'
        post `P' (`thr') ("iw") ("coef") (`k') ("") (r(estimate)) (r(se)) (r(p)) (`tot')
        if `k' <= -2 local tests `tests' (`expr' = 0)
        if `k' >= 0 {
            if "`mean05'" == "" local mean05 (`expr')
            else                local mean05 `mean05' + (`expr')
        }
    }
    quietly test `tests'
    post `P' (`thr') ("iw") ("test") (.) ("pre-event k <= -2 jointly zero, cluster-robust Wald") (.) (.) (r(p)) (`N')
    quietly lincom (`mean05') / 6
    post `P' (`thr') ("iw") ("test") (.) ("mean of k = 0-5 (1-6 teen years)") (r(estimate)) (r(se)) (r(p)) (`N')
    post `P' (`thr') ("iw") ("test") (.) ("control: arrival in `actrl' or later; cohorts up to `clast'") (.) (.) (.) (`N')
    postclose `P'
    display as result "iw, threshold `thr': N = `N', control arrival >= `actrl', cohorts <= `clast'"
}

*------------------------------------------------------------------ 4. combine the pieces
clear
foreach est in twfe iw {
    foreach thr of local THRS {
        append using "$SO/es_parts/`est'_`thr'.dta"
    }
}
preserve
keep if kind == "test"
drop kind k
export delimited using "$SO/exposure_es_tests.csv", replace
list thr est name b se p n, noobs abbreviate(20) sep(0)
restore
keep if kind == "coef"
drop kind name
save "$SO/exposure_es.dta", replace
export delimited using "$SO/exposure_es.csv", replace
list if thr == 5, noobs sep(0)

*------------------------------------------------------------------ 5. figure: 5 lines per 100, both estimators
graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local INK    "11 11 11"
local INK2   "82 81 78"
local BASE   "140 139 134"
local GOLD   "212 160 23"
local GRID   "230 229 225"
local T49 = invttail(49, 0.025)
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG  region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)
local NOTE size(7.5pt) color("`INK2'") position(7)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
use "$SO/exposure_es.dta", clear
keep if thr == 5
gen double lo = b - `T49' * se
gen double hi = b + `T49' * se
gen double x = k + cond(est == "twfe", -0.15, 0.15)
local N = _N
set obs `=`N' + 2'
gen double bx  = cond(_n == `N' + 1, -0.5, cond(_n == `N' + 2, 5.5, .))
gen double blo = -0.9 if !missing(bx)
gen double bhi = 0.9 if !missing(bx)
twoway (rarea blo bhi bx, fcolor("`GOLD'%13") lwidth(none)) ///
       (rspike lo hi x if est == "twfe", lcolor("`BASE'") lwidth(0.9pt)) ///
       (scatter b x if est == "twfe", msymbol(O) msize(3.3pt) mcolor("`BASE'") mlcolor(white) mlwidth(0.3pt)) ///
       (rspike lo hi x if est == "iw", lcolor("`BLUE'") lwidth(0.9pt)) ///
       (scatter b x if est == "iw", msymbol(O) msize(3.3pt) mcolor("`BLUE'") mlcolor(white) mlwidth(0.3pt)), ///
       yline(0, lcolor("`INK2'") lwidth(0.6pt)) ///
       xscale(range(-10.5 6.5) `AX') ///
       xlabel(-10 "28+" -9 "27" -8 "26" -7 "25" -6 "24" -5 "23" -4 "22" -3 "21" -2 "20" -1 "19" ///
              0 "18" 1 "17" 2 "16" 3 "15" 4 "14" 5 "13" 6 "<13", labsize(9pt) labcolor("`INK2'") nogrid) ///
       yscale(range(-0.9 0.9) `AX') ylabel(-0.8(0.4)0.8, labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       text(0.8 2.5 "teen years with fast broadband", size(8.5pt) color("`INK2'")) ///
       xtitle("Age when fast broadband (5 lines per 100) reached the province; base: 19", size(9.5pt) color("`INK'")) ///
       ytitle("Women - men, left-right", size(9.5pt) color("`INK'")) ///
       legend(order(3 "Two-way fixed effects" 5 "Sun-Abraham, interaction-weighted") rows(1) position(7) ring(0) size(8.5pt) `LEG') ///
       note("Source: CIS pre-election surveys and barometers (FID$BAR); CNMC; INE.", `NOTE') `GOPT' xsize(7.6) ysize(2.9)
graph export "$FIG/fig_exposure_es.png", width(2280) replace
capture graph close _all
capture graph drop _all
