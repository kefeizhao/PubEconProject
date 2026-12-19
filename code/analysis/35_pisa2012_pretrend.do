*==============================================================================
* 35_pisa2012_pretrend.do -- T1, PISA half: pre-period check with PISA 2012
*
* Question. Step 28 compares time online at 15 in PISA 2015 (born 1999, five teen years in
* 2010-16) and PISA 2018 (born 2002, two): -3b is the change from 2015 to 2018 in the slope
* of daily minutes online on C_r. Was the slope already changing before? PISA 2012 (born
* 1996) has the same number of teen years in 2010-16 as PISA 2015 (W = 5 for both), so
* Z = C_r x W is the same for the two cohorts: the instrument predicts no change in the slope
* on C_r between 2012 and 2015. A change there is a trend that does not come from the teen
* years under fast broadband. This check does not change the verdict of T1 (step 28,
* pisa_decision.csv).
*
* Data      2012: INEE's PISA 2012 student file for Spain:
*             data/raw/pisa/inee/Alumnos SPSS_ESP_STU12_DEC03_SPSS.sav (25,313 students, 635
*             variables, the national sample with the regional extensions).
*           2015: step 28's sample (Spain's regional samples, $SD/pisa_spain.dta, cycle 2015),
*             unchanged; 2018 from the same file, for secondary result (v) only.
*           Source notes, from the 2012 dictionary:
*           - Community. STRATUM = "ESP" + PISA region code (characters 4-5; the numbering of
*             2015: Spanish alphabetical order, 10 Extremadura, 11 Galicia, 12 La Rioja,
*             13 Madrid, 14 Murcia, 15 Navarra, 16 Basque Country, 17 Valencia, 18 Ceuta and
*             Melilla) + national stratum (characters 6-7, 01-40). Every stratum label names its
*             community (e.g. ESP1020 "Extremadura, private"; ESP1737 "Valencia, public"). The
*             community is taken from the stratum number with the table below and checked
*             against the region code; SUBNATIO, which adjudicates 14 communities (Canarias,
*             Castilla-La Mancha and Valencia are "rest of the country", 7240000), is checked
*             where it names a community.
*           - Time online. IC06Q01 "Internet out-of-school - Weekday" and IC07Q01 "Internet
*             out-of-school - Weekend", string codes 01-07 = No time; 1-30 minutes; 31-60
*             minutes; between 1 and 2 hours; between 2 and 4 hours; between 4 and 6 hours;
*             more than 6 hours; 97-99 = N/A, invalid, missing. These are the seven bins of
*             2015's IC006Q01TA and IC007Q01TA, so the midpoints of step 28 apply. Stata drops
*             the value labels of string variables, and imports the codes 97-99 as empty
*             strings (1,087 and 1,107 in the 17 communities: the counts of 97-99 in the
*             file), so the check is on the answers: the number of codes 01-07 in the 17
*             communities must equal the count in the SPSS file: IC06Q01 24,046 (and 105 N/A,
*             15 invalid, 967 missing); IC07Q01 24,026 (105, 14, 988).
*           - IC01Q04 "At Home - Internet connection": 1 yes and I use it, 2 yes but I don't
*             use it, 3 no (the scale of 2015's IC001Q04TA). ST04Q01 sex: 1 female, 2 male.
*             W_FSTUWT final student weight.
*           - The 2012 activity items (IC08) ask about using a computer; 2015's ask about
*             digital devices. They are not used.
* Units     17 autonomous communities (Ceuta and Melilla dropped). C_r and its standardisation
*           as in steps 25, 27 and 28.
* Model     y_irc = a_r + d_c + beta (C_r x 1[c = 2015]) + e, PISA 2012 and 2015 only, OLS,
*           unweighted (as in step 28); community clusters (17): t(16) intervals and wild
*           cluster bootstrap p (Rademacher, null imposed, 9,999 draws). Girls and boys
*           separately. beta = change in the slope of the outcome on C_r from 2012 to 2015,
*           in the units of step 28's -3b (the change from 2015 to 2018).
* Primary outcome: daily minutes online outside school = (5 x weekday + 2 x weekend day) / 7,
*           midpoints 0, 15, 45, 90, 180, 300, 420, as in step 28.
*
* Reading rule, for each sex, with L = -3b from step 28 (pisa_t1.csv, min_day, that sex),
* in order:
*   "trend":                  beta has the sign of L and wild p < 0.05: the 2012-15 slope
*                             already moved in the direction of the 2015-18 change, so step 28's
*                             b cannot be read as an effect of the teen years under fast lines;
*   "opposite pre-trend":     beta has the sign opposite to L and wild p < 0.05;
*   "no pre-trend, later change larger": wild p >= 0.05 and the wild test of H0: beta = L
*                             rejects at 5% with |beta| < |L| on the side of zero (beta below L
*                             when L > 0, above L when L < 0);
*   "uninformative":          otherwise (no pre-trend detected, but a pre-trend as large as the
*                             2015-18 change is not excluded).
*   A beta of the opposite sign to L and larger in size, with wild p >= 0.05, falls under
*   "otherwise"; the text printed for "otherwise" says only that the rule does not classify
*   the result.
*
* Secondary results, all reported (none enters the reading)
*   (i)   weekday minutes and weekend-day minutes separately;
*   (ii)  an internet connection at home that the student uses (%);
*   (iii) the primary outcome as the category number (1-7);
*   (iv)  the primary model with final student weights;
*   (v)   2012, 2015 and 2018 together: y = a_r + d_c + lambda (C_r x t) + delta (C_r x 1[2018]),
*         t = 0, 1, 2 for 2012, 2015, 2018. delta is the 2015-18 change in the slope minus the
*         2012-15 change (the deviation from a linear trend in the slope); -delta/3 is step 28's
*         b net of that trend. Girls and boys;
*   (vi)  girls minus boys in beta (fully interacted model).
*
* Inputs    $RAW/pisa/inee/Alumnos SPSS_ESP_STU12_DEC03_SPSS.sav, $SD/pisa_spain.dta and
*           $SO/pisa_t1.csv (step 28), $DER/cnmc/province_market_structure_2007.csv
* Output    $SD/pisa_1215.dta, $SO/pisa12_samples.csv, $SO/pisa12_items.csv,
*           $SO/pisa12_pretrend.csv, $SO/pisa12_decision.csv
* Option    global T1_STAGE "data": build and check the data, then stop (no estimates).
*==============================================================================
if "$BAR" != "4553" {
    display as text "35_pisa2012_pretrend runs in the long run only; skipped"
    exit
}
local B 9999
if "$MN_REPS" != "" local B $MN_REPS
local F12 "$RAW/pisa/inee/Alumnos SPSS_ESP_STU12_DEC03_SPSS.sav"
confirm file "`F12'"
confirm file "$SD/pisa_spain.dta"
confirm file "$SO/pisa_t1.csv"

*------------------------------------------------------------------ A. PISA 2012 (INEE file)
quietly import spss CNT STRATUM SUBNATIO ST03Q02 ST04Q01 IC01Q04 IC06Q01 IC07Q01 W_FSTUWT ///
    using "`F12'", clear
display as text "PISA 2012, INEE file: " _N " students"
assert _N == 25313
assert strtrim(CNT) == "ESP"
replace STRATUM  = strtrim(STRATUM)
replace SUBNATIO = strtrim(SUBNATIO)
assert substr(STRATUM, 1, 3) == "ESP" & strlen(STRATUM) == 7
* national stratum (characters 6-7) -> INE code of the community, from the stratum labels:
* 01-02 Andalusia, 03-04 Aragon, 05-06 Asturias, 07-08 Balearic Islands, 09-10 Canary Islands,
* 11-12 Cantabria, 13-14 Castile and Leon, 15-16 Castile-La Mancha, 17-18 Catalonia,
* 19-20 Extremadura, 21-22 Galicia, 23-24 La Rioja, 25-26 Madrid, 27-28 Murcia, 29-30 Navarra,
* 31-36 Basque Country, 37-38 Valencia, 39-40 Ceuta and Melilla
gen byte ss = real(substr(STRATUM, 6, 2))
recode ss (1/2=1) (3/4=2) (5/6=3) (7/8=4) (9/10=5) (11/12=6) (13/14=7) (15/16=8) (17/18=9) ///
    (19/20=11) (21/22=12) (23/24=17) (25/26=13) (27/28=14) (29/30=15) (31/36=16) (37/38=10) ///
    (39/40=18) (else=.), gen(cc)
assert !missing(cc)
* check 1: the PISA region code (characters 4-5) names the same community
gen byte preg = real(substr(STRATUM, 4, 2))
recode preg (1=1) (2=2) (3=3) (4=4) (5=5) (6=6) (7=7) (8=8) (9=9) (10=11) (11=12) (12=17) ///
    (13=13) (14=14) (15=15) (16=16) (17=10) (18=18) (else=.), gen(cc_reg)
assert cc_reg == cc
* check 2: SUBNATIO, where it adjudicates a community, has the same region code
assert substr(SUBNATIO, 1, 3) == "724" & strlen(SUBNATIO) == 7
gen byte sreg = real(substr(SUBNATIO, 4, 2))
tab sreg cc, missing
assert sreg == preg if sreg != 0
* Canarias, Castilla-La Mancha and Valencia are not adjudicated in 2012
assert sreg == 0 if inlist(cc, 5, 8, 10)
tab ST03Q02, missing
drop ss preg cc_reg sreg SUBNATIO
keep if inrange(cc, 1, 17)

* outcomes: string codes 01-07 are answers; anything else is N/A, invalid or missing. The
* number of answers must equal the count read from the SPSS file (17 communities).
local N_IC06Q01 24046
local N_IC07Q01 24026
foreach v in IC06Q01 IC07Q01 {
    replace `v' = strtrim(`v')
    display as text "`v': codes other than 01-07 as imported by Stata"
    tab `v' if !ustrregexm(`v', "^0[1-7]$"), missing
    quietly count if ustrregexm(`v', "^0[1-7]$")
    assert r(N) == `N_`v''
    gen int n_`v' = real(`v') if ustrregexm(`v', "^0[1-7]$")
    recode n_`v' (1=0) (2=15) (3=45) (4=90) (5=180) (6=300) (7=420), gen(m_`v')
}
assert "`: label (ST04Q01) 1'" == "Female" & "`: label (ST04Q01) 2'" == "Male"
assert "`: label (IC01Q04) 1'" == "Yes, and I use it" & "`: label (IC01Q04) 3'" == "No"
gen byte female = ST04Q01 == 1 if inlist(ST04Q01, 1, 2)
gen double min_wd  = m_IC06Q01
gen double min_we  = m_IC07Q01
gen double min_day = (5 * min_wd + 2 * min_we) / 7
gen double cat_day = (5 * n_IC06Q01 + 2 * n_IC07Q01) / 7
gen double home_net = 100 * (IC01Q04 == 1) if inrange(IC01Q04, 1, 3)
gen int cycle = 2012
gen byte W = 5
keep cycle W cc female min_day min_wd min_we cat_day home_net W_FSTUWT
tempfile P12
save `P12'

*------------------------------------------------------------------ B. append 2015 and 2018 (step 28)
use cycle W cc female min_day min_wd min_we cat_day home_net W_FSTUWT using "$SD/pisa_spain.dta", clear
assert inlist(cycle, 2015, 2018)
assert W == 5 if cycle == 2015
append using `P12'
assert inrange(cc, 1, 17)
label variable min_day "Minutes online outside school per day (weekday and weekend, category midpoints)"
compress
save "$SD/pisa_1215.dta", replace

* samples by cycle, community and sex (students with the primary outcome)
preserve
gen byte has_min = !missing(min_day)
collapse (sum) n = has_min, by(cycle female cc)
drop if missing(female)
reshape wide n, i(cycle cc) j(female)
rename (n0 n1) (n_boys n_girls)
sort cycle cc
list, noobs sepby(cycle)
export delimited using "$SO/pisa12_samples.csv", replace
assert n_boys > 0 & n_girls > 0
quietly count if cycle == 2012
assert r(N) == 17
restore
* national levels (final student weights), by cycle and sex
preserve
collapse (mean) min_day min_wd min_we cat_day home_net [aw = W_FSTUWT], by(cycle female)
list, noobs
export delimited using "$SO/pisa12_items.csv", replace
restore
if "$T1_STAGE" == "data" {
    display as text "T1_STAGE = data: stopping before the estimates"
    exit
}

*------------------------------------------------------------------ C. instrument C_r (as in steps 25, 27 and 28)
preserve
import delimited using "$DER/cnmc/province_market_structure_2007.csv", varnames(1) encoding("utf-8") clear
keep province region rivals_share_2007 population_2007
collapse (mean) C = rivals_share_2007 [aw = population_2007], by(region)
assert _N == 17
quietly summarize C
gen double Cz = (C - r(mean)) / r(sd)
tempfile creg
save `creg'
clear
input byte cc str40 region
 1 "Andalucía"
 2 "Aragón"
 3 "Asturias, Principado de"
 4 "Balears, Illes"
 5 "Canarias"
 6 "Cantabria"
 7 "Castilla y León"
 8 "Castilla - La Mancha"
 9 "Cataluña"
10 "Comunitat Valenciana"
11 "Extremadura"
12 "Galicia"
13 "Madrid, Comunidad de"
14 "Murcia, Región de"
15 "Navarra, Comunidad Foral de"
16 "País Vasco"
17 "Rioja, La"
end
merge 1:1 region using `creg', assert(match) nogenerate
keep cc C Cz
save `creg', replace
restore
merge m:1 cc using `creg', assert(match) nogenerate
gen double D15  = Cz * (cycle == 2015)          // the pre-period regressor (2012 vs 2015)
gen double Zt   = Cz * (cycle == 2015) + 2 * Cz * (cycle == 2018)   // C_r x t, t = 0, 1, 2
gen double D18  = Cz * (cycle == 2018)

* step 28's b by sex: L = -3b, the 2015-18 change in the slope
preserve
import delimited using "$SO/pisa_t1.csv", varnames(1) clear
keep if outcome == "min_day" & inlist(sex, "girls", "boys")
assert _N == 2
foreach s in girls boys {
    quietly summarize b if sex == "`s'", meanonly
    local L_`s' = -3 * r(mean)
}
restore
display as text "step 28, 2015-18 change in the slope (-3b): girls " %6.2f `L_girls' ", boys " %6.2f `L_boys'

*------------------------------------------------------------------ D. pre-period change, 2012 to 2015
capture program drop pre_fit
program define pre_fit
    * pre_fit y [if], post() outcome() sex() reps() [ell()]: beta on D15 (2012 and 2015 only);
    * ell() adds the wild test of H0: beta = ell.
    syntax varname [if], post(string) outcome(string) sex(string) reps(integer) [ell(real -999)]
    marksample touse
    quietly replace `touse' = 0 if !inlist(cycle, 2012, 2015)
    olsfe `varlist' D15 if `touse', fe(cc cycle) cluster(cc) wild(D15) reps(`reps')
    local b  = _b[D15]
    local se = _se[D15]
    local N  = e(N)
    local G  = e(N_clust)
    local wp = e(wild_p)
    tempvar s yt
    quietly gen byte `s' = e(sample)
    quietly summarize `varlist' if `s'
    local ym = r(mean)
    local t = invttail(`G' - 1, 0.025)
    local el = .
    local pe = .
    if `ell' != -999 {
        local el = `ell'
        quietly gen double `yt' = `varlist' - `ell' * D15
        olsfe `yt' D15 if `s', fe(cc cycle) cluster(cc) wild(D15) reps(`reps')
        local pe = e(wild_p)
    }
    post `post' ("`outcome'") ("`sex'") (`N') (`G') (`ym') (`b') (`se') (`b' - `t' * `se') (`b' + `t' * `se') ///
        (2 * ttail(`G' - 1, abs(`b' / `se'))) (`wp') (`el') (`pe')
end

tempname R
postfile `R' str60 outcome str6 sex double(N G ymean b se lo hi p wild_p ell wild_p_ell) ///
    using "$SO/pisa12_pretrend.dta", replace
* primary
foreach s in 1 0 {
    local lab = cond(`s', "girls", "boys")
    pre_fit min_day if female == `s', post(`R') outcome("min_day") sex("`lab'") reps(`B') ell(`L_`lab'')
}
pre_fit min_day, post(`R') outcome("min_day") sex("all") reps(`B')
* (i), (ii), (iii)
foreach y in min_wd min_we home_net cat_day {
    foreach s in 1 0 {
        local lab = cond(`s', "girls", "boys")
        pre_fit `y' if female == `s', post(`R') outcome("`y'") sex("`lab'") reps(`B')
    }
}
* (iv) final student weights
foreach s in 1 0 {
    local lab = cond(`s', "girls", "boys")
    quietly regress min_day D15 i.cc i.cycle [pw = W_FSTUWT] if female == `s' & inlist(cycle, 2012, 2015), vce(cluster cc)
    local b  = _b[D15]
    local se = _se[D15]
    local t  = invttail(e(N_clust) - 1, 0.025)
    post `R' ("min_day (student weights)") ("`lab'") (e(N)) (e(N_clust)) (.) (`b') (`se') (`b' - `t' * `se') ///
        (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (.) (.) (.)
}
* (v) 2012, 2015 and 2018: delta = deviation of the 2015-18 change from the 2012-15 change
foreach s in 1 0 {
    local lab = cond(`s', "girls", "boys")
    olsfe min_day Zt D18 if female == `s', fe(cc cycle) cluster(cc) wild(D18) reps(`B')
    local b  = _b[D18]
    local se = _se[D18]
    local t  = invttail(e(N_clust) - 1, 0.025)
    post `R' ("min_day: delta (3 cycles)") ("`lab'") (e(N)) (e(N_clust)) (.) (`b') (`se') (`b' - `t' * `se') ///
        (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (e(wild_p)) (.) (.)
    post `R' ("min_day: step 28 b net of trend (-delta/3)") ("`lab'") (e(N)) (e(N_clust)) (.) (-`b' / 3) (`se' / 3) ///
        (-(`b' + `t' * `se') / 3) (-(`b' - `t' * `se') / 3) (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (e(wild_p)) (.) (.)
}
* (vi) girls minus boys
preserve
keep if !missing(female) & inlist(cycle, 2012, 2015)
gen double D15F = D15 * female
egen int cc_f = group(cc female)
egen int cy_f = group(cycle female)
olsfe min_day D15 D15F, fe(cc_f cy_f) cluster(cc) wild(D15F) reps(`B')
local b  = _b[D15F]
local se = _se[D15F]
local t  = invttail(e(N_clust) - 1, 0.025)
post `R' ("min_day: girls minus boys") ("diff") (e(N)) (e(N_clust)) (.) (`b') (`se') (`b' - `t' * `se') ///
    (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (e(wild_p)) (.) (.)
restore
postclose `R'
preserve
use "$SO/pisa12_pretrend.dta", clear
export delimited using "$SO/pisa12_pretrend.csv", replace
list outcome sex N b se lo hi wild_p ell wild_p_ell, noobs abbreviate(12)
restore

*------------------------------------------------------------------ E. reading
use "$SO/pisa12_pretrend.dta", clear
keep if outcome == "min_day" & inlist(sex, "girls", "boys")
tempname D
postfile `D' str80 item double value using "$SO/pisa12_decision.dta", replace
foreach s in girls boys {
    foreach k in b lo hi wild_p ell wild_p_ell {
        quietly summarize `k' if sex == "`s'", meanonly
        local `k'_`s' = r(mean)
    }
    local L = `ell_`s''
    local same = sign(`b_`s'') == sign(`L') & `b_`s'' != 0
    local rd 9
    if `wild_p_`s'' < 0.05 & `same'  local rd 1
    if `wild_p_`s'' < 0.05 & !`same' local rd -1
    if `wild_p_`s'' >= 0.05 & `wild_p_ell_`s'' < 0.05 & abs(`b_`s'') < abs(`L') & ((`L' > 0 & `b_`s'' < `L') | (`L' < 0 & `b_`s'' > `L')) local rd 0
    local rd_`s' = `rd'
    post `D' ("beta, 2012-15 change in the slope, `s'") (`b_`s'')
    post `D' ("beta 95% low, `s'") (`lo_`s'')
    post `D' ("beta 95% high, `s'") (`hi_`s'')
    post `D' ("wild p of beta = 0, `s'") (`wild_p_`s'')
    post `D' ("L = -3b, 2015-18 change (step 28), `s'") (`L')
    post `D' ("wild p of beta = L, `s'") (`wild_p_ell_`s'')
    post `D' ("reading (1 trend, -1 opposite, 0 later larger, 9 uninf.), `s'") (`rd')
}
postclose `D'
use "$SO/pisa12_decision.dta", clear
export delimited using "$SO/pisa12_decision.csv", replace
list, noobs abbreviate(80)
foreach s in girls boys {
    local txt "otherwise (uninformative): not classified by the rule; see beta and L"
    if `rd_`s'' == 1  local txt "trend: the slope already moved in the direction of the 2015-18 change"
    if `rd_`s'' == -1 local txt "opposite pre-trend"
    if `rd_`s'' == 0  local txt "no pre-trend detected; the 2012-15 change is smaller in size than the 2015-18 change"
    display as text "`s': beta = " %6.2f `b_`s'' " [" %6.2f `lo_`s'' ", " %6.2f `hi_`s'' "], wild p " %5.3f `wild_p_`s'' ///
        "; L = " %6.2f `ell_`s'' ", wild p of beta = L " %5.3f `wild_p_ell_`s''
    display as result "PISA 2012 pre-period check, `s': `txt'"
}
