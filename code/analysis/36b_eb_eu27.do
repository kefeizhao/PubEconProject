*==============================================================================
* 36b_eb_eu27.do -- step 36 without the United Kingdom, Turkey and North Macedonia: the 27
*                   present EU member states, in all 13 waves
*
* Step 36's country rule (respondents in 2010-16 and in 2021-25) keeps the United Kingdom,
* interviewed again in Oct-Nov 2024 and 2025, and Turkey and North Macedonia, asked the
* social-network item in 2010 and in 2024-25 (30 countries). This step keeps the 27 present
* EU member states and repeats, with nothing else changed (data $SD/eb.dta, coding, fixed
* effects, inference, rule):
*   - the main model (g0, middle period, theta) and the wild test of theta = -0.2;
*   - check c1 (late = Oct 2023-2025), the period in which the three countries re-enter;
*   - the wave-by-wave gradient;
*   - the country x wave panel.
* It shows whether the three countries drive step 36's estimates; step 36's estimates and
* decision file are not changed.
*
* Output    $SO/eb_t3_eu27.csv, $SO/eb_wave_gradient_eu27.csv, $SO/eb_cells_eu27.csv,
*           $SO/eb_decision_eu27.csv, $FIG/fig_eb_t3_eu27.png. It also redraws step 36's
*           $FIG/fig_eb_t3.png from $SO/eb_wave_gradient.dta with the fieldwork month of each
*           wave on the axis (no new estimate).
*==============================================================================
if "$BAR" != "4553" {
    display as text "36b_eb_eu27 runs in the long run only; skipped"
    exit
}
capture confirm file "$SD/eb.dta"
if _rc {
    display as error "$SD/eb.dta not found: run 36_eb_usage first"
    exit 601
}
local B 9999
if "$MN_REPS" != "" local B $MN_REPS
local SFX "_eu27"
local fdate "2010.9 2014.9 2015.9 2016.9 2017.9 2018.9 2019.9 2021.2 2022.1 2023.1 2023.8 2024.8 2025.8"

*------------------------------------------------------------------ A. sample
use "$SD/eb.dta", clear
display as text "dropped (young respondents in the model sample, by wave):"
tab cntry wave if inlist(cntry, "GB", "TR", "MK") & young & ok
drop if inlist(cntry, "GB", "TR", "MK")
drop cid
egen int cid = group(cntry)
quietly tab cntry
display as result "countries kept: " r(r)
* waves per country with young respondents in the model sample
preserve
keep if young & ok
contract cntry wave
bysort cntry: gen int n_waves = _N
tab n_waves
restore

*------------------------------------------------------------------ B. main model and c1
gen byte fh  = female * heavy
gen byte fhm = fh * (period == 1)
gen byte fhl = fh * (period == 2)
forvalues w = 1/13 {
    gen byte fhw`w' = fh * (wave == `w')
}
egen long cwh = group(cntry wave heavy)
egen long cwf = group(cntry wave female)

capture program drop eb_post
program define eb_post
    * eb_post, post() model() coef() [wp()]: posts the coefficient of the last estimation
    syntax, post(string) model(string) coef(string) [wp(real -1)]
    local b  = _b[`coef']
    local se = _se[`coef']
    local G  = e(N_clust)
    local t  = invttail(`G' - 1, 0.025)
    local w  = cond(`wp' == -1, ., `wp')
    post `post' ("`model'") ("`coef'") (e(N)) (`G') (`b') (`se') (`b' - `t' * `se') (`b' + `t' * `se') ///
        (2 * ttail(`G' - 1, abs(`b' / `se'))) (`w')
end

tempname R
postfile `R' str40 model str8 coef double(N G b se lo hi p wild_p) using "$SO/eb_t3`SFX'.dta", replace
olsfe y fh fhm fhl if young, fe(cwh cwf) cluster(cid) wild(fh) reps(`B')
local g0 = _b[fh]
local wp_g0 = e(wild_p)
eb_post, post(`R') model("main, 27 EU states") coef("fh") wp(`wp_g0')
olsfe y fh fhm fhl if young, fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
local th = _b[fhl]
local se_th = _se[fhl]
local G_th = e(N_clust)
local N_th = e(N)
local wp_th = e(wild_p)
eb_post, post(`R') model("main, 27 EU states") coef("fhm")
eb_post, post(`R') model("main, 27 EU states") coef("fhl") wp(`wp_th')
gen double yb = y + 0.2 * fhl
olsfe yb fh fhm fhl if young, fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
local wp_bench = e(wild_p)
drop yb
olsfe y fh fhm fhl if young & !inlist(wave, 8, 9, 10), fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
eb_post, post(`R') model("c1 late = Oct 2023-2025, 27 EU states") coef("fh")
eb_post, post(`R') model("c1 late = Oct 2023-2025, 27 EU states") coef("fhl") wp(`e(wild_p)')
postclose `R'
preserve
use "$SO/eb_t3`SFX'.dta", clear
export delimited using "$SO/eb_t3`SFX'.csv", replace
list, noobs abbreviate(12)
restore

* the gradient wave by wave
tempname E
postfile `E' int wave double(fdate b se lo hi) using "$SO/eb_wave_gradient`SFX'.dta", replace
olsfe y fhw1-fhw13 if young, fe(cwh cwf) cluster(cid)
local t = invttail(e(N_clust) - 1, 0.025)
forvalues w = 1/13 {
    post `E' (`w') (`: word `w' of `fdate'') (_b[fhw`w']) (_se[fhw`w']) ///
        (_b[fhw`w'] - `t' * _se[fhw`w']) (_b[fhw`w'] + `t' * _se[fhw`w'])
}
postclose `E'
preserve
use "$SO/eb_wave_gradient`SFX'.dta", clear
export delimited using "$SO/eb_wave_gradient`SFX'.csv", replace
list, noobs
restore

*------------------------------------------------------------------ C. country x wave panel
preserve
keep if ok & (young | older) & !missing(w1)
gen byte grp = young
collapse (mean) y [aw = w1], by(cid cntry wave grp female)
reshape wide y, i(cid cntry wave grp) j(female)
gen double gap = y1 - y0
keep cid cntry wave grp gap
reshape wide gap, i(cid cntry wave) j(grp)
gen double D = gap1 - gap0
tempfile GAPS
save `GAPS'
restore
preserve
keep if ok & young & !missing(w1)
collapse (mean) H = heavy [aw = w1], by(cid cntry wave)
replace H = 10 * H
merge 1:1 cid wave using `GAPS', keep(match) nogenerate
label variable D "Young (18-29) minus older (35-64) gender gap, women minus men"
label variable H "Share of 18-29 using social networks daily, tens of percentage points"
export delimited using "$SO/eb_cells`SFX'.csv", replace
olsfe D H, fe(cid wave) cluster(cid) wild(H) reps(`B')
local dl = _b[H]
local dl_se = _se[H]
local dl_wp = e(wild_p)
local dl_N = e(N)
restore

*------------------------------------------------------------------ D. step 36's rule
local t = invttail(`G_th' - 1, 0.025)
local q2 "inconclusive"
if `g0' < 0 & `wp_g0' < 0.05 {
    local q2 "rejected: the use gradient was already there in 2010-16"
}
else if `th' < 0 & `wp_th' < 0.05 {
    local q2 "supported"
}
else if `th' > -0.2 & `wp_bench' < 0.05 {
    local q2 "rejected: the widening among daily users is smaller than 0.2 points"
}
tempname D
postfile `D' str48 item double value using "$SO/eb_decision`SFX'.dta", replace
post `D' ("young respondents in the main model") (`N_th')
post `D' ("countries (clusters)") (`G_th')
post `D' ("g0 (2010-16 gradient)") (`g0')
post `D' ("g0 wild p") (`wp_g0')
post `D' ("theta (2021-25 minus 2010-16)") (`th')
post `D' ("theta 95% low") (`th' - `t' * `se_th')
post `D' ("theta 95% high") (`th' + `t' * `se_th')
post `D' ("theta wild p") (`wp_th')
post `D' ("wild p of theta = -0.2") (`wp_bench')
post `D' ("Q2 supported (1 = yes)") ("`q2'" == "supported")
post `D' ("Q2 rejected (1 = yes)") (substr("`q2'", 1, 8) == "rejected")
post `D' ("panel delta (per 10 pp daily use at 18-29)") (`dl')
post `D' ("panel delta se") (`dl_se')
post `D' ("panel delta wild p") (`dl_wp')
post `D' ("panel cells") (`dl_N')
postclose `D'
preserve
use "$SO/eb_decision`SFX'.dta", clear
export delimited using "$SO/eb_decision`SFX'.csv", replace
list, noobs
restore
display as result "Q2 under step 36's rule, 27 EU member states: `q2'"

*------------------------------------------------------------------ E. figures
* the fieldwork month of each wave on the axis
local XL `"2010.9 "Nov 2010" 2014.9 "Nov 2014" 2015.9 "Nov 2015" 2016.9 "Nov 2016" 2017.9 "Nov 2017" 2018.9 "Nov 2018" 2019.9 "Nov 2019" 2021.2 "Feb 2021" 2022.1 "Jan 2022" 2023.1 "Jan 2023" 2023.8 "Oct 2023" 2024.8 "Oct 2024" 2025.8 "Oct 2025""'
graph set window fontface "Arial"
set scheme stcolor
local BLUE "42 120 214"
local INK  "11 11 11"
local INK2 "82 81 78"
local GRID "230 229 225"
foreach v in main ph {
    if "`v'" == "main" {
        use "$SO/eb_wave_gradient.dta", clear
        local out "$FIG/fig_eb_t3.png"
        local ttl "Extra gender gap among daily social-network users, ages 18-29"
    }
    else {
        use "$SO/eb_wave_gradient`SFX'.dta", clear
        local out "$FIG/fig_eb_t3`SFX'.png"
        local ttl "Extra gender gap among daily social-network users, ages 18-29 (EU-27)"
    }
    twoway (rcap lo hi fdate, lcolor("`BLUE'")) ///
           (connected b fdate, lcolor("`BLUE'") mcolor("`BLUE'") msymbol(O) msize(3pt) lwidth(1pt)), ///
           yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid)) ///
           xscale(range(2010.4 2026.3) lcolor("`INK2'") lwidth(0.5pt)) ///
           xlabel(`XL', angle(45) labsize(7.5pt) labcolor("`INK2'") nogrid) ///
           ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.1f) grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)) ///
           yscale(lcolor("`INK2'") lwidth(0.5pt)) ///
           xtitle("") ytitle("Left-right points (1-10)", size(9pt) color("`INK'")) ///
           title("`ttl'", size(10pt) color("`INK'") position(11)) ///
           legend(off) graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none)) ///
           xsize(6) ysize(3.7) note("Source: Standard Eurobarometer, 2010-2025 (GESIS).", size(7.5pt) color("`INK2'") position(7))
    graph export "`out'", width(1800) replace
}
capture graph close _all
capture graph drop _all
