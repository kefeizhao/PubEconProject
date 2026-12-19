*==============================================================================
* 36_eb_usage.do -- T3, Eurobarometer half: social-network use and the youth gender gap
*                   across the EU, Standard Eurobarometer 2010-2025
*
* Question. The same as step 29 (ESS): is the young gender gap in left-right placement larger,
* and did it widen more, among young people who use social networks more? This tests the
* model's prediction Q2: the internet amplifies gender
* salience, I(1 + eta*h*s_t), with feed sorting s_t rising after 2016, so a use gradient in the
* gap should be absent up to 2016 and appear afterwards. Step 29 measured use as time online
* (2016-24); this step measures social-network use directly and starts in 2010. It is a second
* test of Q2 with its own rule; the two are reported side by side, not pooled.
*
* Data      Standard Eurobarometer, GESIS (search.gesis.org/research_data/ZA<number>), in
*           data/raw/eurobarometer, one Stata file per wave.
*           The 13 autumn waves that carry both the media-use battery (from EB 74.2) and the
*           left-right item D1, per the GESIS trend lists "Media use" and "Left-right
*           self-placement". D1 is not listed for the 2011-13 autumn waves;
*           there is no autumn 2020 wave.
*             wave  EB     ZA    fieldwork        social-network item
*              1    74.2  5449   Nov-Dec 2010     v554 (QD3)
*              2    82.3  5932   Nov 2014         qe3_6
*              3    84.3  6643   Nov 2015         qe3_6
*              4    86.2  6788   Nov 2016         qe3_6
*              5    88.3  6928   Nov 2017         qe3_6
*              6    90.3  7489   Nov 2018         qe3_6
*              7    92.3  7601   Nov-Dec 2019     qd3_6
*              8    94.3  7780   Feb-Mar 2021     qd3_6
*              9    96.3  7848   Jan-Feb 2022     qd3_8
*             10    98.2  7953   Jan-Feb 2023     qf3_7
*             11   100.2  8779   Oct-Nov 2023     qe3_7
*             12   102.2  8905   Oct-Nov 2024     qe3_7
*             13   104.1  9130   Oct-Nov 2025     qe2_7
*           Other variables: isocntry, w1, d1, d10, d11 (2010: v7, v8, v594, v602, v603).
*           The social-network item is not asked in every country and wave (the code
*           tabulates country by wave).
* Periods   base = waves 1-4 (2010-16); middle = waves 5-7 (2017-19); late = waves 8-13 (2021-25).
* Countries Every country with respondents in the base and in the late period: 30 countries,
*           including the United Kingdom (interviewed again in 2024-25), Turkey and North
*           Macedonia (2010 and 2024-25); step 36b repeats the main model without these three.
*           Country = first two letters of isocntry (DE-W and DE-E are Germany; GB-GBN and
*           GB-NIR the United Kingdom); CY-TCC is dropped.
* Coding    y = d1 (1 = left, 10 = right; other codes missing). Social-network use: 1 every day or
*           almost, 2 two or three times a week, 3 about once a week, 4 two or three times a month,
*           5 less often, 6 never, 7 no access (spontaneous); don't know missing. The same seven
*           categories in every wave. Heavy user = every day or almost (category 1), the same
*           threshold in every wave, so it measures absolute use. Female = d10 == 2 (d10 = 3,
*           offered in 2024-25, missing). Young = ages 18-29; older adults = 35-64 (as in step 29).
*
* (i) Main model, young respondents (gaps are women minus men):
*       y = FE(country x wave x heavy) + FE(country x wave x female)
*           + g0 * female x heavy + dm * female x heavy x [middle]
*           + theta * female x heavy x [late] + e
*     g0 is the extra gap among daily users in 2010-16, within country and wave; theta is how
*     much more negative that extra gap became in 2021-25 than in 2010-16.
*     OLS, unweighted (as in the rest of the project); country clusters, t(G-1) intervals and
*     wild cluster bootstrap p (Rademacher, null imposed, 9,999 draws).
* Decision rule for Q2, applied in this order (the rule of step 29):
*     1. Rejected if g0 < 0 with wild p < 0.05: the use gradient was already there in 2010-16.
*     2. Supported if theta < 0 with wild p < 0.05.
*     3. Rejected if the wild test of H0: theta = -0.2 rejects at 5% with theta > -0.2: the
*        extra widening among daily users is smaller than 0.2 points on the 1-10 scale.
*     4. Otherwise inconclusive.
* (ii) Country x wave panel, the second test of T3 (reported with its sign and wild p):
*       D_cw = gap at 18-29 - gap at 35-64 (w1-weighted cell means),
*       D_cw = FE(country) + FE(wave) + delta * H_cw, H_cw = share of 18-29-year-olds who use
*       social networks every day or almost, in tens of percentage points (w1-weighted).
*     Internet as a channel: delta < 0. Internet as the medium of a political shock: delta = 0.
* Checks, all reported: (c1) late = waves 11-13 only (Oct 2023-Nov 2025; drops the 2021-early
*     2023 waves); (c2) base = waves 2-4 only (drops 2010); (c3) weights w1; (c4) any use
*     (categories 1-5) against never or no access instead of the daily split; (c5) the same
*     model at ages 35-64, where the model predicts a weaker gradient; (c6) Spain alone,
*     descriptive: the young gap by wave and by daily or less use.
* Predictions: internet as a channel -> the young gap widens more where
*     and among whom social-network use grew more; internet as the medium of the 2018 shock ->
*     the young gap widens where gender became politically salient, regardless of use.
*
* Output    $SD/eb.dta, $SO/eb_samples.csv, $SO/eb_use.csv, $SO/eb_t3.csv,
*           $SO/eb_wave_gradient.csv, $SO/eb_cells.csv, $SO/eb_spain.csv, $SO/eb_decision.csv,
*           $FIG/fig_eb_t3.png
* Option    global T3EB_STAGE "data": build and check the data, then stop (no estimates).
*==============================================================================
if "$BAR" != "4553" {
    display as text "36_eb_usage runs in the long run only; skipped"
    exit
}
local B 9999
if "$MN_REPS" != "" local B $MN_REPS
local RAW "$RAW/eurobarometer"

*------------------------------------------------------------------ A. read the 13 waves
local za    "5449 5932 6643 6788 6928 7489 7601 7780 7848 7953 8779 8905 9130"
local sn    "v554 qe3_6 qe3_6 qe3_6 qe3_6 qe3_6 qd3_6 qd3_6 qd3_8 qf3_7 qe3_7 qe3_7 qe2_7"
local ebno  "74.2 82.3 84.3 86.2 88.3 90.3 92.3 94.3 96.3 98.2 100.2 102.2 104.1"
local fdate "2010.9 2014.9 2015.9 2016.9 2017.9 2018.9 2019.9 2021.2 2022.1 2023.1 2023.8 2024.8 2025.8"
tempfile ALL
forvalues w = 1/13 {
    local z : word `w' of `za'
    local s : word `w' of `sn'
    local fs : dir "`RAW'" files "*`z'_v*.dta"
    local nf : word count `fs'
    if `nf' != 1 {
        display as error "expected one file ZA`z'_v*.dta in data/raw/eurobarometer, found `nf': 36_eb_usage stops"
        exit 601
    }
    local f : word 1 of `fs'
    if `z' == 5449 {
        use v7 v8 v554 v594 v602 v603 using "`RAW'/`f'", clear
        rename (v7 v8 v554 v594 v602 v603) (isocntry w1 sn d1 d10 d11)
    }
    else {
        use isocntry w1 `s' d1 d10 d11 using "`RAW'/`f'", clear
        rename `s' sn
    }
    * the variables are the ones named in the header
    local l_sn  : variable label sn
    local l_d1  : variable label d1
    local l_d10 : variable label d10
    local l_d11 : variable label d11
    local l_w1  : variable label w1
    assert strpos(upper(`"`l_sn'"'), "ONLINE SOCIAL NETWORKS") > 0
    assert strpos(upper(`"`l_d1'"'), "LEFT-RIGHT") > 0
    assert strpos(upper(`"`l_d10'"'), "GENDER") > 0
    assert strpos(upper(`"`l_d11'"'), "AGE EXACT") > 0
    assert strpos(upper(`"`l_w1'"'), "WEIGHT RESULT FROM TARGET") > 0
    display as text "wave `w' (EB `: word `w' of `ebno'', ZA`z'): `f', " _N " respondents; " `"`l_sn'"'
    tab sn, missing
    label values sn d1 d10 d11 .
    gen byte wave = `w'
    gen str5 eb = "`: word `w' of `ebno''"
    gen double fdate = `: word `w' of `fdate''
    keep isocntry w1 sn d1 d10 d11 wave eb fdate
    if `w' > 1 append using `ALL'
    save `ALL', replace
}
use `ALL', clear
tab isocntry wave if !missing(sn)
drop if upper(isocntry) == "CY-TCC"
gen str2 cntry = upper(substr(isocntry, 1, 2))
gen byte female = d10 == 2 if inlist(d10, 1, 2)
gen double y = d1 if inrange(d1, 1, 10)
gen int age = d11 if inrange(d11, 15, 99)
gen byte heavy = sn == 1 if inrange(sn, 1, 7)
gen byte user = inrange(sn, 1, 5) if inrange(sn, 1, 7)
gen byte period = cond(wave <= 4, 0, cond(wave <= 7, 1, 2))
gen byte ok = !missing(y, heavy, female, age)
bysort cntry: egen byte inbase = max(period == 0 & ok)
bysort cntry: egen byte inlate = max(period == 2 & ok)
tab cntry if !(inbase & inlate) & ok
keep if inbase & inlate
egen int cid = group(cntry)
gen byte young = inrange(age, 18, 29)
gen byte older = inrange(age, 35, 64)
compress
save "$SD/eb.dta", replace

* samples by country and wave, and social-network use at 18-29 by wave
preserve
gen byte n_young = young & ok
gen byte n_older = older & ok
collapse (sum) n_young n_older, by(cntry wave)
reshape wide n_young n_older, i(cntry) j(wave)
list, noobs
export delimited using "$SO/eb_samples.csv", replace
restore
tabstat heavy user if young & ok, by(wave) statistics(mean n)
count if young & ok & !heavy
preserve
keep if young & ok & !missing(w1)
gen byte light = !heavy
gen byte one = 1
* shares are w1-weighted; the counts are unweighted (rawsum)
collapse (mean) heavy user (rawsum) n_light = light n = one [aw = w1], by(wave eb fdate)
list, noobs
export delimited using "$SO/eb_use.csv", replace
restore
if "$T3EB_STAGE" == "data" {
    display as text "T3EB_STAGE = data: stopping before the estimates"
    exit
}

*------------------------------------------------------------------ B. (i) main model and checks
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
postfile `R' str40 model str8 coef double(N G b se lo hi p wild_p) using "$SO/eb_t3.dta", replace
* main: g0 (wild test of g0 = 0), then theta (wild test of theta = 0)
olsfe y fh fhm fhl if young, fe(cwh cwf) cluster(cid) wild(fh) reps(`B')
local g0 = _b[fh]
local wp_g0 = e(wild_p)
eb_post, post(`R') model("main, ages 18-29") coef("fh") wp(`wp_g0')
olsfe y fh fhm fhl if young, fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
local th = _b[fhl]
local se_th = _se[fhl]
local G_th = e(N_clust)
local N_th = e(N)
local wp_th = e(wild_p)
eb_post, post(`R') model("main, ages 18-29") coef("fhm")
eb_post, post(`R') model("main, ages 18-29") coef("fhl") wp(`wp_th')
* the benchmark: wild test of H0: theta = -0.2
gen double yb = y + 0.2 * fhl
olsfe yb fh fhm fhl if young, fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
local wp_bench = e(wild_p)
drop yb
* (c1) late = waves 11-13 only
olsfe y fh fhm fhl if young & !inlist(wave, 8, 9, 10), fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
eb_post, post(`R') model("c1 late = Oct 2023-2025") coef("fh")
eb_post, post(`R') model("c1 late = Oct 2023-2025") coef("fhl") wp(`e(wild_p)')
* (c2) base = 2014-16 only
olsfe y fh fhm fhl if young & wave != 1, fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
eb_post, post(`R') model("c2 base = 2014-16") coef("fh")
eb_post, post(`R') model("c2 base = 2014-16") coef("fhl") wp(`e(wild_p)')
* (c3) weights w1
quietly regress y fh fhm fhl i.cwh i.cwf [pw = w1] if young, vce(cluster cid)
eb_post, post(`R') model("c3 weights w1") coef("fh")
eb_post, post(`R') model("c3 weights w1") coef("fhl")
* (c4) any use instead of daily use
gen byte fu  = female * user
gen byte fum = fu * (period == 1)
gen byte ful = fu * (period == 2)
egen long cwu = group(cntry wave user)
olsfe y fu fum ful if young, fe(cwu cwf) cluster(cid) wild(ful) reps(`B')
eb_post, post(`R') model("c4 any use vs never") coef("fu")
eb_post, post(`R') model("c4 any use vs never") coef("ful") wp(`e(wild_p)')
* (c5) ages 35-64
olsfe y fh fhm fhl if older, fe(cwh cwf) cluster(cid) wild(fhl) reps(`B')
eb_post, post(`R') model("c5 ages 35-64") coef("fh")
eb_post, post(`R') model("c5 ages 35-64") coef("fhl") wp(`e(wild_p)')
postclose `R'
preserve
use "$SO/eb_t3.dta", clear
export delimited using "$SO/eb_t3.csv", replace
list, noobs abbreviate(12)
restore

* the gradient wave by wave (for the figure)
tempname E
postfile `E' int wave double(fdate b se lo hi) using "$SO/eb_wave_gradient.dta", replace
olsfe y fhw1-fhw13 if young, fe(cwh cwf) cluster(cid)
local t = invttail(e(N_clust) - 1, 0.025)
forvalues w = 1/13 {
    post `E' (`w') (`: word `w' of `fdate'') (_b[fhw`w']) (_se[fhw`w']) ///
        (_b[fhw`w'] - `t' * _se[fhw`w']) (_b[fhw`w'] + `t' * _se[fhw`w'])
}
postclose `E'
preserve
use "$SO/eb_wave_gradient.dta", clear
export delimited using "$SO/eb_wave_gradient.csv", replace
list, noobs
restore

* (c6) Spain, descriptive
preserve
keep if cntry == "ES" & young & ok & !missing(w1)
gen byte one = 1
collapse (mean) y (rawsum) n = one [aw = w1], by(wave heavy female)
reshape wide y n, i(wave heavy) j(female)
gen double gap = y1 - y0
list, noobs
export delimited using "$SO/eb_spain.csv", replace
restore

*------------------------------------------------------------------ C. (ii) country x wave panel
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
save "$SO/eb_cells.dta", replace
export delimited using "$SO/eb_cells.csv", replace
olsfe D H, fe(cid wave) cluster(cid) wild(H) reps(`B')
local dl = _b[H]
local dl_se = _se[H]
local dl_wp = e(wild_p)
local dl_N = e(N)
restore

*------------------------------------------------------------------ D. decision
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
postfile `D' str48 item double value using "$SO/eb_decision.dta", replace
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
use "$SO/eb_decision.dta", clear
export delimited using "$SO/eb_decision.csv", replace
list, noobs
restore
display as result "Q2 (amplifier), Eurobarometer: `q2'"

*------------------------------------------------------------------ E. figure
use "$SO/eb_wave_gradient.dta", clear
local XL `"2010.9 "Nov 2010" 2014.9 "Nov 2014" 2015.9 "Nov 2015" 2016.9 "Nov 2016" 2017.9 "Nov 2017" 2018.9 "Nov 2018" 2019.9 "Nov 2019" 2021.2 "Feb 2021" 2022.1 "Jan 2022" 2023.1 "Jan 2023" 2023.8 "Oct 2023" 2024.8 "Oct 2024" 2025.8 "Oct 2025""'
graph set window fontface "Arial"
set scheme stcolor
local BLUE "42 120 214"
local INK  "11 11 11"
local INK2 "82 81 78"
local GRID "230 229 225"
twoway (rcap lo hi fdate, lcolor("`BLUE'")) ///
       (connected b fdate, lcolor("`BLUE'") mcolor("`BLUE'") msymbol(O) msize(3pt) lwidth(1pt)), ///
       yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid)) ///
       xscale(range(2010.4 2026.3) lcolor("`INK2'") lwidth(0.5pt)) ///
       xlabel(`XL', angle(45) labsize(7.5pt) labcolor("`INK2'") nogrid) ///
       ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.1f) grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)) ///
       yscale(lcolor("`INK2'") lwidth(0.5pt)) ///
       xtitle("") ytitle("Left-right points (1-10)", size(9pt) color("`INK'")) ///
       title("Extra gender gap among daily social-network users, ages 18-29", size(10pt) color("`INK'") position(11)) ///
       legend(off) graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none)) ///
       xsize(6) ysize(3.7) note("Source: Standard Eurobarometer, 2010-2025 (GESIS).", size(7.5pt) color("`INK2'") position(7))
graph export "$FIG/fig_eb_t3.png", width(1800) replace
capture graph close _all
capture graph drop _all
