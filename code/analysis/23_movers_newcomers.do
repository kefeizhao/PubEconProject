*==============================================================================
* 23_movers_newcomers.do -- movers or newcomers
*
* Did the post-2018 change in the young gender gap come from people who were already
* adults at the December 2018 break (a period shock) or from cohorts that entered
* adulthood after it (a cohort effect)?
* Long run only (FID4553, barometers Jan 2000 - Oct 2026).
*
* Sample   barometers with a left-right answer, ages 19-64, birth cohorts 1940-2007.
*          before = Jan 2000 - Feb 2018; after windows w1 = Dec 2018 - Mar 2020 (face to
*          face), w2 = Apr 2020 - Dec 2023, w3 = Jan 2024 - Oct 2026. Mar - Nov 2018 dropped.
* Groups   birth year (cohort_modal): reference 1940-79; k1 1980-89; k2 1990-94;
*          k3 1995-99 (observed before and after); newcomers 2000-07 (after only).
* Model    gap:   ideol = cohort x sex FE + age x sex FE + barometer FE
*                         + sum_k sum_w gamma_kw 1[c in k] After_w
*                         + sum_w theta_w female After_w
*                         + sum_k sum_w beta_kw female 1[c in k] After_w
*          by sex: ideol = cohort FE + age FE + barometer FE + sum_k sum_w beta_kw 1[c in k] After_w,
*                  i.e. each group's change relative to the reference cohorts of the same sex.
*          The gamma_kw terms let men's change differ by group, so beta_kw is the change in
*          the group's own gap; without them beta_kw would measure only women's change. The
*          equation without the gamma_kw terms is reported as check D0.
*          Newcomers are left out of these regressions (no before data); they enter the
*          birth-year figure. The age profile of the gap is pinned down by the assumption
*          of no female x period movement before March 2018 (tested in part D).
* Inference wild cluster bootstrap by barometer (999 Rademacher draws, null imposed);
*          cluster-robust SEs by barometer and, as a check, by province (t(G-1)).
*
* Outputs  $SO/movers_cells.csv         respondents per cohort group x window x sex and the
*                                       approximate minimum detectable beta (80% power)
*          $SO/movers_summary.csv       the change in the young (19-24) gap that the
*                                       decision rules refer to
*          $SO/movers_newcomers.csv     theta_w and beta_kw: gap, men, women
*          $SO/movers_age_profile.csv   the gap's age profile, before window
*          $SO/movers_cohort_gap.csv    age-adjusted gap by birth year and window
*          $SO/movers_firebaugh.csv     ages 19-30: within-cohort change vs replacement
*          $SO/movers_checks.csv        pre-trend test, age-profile variants, composition
*          $SO/movers_decision.csv      decision rule, share, theta + beta (part E)
*          $FIG/fig_movers_newcomers.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "23_movers_newcomers runs in the long run only (FID4553); skipped"
    exit
}
local B    999
if "$MN_REPS" != "" local B $MN_REPS      // a smaller number only for test runs
local SEED 20261203
* check D5 uses the short run's barometer file (FID4542), built by step 03 of that run
capture confirm file "$DER/b2009/barometers.dta"
if _rc {
    display as error "data/derived/b2009/barometers.dta not found: run the FID4542 run first (code/main.do runs it before this one)"
    exit 601
}

*------------------------------------------------------------------ programs
capture program drop mn_sample
program define mn_sample
    * Build this step's sample from a barometer file in memory.
    keep if !missing(ideol) & inrange(age, 19, 64)
    gen int tm = ym(year, month)
    format tm %tm
    gen byte per = .
    replace per = 0 if tm <= tm(2018m2)
    replace per = 1 if inrange(tm, tm(2018m12), tm(2020m3))
    replace per = 2 if inrange(tm, tm(2020m4), tm(2023m12))
    replace per = 3 if inrange(tm, tm(2024m1), tm(2026m10))
    drop if missing(per)
    label define per 0 "before (to Feb 2018)" 1 "w1 Dec 2018 - Mar 2020" 2 "w2 Apr 2020 - Dec 2023" ///
        3 "w3 Jan 2024 - Oct 2026", replace
    label values per per
    gen int c = cohort_modal
    gen byte cg = .
    replace cg = 0 if inrange(c, 1940, 1979)
    replace cg = 1 if inrange(c, 1980, 1989)
    replace cg = 2 if inrange(c, 1990, 1994)
    replace cg = 3 if inrange(c, 1995, 1999)
    replace cg = 4 if inrange(c, 2000, 2007)
    drop if missing(cg)
    label define cg 0 "reference 1940-79" 1 "k1 1980-89" 2 "k2 1990-94" 3 "k3 1995-99" 4 "newcomers 2000-07", replace
    label values cg cg
    forvalues w = 1/3 {
        gen byte f_a`w' = female * (per == `w')
        forvalues k = 1/3 {
            gen byte f_k`k'_a`w' = female * (cg == `k') * (per == `w')
            gen byte k`k'_a`w' = (cg == `k') * (per == `w')
        }
    }
    egen int fe_cs = group(c female)
    egen int fe_as = group(age female)
    egen int fe_c  = group(c)
    egen int fe_a  = group(age)
end

capture program drop mn_fit
program define mn_fit
    * mn_fit y x1 x2 ... [if], fe() model() post() [wild() joint() h0() h0var() reps() seed()]
    * OLS on variables demeaned by the fixed effects (programs.do). Cluster-robust SEs by
    * barometer (study) and by province, reghdfe-type small-sample factor, t(G-1).
    * Wild cluster bootstrap by barometer (Rademacher, null imposed) for each term in
    * wild(), for the joint test of the terms in joint(), and for H0: b[h0var] = h0.
    syntax varlist(min=2) [if], fe(varlist) model(string) post(name) [wild(varlist) joint(varlist) ///
        h0(real 0) h0var(varname) reps(integer 999) seed(integer 1)]
    gettoken y xs : varlist
    tempvar touse
    marksample touse, novarlist
    foreach v of varlist `varlist' `fe' study prov {
        quietly replace `touse' = 0 if missing(`v')
    }
    drop_singletons `touse', fe(`fe')
    count_kfe, fe(`fe') touse(`touse') cluster(study)
    local kfe_b = r(kfe)
    count_kfe, fe(`fe') touse(`touse') cluster(prov)
    local kfe_p = r(kfe)
    demean `varlist', fe(`fe') touse(`touse') prefix(dm_)
    local dmx
    foreach v of local xs {
        local dmx `dmx' dm_`v'
    }
    local k : word count `xs'
    tempname b Vb Vp
    quietly regress dm_`y' `dmx' if `touse', noconstant vce(cluster prov)
    local Gp = e(N_clust)
    matrix `Vp' = e(V) * (e(N) - `k') / (e(N) - `k' - `kfe_p')
    quietly regress dm_`y' `dmx' if `touse', noconstant vce(cluster study)
    local N = e(N)
    local Gb = e(N_clust)
    matrix `b' = e(b)
    matrix `Vb' = e(V) * (`N' - `k') / (`N' - `k' - `kfe_b')
    local cr_joint_p = .
    local dmj
    if "`joint'" != "" {
        foreach v of local joint {
            local dmj `dmj' dm_`v'
        }
        quietly test `dmj'
        local cr_joint_p = r(p)
    }
    quietly summarize `y' if `touse'
    local ymean = r(mean)
    local j 0
    foreach v of local xs {
        local ++j
        local bb = `b'[1, `j']
        local sb = sqrt(`Vb'[`j', `j'])
        local sp = sqrt(`Vp'[`j', `j'])
        local pb = 2 * ttail(`Gb' - 1, abs(`bb' / `sb'))
        local pp = 2 * ttail(`Gp' - 1, abs(`bb' / `sp'))
        local wp = .
        if strpos(" `wild' ", " `v' ") {
            mata: st_matrix("__w", wcb_wald("dm_`y'", "`dmx'", "dm_`v'", "study", "`touse'", `reps', `seed'))
            local wp = __w[1, 2]
        }
        post `post' ("`model'") ("`v'") (`bb') (`sb') (`pb') (`wp') (`sp') (`pp') (`N') (`Gb') (`Gp') (`ymean')
        display as text "`model'  `v'" _col(40) as result %8.4f `bb' " (" %6.4f `sb' ")  p " %5.3f `pb' ///
            "  wild p " %5.3f `wp' "  prov p " %5.3f `pp'
    }
    if "`joint'" != "" {
        mata: st_matrix("__w", wcb_wald("dm_`y'", "`dmx'", "`dmj'", "study", "`touse'", `reps', `seed'))
        local q : word count `joint'
        post `post' ("`model'") ("joint: `q' terms = 0") (.) (.) (`cr_joint_p') (__w[1, 2]) (.) (.) (`N') (`Gb') (`Gp') (`ymean')
        display as text "`model'  joint `q' terms" _col(40) as result "CR p " %5.3f `cr_joint_p' "  wild p " %5.3f __w[1, 2]
    }
    if "`h0var'" != "" {
        * H0: b[h0var] = h0: the same bootstrap on y - h0 * x, with the null imposed
        tempvar yh
        quietly gen double `yh' = dm_`y' - `h0' * dm_`h0var' if `touse'
        mata: st_matrix("__w", wcb_wald("`yh'", "`dmx'", "dm_`h0var'", "study", "`touse'", `reps', `seed'))
        local jj : list posof "`h0var'" in xs
        local tb = (`b'[1, `jj'] - `h0') / sqrt(`Vb'[`jj', `jj'])
        post `post' ("`model'") ("H0: `h0var' = `: display %6.4f `h0''") (`h0') (.) (2 * ttail(`Gb' - 1, abs(`tb'))) ///
            (__w[1, 2]) (.) (.) (`N') (`Gb') (`Gp') (`ymean')
        display as text "`model'  H0 `h0var' = " %6.4f `h0' _col(40) as result "CR p " %5.3f 2 * ttail(`Gb' - 1, abs(`tb')) ///
            "  wild p " %5.3f __w[1, 2]
    }
    foreach v of local varlist {
        capture drop dm_`v'
    }
end

* figure style (as in 16_figures.do)
graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local ORANGE "235 104 52"
local INK    "11 11 11"
local INK2   "82 81 78"
local GRID   "230 229 225"
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
local ZERO yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid))
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG  region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)
local NOTE size(7.5pt) color("`INK2'") position(7)

*==============================================================================
* A. Sample, the change in the young gap, cell counts and minimum detectable effects
*==============================================================================
use "$SD/barometers.dta", clear
mn_sample
tab cg per

* the change in the young (19-24) gap that the decision rules refer to: mean of the
* barometer gaps (women minus men) before March 2018 and in 2024-26
preserve
keep if inrange(age, 19, 24)
collapse (mean) ideol, by(study tm per female)
reshape wide ideol, i(study tm per) j(female)
gen double g = ideol1 - ideol0
quietly summarize g if per == 0
local g0 = r(mean)
local nb0 = r(N)
quietly summarize g if per == 3
local g3 = r(mean)
local nb3 = r(N)
restore
local dG   = `g3' - `g0'
local half = `dG' / 2
display as result "young gap: before " %6.3f `g0' " (`nb0' barometers), 2024-26 " %6.3f `g3' ///
    " (`nb3'); change " %6.3f `dG' "; half " %6.3f `half'
tempname S
postfile `S' str60 item double value using "$SO/movers_summary.dta", replace
post `S' ("young gap 19-24, mean of barometer gaps, Jan 2000 - Feb 2018") (`g0')
post `S' ("barometers, Jan 2000 - Feb 2018") (`nb0')
post `S' ("young gap 19-24, mean of barometer gaps, Jan 2024 - Oct 2026") (`g3')
post `S' ("barometers, Jan 2024 - Oct 2026") (`nb3')
post `S' ("change in the young gap") (`dG')
post `S' ("half the change (decision-rule threshold)") (`half')

* cells and approximate minimum detectable effects (80% power, 5% two-sided): 2.8 x SD of
* left-right before 2018 x sqrt(sum of 1/n over the k x window and k x before cells);
* ignores clustering and the estimation of the reference change
quietly summarize ideol if per == 0
local sd0 = r(sd)
post `S' ("SD of left-right, ages 19-64, before window") (`sd0')
postclose `S'
preserve
use "$SO/movers_summary.dta", clear
export delimited using "$SO/movers_summary.csv", replace
restore
preserve
contract cg per female, freq(n)
reshape wide n, i(cg per) j(female)
rename (n0 n1) (n_men n_women)
bysort cg (per): gen double nm0 = n_men[1] if per[1] == 0
bysort cg (per): gen double nw0 = n_women[1] if per[1] == 0
gen double mde_gap   = 2.8 * `sd0' * sqrt(1 / n_men + 1 / n_women + 1 / nm0 + 1 / nw0) if inrange(cg, 1, 3) & per >= 1
gen double mde_men   = 2.8 * `sd0' * sqrt(1 / n_men + 1 / nm0) if inrange(cg, 1, 3) & per >= 1
gen double mde_women = 2.8 * `sd0' * sqrt(1 / n_women + 1 / nw0) if inrange(cg, 1, 3) & per >= 1
drop nm0 nw0
label variable mde_gap "Approximate minimum detectable beta, gap model (80% power)"
save "$SO/movers_cells.dta", replace
export delimited using "$SO/movers_cells.csv", replace
list, noobs sepby(cg)
restore

*==============================================================================
* B. Main estimates: theta_w and beta_kw (gap), beta_kw by sex
*==============================================================================
local TH f_a1 f_a2 f_a3
local BE
local BS
forvalues w = 1/3 {
    forvalues k = 1/3 {
        local BE `BE' f_k`k'_a`w'
        local BS `BS' k`k'_a`w'
    }
}
postfile MN str40 model str40 term double(b se p wild_p se_prov p_prov N G G_prov ymean) ///
    using "$SO/movers_newcomers.dta", replace
mn_fit ideol `TH' `BE' `BS' if cg <= 3, fe(fe_cs fe_as study) model("gap") post(MN) ///
    wild(`TH' `BE') joint(`BE') h0(`half') h0var(f_k3_a3) reps(`B') seed(`SEED')
mn_fit ideol `BS' if cg <= 3 & female == 0, fe(fe_c fe_a study) model("men") post(MN) ///
    wild(`BS') joint(`BS') reps(`B') seed(`SEED')
mn_fit ideol `BS' if cg <= 3 & female == 1, fe(fe_c fe_a study) model("women") post(MN) ///
    wild(`BS') joint(`BS') reps(`B') seed(`SEED')
postclose MN
preserve
use "$SO/movers_newcomers.dta", clear
gen double mde80 = 2.8 * se
gen double lo = b - invttail(G - 1, 0.025) * se
gen double hi = b + invttail(G - 1, 0.025) * se
save "$SO/movers_newcomers.dta", replace
export delimited using "$SO/movers_newcomers.csv", replace
list model term b se p wild_p p_prov mde80, noobs sepby(model) abbreviate(12)
restore

*==============================================================================
* C. Birth-year figure and Firebaugh decomposition
*==============================================================================
* C1. the gap's age profile from the before window (no female x period movement assumed)
preserve
keep if per == 0 & cg <= 3
forvalues a = 20/64 {
    gen byte fa`a' = female * (age == `a')
}
olsfe ideol fa20-fa64, fe(fe_cs fe_a study) cluster(study)
matrix H = e(b)
matrix HV = e(V)
restore
gen double hhat = 0
forvalues a = 20/64 {
    quietly replace hhat = H[1, colnumb(H, "fa`a'")] if age == `a'
}
* normalise to ages 19-24 (unweighted mean of the six ages = 0): the adjusted gap is the
* gap a cohort would show at ages 19-24
local hn = 0
forvalues a = 20/24 {
    local hn = `hn' + H[1, colnumb(H, "fa`a'")]
}
local hn = `hn' / 6
quietly replace hhat = hhat - `hn'
preserve
clear
set obs 46
gen byte age = 18 + _n
gen double h = 0
gen double h_se = 0
forvalues a = 20/64 {
    quietly replace h = H[1, colnumb(H, "fa`a'")] if age == `a'
    quietly replace h_se = sqrt(HV[colnumb(HV, "fa`a'"), colnumb(HV, "fa`a'")]) if age == `a'
}
gen double h_norm = h - `hn'
label variable h "Gap age profile (women minus men), relative to age 19, before window"
label variable h_norm "Same, normalised to mean zero over ages 19-24"
export delimited using "$SO/movers_age_profile.csv", replace
restore

* C2. age-adjusted gap by birth year and window
gen double ystar = ideol - female * hhat
preserve
keep if inrange(c, 1960, 2007)
collapse (mean) m = ystar (sd) s = ystar (count) n = ystar, by(c per female)
reshape wide m s n, i(c per) j(female)
gen double gap = m1 - m0
gen double gap_se = sqrt(s1^2 / n1 + s0^2 / n0)
gen double lo = gap - 1.96 * gap_se
gen double hi = gap + 1.96 * gap_se
rename (n0 n1) (n_men n_women)
drop m0 m1 s0 s1
gen byte cg = cond(c <= 1979, 0, cond(c <= 1989, 1, cond(c <= 1994, 2, cond(c <= 1999, 3, 4))))
label variable gap "Age-adjusted gap (women minus men), at ages 19-24 equivalent"
save "$SO/movers_cohort_gap.dta", replace
export delimited using "$SO/movers_cohort_gap.csv", replace

* C3. figure: before window and 2024-26 (cells with at least 50 men and 50 women)
gen byte ok = n_men >= 50 & n_women >= 50
quietly summarize hi if ok & inlist(per, 0, 3)
local yt = ceil((r(max) + 0.05) * 10) / 10
twoway (rarea lo hi c if per == 0 & ok, color("`BLUE'%22") lwidth(none)) ///
       (rarea lo hi c if per == 3 & ok, color("`ORANGE'%22") lwidth(none)) ///
       (connected gap c if per == 0 & ok, lcolor("`BLUE'") lwidth(1.1pt) msymbol(O) msize(2.6pt) mcolor("`BLUE'")) ///
       (connected gap c if per == 3 & ok, lcolor("`ORANGE'") lwidth(1.1pt) msymbol(O) msize(2.6pt) mcolor("`ORANGE'")), ///
       `ZERO' xline(1979.5 1989.5 1994.5 1999.5, lcolor("`INK2'") lwidth(0.5pt) lpattern(dash)) ///
       xscale(range(1959.5 2007.5) `AX') xlabel(1960(5)2005, labsize(9pt) labcolor("`INK2'") nogrid) ///
       yscale(`AX') ylabel(, labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       xtitle("Birth year", size(9.5pt) color("`INK'")) ///
       ytitle("Women minus men, left-right 1-10", size(9.5pt) color("`INK'")) ///
       text(`yt' 1984.5 "1980-89", size(7.5pt) color("`INK2'")) text(`yt' 1992 "1990-94", size(7.5pt) color("`INK2'")) ///
       text(`yt' 1997 "1995-99", size(7.5pt) color("`INK2'")) text(`yt' 2003.5 "2000-07", size(7.5pt) color("`INK2'")) ///
       legend(order(3 "Jan 2000 - Feb 2018" 4 "Jan 2024 - Oct 2026") rows(1) position(7) ring(0) size(8.5pt) `LEG') ///
       note("Source: CIS barometers (FID$BAR).", `NOTE') `GOPT' xsize(7.6) ysize(3.2)
graph export "$FIG/fig_movers_newcomers.png", width(2280) replace
capture graph close _all
restore

* C4. Firebaugh (1989) linear decomposition of the change in the 19-30 gap between the
* before window and 2024-26: within-cohort change b_T x change in mean date and cohort
* replacement b_C x change in mean birth year, each sex, then women minus men
tempname FB
postfile `FB' str60 item double(b se p) using "$SO/movers_firebaugh.dta", replace
preserve
keep if inrange(age, 19, 30) & inlist(per, 0, 3)
gen double T = year + (month - 0.5) / 12
gen double fT = female * T
gen double fC = female * c
gen byte post3 = per == 3
gen byte f_post3 = female * post3
foreach g in 0 1 {
    foreach p in 0 3 {
        quietly summarize T if female == `g' & per == `p'
        local T`p'_`g' = r(mean)
        quietly summarize c if female == `g' & per == `p'
        local C`p'_`g' = r(mean)
    }
    local dT_`g' = `T3_`g'' - `T0_`g''
    local dC_`g' = `C3_`g'' - `C0_`g''
}
regress ideol female post3 f_post3, vce(cluster study)
post `FB' ("actual change in the 19-30 gap (women minus men)") (_b[f_post3]) (_se[f_post3]) (2 * ttail(e(df_r), abs(_b[f_post3] / _se[f_post3])))
local actual = _b[f_post3]
regress ideol female T c fT fC, vce(cluster study)
lincom `=`dT_1' - `dT_0''*T + `dT_1'*fT
post `FB' ("within-cohort change (b_T x change in mean date)") (r(estimate)) (r(se)) (r(p))
local intra = r(estimate)
lincom `=`dC_1' - `dC_0''*c + `dC_1'*fC
post `FB' ("cohort replacement (b_C x change in mean birth year)") (r(estimate)) (r(se)) (r(p))
local repl = r(estimate)
post `FB' ("linear model total (within + replacement)") (`intra' + `repl') (.) (.)
post `FB' ("change in mean interview date, women / men (years)") (`dT_1') (`dT_0') (.)
post `FB' ("change in mean birth year, women / men") (`dC_1') (`dC_0') (.)
restore
postclose `FB'
preserve
use "$SO/movers_firebaugh.dta", clear
export delimited using "$SO/movers_firebaugh.csv", replace
list, noobs abbreviate(40)
restore

*==============================================================================
* D. Checks
*==============================================================================
postfile CK str48 model str40 term double(b se p wild_p se_prov p_prov N G G_prov ymean) ///
    using "$SO/movers_checks.dta", replace
* D0. the equation without the gamma_kw terms (no group x window terms for men)
mn_fit ideol `TH' `BE' if cg <= 3, fe(fe_cs fe_as study) model("D0 equation as written (no gamma_kw)") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
* D1. no movement of the gap before 2018: female x (2009 - Feb 2018) for the reference
*     cohorts and for 1980-89 (the only group observed in 2000-08), jointly zero
gen byte p09 = per == 0 & tm >= tm(2009m1)
gen byte f_p09 = female * p09
gen byte f_k1_p09 = female * (cg == 1) * p09
gen byte k1_p09 = (cg == 1) * p09
mn_fit ideol f_p09 f_k1_p09 k1_p09 `TH' `BE' `BS' if cg <= 3, fe(fe_cs fe_as study) model("D1 pre-trend terms added") post(CK) ///
    wild(f_p09 f_k1_p09 f_k2_a3 f_k3_a3) joint(f_p09 f_k1_p09) reps(`B') seed(`SEED')
* D2. cubic age profile of the gap instead of age dummies
gen double ag = (age - 40) / 10
gen double f_ag1 = female * ag
gen double f_ag2 = female * ag^2
gen double f_ag3 = female * ag^3
mn_fit ideol f_ag1 f_ag2 f_ag3 `TH' `BE' `BS' if cg <= 3, fe(fe_cs fe_a study) model("D2 cubic age profile") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
* D3. age profile of the gap estimated on 2000-08 only, then held fixed
preserve
keep if tm <= tm(2008m12) & cg <= 3
forvalues a = 20/64 {
    gen byte fa`a' = female * (age == `a')
}
olsfe ideol fa20-fa64, fe(fe_cs fe_a study) cluster(study)
matrix H08 = e(b)
restore
gen double h08 = 0
forvalues a = 20/64 {
    quietly replace h08 = H08[1, colnumb(H08, "fa`a'")] if age == `a'
}
gen double y08 = ideol - female * h08
mn_fit y08 `TH' `BE' `BS' if cg <= 3, fe(fe_cs fe_a study) model("D3 age profile from 2000-08") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
* D4. without university graduates
mn_fit ideol `TH' `BE' `BS' if cg <= 3 & univ == 0, fe(fe_cs fe_as study) model("D4 no university degree") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
* D5. urban and non-urban: FID4553 has no municipality size (A.2), so this uses FID4542
*     (barometers from 2009; the before window is then Jan 2009 - Feb 2018)
use "$DER/b2009/barometers.dta", clear
mn_sample
mn_fit ideol `TH' `BE' `BS' if cg <= 3, fe(fe_cs fe_as study) model("D5 FID4542, all") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
mn_fit ideol `TH' `BE' `BS' if cg <= 3 & urban == 1, fe(fe_cs fe_as study) model("D5 FID4542, municipality over 100,000") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
mn_fit ideol `TH' `BE' `BS' if cg <= 3 & urban == 0, fe(fe_cs fe_as study) model("D5 FID4542, municipality up to 100,000") post(CK) ///
    wild(f_k2_a3 f_k3_a3) reps(`B') seed(`SEED')
postclose CK
use "$SO/movers_checks.dta", clear
export delimited using "$SO/movers_checks.csv", replace
list model term b se p wild_p p_prov if strpos(term, "a3") | strpos(term, "p09") | strpos(term, "joint"), ///
    noobs sepby(model) abbreviate(12)

*==============================================================================
* E. Share of the change carried by people already adult at the break, and the decision
*    rules, applied to beta_{k3,w3} of the gap model:
*      period : beta_k3w3 < 0 with wild p < 0.05, and beta_k3w3 at least half the change
*               in the young gap (beta <= half, both negative)
*      cohort : wild p >= 0.05, and the wild test of H0: beta = half rejects at 5%
*      mixed  : anything else
*    Also beta_{k2,w3} (the sharper test of pure teen imprinting, which predicts zero), and,
*    as a description outside the decision rule, each group's own change in the gap
*    (theta_w + beta_kw), from the gap model re-estimated without the bootstrap.
*    Output: $SO/movers_decision.csv
*==============================================================================
use "$SO/movers_summary.dta", clear
quietly summarize value if item == "change in the young gap"
local dG = r(mean)
quietly summarize value if item == "half the change (decision-rule threshold)"
local half = r(mean)
use "$SO/movers_newcomers.dta", clear
keep if model == "gap"
foreach t in f_k3_a3 f_k2_a3 {
    foreach s in b se wild_p lo hi {
        quietly summarize `s' if term == "`t'"
        local `s'_`t' = r(mean)
    }
}
quietly summarize wild_p if strpos(term, "H0: f_k3_a3")
local wh0 = r(mean)
quietly summarize p if strpos(term, "H0: f_k3_a3")
local ch0 = r(mean)
local rule "mixed"
if `b_f_k3_a3' < 0 & `wild_p_f_k3_a3' < 0.05 & `b_f_k3_a3' <= `half' local rule "period"
if `wild_p_f_k3_a3' >= 0.05 & `wh0' < 0.05 local rule "cohort"
tempname D
postfile `D' str72 item double(b se p) str8 rule using "$SO/movers_decision.dta", replace
post `D' ("change in the young gap (before window to 2024-26)") (`dG') (.) (.) ("")
post `D' ("half the change (threshold)") (`half') (.) (.) ("")
post `D' ("beta k3 (born 1995-99) x w3 (2024-26), gap model") (`b_f_k3_a3') (`se_f_k3_a3') (`wild_p_f_k3_a3') ("")
post `D' ("  H0: beta = half the change: cluster p (wild p in column b)") (`wh0') (.) (`ch0') ("")
post `D' ("  share of the change: beta / change") (`b_f_k3_a3' / `dG') (.) (.) ("")
post `D' ("  share, 95% interval, low end") (`hi_f_k3_a3' / `dG') (.) (.) ("")
post `D' ("  share, 95% interval, high end") (`lo_f_k3_a3' / `dG') (.) (.) ("")
post `D' ("decision rule (design report, Section 4.4)") (.) (.) (.) ("`rule'")
post `D' ("beta k2 (born 1990-94) x w3, gap model (pure imprinting: 0)") (`b_f_k2_a3') (`se_f_k2_a3') (`wild_p_f_k2_a3') ("")
post `D' ("  share of the change: beta / change") (`b_f_k2_a3' / `dG') (.) (.) ("")
* each group's own change in the gap, theta_w + beta_kw (descriptive)
use "$SD/barometers.dta", clear
mn_sample
local TH f_a1 f_a2 f_a3
local BE
local BS
forvalues w = 1/3 {
    forvalues k = 1/3 {
        local BE `BE' f_k`k'_a`w'
        local BS `BS' k`k'_a`w'
    }
}
olsfe ideol `TH' `BE' `BS' if cg <= 3, fe(fe_cs fe_as study) cluster(study)
forvalues k = 1/3 {
    forvalues w = 1/3 {
        quietly lincom f_a`w' + f_k`k'_a`w'
        post `D' ("own gap change, group k`k', window w`w' (theta + beta; descriptive)") (r(estimate)) (r(se)) (r(p)) ("")
    }
}
forvalues w = 1/3 {
    quietly lincom f_a`w'
    post `D' ("own gap change, reference 1940-79, window w`w' (theta)") (r(estimate)) (r(se)) (r(p)) ("")
}
postclose `D'
use "$SO/movers_decision.dta", clear
export delimited using "$SO/movers_decision.csv", replace
list, noobs abbreviate(72)
