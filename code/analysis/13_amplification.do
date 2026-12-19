*==============================================================================
* 13_amplification.do -- monthly barometers: who moved the young gender gap, and when?
*
* A. Eight pre-election surveys (CIS weights):
*    (1) the young (19-24) women-minus-men gap in each survey, at its mean interview date;
*    (2) slopes of the young (19-24) on the older (35-64) mean of the same sex across the
*        eight surveys, in levels and in survey-to-survey changes, with province-level
*        Bayesian-bootstrap 90% intervals (500 draws), as in the earlier pre-election report.
* B. Monthly barometers (unweighted): for each barometer the mean left-right placement of
*    men and women aged 19-24 (young) and 35-64 (older). Then
*    (3) slopes of young on older means of the same sex across barometers, in levels and in
*        changes between consecutive barometers (with a telephone-mode dummy);
*    (4) split-sample IV: each barometer's 35-64 group is split at random into two halves;
*        the young mean is regressed on half A's mean instrumented by half B's. The halves'
*        sampling errors are independent, so this removes the attenuation from sampling
*        noise in the older mean;
*    (5) window means around the 2018 events (8 March feminist strike, June change of
*        government, December Vox breakthrough in Andalusia) and the April 2020 switch to
*        telephone;
*    (6) the noise in a single barometer's young gap.
* Output: $SO/amplification_results.csv, $SO/amplification_barometers.csv/.dta,
*         $SO/windows.csv/.dta, $SO/preelection_gaps.csv/.dta
* The figures are drawn in 16_figures.do.
*==============================================================================
tempname A
postfile `A' str64 name b se p N lo hi using "$SO/amplification_results.dta", replace

*------------------------------------------------------------------ A. pre-election surveys
use "$SD/preelection.dta", clear
keep if inrange(age, 19, 24) & !missing(ideol)
gen double tdate = year + (month - 1 + (day - 0.5) / 31) / 12
bysort study: egen double tdate_m = mean(tdate)
bysort study female: gen long n = _N
collapse (mean) ideol (first) tdate_m n [aw = weight], by(study female)
reshape wide ideol n, i(study tdate_m) j(female)
gen double gap = ideol1 - ideol0
rename (ideol0 ideol1 n0 n1 tdate_m) (men women n_men n_women tdate)
gen int year = floor(tdate)
gen byte month = floor((tdate - year) * 12) + 1
label variable year "Year of the mean interview date"
label variable month "Month of the mean interview date"
label variable gap "Women minus men, ages 19-24, weighted"
label variable tdate "Mean interview date (decimal year)"
order study year month tdate men women gap n_men n_women
save "$SO/preelection_gaps.dta", replace
export delimited using "$SO/preelection_gaps.csv", replace
list, noobs

capture program drop preamp_slopes
program define preamp_slopes, rclass
    * slopes of the young (agegrp 1) on the older (agegrp 2) mean across surveys, by sex
    args w
    preserve
    quietly collapse (mean) ideol [aw = `w'], by(study female agegrp)
    quietly reshape wide ideol, i(study female) j(agegrp)
    sort female study
    quietly by female: gen double dy = ideol1 - ideol1[_n - 1]
    quietly by female: gen double dx = ideol2 - ideol2[_n - 1]
    foreach g in 0 1 {
        quietly regress ideol1 ideol2 if female == `g'
        return scalar lev`g' = _b[ideol2]
        quietly regress dy dx if female == `g', noconstant
        return scalar chg`g' = _b[dx]
    }
    restore
end

use "$SD/preelection.dta", clear
keep if !missing(ideol)
gen byte agegrp = cond(inrange(age, 19, 24), 1, cond(inrange(age, 35, 64), 2, .))
keep if !missing(agegrp)
keep study female agegrp prov weight ideol
preamp_slopes weight
foreach s in lev0 lev1 chg0 chg1 {
    local pt_`s' = r(`s')
}
egen int pid = group(prov)
sort pid, stable
gen double pw = .
gen double w2 = .
tempname B
tempfile bootf
postfile `B' double(lev0 lev1 chg0 chg1) using `bootf', replace
set seed 7
forvalues r = 1/500 {
    quietly by pid: replace pw = rexponential(1) if _n == 1
    quietly by pid: replace pw = pw[1]
    quietly replace w2 = weight * pw
    preamp_slopes w2
    post `B' (r(lev0)) (r(lev1)) (r(chg0)) (r(chg1))
}
postclose `B'
preserve
use `bootf', clear
foreach s in lev0 lev1 chg0 chg1 {
    _pctile `s', p(5 95)
    local lo_`s' = r(r1)
    local hi_`s' = r(r2)
}
restore
foreach g in 0 1 {
    local lab = cond(`g' == 0, "men", "women")
    post `A' ("`lab': eight pre-election surveys, levels") (`pt_lev`g'') (.) (.) (8) (`lo_lev`g'') (`hi_lev`g'')
    post `A' ("`lab': eight pre-election surveys, changes") (`pt_chg`g'') (.) (.) (7) (`lo_chg`g'') (`hi_chg`g'')
}

*------------------------------------------------------------------ B. barometers
use "$SD/barometers.dta", clear
keep if !missing(ideol)
gen byte agegrp = cond(inrange(age, 19, 24), 1, cond(inrange(age, 35, 64), 2, .))
keep if !missing(agegrp)
set seed 20261125
gen double _u = runiform()
bysort study female agegrp (_u): gen byte half = 1 + (_n > _N / 2)
gen double ideol_a = ideol if agegrp == 2 & half == 1
gen double ideol_b = ideol if agegrp == 2 & half == 2
collapse (mean) ideol ideol_a ideol_b (sd) sd = ideol (count) n = ideol, by(study yyyymm year month mode female agegrp)
reshape wide ideol ideol_a ideol_b n sd, i(study yyyymm year month mode female) j(agegrp)
drop ideol_a1 ideol_b1 sd2
reshape wide ideol1 ideol2 ideol_a2 ideol_b2 n1 n2 sd1, i(study yyyymm year month mode) j(female)
rename (ideol10 ideol11 ideol20 ideol21 n10 n11 n20 n21 sd10 sd11) (ym yw om ow n_ym n_yw n_om n_ow sd_ym sd_yw)
rename (ideol_a20 ideol_a21 ideol_b20 ideol_b21) (om_a ow_a om_b ow_b)
label variable ym "Mean left-right, men 19-24"
label variable yw "Mean left-right, women 19-24"
label variable om "Mean left-right, men 35-64"
label variable ow "Mean left-right, women 35-64"
gen int tm = ym(year, month)
format tm %tm
sort tm
gen byte cati = mode == "CATI"
gen double gap_young = yw - ym
gen double gap_old = ow - om
gen double ddd = gap_young - gap_old
gen double rel_m = ym - om
gen double rel_w = yw - ow
gen double se_gap = sqrt(sd_yw^2 / n_yw + sd_ym^2 / n_ym)
label variable gap_young "Young (19-24) gap, women minus men"
label variable ddd "Young gap minus older (35-64) gap"
label variable rel_m "Young men minus older men"
label variable rel_w "Young women minus older women"
label variable se_gap "Sampling SE of the barometer's young gap"
gen long t = _n
tsset t

foreach g in m w {
    local lab = cond("`g'" == "m", "men", "women")
    regress y`g' o`g', vce(robust)
    post `A' ("`lab': young on older, levels") (_b[o`g']) (_se[o`g']) (2 * ttail(e(df_r), abs(_b[o`g'] / _se[o`g']))) (e(N)) (.) (.)
    newey y`g' o`g', lag(6)
    post `A' ("`lab': levels, Newey-West (6 lags)") (_b[o`g']) (_se[o`g']) (2 * ttail(e(df_r), abs(_b[o`g'] / _se[o`g']))) (e(N)) (.) (.)
    regress y`g' o`g' cati, vce(robust)
    post `A' ("`lab': levels + telephone dummy") (_b[o`g']) (_se[o`g']) (2 * ttail(e(df_r), abs(_b[o`g'] / _se[o`g']))) (e(N)) (.) (.)
    regress D.y`g' D.o`g' if cati == L.cati, vce(robust)
    post `A' ("`lab': changes between barometers") (_b[D.o`g']) (_se[D.o`g']) (2 * ttail(e(df_r), abs(_b[D.o`g'] / _se[D.o`g']))) (e(N)) (.) (.)
    * test slope = 1
    quietly regress y`g' o`g' cati, vce(robust)
    quietly test o`g' = 1
    post `A' ("`lab': levels + telephone, H0 slope = 1") (.) (.) (r(p)) (e(N)) (.) (.)
    * split-sample IV (corrects attenuation from sampling noise in the older mean)
    ivregress 2sls y`g' (o`g'_a = o`g'_b), vce(robust)
    post `A' ("`lab': split-sample IV, levels") (_b[o`g'_a]) (_se[o`g'_a]) (2 * normal(-abs(_b[o`g'_a] / _se[o`g'_a]))) (e(N)) (.) (.)
    ivregress 2sls y`g' cati (o`g'_a = o`g'_b), vce(robust)
    post `A' ("`lab': split-sample IV, levels + telephone") (_b[o`g'_a]) (_se[o`g'_a]) (2 * normal(-abs(_b[o`g'_a] / _se[o`g'_a]))) (e(N)) (.) (.)
    quietly test o`g'_a = 1
    post `A' ("`lab': split-sample IV + telephone, H0 slope = 1") (.) (.) (r(p)) (e(N)) (.) (.)
    ivregress 2sls D.y`g' (D.o`g'_a = D.o`g'_b) if cati == L.cati, vce(robust)
    post `A' ("`lab': split-sample IV, changes") (_b[D.o`g'_a]) (_se[D.o`g'_a]) (2 * normal(-abs(_b[D.o`g'_a] / _se[D.o`g'_a]))) (e(N)) (.) (.)
    * reliability of the older mean: share of its variance that is not sampling noise
    quietly correlate o`g'_a o`g'_b
    post `A' ("`lab': corr of the two half-sample older means") (r(rho)) (.) (.) (r(N)) (.) (.)
    * OLS fit in levels, for the figure
    quietly regress y`g' o`g'
    post `A' ("`lab': OLS intercept, levels") (_b[_cons]) (.) (.) (e(N)) (.) (.)
}

* noise in one barometer's young gap
quietly summarize se_gap
post `A' ("barometers: mean SE of one barometer's young gap") (r(mean)) (.) (.) (r(N)) (.) (.)
gen double n_young = (n_ym + n_yw) / 2
quietly summarize n_young
post `A' ("barometers: mean young respondents per sex") (r(mean)) (.) (.) (r(N)) (.) (.)
gen double n_older = (n_om + n_ow) / 2
quietly summarize n_older
post `A' ("barometers: mean older (35-64) respondents per sex") (r(mean)) (.) (.) (r(N)) (.) (.)

*------------------------------------------------------------------ windows (Table 13)
gen byte win = .
* FID4553 run: window 0 adds the barometers of Jan 2000 - Dec 2008
replace win = 0 if inrange(tm, tm(2000m1), tm(2008m12))
replace win = 1 if inrange(tm, tm(2009m1), tm(2015m12))
replace win = 2 if inrange(tm, tm(2016m1), tm(2018m2))
replace win = 3 if inrange(tm, tm(2018m3), tm(2018m5))
replace win = 4 if inrange(tm, tm(2018m6), tm(2018m11))
replace win = 5 if inrange(tm, tm(2018m12), tm(2020m3))
replace win = 6 if inrange(tm, tm(2020m4), tm(2023m12))
replace win = 7 if inrange(tm, tm(2024m1), tm(2026m10))
label define win 0 "Jan 2000 - Dec 2008" 1 "Jan 2009 - Dec 2015" 2 "Jan 2016 - Feb 2018" 3 "Mar - May 2018" 4 "Jun - Nov 2018" ///
    5 "Dec 2018 - Mar 2020" 6 "Apr 2020 - Dec 2023" 7 "Jan 2024 - Oct 2026", replace
label values win win
tempname W
postfile `W' byte win str24 window int nbar double(ym yw om ow gap gap_se rel_m rel_m_se rel_w rel_w_se ddd ddd_se) ///
    using "$SO/windows.dta", replace
local W0 = cond($BAR0 < 2009, 0, 1)
forvalues k = `W0'/7 {
    foreach v in ym yw om ow {
        quietly summarize `v' if win == `k'
        local m_`v' = r(mean)
        local nb = r(N)
    }
    foreach v in gap_young rel_m rel_w ddd {
        quietly regress `v' if win == `k', vce(robust)
        local b_`v' = _b[_cons]
        local s_`v' = _se[_cons]
    }
    post `W' (`k') ("`: label win `k''") (`nb') (`m_ym') (`m_yw') (`m_om') (`m_ow') (`b_gap_young') (`s_gap_young') ///
        (`b_rel_m') (`s_rel_m') (`b_rel_w') (`s_rel_w') (`b_ddd') (`s_ddd')
}
postclose `W'
* change in the young gap from Jun-Nov 2018 to Dec 2018 - Mar 2020
quietly regress gap_young ibn.win, noconstant vce(robust)
lincom 5.win - 4.win
post `A' ("young gap: Dec 2018-Mar 2020 minus Jun-Nov 2018") (r(estimate)) (r(se)) (r(p)) (e(N)) (.) (.)
postclose `A'

* 3-barometer moving averages (for the figures)
tssmooth ma ma_young = gap_young, window(1 1 1)
tssmooth ma ma_ddd = ddd, window(1 1 1)
label variable ma_young "Young gap, 3-barometer moving average"
label variable ma_ddd "Young gap minus older gap, 3-barometer moving average"
save "$SO/amplification_barometers.dta", replace
export delimited study yyyymm year month mode ym yw om ow om_a om_b ow_a ow_b n_ym n_yw n_om n_ow sd_ym sd_yw ///
    gap_young gap_old ddd rel_m rel_w se_gap ma_young ma_ddd win using "$SO/amplification_barometers.csv", replace nolabel

use "$SO/windows.dta", clear
export delimited using "$SO/windows.csv", replace
list, noobs abbreviate(12)
use "$SO/amplification_results.dta", clear
export delimited using "$SO/amplification_results.csv", replace
list, noobs abbreviate(40)
