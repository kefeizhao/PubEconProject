*==============================================================================
* 25_usage_pilot.do -- does the fast-broadband rollout move actual internet use?
*                      A regional pilot
*
* Question. Did the 2007 market structure C_p, which moves fast lines per 100 people in
* the main design, also move how much people use the internet? This pilot uses the only
* usage data published for every region and year: Eurostat's regional ICT tables (NUTS 2
* = autonomous community; individuals aged 16-74; households). The tests for teenagers
* use microdata (INE TIC-H and PISA, steps 27-28).
*
* Predictions:
*   P1 (the rollout moved use): the reduced form of each usage outcome on
*      Z_rt = C_r x 1[t >= 2010] is positive, and the event-study coefficients of
*      C_r x year rise from 2010, as fast lines do.
*   P0 (the rollout changed connection quality, not use): fast lines respond, usage does
*      not (reduced form about zero, no break in 2010).
*   Households with any broadband: the main design found no first stage for all fixed
*   broadband (F about 2), so no response is expected.
* Units      17 autonomous communities. Pooled models: 2007-2016 (the main design's window
*            2010-16 plus three earlier years) for the outcomes published from 2007-08;
*            daily use and social networks are published by region only from 2011, so for
*            them only the TWFE association with fast lines (2011-16) is reported.
*            Event studies: 2007-2019, base year 2009.
* Treatment  Fast_rt: fast lines (FTTH + cable HFC from 2010) per 100 people; provinces
*            aggregated with INE population weights.
* Instrument C_r: population-weighted mean of the provinces' 2007 rival share, standardised
*            across the 17 communities; Z_rt = C_r x 1[t >= 2010].
* Inference  community and year FE; 17 community clusters, t(16); wild cluster bootstrap
*            (Rademacher, 999 draws) for the reduced form.
* Inputs     $DER/cnmc/province_year_highspeed.csv, $DER/cnmc/province_market_structure_2007.csv,
*            $DER/ine/ine_padron_province_year_total.csv,
*            $DER/eurostat/eurostat_regional_ict_ES.csv (code/build/eurostat.do)
* Output     $SO/usage_pilot.csv, $SO/usage_pilot_es.csv, $FIG/fig_usage_pilot.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "25_usage_pilot runs in the long run only; skipped"
    exit
}
local B 999
if "$MN_REPS" != "" local B $MN_REPS

*------------------------------------------------------------------ region x year fast lines
import delimited using "$DER/ine/ine_padron_province_year_total.csv", varnames(1) encoding("utf-8") clear
keep province_cnmc year_1jan pop_total
rename (province_cnmc year_1jan pop_total) (province year pop)
tempfile pop
save `pop'
import delimited using "$DER/cnmc/province_market_structure_2007.csv", varnames(1) encoding("utf-8") clear
keep province region rivals_share_2007 population_2007
tempfile ms
save `ms'
import delimited using "$DER/cnmc/province_year_highspeed.csv", varnames(1) encoding("utf-8") clear
keep province year highspeed_lines_per100
merge m:1 province using `ms', assert(match) nogenerate
merge 1:1 province year using `pop', keep(match master)
tab year _merge
drop _merge
* population weight: the year's population where available, else 2007
gen double w = cond(missing(pop), population_2007, pop)
preserve
collapse (mean) C = rivals_share_2007 [aw = population_2007], by(region)
quietly summarize C
gen double Cz = (C - r(mean)) / r(sd)
tempfile creg
save `creg'
restore
collapse (mean) fast = highspeed_lines_per100 [aw = w], by(region year)
merge m:1 region using `creg', assert(match) nogenerate
gen str4 geo = ""
replace geo = "ES11" if region == "Galicia"
replace geo = "ES12" if region == "Asturias, Principado de"
replace geo = "ES13" if region == "Cantabria"
replace geo = "ES21" if region == "País Vasco"
replace geo = "ES22" if region == "Navarra, Comunidad Foral de"
replace geo = "ES23" if region == "Rioja, La"
replace geo = "ES24" if region == "Aragón"
replace geo = "ES30" if region == "Madrid, Comunidad de"
replace geo = "ES41" if region == "Castilla y León"
replace geo = "ES42" if region == "Castilla - La Mancha"
replace geo = "ES43" if region == "Extremadura"
replace geo = "ES51" if region == "Cataluña"
replace geo = "ES52" if region == "Comunitat Valenciana"
replace geo = "ES53" if region == "Balears, Illes"
replace geo = "ES61" if region == "Andalucía"
replace geo = "ES62" if region == "Murcia, Región de"
replace geo = "ES70" if region == "Canarias"
assert geo != ""
tempfile fastreg
save `fastreg'

*------------------------------------------------------------------ Eurostat outcomes
import delimited using "$DER/eurostat/eurostat_regional_ict_ES.csv", varnames(1) encoding("utf-8") clear
keep if inlist(unit, "PC_IND", "PC_HH") & !inlist(geo, "ES", "ES63", "ES64")
gen str8 v = ""
replace v = "y_week"  if indicator == "I_IUSE"
replace v = "y_day"   if indicator == "I_IDAY"
replace v = "y_3m"    if indicator == "I_IU3"
replace v = "y_never" if indicator == "I_IUX"
replace v = "y_snet"  if indicator == "I_IUSNET"
replace v = "h_acc"   if table == "isoc_r_iacc_h"
replace v = "h_bb"    if table == "isoc_r_broad_h"
keep if v != ""
keep geo year v value
reshape wide value, i(geo year) j(v) string
rename value* *
merge 1:1 geo year using `fastreg', keep(match using) nogenerate
egen int rid = group(geo)
label variable fast    "Fast lines per 100 people (FTTH + HFC from 2010)"
label variable y_week  "Individuals 16-74 using the internet at least weekly (%)"
label variable y_day   "Individuals 16-74 using the internet daily (%)"
label variable y_3m    "Individuals 16-74 who used the internet in the last 3 months (%)"
label variable y_never "Individuals 16-74 who never used the internet (%)"
label variable y_snet  "Individuals 16-74 participating in social networks (%)"
label variable h_acc   "Households with internet access at home (%)"
label variable h_bb    "Households with broadband (%)"
gen double Z = Cz * (year >= 2010)
forvalues y = 2007/2019 {
    gen double cz`y' = Cz * (year == `y')
}
save "$SD/usage_region_year.dta", replace

*------------------------------------------------------------------ pooled models
tempname U
postfile `U' str8 outcome str9 years N G ymean fs_b fs_se F rf_b rf_se rf_p rf_wild_p b se p ar_lo ar_hi ols_b ols_se ///
    using "$SO/usage_pilot.dta", replace
foreach y in fast h_bb h_acc y_week y_never {
    local cond "inrange(year, 2007, 2016)"
    if "`y'" == "fast" {
        olsfe fast Z if `cond', fe(rid year) cluster(rid) wild(Z) reps(`B')
        local rfb = _b[Z]
        local rfs = _se[Z]
        post `U' ("`y'") ("2007-16") (e(N)) (e(N_clust)) (.) (`rfb') (`rfs') ((`rfb' / `rfs')^2) (`rfb') (`rfs') ///
            (2 * ttail(e(N_clust) - 1, abs(`rfb' / `rfs'))) (e(wild_p)) (.) (.) (.) (.) (.) (.) (.)
        continue
    }
    ivfe `y' fast Z if `cond', fe(rid year) cluster(rid) ar arlo(-30) arhi(30) arstep(0.01)
    local s N G ymean fs_b fs_se F rf_b rf_se rf_p b se p ar_lo ar_hi ols_b ols_se
    foreach k of local s {
        local `k' = r(`k')
    }
    olsfe `y' Z if `cond', fe(rid year) cluster(rid) wild(Z) reps(`B')
    local wp = e(wild_p)
    post `U' ("`y'") ("2007-16") (`N') (`G') (`ymean') (`fs_b') (`fs_se') (`F') (`rf_b') (`rf_se') (`rf_p') (`wp') ///
        (`b') (`se') (`p') (`ar_lo') (`ar_hi') (`ols_b') (`ols_se')
}
* daily use and social networks: published by region from 2011 only -> TWFE association
foreach y in y_day y_snet y_3m {
    olsfe `y' fast if inrange(year, 2011, 2016), fe(rid year) cluster(rid)
    local ob = _b[fast]
    local os = _se[fast]
    quietly summarize `y' if e(sample)
    post `U' ("`y'") ("2011-16") (e(N)) (e(N_clust)) (r(mean)) (.) (.) (.) (.) (.) (.) (.) (.) (.) ///
        (2 * ttail(e(N_clust) - 1, abs(`ob' / `os'))) (.) (.) (`ob') (`os')
}
postclose `U'
preserve
use "$SO/usage_pilot.dta", clear
export delimited using "$SO/usage_pilot.csv", replace
list, noobs abbreviate(10)
restore

*------------------------------------------------------------------ event studies (base 2009)
tempname E
postfile `E' str8 outcome int year double(b se) using "$SO/usage_pilot_es.dta", replace
local ES cz2007 cz2008 cz2010 cz2011 cz2012 cz2013 cz2014 cz2015 cz2016 cz2017 cz2018 cz2019
foreach y in fast h_bb h_acc y_week y_never {
    olsfe `y' `ES' if inrange(year, 2007, 2019), fe(rid year) cluster(rid)
    foreach v of local ES {
        post `E' ("`y'") (real(substr("`v'", 3, 4))) (_b[`v']) (_se[`v'])
    }
    post `E' ("`y'") (2009) (0) (0)
}
* outcomes published from 2011: base 2011
local ES11 cz2012 cz2013 cz2014 cz2015 cz2016 cz2017 cz2018 cz2019
foreach y in y_day y_snet {
    olsfe `y' `ES11' if inrange(year, 2011, 2019), fe(rid year) cluster(rid)
    foreach v of local ES11 {
        post `E' ("`y'") (real(substr("`v'", 3, 4))) (_b[`v']) (_se[`v'])
    }
    post `E' ("`y'") (2011) (0) (0)
}
postclose `E'
use "$SO/usage_pilot_es.dta", clear
sort outcome year
export delimited using "$SO/usage_pilot_es.csv", replace

*------------------------------------------------------------------ figure
graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local ORANGE "235 104 52"
local AQUA   "27 175 122"
local INK    "11 11 11"
local INK2   "82 81 78"
local GRID   "230 229 225"
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
local ZERO yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid))
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG  region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)
local NOTE size(7.5pt) color("`INK2'") position(7)
local T16 = invttail(16, 0.025)
gen double lo = b - `T16' * se
gen double hi = b + `T16' * se
gen double yr = year + cond(outcome == "y_week", -0.12, cond(outcome == "h_acc", 0.12, 0))
twoway (rcap lo hi year if outcome == "fast", lcolor("`BLUE'")) ///
       (connected b year if outcome == "fast", lcolor("`BLUE'") mcolor("`BLUE'") msymbol(O) msize(3pt) lwidth(1pt)), ///
       `ZERO' xline(2009.5, lcolor("`INK2'") lpattern(dash)) xscale(range(2006.6 2019.4) `AX') ///
       xlabel(2007(2)2019, labsize(8.5pt) labcolor("`INK2'") nogrid) ///
       ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') yscale(`AX') ///
       xtitle("") ytitle("Fast lines per 100", size(9pt) color("`INK'")) ///
       title("Fast lines", size(10pt) color("`INK'") position(11)) legend(off) `GOPT' name(pA, replace) nodraw
twoway (rcap lo hi yr if outcome == "y_week", lcolor("`ORANGE'")) ///
       (connected b yr if outcome == "y_week", lcolor("`ORANGE'") mcolor("`ORANGE'") msymbol(O) msize(3pt) lwidth(1pt)) ///
       (rcap lo hi yr if outcome == "h_acc", lcolor("`AQUA'")) ///
       (connected b yr if outcome == "h_acc", lcolor("`AQUA'") mcolor("`AQUA'") msymbol(D) msize(3pt) lwidth(1pt)), ///
       `ZERO' xline(2009.5, lcolor("`INK2'") lpattern(dash)) xscale(range(2006.6 2019.4) `AX') ///
       xlabel(2007(2)2019, labsize(8.5pt) labcolor("`INK2'") nogrid) ///
       ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.0f) `GRD') yscale(`AX') ///
       xtitle("") ytitle("Percentage points", size(9pt) color("`INK'")) ///
       title("Internet use and home access", size(10pt) color("`INK'") position(11)) ///
       legend(order(2 "Weekly users, 16-74" 4 "Households with access") rows(1) position(6) size(8pt) `LEG') ///
       `GOPT' name(pB, replace) nodraw
graph combine pA pB, cols(2) iscale(1) imargin(0 0 0 0) graphregion(color(white)) xsize(7.6) ysize(3.0) ///
    note("Source: CNMC; INE; Eurostat regional ICT statistics.", `NOTE')
graph export "$FIG/fig_usage_pilot.png", width(2280) replace
capture graph close _all
capture graph drop _all
