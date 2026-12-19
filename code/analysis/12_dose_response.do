*==============================================================================
* 12_dose_response.do -- does the marginal effect of exposure decline with exposure?
*
* Dose response with saturation: G(E) = -K * phi(E) with
* phi(E) = u*E / (1 + u*E): the gap responds to exposure at a decreasing rate and
* saturates. Four tests, all with the fixed effects of 10_main:
*  (a) reduced-form dose response: Female x C_p x 1{W_c in 1-2, 3-4, 5-6}, with the
*      unexposed cohorts (W_c = 0) as the base (ages 19-30)
*  (b) piecewise-linear 2SLS. Two segments (knot at E = 4, about the median among exposed
*      cohorts) in both samples; three segments ([0,2], [2,5], [5,max]) in the 19-30
*      sample only. Instruments: Female x C_p x W-bin indicators. In the 19-24 sample all
*      cohorts have W >= 1, so the three bins sum to Female x C_p (absorbed by the
*      province x sex effects) and only two bin contrasts are available.
*  (c) quadratic 2SLS: Female x E and Female x E^2/10, instruments Female x C_p x W,
*      Female x C_p x W^2/6, Female x C_p^2 x W^2/6 (one over-identifying restriction);
*      marginal effects dG/dE at E = 1, 4, 8, 12
*  (d) the theory's functional form: regressor Female x E/(1+u*E) for a grid of u
*      (u = 0 is linear), instruments Female x C_p x W and Female x C_p x W^2/6; the
*      over-identification test (Hansen J, cluster-robust) asks which curvature the two
*      instruments agree on. Coefficient beta on E/(1+uE) implies saturation level
*      K = -beta/u. For each u, beta is also tested against the whole-gap benchmark
*      beta*(u) = gap * (1 + u*Ebar) / Ebar, the value at which exposure with curvature u
*      would produce the whole in-sample gap at the mean exposure (gap and Ebar computed
*      before singleton drops).
* Implementation: within each sample the fixed effects are partialled out once for all
* variables (same singleton drops and k_fe as ivfem/olsfe), then ivdm/olsdm estimate.
* Output: $SO/dose_results.csv; $SO/dose_curve.csv (implied G(E) - G(0) with SEs on a grid
*         of E for the two splines, the quadratic and the linear model, for the figure)
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30) & cohort_modal <= 2003   // no cohorts whose teen years all fall after 2016
local FE fe_pc fe_pf fe_cf fe_py fe_sf
* endogenous regressors
gen double D_t1 = female * min(E_modal, 4)
gen double D_t2 = female * max(E_modal - 4, 0)
gen double D_s1 = female * min(E_modal, 2)
gen double D_s2 = female * max(min(E_modal, 5) - 2, 0)
gen double D_s3 = female * max(E_modal - 5, 0)
gen double D_q2 = female * E_modal^2 / 10
local ulist 0 0.1 0.25 0.5 1 2 5
local j 0
foreach u of local ulist {
    local ++j
    gen double X`j' = female * E_modal / (1 + `u' * E_modal)
}
* instruments
gen double Zb12 = female * Cz * inrange(W_modal, 1, 2)
gen double Zb34 = female * Cz * inrange(W_modal, 3, 4)
gen double Zb56 = female * Cz * inrange(W_modal, 5, 6)
gen double Zq1  = female * Cz * W_modal
gen double Zq2  = female * Cz * W_modal^2 / 6
gen double Zq3  = female * Cz^2 * W_modal^2 / 6
summarize E_modal if W_modal > 0, detail

* implied exposure-gap curve G(E) - G(0) and its SE from the last estimates, on a grid of E
capture program drop dose_curve
program define dose_curve
    syntax, handle(string) sample(string) spec(string) model(string)
    forvalues i = 0/30 {
        local E = `i' / 2
        if "`model'" == "spline"    local w "`=min(`E', 2)' `=max(min(`E', 5) - 2, 0)' `=max(`E' - 5, 0)'"
        if "`model'" == "spline2"   local w "`=min(`E', 4)' `=max(`E' - 4, 0)'"
        if "`model'" == "quadratic" local w "`E' `=`E'^2 / 10'"
        if "`model'" == "linear"    local w "`E'"
        if "`model'" == "spline"    local t "D_s1 D_s2 D_s3"
        if "`model'" == "spline2"   local t "D_t1 D_t2"
        if "`model'" == "quadratic" local t "D_modal D_q2"
        if "`model'" == "linear"    local t "X1"
        local expr
        local k 0
        foreach c of local w {
            local ++k
            if `c' != 0 {
                local term : word `k' of `t'
                local expr = cond("`expr'" == "", "`c'*`term'", "`expr' + `c'*`term'")
            }
        }
        if "`expr'" == "" {
            post `handle' ("`sample'") ("`spec'") ("`model'") (`E') (0) (0)
        }
        else {
            quietly lincom `expr'
            post `handle' ("`sample'") ("`spec'") ("`model'") (`E') (r(estimate)) (r(se))
        }
    }
end

tempname R K
postfile `K' str6 sample str6 spec str10 model E G se using "$SO/dose_curve.dta", replace
postfile `R' str6 sample str6 spec str10 test str14 term b se p N str80 note using "$SO/dose_results.dta", replace
foreach smp in pre pool {
    if "`smp'" == "pre"  local cond "source == 1"
    if "`smp'" == "pool" local cond "inlist(source, 1, 2)"
    foreach spec in ext main {
        if "`spec'" == "main" local s2 "inrange(age, 19, 24) & W_modal > 0"
        if "`spec'" == "ext"  local s2 "inrange(age, 19, 30)"
        tempvar touse
        quietly gen byte `touse' = (`cond') & (`s2') & !missing(ideol, E_modal, Cz, W_modal, prov)
        foreach f of local FE {
            quietly replace `touse' = 0 if missing(`f')
        }
        quietly summarize ideol if `touse' & female == 1
        local mf = r(mean)
        quietly summarize ideol if `touse' & female == 0
        local gap = `mf' - r(mean)
        quietly summarize E_modal if `touse'
        local Eb = r(mean)
        drop_singletons `touse', fe(`FE')
        count_kfe, fe(`FE') touse(`touse') cluster(prov)
        local kfe = r(kfe)
        local vars ideol D_t1 D_t2 D_modal D_q2 X1 X2 X3 X4 X5 X6 X7 Zb12 Zb34 Zq1 Zq2 Zq3
        if "`spec'" == "ext" local vars `vars' D_s1 D_s2 D_s3 Zb56
        quietly count if `touse'
        display as text _n "== `smp' `spec': N = " r(N) ", k_fe = `kfe'; partialling out `: word count `vars'' variables"
        demean `vars', fe(`FE') touse(`touse') prefix(dm_)

        * (a) reduced-form dose response by teen years in the window (ages 19-30, base W = 0)
        if "`spec'" == "ext" {
            olsdm dm_ideol dm_Zb12 dm_Zb34 dm_Zb56, touse(`touse') cluster(prov) kfe(`kfe')
            foreach t in Zb12 Zb34 Zb56 {
                post `R' ("`smp'") ("ext") ("rf_bins") ("`t'") (_b[`t']) (_se[`t']) (2 * ttail(e(df_r), abs(_b[`t'] / _se[`t']))) (e(N)) ("")
            }
            quietly test Zb12 = Zb34 = Zb56
            post `R' ("`smp'") ("ext") ("rf_bins") ("equal") (.) (.) (r(p)) (e(N)) ("H0: equal effects of 1-2, 3-4, 5-6 teen years")
            quietly test Zb12 Zb34 Zb56
            post `R' ("`smp'") ("ext") ("rf_bins") ("all_zero") (.) (.) (r(p)) (e(N)) ("H0: all three zero")
        }

        * (b1) two segments, knot at E = 4
        local zb = cond("`spec'" == "main", "dm_Zb12 dm_Zb34", "dm_Zb12 dm_Zb34 dm_Zb56")
        ivdm dm_ideol, endog(dm_D_t1 dm_D_t2) instr(`zb') touse(`touse') cluster(prov) kfe(`kfe')
        local Fs "`e(firstF)'"
        local op = e(overid_p)
        foreach t in D_t1 D_t2 {
            post `R' ("`smp'") ("`spec'") ("spline2") ("`t'") (_b[`t']) (_se[`t']) (2 * ttail(e(df_r), abs(_b[`t'] / _se[`t']))) (e(N)) ("first-stage F: `Fs'; overid p = `: display %5.3f `op''")
        }
        quietly lincom D_t2 - D_t1
        post `R' ("`smp'") ("`spec'") ("spline2") ("t2_minus_t1") (r(estimate)) (r(se)) (r(p)) (e(N)) ("H0: same slope below and above E = 4")
        dose_curve, handle(`K') sample(`smp') spec(`spec') model(spline2)

        * (b2) three segments (19-30 only)
        if "`spec'" == "ext" {
            ivdm dm_ideol, endog(dm_D_s1 dm_D_s2 dm_D_s3) instr(dm_Zb12 dm_Zb34 dm_Zb56) touse(`touse') cluster(prov) kfe(`kfe')
            local Fs "`e(firstF)'"
            foreach t in D_s1 D_s2 D_s3 {
                post `R' ("`smp'") ("`spec'") ("spline") ("`t'") (_b[`t']) (_se[`t']) (2 * ttail(e(df_r), abs(_b[`t'] / _se[`t']))) (e(N)) ("first-stage F: `Fs'")
            }
            quietly test D_s1 = D_s2 = D_s3
            post `R' ("`smp'") ("`spec'") ("spline") ("equal") (.) (.) (r(p)) (e(N)) ("H0: same slope on all segments (linear)")
            quietly lincom D_s2 - D_s1
            post `R' ("`smp'") ("`spec'") ("spline") ("s2_minus_s1") (r(estimate)) (r(se)) (r(p)) (e(N)) ("")
            quietly lincom D_s3 - D_s2
            post `R' ("`smp'") ("`spec'") ("spline") ("s3_minus_s2") (r(estimate)) (r(se)) (r(p)) (e(N)) ("")
            dose_curve, handle(`K') sample(`smp') spec(`spec') model(spline)
        }

        * (c) quadratic 2SLS
        ivdm dm_ideol, endog(dm_D_modal dm_D_q2) instr(dm_Zq1 dm_Zq2 dm_Zq3) touse(`touse') cluster(prov) kfe(`kfe')
        local Fs "`e(firstF)'"
        local op = e(overid_p)
        foreach t in D_modal D_q2 {
            post `R' ("`smp'") ("`spec'") ("quadratic") ("`t'") (_b[`t']) (_se[`t']) (2 * ttail(e(df_r), abs(_b[`t'] / _se[`t']))) (e(N)) ("first-stage F: `Fs'; overid p = `: display %5.3f `op''")
        }
        foreach E0 in 1 4 8 12 {
            quietly lincom D_modal + (2 * `E0' / 10) * D_q2
            post `R' ("`smp'") ("`spec'") ("quadratic") ("ME_at_E`E0'") (r(estimate)) (r(se)) (r(p)) (e(N)) ("marginal effect dG/dE at E = `E0'")
        }
        dose_curve, handle(`K') sample(`smp') spec(`spec') model(quadratic)

        * (d) the theory's functional form, profiled over u
        * in-sample gap and mean exposure behind the whole-gap benchmark (for the figures)
        post `R' ("`smp'") ("`spec'") ("bench") ("gap") (`gap') (.) (.) (.) ("women minus men, before singleton drops")
        post `R' ("`smp'") ("`spec'") ("bench") ("Ebar") (`Eb') (.) (.) (.) ("mean exposure E, before singleton drops")
        local j 0
        foreach u of local ulist {
            local ++j
            ivdm dm_ideol, endog(dm_X`j') instr(dm_Zq1 dm_Zq2) touse(`touse') cluster(prov) kfe(`kfe')
            post `R' ("`smp'") ("`spec'") ("theory_u") ("u=`u'") (_b[X`j']) (_se[X`j']) (2 * ttail(e(df_r), abs(_b[X`j'] / _se[X`j']))) (e(N)) ("overid p = `: display %5.3f e(overid_p)'; J = `: display %6.3f e(overid_J)'; first-stage F: `e(firstF)'")
            post `R' ("`smp'") ("`spec'") ("theory_J") ("u=`u'") (e(overid_J)) (.) (e(overid_p)) (e(N)) ("Hansen J (cluster-robust), 1 df")
            * implied effect on the gap at the mean exposure: beta * Ebar / (1 + u * Ebar)
            local sc = `Eb' / (1 + `u' * `Eb')
            post `R' ("`smp'") ("`spec'") ("atmean_u") ("u=`u'") (_b[X`j'] * `sc') (_se[X`j'] * `sc') (2 * ttail(e(df_r), abs(_b[X`j'] / _se[X`j']))) (e(N)) ("effect at mean E = beta*Ebar/(1+u*Ebar)")
            if `j' == 1 dose_curve, handle(`K') sample(`smp') spec(`spec') model(linear)
            local bb = `gap' * (1 + `u' * `Eb') / `Eb'
            quietly test X`j' = `bb'
            post `R' ("`smp'") ("`spec'") ("bench_u") ("u=`u'") (`bb') (.) (r(p)) (e(N)) ("H0: beta = gap*(1+u*Ebar)/Ebar; gap = `: display %6.4f `gap''; Ebar = `: display %6.4f `Eb''")
        }
        drop dm_*
        drop `touse'
    }
}
postclose `R'
postclose `K'
use "$SO/dose_curve.dta", clear
export delimited using "$SO/dose_curve.csv", replace
use "$SO/dose_results.dta", clear
export delimited using "$SO/dose_results.csv", replace
list, noobs abbreviate(12) separator(0)
