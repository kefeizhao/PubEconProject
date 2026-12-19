*==============================================================================
* paper_figures.do -- the three figures of the AER: Insights paper, as vector PDF.
*
* Nothing is estimated here. The figures are redrawn from result files that the
* long run (code/main.do, part b2000, FID4553) has already saved:
*   Figure 1  young (19-24) gender gap by barometer, 2000-2026, with the eight
*             pre-election surveys. Data: results/b2000/output/amplification_barometers.dta
*             and results/b2000/output/preelection_gaps.dta (both written by step 13).
*             Same series as results/b2000/figures/slide_gap.png.
*   Figure 2  the rollout by the 2007 rival share C_p: Panel A, fast lines per 100 people
*             by year; Panel B, teen exposure E_pc by birth year; each the mean over the
*             provinces in a third of C_p. Data: results/b2000/output/rollout_by_C.dta and
*             results/b2000/output/exposure_by_cohort_C.dta (step 15; telecom data only, so the
*             same in both runs).
*   Figure 3  age-adjusted gap by birth year, January 2000 - February 2018 and
*             January 2024 - October 2026, cells with at least 50 men and 50 women.
*             Data: results/b2000/output/movers_cohort_gap.dta (step 23).
*             Same series as results/b2000/figures/fig_movers_newcomers.png.
*
* Differences from the step figures in results/b2000/figures (layout only):
*   - no source note inside the figure (AER puts it in the figure notes);
*   - drawn at 5.6 x 2.9 inches (5.8 for Figure 2, 3.0 for Figure 3), legend below the
*     plot (inside the plot in Figure 2); the paper
*     scales both to its 135.5 mm text width, so text prints at about 95 percent;
*   - Figures 2 and 3 use different marker shapes for each line (readable in grey);
*   - ASCII text only, so the PDF export needs no Unicode fonts.
*
* Output: results/paper/Figure1.pdf, Figure2.pdf and Figure3.pdf (vector), plus PNG
*         copies (Figure1.png, Figure2.png, Figure3.png) for a quick look.
* Run time: a few seconds.
*==============================================================================
version 19
clear all
set more off

* RES (the results folder of the package) is set by code/main.do
global SO   "$RES/b2000/output"
global OUT  "$RES/paper"
capture mkdir "$OUT"

foreach f in amplification_barometers preelection_gaps movers_cohort_gap rollout_by_C exposure_by_cohort_C {
    capture confirm file "$SO/`f'.dta"
    if _rc {
        display as error "missing $SO/`f'.dta: run the b2000 part of code/main.do first"
        exit 601
    }
}

set scheme stcolor
local BLUE   "42 120 214"
local ORANGE "235 104 52"
local INK    "11 11 11"
local INK2   "82 81 78"
local BASE   "140 139 134"
local GRID   "230 229 225"
local GOPT  graphregion(color(white) margin(1 3 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
local AX    lcolor("`INK2'") lwidth(0.5pt)
local ZERO  yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid))
local GRD   grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG   region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)

*==============================================================================
* Figure 1. Young (19-24) women-minus-men gap in each barometer, 2000-2026
*==============================================================================
use "$SO/amplification_barometers.dta", clear
gen double tt = year + (month - 0.5) / 12
keep tt gap_young ma_young
quietly count if !missing(gap_young)
local nbar = r(N)
append using "$SO/preelection_gaps.dta", keep(tdate gap)
rename (tdate gap) (tpre gap_pre)
quietly count if !missing(gap_pre)
local npre = r(N)
* shaded band: telephone interviews from April 2020
local N = _N
set obs `=`N' + 2'
gen double bx  = cond(_n == `N' + 1, 2020 + 3 / 12, cond(_n == `N' + 2, 2026.95, .))
gen double blo = -1.75 if !missing(bx)
gen double bhi = 0.7 if !missing(bx)

* dashed lines: March, June and December 2018
local EV `=2018 + 2.5 / 12' `=2018 + 5.5 / 12' `=2018 + 11.5 / 12'
twoway (rarea blo bhi bx, fcolor("`BASE'%14") lwidth(none)) ///
       (scatter gap_young tt, msymbol(O) msize(1.6pt) mcolor("`BASE'%55") mlwidth(none)) ///
       (line ma_young tt, sort lcolor("`BLUE'") lwidth(1.1pt)) ///
       (scatter gap_pre tpre, msymbol(D) msize(3.6pt) mcolor("`INK'") mlcolor(white) mlwidth(0.5pt)), ///
       xline(`EV', lcolor("`INK2'") lwidth(0.5pt) lpattern(dash)) `ZERO' ///
       xscale(range(1999.8 2026.95) `AX') xlabel(2000(2)2026, labsize(8pt) labcolor("`INK2'") nogrid) xtitle("") ///
       yscale(range(-1.75 0.7) `AX') ylabel(-1.5(0.5)0.5, labsize(8pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       ytitle("Women minus men, ages 19 to 24", size(8.5pt) color("`INK'")) ///
       text(0.58 2020.45 "Telephone interviews", size(7.5pt) color("`INK2'") placement(e)) ///
       text(0.58 2017.95 "2018 events", size(7.5pt) color("`INK2'") placement(w)) ///
       legend(order(2 "Each barometer (`nbar')" 3 "Three-barometer moving average" 4 "Pre-election surveys (`npre')") ///
           rows(1) position(6) ring(1) size(7.5pt) `LEG' colgap(6pt)) ///
       `GOPT' xsize(5.6) ysize(2.9)
graph export "$OUT/Figure1.pdf", replace
graph export "$OUT/Figure1.png", width(1680) replace

*==============================================================================
* Figure 2. The rollout by the 2007 rival share
*==============================================================================
* Panel A: fast lines per 100 people by year; shaded, the years 2010-2016 that E_pc counts.
use "$SO/rollout_by_C.dta", clear
keep year m_low m_mid m_high
quietly summarize m_high
assert r(max) < 40
local N = _N
set obs `=`N' + 2'
gen double bx  = cond(_n == `N' + 1, 2010, cond(_n == `N' + 2, 2016, .))
gen double blo = 0 if !missing(bx)
gen double bhi = 40 if !missing(bx)
twoway (rarea blo bhi bx, fcolor("`BASE'%14") lwidth(none)) ///
       (connected m_high year, sort lcolor("`BLUE'") lwidth(1pt) msymbol(O) msize(2pt) mcolor("`BLUE'")) ///
       (connected m_mid year, sort lcolor("`INK2'") lwidth(0.8pt) lpattern(dash) msymbol(D) msize(1.6pt) mcolor("`INK2'")) ///
       (connected m_low year, sort lcolor("`ORANGE'") lwidth(1pt) msymbol(T) msize(2.2pt) mcolor("`ORANGE'")), ///
       xscale(range(2006.6 2025.4) `AX') xlabel(2007(2)2025, labsize(8pt) labcolor("`INK2'") nogrid) ///
       xtitle("Year", size(8.5pt) color("`INK'")) ///
       yscale(range(0 40) `AX') ylabel(0(10)40, labsize(8pt) labcolor("`INK2'") angle(0) `GRD') ///
       ytitle("Fast lines per 100 people", size(8.5pt) color("`INK'")) ///
       text(37.5 2013 "Years counted in E", size(7.5pt) color("`INK2'")) ///
       title("Panel A. Fast lines, by year", size(8.5pt) color("`INK'") position(11) span) ///
       legend(order(2 "Highest third of rival share" 3 "Middle third" 4 "Lowest third") ///
           cols(1) position(5) ring(0) size(7.5pt) `LEG') ///
       `GOPT' name(pA, replace) nodraw

* Panel B: teen exposure E_pc by birth year; shaded, the cohorts with teen years in 2010-2016.
use "$SO/exposure_by_cohort_C.dta", clear
keep if inrange(cohort, 1986, 2007)
keep cohort E_low E_mid E_high
quietly summarize E_high
assert r(max) < 12
local N = _N
set obs `=`N' + 2'
gen double bx  = cond(_n == `N' + 1, 1992, cond(_n == `N' + 2, 2003, .))
gen double blo = 0 if !missing(bx)
gen double bhi = 13.5 if !missing(bx)
twoway (rarea blo bhi bx, fcolor("`BASE'%14") lwidth(none)) ///
       (connected E_high cohort, sort lcolor("`BLUE'") lwidth(1pt) msymbol(O) msize(2pt) mcolor("`BLUE'")) ///
       (connected E_mid cohort, sort lcolor("`INK2'") lwidth(0.8pt) lpattern(dash) msymbol(D) msize(1.6pt) mcolor("`INK2'")) ///
       (connected E_low cohort, sort lcolor("`ORANGE'") lwidth(1pt) msymbol(T) msize(2.2pt) mcolor("`ORANGE'")), ///
       xscale(range(1985.6 2007.4) `AX') xlabel(1986(2)2006, labsize(8pt) labcolor("`INK2'") nogrid) ///
       xtitle("Birth year", size(8.5pt) color("`INK'")) ///
       yscale(range(0 13.5) `AX') ylabel(0(3)12, labsize(8pt) labcolor("`INK2'") angle(0) `GRD') ///
       ytitle("Teen exposure E, lines per 100", size(8.5pt) color("`INK'")) ///
       text(12.9 1997.5 "Cohorts with teen years in 2010-2016", size(7.5pt) color("`INK2'")) ///
       title("Panel B. Teen exposure, by birth year", size(8.5pt) color("`INK'") position(11) span) ///
       legend(off) `GOPT' name(pB, replace) nodraw
graph combine pA pB, cols(1) imargin(0 0 2 2) graphregion(color(white) margin(0 0 0 0)) xsize(5.6) ysize(5.8)
graph export "$OUT/Figure2.pdf", replace
graph export "$OUT/Figure2.png", width(1680) replace
graph drop pA pB

*==============================================================================
* Figure 3. Age-adjusted gap by birth year, before March 2018 and in 2024-26
*==============================================================================
use "$SO/movers_cohort_gap.dta", clear
capture drop ok
gen byte ok = n_men >= 50 & n_women >= 50
quietly summarize hi if ok & inlist(per, 0, 3)
local yt = ceil((r(max) + 0.05) * 10) / 10
twoway (rarea lo hi c if per == 0 & ok, color("`BLUE'%22") lwidth(none)) ///
       (rarea lo hi c if per == 3 & ok, color("`ORANGE'%22") lwidth(none)) ///
       (connected gap c if per == 0 & ok, lcolor("`BLUE'") lwidth(1pt) msymbol(O) msize(2.2pt) mcolor("`BLUE'")) ///
       (connected gap c if per == 3 & ok, lcolor("`ORANGE'") lwidth(1pt) msymbol(T) msize(2.6pt) mcolor("`ORANGE'")), ///
       `ZERO' xline(1979.5 1989.5 1994.5 1999.5, lcolor("`INK2'") lwidth(0.5pt) lpattern(dash)) ///
       xscale(range(1959.5 2007.5) `AX') xlabel(1960(5)2005, labsize(8pt) labcolor("`INK2'") nogrid) ///
       yscale(`AX') ylabel(, labsize(8pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       xtitle("Birth year", size(8.5pt) color("`INK'")) ///
       ytitle("Women minus men, left-right 1 to 10", size(8.5pt) color("`INK'")) ///
       text(`yt' 1984.5 "1980-89", size(7pt) color("`INK2'")) text(`yt' 1992 "1990-94", size(7pt) color("`INK2'")) ///
       text(`yt' 1997 "1995-99", size(7pt) color("`INK2'")) text(`yt' 2003.5 "2000-07", size(7pt) color("`INK2'")) ///
       legend(order(3 "January 2000 to February 2018" 4 "January 2024 to October 2026") ///
           rows(1) position(6) ring(1) size(7.5pt) `LEG' colgap(10pt)) ///
       `GOPT' xsize(5.6) ysize(3.0)
graph export "$OUT/Figure3.pdf", replace
graph export "$OUT/Figure3.png", width(1680) replace

capture graph close _all
display as result "Figures written to $OUT"
