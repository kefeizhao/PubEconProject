*==============================================================================
* 16_figures.do -- figures drawn by Stata from the result files of steps 11-15.
* Output ($FIG = results/<run>/figures):
*   slide_gap.png        young (19-24) gender gap: barometers and pre-election surveys
*   slide_event.png      cohort-by-cohort reduced form, pre-election vs pooled
*   slide_dose.png       exposure-gap curve and the theory's curvature profile
*   slide_who_moved.png  young minus older of the same sex, by window
*   fig_barometers_gap.png  report version of slide_gap (adds the young-minus-older gap)
*   fig_barometers_amp.png  young on older means of the same sex, by barometer
*   fig_dose_rf_segments.png  reduced form by teen years; slopes by exposure segment
* Intervals are 95%, t(49) (50 province clusters) for the estimates of steps 11-12.
* Figures are drawn at 7.6 inches wide (their size on a 16:9 slide or a report page);
* text sizes are in points.
*==============================================================================
graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local ORANGE "235 104 52"
local AQUA   "27 175 122"
local GOLD   "212 160 23"
local INK    "11 11 11"
local INK2   "82 81 78"
local BASE   "140 139 134"
local GRID   "230 229 225"
local T49 = invttail(49, 0.025)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GOPTP graphregion(color(white) margin(1 6 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
local ZERO yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid))
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG  region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)
local NOTE size(7.5pt) color("`INK2'") position(7)
local SRC_GAP "Source: CIS barometers (FID$BAR); CIS pre-election surveys."
local SRC_EST "Source: CIS pre-election surveys and barometers (FID$BAR); CNMC; INE."
local SRC_BAR "Source: CIS barometers (FID$BAR)."
* axis ranges that depend on the barometer extract (FID4542 from 2009, FID4553 from 2000)
local GX0 = cond($BAR0 < 2009, 1999.8, 2007.8)
local GXL = cond($BAR0 < 2009, 2000, 2008)
local EX0 = $ES0 - 0.5
local EXL = $ES0 + mod($ES0, 2)
local DOWN = uchar(8722)   // minus sign

*==============================================================================
* 1. Young gender gap by barometer (slide_gap, fig_barometers_gap)
*==============================================================================
use "$SO/amplification_barometers.dta", clear
gen double tt = year + (month - 0.5) / 12
keep tt gap_young ma_young ma_ddd ym yw om ow cati
quietly count if !missing(gap_young)
local nbar = r(N)
append using "$SO/preelection_gaps.dta", keep(tdate gap)
rename (tdate gap) (tpre gap_pre)
quietly count if !missing(gap_pre)
local npre = r(N)
local N = _N
set obs `=`N' + 2'
gen double bx = cond(_n == `N' + 1, 2020 + 3 / 12, cond(_n == `N' + 2, 2026.95, .))
gen double blo = -1.75 if !missing(bx)
gen double bhi = 0.7 if !missing(bx)
tempfile gapdat
save `gapdat'

local EV `=2018 + 2.5 / 12' `=2018 + 5.5 / 12' `=2018 + 11.5 / 12'
local GAPAX xline(`EV', lcolor("`INK2'") lwidth(0.6pt) lpattern(dash)) `ZERO' ///
       xscale(range(`GX0' 2026.95) `AX') xlabel(`GXL'(2)2026, labsize(9pt) labcolor("`INK2'") nogrid) xtitle("") ///
       yscale(range(-1.75 0.7) `AX') ylabel(-1.5(0.5)0.5, labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD')
twoway (rarea blo bhi bx, fcolor("`BASE'%14") lwidth(none)) ///
       (scatter gap_young tt, msymbol(O) msize(2pt) mcolor("`BASE'%55") mlwidth(none)) ///
       (line ma_young tt, sort lcolor("`BLUE'") lwidth(1.3pt)) ///
       (scatter gap_pre tpre, msymbol(D) msize(4.5pt) mcolor("`INK'") mlcolor(white) mlwidth(0.6pt)), `GAPAX' ///
       text(0.58 2020.45 "telephone from Apr 2020", size(8.5pt) color("`INK2'") placement(e)) ///
       text(0.58 2017.95 "2018 events", size(8.5pt) color("`INK2'") placement(w)) ///
       ytitle("Women `DOWN' men, ages 19-24", size(9.5pt) color("`INK'")) ///
       legend(order(2 "Each barometer (`nbar')" 3 "3-barometer average" 4 "Pre-election surveys (`npre')") rows(1) ///
           position(7) ring(0) size(8.5pt) `LEG' colgap(8pt)) ///
       note("`SRC_GAP'", `NOTE') `GOPT' xsize(7.6) ysize(2.7)
graph export "$FIG/slide_gap.png", width(2280) replace

twoway (rarea blo bhi bx, fcolor("`BASE'%12") lwidth(none)) ///
       (scatter gap_young tt, msymbol(O) msize(2pt) mcolor("`BASE'%55") mlwidth(none)) ///
       (line ma_young tt, sort lcolor("`BLUE'") lwidth(1.3pt)) ///
       (line ma_ddd tt, sort lcolor("`ORANGE'") lwidth(1pt)) ///
       (scatter gap_pre tpre, msymbol(D) msize(4.5pt) mcolor("`INK'") mlcolor(white) mlwidth(0.6pt)), `GAPAX' ///
       text(0.62 2020.45 "telephone from Apr 2020", size(8pt) color("`INK2'") placement(e)) ///
       text(0.62 2017.95 "8M strike | new government | Vox", size(8pt) color("`INK2'") placement(w)) ///
       ytitle("Women `DOWN' men, left-right 1-10", size(9.5pt) color("`INK'")) ///
       legend(order(2 "Young (19-24) gap, each barometer" 3 "Young gap, 3-barometer moving average" ///
           4 "Young gap minus 35-64 gap, moving average" 5 "Pre-election surveys (CIS weights)") cols(2) ///
           position(6) ring(1) size(8pt) `LEG' colgap(8pt)) ///
       note("`SRC_GAP'", `NOTE') `GOPT' xsize(7.6) ysize(3.8)
graph export "$FIG/fig_barometers_gap.png", width(2280) replace

*==============================================================================
* 2. Young on older by sex (fig_barometers_amp)
*==============================================================================
use "$SO/amplification_results.dta", clear
foreach g in men women {
    quietly summarize b if name == "`g': young on older, levels"
    local ols_`g' = string(r(mean), "%4.2f")
    quietly summarize b if name == "`g': split-sample IV, levels"
    local iv_`g' = string(r(mean), "%4.2f")
    quietly summarize b if name == "`g': split-sample IV, levels + telephone"
    local ivt_`g' = string(r(mean), "%4.2f")
}
use `gapdat', clear
twoway (scatter ym om if cati == 0, msymbol(Oh) msize(3pt) mcolor("`BLUE'%80") mlwidth(0.5pt)) ///
       (scatter ym om if cati == 1, msymbol(O) msize(3pt) mcolor("`BLUE'%80") mlwidth(none)) ///
       (scatter yw ow if cati == 0, msymbol(Oh) msize(3pt) mcolor("`ORANGE'%80") mlwidth(0.5pt)) ///
       (scatter yw ow if cati == 1, msymbol(O) msize(3pt) mcolor("`ORANGE'%80") mlwidth(none)) ///
       (lfit ym om, lcolor("`BLUE'") lwidth(1.3pt)) (lfit yw ow, lcolor("`ORANGE'") lwidth(1.3pt)) ///
       (function y = x, range(3.9 5.9) lcolor("`INK2'") lwidth(0.6pt) lpattern(dot)), ///
       text(3.58 5.98 "hollow: face to face; filled: telephone", size(7.5pt) color("`INK2'") placement(w)) ///
       xscale(range(3.9 6) `AX') xlabel(4(0.5)6, labsize(9pt) labcolor("`INK2'") format(%3.1f) nogrid) ///
       yscale(range(3.5 6) `AX') ylabel(3.5(0.5)6, labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       xtitle("Mean of 35-64-year-olds of the same sex", size(9pt) color("`INK'")) ///
       ytitle("Mean of 19-24-year-olds", size(9pt) color("`INK'")) ///
       legend(order(5 "Men: OLS `ols_men'; corrected `iv_men' (`ivt_men' with telephone dummy)" ///
           6 "Women: OLS `ols_women'; corrected `iv_women' (`ivt_women' with telephone dummy)" 7 "45-degree line") ///
           cols(1) position(6) ring(1) size(7.5pt) `LEG') ///
       note("`SRC_BAR'", `NOTE') `GOPT' xsize(5.6) ysize(4.6)
graph export "$FIG/fig_barometers_amp.png", width(1680) replace

*==============================================================================
* 3. Event study (slide_event)
*==============================================================================
use "$SO/event_study.dta", clear
* FID4553 run: the pooled series is the one with every observed pre-rollout cohort
quietly count if sample == "poolx"
if r(N) > 0 {
    drop if sample == "pool"
    replace sample = "pool" if sample == "poolx"
}
gen double lo = b - `T49' * se
gen double hi = b + `T49' * se
gen double c = cohort + cond(sample == "pre", -0.17, 0.17)
local N = _N
set obs `=`N' + 2'
gen double bx = cond(_n == `N' + 1, 1991.5, cond(_n == `N' + 2, 2003.5, .))
gen double blo = -1.3 if !missing(bx)
gen double bhi = 1.15 if !missing(bx)
twoway (rarea blo bhi bx, fcolor("`GOLD'%13") lwidth(none)) ///
       (rspike lo hi c if sample == "pre", lcolor("`BASE'") lwidth(0.9pt)) ///
       (scatter b c if sample == "pre", msymbol(O) msize(3.3pt) mcolor("`BASE'") mlcolor(white) mlwidth(0.3pt)) ///
       (rspike lo hi c if sample == "pool", lcolor("`BLUE'") lwidth(0.9pt)) ///
       (scatter b c if sample == "pool", msymbol(O) msize(3.3pt) mcolor("`BLUE'") mlcolor(white) mlwidth(0.3pt)), ///
       `ZERO' xscale(range(`EX0' 2003.5) `AX') xlabel(`EXL'(2)2002, labsize(9pt) labcolor("`INK2'") nogrid) ///
       yscale(range(-1.3 1.15) `AX') ylabel(-1(0.5)1, labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       text(1.02 1997.5 "teen years in 2010-16", size(8.5pt) color("`INK2'")) ///
       xtitle("Birth cohort (base 1991)", size(9.5pt) color("`INK'")) ytitle("Reduced form", size(9.5pt) color("`INK'")) ///
       legend(order(3 "Pre-election surveys" 5 "Pooled with barometers") rows(1) position(7) ring(0) size(8.5pt) `LEG') ///
       note("`SRC_EST'", `NOTE') `GOPT' xsize(7.6) ysize(2.7)
graph export "$FIG/slide_event.png", width(2280) replace

*==============================================================================
* 4. Dose response (slide_dose; fig_dose_response). Panels are 3.8 x 2.75 inches.
*==============================================================================
local PT  size(9pt) color("`INK'") position(11) justification(left)
local PAX labsize(8.5pt) labcolor("`INK2'")
use "$SO/dose_results.dta", clear
quietly summarize b if sample == "pool" & spec == "ext" & test == "bench" & term == "gap"
local gap = r(mean)
quietly summarize b if sample == "pool" & spec == "ext" & test == "bench" & term == "Ebar"
local Ebar = r(mean)
local gapl = subinstr(string(`gap', "%4.2f"), "-", "`DOWN'", 1)
quietly summarize p if sample == "pool" & spec == "ext" & test == "spline" & term == "equal"
local peq = string(r(mean), "%4.2f")

* exposure-gap curve (pooled, ages 19-30)
use "$SO/dose_curve.dta", clear
keep if sample == "pool" & spec == "ext"
keep model E G se
reshape wide G se, i(E) j(model) string
foreach m in spline linear {
    gen double lo_`m' = max(G`m' - `T49' * se`m', -2)
    gen double hi_`m' = min(G`m' + `T49' * se`m', 1.2)
}
gen double bl = `gap' / `Ebar' * E if `gap' / `Ebar' * E >= -2
local k = `gap' / (0.5 * `Ebar' / (1 + 0.5 * `Ebar'))
gen double bc = `k' * 0.5 * E / (1 + 0.5 * E)
local CURVE (rarea lo_spline hi_spline E, fcolor("`BLUE'%15") lwidth(none)) ///
            (rarea lo_linear hi_linear E, fcolor("`AQUA'%30") lwidth(none)) ///
            (line bl E, lcolor("`INK'") lwidth(0.8pt) lpattern(dash)) ///
            (line bc E, lcolor("`INK'") lwidth(0.8pt) lpattern(shortdash_dot)) ///
            (line Gspline E, lcolor("`BLUE'") lwidth(1.4pt))
local CAX `ZERO' xscale(range(0 15.8) `AX') xlabel(0(5)15, `PAX' nogrid) ///
          yscale(range(-2 1.2) `AX') ylabel(-2(0.5)1, `PAX' angle(0) format(%3.1f) `GRD') ///
          xtitle("Teen exposure E (lines per 100)", size(9pt) color("`INK'")) ///
          ytitle("G(E) `DOWN' G(0)", size(9pt) color("`INK'"))
twoway `CURVE' (line Glinear E, lcolor("`AQUA'") lwidth(1.4pt)), `CAX' ///
       title("{bf:A. Exposure-gap curve, 95% CI}", `PT') ///
       legend(order(3 "Whole gap, linear" 4 "Whole gap, concave" 5 "Spline (3 segments)" 6 "Linear") cols(1) ///
           position(7) ring(0) size(7.5pt) `LEG') ///
       `GOPTP' xsize(3.8) ysize(2.75) name(sA, replace) nodraw

* the theory's functional form, by curvature u
use "$SO/dose_results.dta", clear
keep if sample == "pool" & spec == "ext" & inlist(test, "atmean_u", "bench_u")
gen double u = real(substr(term, 3, .))
keep test u b se p
reshape wide b se p, i(u) j(test) string
sort u
gen byte x = _n - 1
gen double lo = batmean_u - `T49' * seatmean_u
gen double hi = batmean_u + `T49' * seatmean_u
gen str12 lab_gap = cond(pbench_u < 0.001, "p<.001", "p=" + subinstr(string(pbench_u, cond(pbench_u < 0.01, "%5.3f", "%4.2f")), "0.", ".", 1))
twoway (function y = `gap', range(-0.4 6.4) lcolor("`INK'") lwidth(0.8pt) lpattern(dash)) ///
       (rspike lo hi x, lcolor("`AQUA'") lwidth(1.2pt)) ///
       (scatter batmean_u x, msymbol(O) msize(4pt) mcolor("`AQUA'")) ///
       (scatter hi x, msymbol(none) mlabel(lab_gap) mlabposition(12) mlabsize(7pt) mlabcolor("`INK2'") mlabgap(1pt)), ///
       `ZERO' xscale(range(-0.4 6.4) `AX') ///
       xlabel(0 "0" 1 "0.1" 2 "0.25" 3 "0.5" 4 "1" 5 "2" 6 "5", `PAX' nogrid) ///
       yscale(range(-2.3 3) `AX') ylabel(-2(1)3, `PAX' angle(0) format(%2.0f) `GRD') ///
       xtitle("Curvature u (0 = linear)", size(9pt) color("`INK'")) ytitle("Effect on the gap", size(9pt) color("`INK'")) ///
       title("{bf:B. Theory's form uE/(1+uE); p vs whole gap}", `PT') ///
       legend(order(1 "Whole in-sample gap (`gapl')" 3 "Effect at mean E") cols(1) position(7) ring(0) size(7.5pt) `LEG') ///
       `GOPTP' xsize(3.8) ysize(2.75) name(sB, replace) nodraw
graph combine sA sB, cols(2) iscale(1) imargin(0 0 0 0) graphregion(color(white)) xsize(7.6) ysize(2.95) ///
       note("`SRC_EST'", `NOTE')
graph export "$FIG/slide_dose.png", width(2280) replace

* reduced form by teen years in the window
use "$SO/dose_results.dta", clear
keep if spec == "ext" & test == "rf_bins" & inlist(term, "Zb12", "Zb34", "Zb56")
gen double x = cond(term == "Zb12", 0, cond(term == "Zb34", 1, 2)) + cond(sample == "pre", -0.11, 0.11)
gen double lo = b - `T49' * se
gen double hi = b + `T49' * se
twoway (rspike lo hi x if sample == "pre", lcolor("`BASE'") lwidth(1.2pt)) ///
       (scatter b x if sample == "pre", msymbol(O) msize(4pt) mcolor("`BASE'")) ///
       (rspike lo hi x if sample == "pool", lcolor("`BLUE'") lwidth(1.2pt)) ///
       (scatter b x if sample == "pool", msymbol(O) msize(4pt) mcolor("`BLUE'")), `ZERO' ///
       xscale(range(-0.5 2.5) `AX') xlabel(0 "1-2" 1 "3-4" 2 "5-6", `PAX' nogrid) ///
       yscale(range(-0.2 0.3) `AX') ylabel(-0.2(0.1)0.3, `PAX' angle(0) format(%3.1f) `GRD') ///
       xtitle("Teen years inside 2010-16", size(9pt) color("`INK'")) ytitle("Reduced form", size(9pt) color("`INK'")) ///
       title("{bf:A. Reduced form by teen years in 2010-16}", `PT') ///
       legend(order(2 "Pre-election" 4 "Pooled") rows(1) position(1) ring(0) size(7.5pt) `LEG') ///
       `GOPTP' xsize(3.8) ysize(2.75) name(dA, replace) nodraw

* slopes by exposure segment
use "$SO/dose_results.dta", clear
keep if sample == "pool" & ((spec == "ext" & test == "spline" & inlist(term, "D_s1", "D_s2", "D_s3")) | ///
    (spec == "main" & test == "spline2" & inlist(term, "D_t1", "D_t2")))
gen byte set = cond(spec == "ext", 1, 2)
gen double x0 = cond(term == "D_s1", 0, cond(term == "D_s2", 2, cond(term == "D_s3", 5, cond(term == "D_t1", 0, 4))))
gen double x1 = cond(term == "D_s1", 2, cond(term == "D_s2", 5, cond(term == "D_s3", 15, cond(term == "D_t1", 4, 15))))
gen double lo = b - `T49' * se
gen double hi = b + `T49' * se
gen long id = _n
expand 3
bysort id: gen byte k = _n
gen double xs = cond(k == 1, x0, x1)
foreach v in b lo hi {
    replace `v' = . if k == 3
}
sort set id k
twoway (rarea lo hi xs if set == 1, fcolor("`BLUE'%13") lwidth(none) cmissing(n)) ///
       (rarea lo hi xs if set == 2, fcolor("`ORANGE'%13") lwidth(none) cmissing(n)) ///
       (line b xs if set == 1, lcolor("`BLUE'") lwidth(1.5pt) cmissing(n)) ///
       (line b xs if set == 2, lcolor("`ORANGE'") lwidth(1.5pt) cmissing(n)), `ZERO' ///
       xscale(range(0 15) `AX') xlabel(0(5)15, `PAX' nogrid) ///
       yscale(range(-0.5 1.2) `AX') ylabel(-0.5(0.5)1, `PAX' angle(0) format(%3.1f) `GRD') ///
       xtitle("Teen exposure E (lines per 100)", size(9pt) color("`INK'")) ytitle("Slope dG/dE", size(9pt) color("`INK'")) ///
       title("{bf:B. Slope by exposure segment (equal: p = `peq')}", `PT') ///
       legend(order(3 "Ages 19-30, three segments" 4 "Ages 19-24, two segments") cols(1) position(1) ring(0) ///
           size(7.5pt) `LEG') ///
       `GOPTP' xsize(3.8) ysize(2.75) name(dC, replace) nodraw
graph combine dA dC, cols(2) iscale(1) imargin(0 0 0 0) graphregion(color(white)) xsize(7.6) ysize(2.95) ///
       note("`SRC_EST'", `NOTE')
graph export "$FIG/fig_dose_rf_segments.png", width(2280) replace

*==============================================================================
* 5. Who moved the gap: window means (slide_who_moved)
*==============================================================================
use "$SO/windows.dta", clear
quietly summarize win
local wmin = r(min)
local WX0 = cond(`wmin' == 0, -0.3, 0.7)
local WL0
if `wmin' == 0 local WL0 `"0 `""2000-08" " ""'"'
foreach v in rel_m rel_w {
    gen str8 l_`v' = cond(`v' >= 0, "+", "`DOWN'") + string(abs(`v'), "%4.2f")
}
* two-line axis labels: Stata scales multi-line labels wrongly with point sizes, so the
* label size is relative (4.2% of the 2.8-inch height, about 8.5 points)
twoway (connected rel_m win, lcolor("`BLUE'") lwidth(1.4pt) msymbol(O) msize(4pt) mcolor("`BLUE'") ///
           mlabel(l_rel_m) mlabposition(12) mlabsize(7.5pt) mlabcolor("`BLUE'") mlabgap(2pt)) ///
       (connected rel_w win, lcolor("`ORANGE'") lwidth(1.4pt) msymbol(O) msize(4pt) mcolor("`ORANGE'") ///
           mlabel(l_rel_w) mlabposition(6) mlabsize(7.5pt) mlabcolor("`ORANGE'") mlabgap(2pt)) ///
       (connected gap win, lcolor("`INK'") lwidth(0.9pt) lpattern(dash) msymbol(D) msize(3.5pt) mcolor("`INK'")), `ZERO' ///
       xscale(range(`WX0' 7.3) `AX') xlabel(`WL0' 1 `""2009-15" " ""' 2 `""2016-" "Feb 2018""' 3 `""Mar-May" "2018""' ///
           4 `""Jun-Nov" "2018""' 5 `""Dec 2018-" "Mar 2020""' 6 `""Apr 2020-" "2023""' 7 `""2024-" "Oct 2026""', ///
           labsize(4.2) labcolor("`INK2'") nogrid) ///
       yscale(range(-1.1 0.85) `AX') ylabel(-1(0.5)0.5, labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       xtitle("") ytitle("Difference, left-right 1-10", size(9.5pt) color("`INK'")) ///
       legend(order(1 "Young men `DOWN' men 35-64" 2 "Young women `DOWN' women 35-64" 3 "Young gap (women `DOWN' men)") ///
           rows(1) position(11) ring(0) size(8.3pt) `LEG' colgap(8pt)) ///
       note("`SRC_BAR'", `NOTE') `GOPT' xsize(7.6) ysize(2.8)
graph export "$FIG/slide_who_moved.png", width(2280) replace
capture graph close _all
capture graph drop _all
