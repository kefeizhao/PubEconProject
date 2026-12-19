*==============================================================================
* 28_pisa_usage.do -- T1, second part: did the fast-broadband rollout move how long
*                     teenagers spent online?  PISA 2015 and 2018, Spain
*
* Question. Daily internet use (step 27, TIC-H) is a coarse margin: most of the young were
* daily users by 2016. PISA's ICT questionnaire measures time online at age 15 in minutes,
* so it can show a change in hours that daily use cannot.
*
* Data      OECD PISA student questionnaire files (all countries, SPSS), in data/raw/pisa,
*           unzipped by code/build/unzip.do to data/derived/pisa/extracted:
*             2015 PUF_SPSS_COMBINED_CMB_STU_QQQ.zip -> 2015/CY6_MS_CMB_STU_QQQ.sav
*             2018 SPSS_STU_QQQ.zip                  -> 2018/STU/CY07_MSU_STU_QQQ.sav
*           PISA 2012 (INEE's file for Spain) enters in step 35; PISA 2022 is not used.
*           Source notes:
*           - 2015: the community is carried only by Spain's regional samples (country code QES,
*             32,330 students; region code in SUBNATIO, characters 4-5). The national sample
*             (ESP, 6,736 students) has no community and is not used. PISA numbers the regions
*             in Spanish alphabetical order with Valencia last, not in INE's order (01 Andalucia
*             ... 10 Extremadura, 11 Galicia, 12 La Rioja, 13 Madrid, 14 Murcia, 15 Navarra,
*             16 Basque Country, 17 Valencia). The 2018 stratum labels below confirm this
*             numbering, and the language of the questionnaire is checked against it every run.
*           - 2018: SUBNATIO is national for every Spanish student and there is no region
*             variable, but every Spanish sampling stratum is labelled with its community in
*             the file's dictionary (e.g. ESP9013 "Castile and Leon, public", ESP1019
*             "Extremadura, public"): the last two characters of STRATUM are the national
*             stratum (01-43), and characters 4-5 are the PISA region code, or 90. Stata drops
*             the labels of string variables, so the stratum-to-community table is written out
*             below (read from the SPSS dictionary).
* Units     17 autonomous communities (Ceuta and Melilla dropped).
* Cohorts   PISA 2015 = born 1999: five of its teen years (13-18) fall in 2010-16 (W = 5).
*           PISA 2018 = born 2002: two (W = 2).
* Instrument Z_rc = C_r x W_c, C_r as in steps 25 and 27 (population-weighted mean of the
*           provinces' 2007 rival share, standardised across the 17 communities). With
*           community and cycle fixed effects, Z compares the two cohorts across communities:
*           the coefficient b is per SD of C_r per teen year in 2010-16, and 3b is the contrast
*           between the 1999 and 2002 cohorts.
* Model     y_irc = a_r + d_c + b Z_rc + e, OLS, unweighted (as in the main design and step 27);
*           community clusters (17): t(16) intervals and wild cluster bootstrap p (Rademacher,
*           null imposed, 9,999 draws). Girls and boys separately, and pooled.
*
* Primary outcome (the decision rule)
*   Daily minutes online outside school = (5 x weekday + 2 x weekend day) / 7, from the items
*   "During a typical weekday / weekend day, for how long do you use the Internet outside of
*   school?" (IC006Q01TA, IC007Q01TA), coded at category midpoints: no time 0; 1-30 min 15;
*   31-60 min 45; 1-2 h 90; 2-4 h 180; 4-6 h 300; more than 6 h 420. Students missing either
*   item are dropped.
*
* Decision rule, applied to the PISA half of T1:
*   P1 if b > 0 with two-sided wild p < 0.05 for girls or boys.
*   P0 if both wild p >= 0.05 and, for each sex, the 95% interval of the cohort contrast 3b
*      lies below the national change in daily minutes (wild test of H0: 3b = Delta_s rejects at
*      5% with 3b < Delta_s).
*   Otherwise inconclusive, with the interval reported.
*   Benchmark: PISA does not observe the national change between 2010 and 2016 that step 27
*   uses (its cycles are 2015 and 2018), so Delta_s = the national change in daily minutes
*   between PISA 2015 and 2018 for that sex (final student weights, 17 communities). If
*   Delta_s is not positive, P0 is not declared.
*   T1 as a whole: P1 if either half is P1; P0 if both halves are P0 (the TIC-H half is in
*   tich_decision.csv, step 27); otherwise inconclusive. Under P1 the next step would be a
*   two-sample IV; it is not part of this package.
*
* Secondary results, all reported (none enters the decision rule)
*   (i)   weekday minutes and weekend-day minutes separately;
*   (ii)  daily or almost daily use of social networks (IC008Q05TA), of the internet for fun,
*         such as videos (IC008Q08TA), and of collaborative online games (IC008Q02TA);
*   (iii) an internet connection at home that the student uses (IC001Q04TA);
*   (iv)  girls minus boys in daily minutes (fully interacted model);
*   (v)   the main model with final student weights (W_FSTUWT);
*   (vi)  the primary outcome coded as the category number (1-7) instead of minutes.
*   All items keep the same wording and response scale in 2015 and 2018 (the code asserts
*   the labels).
*
* Inputs    $DER/pisa/extracted/..., $DER/cnmc/province_market_structure_2007.csv,
*           $SO/tich_decision.csv (step 27)
* Output    $SD/pisa_spain.dta, $SO/pisa_samples.csv, $SO/pisa_items.csv, $SO/pisa_t1.csv,
*           $SO/pisa_decision.csv
* Option    global T1_STAGE "data": build and check the data, then stop (no estimates).
* Runtime   about 15-20 minutes, mostly reading the two OECD files.
*==============================================================================
if "$BAR" != "4553" {
    display as text "28_pisa_usage runs in the long run only; skipped"
    exit
}
local B 9999
if "$MN_REPS" != "" local B $MN_REPS
local PX "$DER/pisa/extracted"
local ITEMS "IC001Q04TA IC006Q01TA IC007Q01TA IC008Q02TA IC008Q05TA IC008Q08TA"

*------------------------------------------------------------------ A. 2018 (OECD file, Spain; community from the stratum)
* quietly: Stata cannot attach value labels to string variables and would print one note per
* skipped label (several thousand); the data are not affected
quietly import spss CNT STRATUM CNTSCHID CNTSTUID LANGTEST_QQQ ST004D01T ST003D03T W_FSTUWT `ITEMS' using "`PX'/2018/STU/CY07_MSU_STU_QQQ.sav", clear
display as text "OECD 2018 file: " _N " students, " c(k) " variables read"
keep if CNT == "ESP"
display as text "OECD 2018, Spain: " _N " students"
replace STRATUM = strtrim(STRATUM)
assert substr(STRATUM, 1, 3) == "ESP" & strlen(STRATUM) == 7
* national stratum (last two characters) -> INE code of the community, from the stratum labels:
* 01-02 Andalusia, 03-04 Aragon, 05-06 Asturias, 07-08 Balearic Islands, 09-10 Canary Islands,
* 11-12 Cantabria, 13-14 Castile and Leon, 15-16 Castile-La Mancha, 17-18 Catalonia,
* 19-20 Extremadura, 21-22 Galicia, 23-24 La Rioja, 25-29 Madrid, 30-31 Murcia, 32-33 Navarra,
* 34-37 Basque Country, 38-39 Valencia, 40-41 Ceuta, 42-43 Melilla
gen byte ss = real(substr(STRATUM, 6, 2))
recode ss (1/2=1) (3/4=2) (5/6=3) (7/8=4) (9/10=5) (11/12=6) (13/14=7) (15/16=8) (17/18=9) ///
    (19/20=11) (21/22=12) (23/24=17) (25/29=13) (30/31=14) (32/33=15) (34/37=16) (38/39=10) ///
    (40/41=18) (42/43=19) (else=.), gen(cc)
assert !missing(cc)
* check: where characters 4-5 are a PISA region code (not 90), it names the same community
gen byte preg = real(substr(STRATUM, 4, 2))
recode preg (1=1) (2=2) (3=3) (4=4) (5=5) (6=6) (7=7) (8=8) (9=9) (10=11) (11=12) (12=17) ///
    (13=13) (14=14) (15=15) (16=16) (17=10) (18=18) (19=19) (else=.), gen(cc_reg)
tab STRATUM if preg != 90, missing
assert cc_reg == cc if preg != 90
* the language of the questionnaire by community, for the log
decode LANGTEST_QQQ, gen(lang)
tab lang cc, missing
drop ss preg cc_reg lang LANGTEST_QQQ STRATUM
gen int cycle = 2018
gen byte W = 2
tempfile P18
save `P18'

*------------------------------------------------------------------ B. 2015 (OECD file, Spain's regional samples)
quietly import spss CNT SUBNATIO CNTSCHID CNTSTUID LANGTEST_QQQ ST004D01T ST003D03T W_FSTUWT `ITEMS' using "`PX'/2015/CY6_MS_CMB_STU_QQQ.sav", clear
display as text "OECD 2015 file: " _N " students, " c(k) " variables read"
keep if CNT == "QES"
display as text "OECD 2015, Spain's regional samples (QES): " _N " students"
gen byte preg = real(substr(SUBNATIO, 4, 2))
assert inrange(preg, 1, 17)
* PISA region code (Spanish alphabetical order, Valencia last) -> INE code of the community
recode preg (1=1) (2=2) (3=3) (4=4) (5=5) (6=6) (7=7) (8=8) (9=9) (10=11) (11=12) (12=17) ///
    (13=13) (14=14) (15=15) (16=16) (17=10), gen(cc)
* check against the language of the questionnaire: Catalan only in Balears (4) and Cataluna (9),
* Galician only in Galicia (12), Basque only in Navarra (15) and the Basque Country (16),
* Valencian only in the Comunitat Valenciana (10); and each of these has such answers
decode LANGTEST_QQQ, gen(lang)
tab lang cc, missing
assert inlist(cc, 4, 9) if lang == "Catalan"
assert cc == 12 if lang == "Galician"
assert inlist(cc, 15, 16) if lang == "Basque"
assert cc == 10 if lang == "Valencian"
foreach k in 4 9 10 12 15 16 {
    quietly count if cc == `k' & inlist(lang, "Catalan", "Galician", "Basque", "Valencian")
    assert r(N) > 0
}
drop preg lang LANGTEST_QQQ SUBNATIO
gen int cycle = 2015
gen byte W = 5
append using `P18'
keep if inrange(cc, 1, 17)

*------------------------------------------------------------------ C. outcomes (response scales asserted)
foreach v in IC006Q01TA IC007Q01TA {
    assert "`: label (`v') 1'" == "No time"
    assert "`: label (`v') 7'" == "More than 6 hours per day"
}
foreach v in IC008Q02TA IC008Q05TA IC008Q08TA {
    assert "`: label (`v') 4'" == "Almost every day" & "`: label (`v') 5'" == "Every day"
}
assert "`: label (IC001Q04TA) 1'" == "Yes, and I use it"
assert "`: label (ST004D01T) 1'" == "Female" & "`: label (ST004D01T) 2'" == "Male"
gen byte female = ST004D01T == 1 if inlist(ST004D01T, 1, 2)
foreach v in IC006Q01TA IC007Q01TA {
    recode `v' (1=0) (2=15) (3=45) (4=90) (5=180) (6=300) (7=420) (else=.), gen(m_`v')
}
gen double min_wd  = m_IC006Q01TA
gen double min_we  = m_IC007Q01TA
gen double min_day = (5 * min_wd + 2 * min_we) / 7
gen double cat_day = (5 * IC006Q01TA + 2 * IC007Q01TA) / 7 if inrange(IC006Q01TA, 1, 7) & inrange(IC007Q01TA, 1, 7)
gen double sn_daily    = 100 * (IC008Q05TA >= 4) if inrange(IC008Q05TA, 1, 5)
gen double fun_daily   = 100 * (IC008Q08TA >= 4) if inrange(IC008Q08TA, 1, 5)
gen double games_daily = 100 * (IC008Q02TA >= 4) if inrange(IC008Q02TA, 1, 5)
gen double home_net    = 100 * (IC001Q04TA == 1) if inrange(IC001Q04TA, 1, 3)
label variable min_day     "Minutes online outside school per day (weekday and weekend, category midpoints)"
label variable min_wd      "Minutes online outside school, typical weekday"
label variable min_we      "Minutes online outside school, typical weekend day"
label variable cat_day     "Time online outside school, category number (1-7), weekly average"
label variable sn_daily    "Social networks every day or almost (%)"
label variable fun_daily   "Internet for fun (videos) every day or almost (%)"
label variable games_daily "Collaborative online games every day or almost (%)"
label variable home_net    "Internet connection at home that the student uses (%)"
drop m_IC006Q01TA m_IC007Q01TA
compress
save "$SD/pisa_spain.dta", replace

* samples and national levels (final student weights), by cycle and sex
preserve
gen byte has_min = !missing(min_day)
collapse (sum) n = has_min, by(cycle female cc)
reshape wide n, i(cycle cc) j(female)
rename (n0 n1) (n_boys n_girls)
sort cycle cc
list, noobs sepby(cycle)
export delimited using "$SO/pisa_samples.csv", replace
restore
preserve
collapse (mean) min_day min_wd min_we cat_day sn_daily fun_daily games_daily home_net [aw = W_FSTUWT], by(cycle female)
list, noobs
export delimited using "$SO/pisa_items.csv", replace
restore
if "$T1_STAGE" == "data" {
    display as text "T1_STAGE = data: stopping before the estimates"
    exit
}

*------------------------------------------------------------------ D. instrument C_r (as in steps 25 and 27)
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
gen double Z = Cz * W

*------------------------------------------------------------------ E. national change 2015-18 (Delta_s)
tempname D
postfile `D' str40 item double value using "$SO/pisa_decision.dta", replace
foreach s in 1 0 {
    local lab = cond(`s', "girls", "boys")
    quietly summarize min_day [aw = W_FSTUWT] if cycle == 2015 & female == `s'
    local m15 = r(mean)
    quietly summarize min_day [aw = W_FSTUWT] if cycle == 2018 & female == `s'
    local m18 = r(mean)
    local Delta`s' = `m18' - `m15'
    post `D' ("minutes 2015, `lab'") (`m15')
    post `D' ("minutes 2018, `lab'") (`m18')
    post `D' ("Delta, `lab'") (`Delta`s'')
}

*------------------------------------------------------------------ F. first stage on time online
capture program drop p1_fit
program define p1_fit
    * p1_fit y [if], post() outcome() sex() reps() [delta()]: b per SD of C_r per teen year in
    * 2010-16; 3b = the 1999-cohort contrast. delta() adds the wild test of H0: 3b = delta.
    syntax varname [if], post(string) outcome(string) sex(string) reps(integer) [delta(real -999)]
    olsfe `varlist' Z `if', fe(cc cycle) cluster(cc) wild(Z) reps(`reps')
    local b  = _b[Z]
    local se = _se[Z]
    local N  = e(N)
    local G  = e(N_clust)
    local wp = e(wild_p)
    tempvar s yt
    quietly gen byte `s' = e(sample)
    quietly summarize `varlist' if `s'
    local ym = r(mean)
    local t = invttail(`G' - 1, 0.025)
    local dl = .
    local pd = .
    if `delta' != -999 {
        local dl = `delta'
        quietly gen double `yt' = `varlist' - (`delta' / 3) * Z
        olsfe `yt' Z if `s', fe(cc cycle) cluster(cc) wild(Z) reps(`reps')
        local pd = e(wild_p)
    }
    post `post' ("`outcome'") ("`sex'") (`N') (`G') (`ym') (`b') (`se') (`b' - `t' * `se') (`b' + `t' * `se') ///
        (2 * ttail(`G' - 1, abs(`b' / `se'))) (`wp') (3 * `b') (3 * (`b' - `t' * `se')) (3 * (`b' + `t' * `se')) ///
        (`dl') (`pd')
end

tempname R
postfile `R' str40 outcome str6 sex double(N G ymean b se lo hi p wild_p b3 lo3 hi3 delta wild_p_delta) ///
    using "$SO/pisa_t1.dta", replace
* primary: daily minutes
foreach s in 1 0 {
    local lab = cond(`s', "girls", "boys")
    p1_fit min_day if female == `s', post(`R') outcome("min_day") sex("`lab'") reps(`B') delta(`Delta`s'')
}
p1_fit min_day, post(`R') outcome("min_day") sex("all") reps(`B')
* (iv) girls minus boys
preserve
keep if !missing(female)
gen double ZF = Z * female
egen int cc_f = group(cc female)
egen int cy_f = group(cycle female)
olsfe min_day Z ZF, fe(cc_f cy_f) cluster(cc) wild(ZF) reps(`B')
local b  = _b[ZF]
local se = _se[ZF]
local t  = invttail(e(N_clust) - 1, 0.025)
post `R' ("min_day: girls minus boys") ("diff") (e(N)) (e(N_clust)) (.) (`b') (`se') (`b' - `t' * `se') ///
    (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (e(wild_p)) (3 * `b') ///
    (3 * (`b' - `t' * `se')) (3 * (`b' + `t' * `se')) (.) (.)
restore
* (v) final student weights
foreach s in 1 0 {
    local lab = cond(`s', "girls", "boys")
    quietly regress min_day Z i.cc i.cycle [pw = W_FSTUWT] if female == `s', vce(cluster cc)
    local b  = _b[Z]
    local se = _se[Z]
    local t  = invttail(e(N_clust) - 1, 0.025)
    post `R' ("min_day (student weights)") ("`lab'") (e(N)) (e(N_clust)) (.) (`b') (`se') (`b' - `t' * `se') ///
        (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (.) (3 * `b') ///
        (3 * (`b' - `t' * `se')) (3 * (`b' + `t' * `se')) (.) (.)
}
* (i), (ii), (iii), (vi)
foreach y in min_wd min_we sn_daily fun_daily games_daily home_net cat_day {
    foreach s in 1 0 {
        local lab = cond(`s', "girls", "boys")
        p1_fit `y' if female == `s', post(`R') outcome("`y'") sex("`lab'") reps(`B')
    }
}
postclose `R'
preserve
use "$SO/pisa_t1.dta", clear
export delimited using "$SO/pisa_t1.csv", replace
list outcome sex N b se lo hi wild_p b3 lo3 hi3 delta wild_p_delta, noobs abbreviate(12)
restore

*------------------------------------------------------------------ G. decision (PISA half, then T1 as a whole)
use "$SO/pisa_t1.dta", clear
keep if outcome == "min_day" & inlist(sex, "girls", "boys")
foreach s in girls boys {
    foreach k in b wild_p b3 lo3 hi3 delta wild_p_delta {
        quietly summarize `k' if sex == "`s'", meanonly
        local `k'_`s' = r(mean)
    }
}
local p1 = (`b_girls' > 0 & `wild_p_girls' < 0.05) | (`b_boys' > 0 & `wild_p_boys' < 0.05)
local p0 = (`wild_p_girls' >= 0.05 & `wild_p_boys' >= 0.05) & (`delta_girls' > 0 & `delta_boys' > 0) & ///
    (`wild_p_delta_girls' < 0.05 & `b3_girls' < `delta_girls') & ///
    (`wild_p_delta_boys' < 0.05 & `b3_boys' < `delta_boys')
foreach s in girls boys {
    post `D' ("b per teen year, `s'") (`b_`s'')
    post `D' ("wild p, `s'") (`wild_p_`s'')
    post `D' ("3b, `s'") (`b3_`s'')
    post `D' ("3b 95% low, `s'") (`lo3_`s'')
    post `D' ("3b 95% high, `s'") (`hi3_`s'')
    post `D' ("wild p of 3b = Delta, `s'") (`wild_p_delta_`s'')
}
post `D' ("PISA P1 (1 = yes)") (`p1')
post `D' ("PISA P0 (1 = yes)") (`p0')
* T1 as a whole, with the TIC-H half of step 27
preserve
import delimited using "$SO/tich_decision.csv", varnames(1) clear
quietly summarize value if item == "P1 (1 = yes)", meanonly
local tp1 = r(mean)
quietly summarize value if item == "P0 (1 = yes)", meanonly
local tp0 = r(mean)
restore
local T1p1 = `p1' | `tp1'
local T1p0 = `p0' & `tp0'
post `D' ("T1 P1 (1 = yes)") (`T1p1')
post `D' ("T1 P0 (1 = yes)") (`T1p0')
postclose `D'
use "$SO/pisa_decision.dta", clear
export delimited using "$SO/pisa_decision.csv", replace
list, noobs
* the parts of the rule, for the log (the verdict is the one computed above)
foreach s in girls boys {
    display as text "`s': b = " %7.3f `b_`s'' " (wild p " %5.3f `wild_p_`s'' "); 3b = " %6.2f `b3_`s'' ///
        " [" %6.2f `lo3_`s'' ", " %6.2f `hi3_`s'' "]; Delta = " %6.2f `delta_`s'' "; wild p of 3b = Delta: " %6.4f `wild_p_delta_`s''
}
display as text "P1 needs b > 0 with wild p < 0.05 for girls or boys. P0 needs wild p >= 0.05 for both, Delta > 0,"
display as text "and both 3b intervals below Delta (wild test of 3b = Delta rejecting at 5%)."
display as result "PISA half of T1: " cond(`p1', "P1", cond(`p0', "P0", "inconclusive"))
display as result "T1 as a whole: " cond(`T1p1', "P1", cond(`T1p0', "P0", "inconclusive"))
if `T1p1' display as text "P1: the two-sample IV is the next step; it is not run here."
else display as text "Not P1: the two-sample IV is not run."
