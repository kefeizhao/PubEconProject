*==============================================================================
* 29_ess_usage.do -- T3: time online and the youth gender gap across Europe
*                     European Social Survey, rounds 8-11 (2016-2024)
*
* Question. T3 moves from access, which no longer varies, to use, which still does: is the
* young gender gap in left-right placement larger, and did it widen more, among young people
* who spend more time online? This tests the model's prediction Q2: the internet amplifies
* gender salience, I(1 + eta*h*s_t), with feed sorting s_t rising after 2016, so a use
* gradient in the gap should be absent in 2016 and appear afterwards.
*
* Data      ESS data from the ESS data portal (https://ess.sikt.no), in data/raw/ess, unzipped
*           by code/build/unzip.do to data/derived/ess/extracted (any folder depth of one), all
*           countries: round 8 (2016-17), round 9 (2018-19), round 10 (2020-22; one file for the
*           face-to-face countries and one for the self-completion countries, Spain among the
*           latter) and round 11 (2023-24), either as the integrated files of each round or as one
*           Datafile Builder file with rounds 8, 9, 10, 10SC and 11. Each country and round must
*           be in one file only (the step stops if a respondent appears twice).
*           Round 12 (fieldwork 2025-26) is not yet released.
*           Variables: essround, cntry, gndr, agea, lrscale (0-10), netusoft (internet use
*           frequency; 1 = never), netustm (minutes online on a typical day, asked of users, from
*           round 8), pspwght, pweight, anweight.
* Countries Every country observed in round 8 and in round 10 or 11.
* Coding    y = lrscale (0 = left, 10 = right; other codes missing). Minutes online = netustm
*           (0-1440; other codes missing), and 0 for those who never use the internet.
*           Young = ages 18-29; older adults = 35-64. Heavy user = more minutes than the median
*           among 18-29-year-olds in round 8 (all countries pooled, unweighted); the same
*           threshold in every round, so it measures absolute time online.
*
* (i) Main model, young respondents (gaps are women minus men):
*       y = FE(country x round x heavy) + FE(country x round x female)
*           + g8 * female x heavy + d9 * female x heavy x [round 9]
*           + theta * female x heavy x [round 10 or 11] + e
*     g8 is the extra gap among heavy users in round 8 (2016-17), within country and round;
*     theta is how much more negative that extra gap became in rounds 10-11 than in round 8.
*     OLS, unweighted (as in the rest of the project); country clusters, t(G-1) intervals and
*     wild cluster bootstrap p (Rademacher, null imposed, 9,999 draws).
* Decision rule for Q2, applied in this order:
*     1. Rejected if g8 < 0 with wild p < 0.05: the use gradient was already there in 2016.
*     2. Supported if theta < 0 with wild p < 0.05.
*     3. Rejected if the wild test of H0: theta = -0.2 rejects at 5% with theta > -0.2: the
*        extra widening among heavy users is smaller than 0.2 points on the 0-10 scale.
*     4. Otherwise inconclusive.
*     The benchmark is 0.2 points. For scale only: Spain's 19-24 gap in the 2024-26 CIS
*     barometers is -0.97 on the 1-10 scale (windows.csv).
* (ii) Country x round panel, the second test of T3 (reported with its sign and wild p):
*       D_cr = gap at 18-29 - gap at 35-64 (pspwght-weighted cell means),
*       D_cr = FE(country) + FE(round) + delta * H_cr, H_cr = mean daily hours online at 18-29.
*     Internet as a channel: delta < 0. Internet as the medium of a political shock: delta = 0.
* Checks, all reported: (c1) late = round 11 only; (c2) without the round-10 interviews of the
*     countries that ran round 10 by self-completion (AT, CY, DE, ES, IL, LV, PL, RS, SE);
*     (c3) analysis weights (anweight); (c4) daily hours online (capped at 12) instead of the
*     heavy-user split, within bins of time online; (c5) the same model at ages 35-64, where the
*     model predicts a weaker gradient; (c6) Spain alone, descriptive: the young gap by
*     round and by heavy or light use.
* Predictions: internet as a channel -> the young gap widens more where
*     and among whom online time grew more; internet as the medium of the 2018 shock -> the
*     young gap widens where gender became politically salient, regardless of use.
*
* Output    $SD/ess.dta, $SO/ess_samples.csv, $SO/ess_t3.csv, $SO/ess_round_gradient.csv,
*           $SO/ess_cells.csv, $SO/ess_spain.csv, $SO/ess_decision.csv, $FIG/fig_ess_t3.png
* Option    global T3_STAGE "data": build and check the data, then stop (no estimates).
*==============================================================================
if "$BAR" != "4553" {
    display as text "29_ess_usage runs in the long run only; skipped"
    exit
}
local B 9999
if "$MN_REPS" != "" local B $MN_REPS
local EX "$DER/ess/extracted"

*------------------------------------------------------------------ A. read every ESS file (.dta)
local paths ""
local fs : dir "`EX'" files "*.dta"
foreach f of local fs {
    local paths `"`paths' "`EX'/`f'""'
}
local ds : dir "`EX'" dirs "*"
foreach d of local ds {
    local fs : dir "`EX'/`d'" files "*.dta"
    foreach f of local fs {
        local paths `"`paths' "`EX'/`d'/`f'""'
    }
}
if `"`paths'"' == "" {
    display as text "No ESS .dta files in data/derived/ess/extracted: 29_ess_usage stops before reading any data"
    exit
}
local V "essround cntry idno gndr agea lrscale netusoft netustm pspwght pweight anweight"
tempfile ALL
local first 1
foreach p of local paths {
    * read only the variables used here (a Datafile Builder file can hold thousands)
    quietly describe using "`p'", varlist
    local have `r(varlist)'
    local keep : list V & have
    local hasround : list posof "essround" in keep
    if !`hasround' {
        display as text "skipped (no essround): `p'"
        continue
    }
    quietly use `keep' using "`p'", clear
    quietly keep if inrange(essround, 8, 11)
    if _N == 0 {
        display as text "skipped (no round 8-11 respondents): `p'"
        continue
    }
    quietly summarize essround
    display as text "`p': round " r(min) "-" r(max) ", " _N " respondents; kept: `keep'"
    if !`first' quietly append using `ALL'
    quietly save `ALL', replace
    local first 0
}
if `first' {
    display as text "No ESS respondents from rounds 8-11 in data/derived/ess/extracted: 29_ess_usage stops"
    exit
}
use `ALL', clear
* each respondent once: two files must not hold the same country and round
capture isid essround cntry idno, missok
if _rc {
    duplicates tag essround cntry idno, generate(dup)
    tab cntry essround if dup
    display as error "the same respondents are in two files (for example a country file next to the integrated files): keep one copy of each country and round in data/derived/ess/extracted"
    exit 459
}
tab cntry essround
foreach v in anweight pspwght pweight {
    capture confirm variable `v'
    if _rc gen double `v' = .
}
* analysis weight where a file lacks it (ESS definition: pspwght x pweight x 10,000)
replace anweight = pspwght * pweight * 10000 if missing(anweight) & !missing(pspwght, pweight)
* response codes, for the log
foreach v in gndr netusoft {
    local vl : value label `v'
    if "`vl'" != "" label list `vl'
}
gen byte female = gndr == 2 if inlist(gndr, 1, 2)
gen double y = lrscale if inrange(lrscale, 0, 10)
gen int age = agea if inrange(agea, 15, 110)
gen double mins = netustm if inrange(netustm, 0, 1440)
* never users: no minutes asked; they spend 0 minutes online
count if netusoft == 1 & inrange(netustm, 1, 1440)
replace mins = 0 if missing(mins) & netusoft == 1
gen double hours = min(mins, 720) / 60 if !missing(mins)
gen byte ok = !missing(y, mins, female, age)
bysort cntry: egen byte in8 = max(essround == 8 & ok)
bysort cntry: egen byte inlate = max(inlist(essround, 10, 11) & ok)
keep if in8 & inlate
egen int cid = group(cntry)
gen byte young = inrange(age, 18, 29)
gen byte older = inrange(age, 35, 64)
quietly summarize mins if essround == 8 & young & ok, detail
local thr = r(p50)
display as result "heavy-user threshold (median minutes a day at 18-29 in round 8): `thr'"
gen byte heavy = mins > `thr' if !missing(mins)
gen byte sc10 = essround == 10 & inlist(cntry, "AT", "CY", "DE", "ES", "IL", "LV", "PL", "RS", "SE")
compress
save "$SD/ess.dta", replace

* samples by country and round, and time online by round
preserve
gen byte n_young = young & ok
gen byte n_older = older & ok
collapse (sum) n_young n_older, by(cntry essround)
reshape wide n_young n_older, i(cntry) j(essround)
list, noobs
export delimited using "$SO/ess_samples.csv", replace
restore
tabstat mins heavy if young & ok, by(essround) statistics(mean p50 n)
if "$T3_STAGE" == "data" {
    display as text "T3_STAGE = data: stopping before the estimates"
    exit
}

*------------------------------------------------------------------ B. (i) main model and checks
gen byte fh  = female * heavy
gen byte fh9 = fh * (essround == 9)
gen byte fhl = fh * inlist(essround, 10, 11)
forvalues r = 8/11 {
    gen byte fhr`r' = fh * (essround == `r')
}
egen long crh = group(cntry essround heavy)
egen long crf = group(cntry essround female)

capture program drop t3_post
program define t3_post
    * t3_post, post() model() coef() [wp()]: posts the coefficient of the last estimation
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
postfile `R' str40 model str8 coef double(N G b se lo hi p wild_p) using "$SO/ess_t3.dta", replace
* main: g8 (wild test of g8 = 0), then theta (wild test of theta = 0)
olsfe y fh fh9 fhl if young, fe(crh crf) cluster(cid) wild(fh) reps(`B')
local g8 = _b[fh]
local wp_g8 = e(wild_p)
t3_post, post(`R') model("main, ages 18-29") coef("fh") wp(`wp_g8')
olsfe y fh fh9 fhl if young, fe(crh crf) cluster(cid) wild(fhl) reps(`B')
local th = _b[fhl]
local se_th = _se[fhl]
local G_th = e(N_clust)
local wp_th = e(wild_p)
t3_post, post(`R') model("main, ages 18-29") coef("fh9")
t3_post, post(`R') model("main, ages 18-29") coef("fhl") wp(`wp_th')
* the benchmark: wild test of H0: theta = -0.2
gen double yb = y + 0.2 * fhl
olsfe yb fh fh9 fhl if young, fe(crh crf) cluster(cid) wild(fhl) reps(`B')
local wp_bench = e(wild_p)
drop yb
* (c1) late = round 11 only
olsfe y fh fh9 fhl if young & essround != 10, fe(crh crf) cluster(cid) wild(fhl) reps(`B')
t3_post, post(`R') model("c1 late = round 11") coef("fh")
t3_post, post(`R') model("c1 late = round 11") coef("fhl") wp(`e(wild_p)')
* (c2) without the self-completion interviews of round 10
olsfe y fh fh9 fhl if young & !sc10, fe(crh crf) cluster(cid) wild(fhl) reps(`B')
t3_post, post(`R') model("c2 without round-10 self-completion") coef("fh")
t3_post, post(`R') model("c2 without round-10 self-completion") coef("fhl") wp(`e(wild_p)')
* (c3) analysis weights
quietly regress y fh fh9 fhl i.crh i.crf [pw = anweight] if young, vce(cluster cid)
t3_post, post(`R') model("c3 analysis weights") coef("fh")
t3_post, post(`R') model("c3 analysis weights") coef("fhl")
* (c4) daily hours online, within bins of time online
gen byte hbin = 0 if mins == 0
replace hbin = 1 if inrange(mins, 1, 60)
replace hbin = 2 if inrange(mins, 61, 120)
replace hbin = 3 if inrange(mins, 121, 240)
replace hbin = 4 if mins > 240 & !missing(mins)
egen long crb = group(cntry essround hbin)
gen double fhh  = female * hours
gen double fhh9 = fhh * (essround == 9)
gen double fhhl = fhh * inlist(essround, 10, 11)
olsfe y fhh fhh9 fhhl if young, fe(crb crf) cluster(cid) wild(fhhl) reps(`B')
t3_post, post(`R') model("c4 hours online (per hour)") coef("fhh")
t3_post, post(`R') model("c4 hours online (per hour)") coef("fhhl") wp(`e(wild_p)')
* (c5) ages 35-64
olsfe y fh fh9 fhl if older, fe(crh crf) cluster(cid) wild(fhl) reps(`B')
t3_post, post(`R') model("c5 ages 35-64") coef("fh")
t3_post, post(`R') model("c5 ages 35-64") coef("fhl") wp(`e(wild_p)')
postclose `R'
preserve
use "$SO/ess_t3.dta", clear
export delimited using "$SO/ess_t3.csv", replace
list, noobs abbreviate(12)
restore

* the gradient round by round (for the figure)
tempname E
postfile `E' int round double(b se lo hi) using "$SO/ess_round_gradient.dta", replace
olsfe y fhr8 fhr9 fhr10 fhr11 if young, fe(crh crf) cluster(cid)
local t = invttail(e(N_clust) - 1, 0.025)
forvalues r = 8/11 {
    post `E' (`r') (_b[fhr`r']) (_se[fhr`r']) (_b[fhr`r'] - `t' * _se[fhr`r']) (_b[fhr`r'] + `t' * _se[fhr`r'])
}
postclose `E'
preserve
use "$SO/ess_round_gradient.dta", clear
export delimited using "$SO/ess_round_gradient.csv", replace
list, noobs
restore

* (c6) Spain, descriptive
preserve
keep if cntry == "ES" & young & ok & !missing(pspwght)
collapse (mean) y (count) n = y [aw = pspwght], by(essround heavy female)
reshape wide y n, i(essround heavy) j(female)
gen double gap = y1 - y0
list, noobs
export delimited using "$SO/ess_spain.csv", replace
restore

*------------------------------------------------------------------ C. (ii) country x round panel
preserve
keep if ok & (young | older) & !missing(pspwght)
gen byte grp = young
collapse (mean) y [aw = pspwght], by(cid cntry essround grp female)
reshape wide y, i(cid cntry essround grp) j(female)
gen double gap = y1 - y0
keep cid cntry essround grp gap
reshape wide gap, i(cid cntry essround) j(grp)
gen double D = gap1 - gap0
tempfile GAPS
save `GAPS'
restore
preserve
keep if ok & young & !missing(pspwght)
collapse (mean) H = hours [aw = pspwght], by(cid cntry essround)
merge 1:1 cid essround using `GAPS', keep(match) nogenerate
label variable D "Young (18-29) minus older (35-64) gender gap, women minus men"
label variable H "Mean daily hours online at 18-29"
save "$SO/ess_cells.dta", replace
export delimited using "$SO/ess_cells.csv", replace
olsfe D H, fe(cid essround) cluster(cid) wild(H) reps(`B')
local dl = _b[H]
local dl_se = _se[H]
local dl_wp = e(wild_p)
restore

*------------------------------------------------------------------ D. decision
local t = invttail(`G_th' - 1, 0.025)
local q2 "inconclusive"
if `g8' < 0 & `wp_g8' < 0.05 {
    local q2 "rejected: the use gradient was already there in round 8"
}
else if `th' < 0 & `wp_th' < 0.05 {
    local q2 "supported"
}
else if `th' > -0.2 & `wp_bench' < 0.05 {
    local q2 "rejected: the widening among heavy users is smaller than 0.2 points"
}
tempname D
postfile `D' str48 item double value using "$SO/ess_decision.dta", replace
post `D' ("heavy-user threshold, minutes a day") (`thr')
post `D' ("g8 (round 8 gradient)") (`g8')
post `D' ("g8 wild p") (`wp_g8')
post `D' ("theta (rounds 10-11 minus round 8)") (`th')
post `D' ("theta 95% low") (`th' - `t' * `se_th')
post `D' ("theta 95% high") (`th' + `t' * `se_th')
post `D' ("theta wild p") (`wp_th')
post `D' ("wild p of theta = -0.2") (`wp_bench')
post `D' ("Q2 supported (1 = yes)") ("`q2'" == "supported")
post `D' ("Q2 rejected (1 = yes)") (substr("`q2'", 1, 8) == "rejected")
post `D' ("panel delta (per daily hour at 18-29)") (`dl')
post `D' ("panel delta se") (`dl_se')
post `D' ("panel delta wild p") (`dl_wp')
postclose `D'
preserve
use "$SO/ess_decision.dta", clear
export delimited using "$SO/ess_decision.csv", replace
list, noobs
restore
display as result "Q2 (amplifier): `q2'"

*------------------------------------------------------------------ E. figure
use "$SO/ess_round_gradient.dta", clear
graph set window fontface "Arial"
set scheme stcolor
local BLUE "42 120 214"
local INK  "11 11 11"
local INK2 "82 81 78"
local GRID "230 229 225"
twoway (rcap lo hi round, lcolor("`BLUE'")) ///
       (connected b round, lcolor("`BLUE'") mcolor("`BLUE'") msymbol(O) msize(3pt) lwidth(1pt)), ///
       yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid)) ///
       xscale(range(7.6 11.4) lcolor("`INK2'") lwidth(0.5pt)) ///
       xlabel(8 "2016-17" 9 "2018-19" 10 "2020-22" 11 "2023-24", labsize(8.5pt) labcolor("`INK2'") nogrid) ///
       ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.1f) grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)) ///
       yscale(lcolor("`INK2'") lwidth(0.5pt)) ///
       xtitle("") ytitle("Left-right points (0-10)", size(9pt) color("`INK'")) ///
       title("Extra gender gap among heavy internet users, ages 18-29", size(10pt) color("`INK'") position(11)) ///
       legend(off) graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none)) ///
       xsize(6) ysize(3.4) note("Source: European Social Survey, rounds 8-11.", size(7.5pt) color("`INK2'") position(7))
graph export "$FIG/fig_ess_t3.png", width(1800) replace
capture graph close _all
capture graph drop _all
