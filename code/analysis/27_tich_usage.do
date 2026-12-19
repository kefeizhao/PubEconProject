*==============================================================================
* 27_tich_usage.do -- T1, first part: did the fast-broadband rollout move young people's
*                     internet use?  INE TIC-H microdata, 2006-2026
*
* Question. The main design moves fast lines per 100 people with the 2007 market structure.
* Did it also move young people's internet use? The data are the individual records of INE's
* household ICT survey (Encuesta TIC-H; one selected person aged 16+ per household, plus a
* module on every child aged 10-15 answered by the adult informant).
*
* Data      INE TIC-H microdata, one zip a year from https://www.ine.es/ftp/microdatos/tich/,
*           in data/raw/tich, unzipped by code/build/unzip.do to data/derived/tich/extracted.
*           2006-2018: fixed-width files read with the positions of INE's record layouts;
*           2019-2026: INE's Stata files. The public files identify the autonomous community,
*           not the province, so the instrument is the community-level one of step 25.
* Units     17 autonomous communities (Ceuta and Melilla dropped).
* Instrument Z_rt = C_r x 1[t >= 2010]; C_r = population-weighted mean of the provinces' 2007
*           rival share, standardised across the 17 communities (as in step 25).
* Model     y_irt = a_r + d_t + b Z_rt + e_irt, OLS (linear probability, outcomes in percent),
*           unweighted as in the main design; community clusters (17): t(16) intervals and wild
*           cluster bootstrap p (Rademacher, null imposed, 9,999 draws). By sex and pooled.
*
* Primary outcome and sample (the decision rule)
*   Daily internet use: used the internet in the last 3 months and the frequency is daily
*   ("at least 5 days a week" to 2022; "several times a day" or "daily or almost daily" from
*   2023); people who did not use it in the last 3 months count as 0.
*   Selected respondents aged 16-24, interview years 2006-2016 (the main design's window
*   2010-16 plus four earlier years).
*
* Decision rule, applied to the TIC-H half of T1 (the PISA half is step 28):
*   P1 if the daily-use coefficient is positive with two-sided wild p < 0.05 for women or men.
*   P0 if both wild p >= 0.05 and, for each sex, the wild test of H0: b = Delta_s rejects at 5%
*      with b < Delta_s, where Delta_s is the national change in the share of daily users aged
*      16-24 of that sex between 2010 and 2016 (TIC-H, person weights).
*   Otherwise inconclusive, with the interval reported.
*   Under P1 the next step would be a two-sample IV; it is not part of this package.
*
* Predictions: P1, the rollout raised young people's use (the broadband null then bounds
*   the effect of use); P0, the rollout changed connection quality, not use (the broadband
*   null is then silent on use).
*
* Secondary results, all reported (none enters the decision rule)
*   (i)   internet use in the last 3 months, and weekly use, ages 16-24, 2006-16;
*   (ii)  daily use at ages 16-18, 2006-16;
*   (iii) children 10-15 (household module), 2007-16 (the 2006 module covers ages 10-14 only):
*         internet use in the last 3 months, internet use at home, own mobile phone;
*   (iv)  the household's internet connection by cable or fibre, all households, 2007-16 (the
*         2006 layout does not name the connection types): does the instrument move fast home
*         connections in this survey, as it moves CNMC fast lines?
*   (v)   women minus men in the daily-use coefficient (fully interacted model);
*   (vi)  the main model with person weights.
*   Event studies (base 2009): daily use 16-24, 2006-2026; cable or fibre 2007-2018 and
*   children 2007-2018 (both items change in 2019).
*   Not in the design: social-network participation and online video or games, first asked in
*   2011 or with changing wording, so they have no pre-2010 years.
* Check     TIC-H national shares (ages 16-74, person weights) against Eurostat's published
*           values for Spain (which come from this survey), to confirm the coding by year.
*
* Inputs    $DER/tich/extracted/<year>/..., $DER/cnmc/province_market_structure_2007.csv,
*           $DER/eurostat/eurostat_regional_ict_ES.csv
* Output    $SD/tich_persons.dta, $SD/tich_children.dta, $SO/tich_validation.csv,
*           $SO/tich_samples.csv, $SO/tich_t1.csv, $SO/tich_t1_es.csv, $SO/tich_decision.csv,
*           $FIG/fig_tich_t1.png
* Option    global T1_STAGE "data": build and check the data, then stop (no estimates).
*==============================================================================
if "$BAR" != "4553" {
    display as text "27_tich_usage runs in the long run only; skipped"
    exit
}
local B 9999
if "$MN_REPS" != "" local B $MN_REPS
local TICH "$DER/tich/extracted"

*------------------------------------------------------------------ A. read 2006-2018 (fixed width)
tempfile P
local first 1
forvalues y = 2006/2018 {
    * record layout: name (column A), length (C), first position (D)
    local fx : dir "`TICH'/`y'" files "*.xls*"
    local nf : word count `fx'
    assert `nf' == 1
    local f : word 1 of `fx'
    quietly import excel using "`TICH'/`y'/`f'", sheet("Cuestionario") clear allstring
    keep A C D
    rename (A C D) (name len start)
    quietly replace name = upper(subinstr(subinstr(strtrim(name), " ", "_", .), ".", "_", .))
    quietly destring len start, replace force
    quietly drop if missing(len) | missing(start) | name == ""
    * Stata name = name in the layout (spaces and dots read as underscores)
    local T "ccaa=CCAA sexo=SEXO edad=EDAD fp=FACTOR_P vivint=VIV_INTER ultint=ULT_INT frecint=FREC_INT"
    if inrange(`y', 2007, 2008) local T "`T' cable=INTEFOR3"
    if inrange(`y', 2009, 2010) local T "`T' cable=FORINT2"
    if `y' >= 2011              local T "`T' cable=INTEFOR2"
    * children's module from 2007 (in 2006 it covers ages 10-14 and its layout gives every
    * child's at-home item the same name)
    if `y' >= 2007 {
        forvalues k = 1/5 {
            local T "`T' cnp`k'=NPERN`k' csx`k'=SEXO_N`k' cag`k'=EDAD_N`k' cin`k'=INTN`k'"
            local T "`T' chm`k'=LUGARINTN`k'_1 cmv`k'=MOVILN`k' cfw`k'=FACTOR_M`k'"
        }
    }
    local dict ""
    foreach t of local T {
        gettoken v ln : t, parse("=")
        local ln = substr("`ln'", 2, .)
        quietly count if name == "`ln'"
        if r(N) != 1 {
            display as error "TIC-H `y': `ln' appears " r(N) " times in the layout"
            exit 459
        }
        quietly summarize start if name == "`ln'", meanonly
        local s0 = r(mean)
        quietly summarize len if name == "`ln'", meanonly
        local e0 = `s0' + r(mean) - 1
        local tp "int"
        if "`v'" == "ccaa" local tp "str2"
        if "`v'" == "fp" | substr("`v'", 1, 3) == "cfw" local tp "double"
        local dict "`dict' `tp' `v' `s0'-`e0'"
    }
    display as text "TIC-H `y':`dict'"
    local txt "`TICH'/`y'/datos_tich`y'/Fichero Cuestionario `y'.txt"
    capture confirm file "`txt'"
    if _rc local txt "`TICH'/`y'/datos_tich`y'/datos_tich`y'/Fichero Cuestionario `y'.txt"
    confirm file "`txt'"
    quietly infix `dict' using "`txt'", clear
    quietly gen int year = `y'
    if !`first' quietly append using `P'
    quietly save `P', replace
    local first 0
}

*------------------------------------------------------------------ A. read 2019-2026 (INE Stata files)
forvalues y = 2019/2026 {
    quietly use "`TICH'/`y'/FicheroCuestionario/STATA/TICHcuestionario_`y'.dta", clear
    quietly rename *, upper
    keep CCAA SEXO EDAD FACTOR_P VIV_INTER ULT_INT FREC_INT
    rename (CCAA SEXO EDAD FACTOR_P VIV_INTER ULT_INT FREC_INT) (ccaa sexo edad fp vivint ultint frecint)
    foreach v in sexo edad fp vivint ultint frecint {
        capture confirm string variable `v'
        if !_rc quietly destring `v', replace
    }
    capture confirm string variable ccaa
    if _rc quietly tostring ccaa, replace format(%02.0f)
    quietly gen int year = `y'
    quietly append using `P'
    quietly save `P', replace
}

*------------------------------------------------------------------ A. harmonise
use `P', clear
gen byte cc = real(ccaa)
assert inrange(cc, 1, 19)
* 1 = man, 6 = woman in every year (the 2006 layout says 1/2, but its file holds 1 and 6)
assert inlist(sexo, 1, 6)
gen byte female = sexo == 6
assert !missing(edad, fp)
tab year ultint, missing
* outcomes in percent. Last use of the internet (INE codes): to 2019 1 in the last month,
* 2 one to three months ago, 3 three months to a year ago, 4 over a year ago; from 2020
* 1 in the last 3 months, 2 three months to a year ago, 3 over a year ago, 4 never (from 2022).
* The question is blank for people the questionnaire routes past the internet block (non-users;
* to 2021, when "never" became an answer), so a blank counts as not having used it.
* To 2019 codes 1 and 2 count as use in the last 3 months (the frequency question is asked
* of codes 1 and 2 to 2019); Part B asserts that the coding reproduces Eurostat's shares.
gen byte in3m = (inlist(ultint, 1, 2) & year <= 2019) | (ultint == 1 & year >= 2020)
tab year frecint if in3m, missing
gen double use3m = 100 * in3m
gen double daily = .
replace daily = 0 if !in3m
* frequency: 1 daily, 2 weekly, 3-4 less often to 2022 (INE codes); from 2023 1 several times
* a day, 2 daily or almost, 3 weekly, 4 less often
replace daily = 100 * (frecint == 1) if in3m & year <= 2022 & inrange(frecint, 1, 4)
replace daily = 100 * inlist(frecint, 1, 2) if in3m & year >= 2023 & inrange(frecint, 1, 4)
gen double weekly = .
replace weekly = 0 if !in3m
replace weekly = 100 * inlist(frecint, 1, 2) if in3m & year <= 2022 & inrange(frecint, 1, 4)
replace weekly = 100 * inlist(frecint, 1, 2, 3) if in3m & year >= 2023 & inrange(frecint, 1, 4)
drop in3m
gen double cablefib = .
replace cablefib = 100 if cable == 1 & inrange(year, 2007, 2018)
replace cablefib = 0 if inrange(year, 2007, 2018) & (cable == 6 | (missing(cable) & vivint == 6))
label variable use3m    "Used the internet in the last 3 months (%)"
label variable daily    "Uses the internet daily (%)"
label variable weekly   "Uses the internet at least weekly (%)"
label variable cablefib "Household connected by cable or fibre (%)"
gen long hid = _n

* children 10-15 (household module), 2007-2018
preserve
keep if inrange(year, 2007, 2018)
keep hid year cc cnp* csx* cag* cin* chm* cmv* cfw*
quietly reshape long cnp csx cag cin chm cmv cfw, i(hid) j(k)
keep if !missing(cnp) & inrange(cag, 10, 15)
gen byte female = (csx == 6) if inlist(csx, 1, 6)
gen double c_int = 100 * (cin == 1) if inlist(cin, 1, 6)
gen double c_home = .
replace c_home = 100 * (chm == 1) if cin == 1 & inlist(chm, 1, 6)
replace c_home = 0 if cin == 6
gen double c_mob = 100 * (cmv == 1) if inlist(cmv, 1, 6)
label variable c_int  "Child used the internet in the last 3 months (%)"
label variable c_home "Child used the internet at home (%)"
label variable c_mob  "Child has a mobile phone (%)"
save "$SD/tich_children.dta", replace
restore
drop cnp* csx* cag* cin* chm* cmv* cfw*
save "$SD/tich_persons.dta", replace

*------------------------------------------------------------------ B. coding check against Eurostat (Spain)
preserve
keep if inrange(edad, 16, 74)
collapse (mean) daily weekly use3m [aw = fp], by(year)
tempfile tv
save `tv'
import delimited using "$DER/eurostat/eurostat_regional_ict_ES.csv", varnames(1) encoding("utf-8") clear
keep if geo == "ES" & table == "isoc_r_iuse_i" & unit == "PC_IND" & inlist(indicator, "I_IDAY", "I_IUSE", "I_IU3")
keep indicator year value
quietly reshape wide value, i(year) j(indicator) string
rename (valueI_IDAY valueI_IUSE valueI_IU3) (eu_daily eu_weekly eu_use3m)
merge 1:1 year using `tv', nogenerate
foreach v in daily weekly use3m {
    gen double diff_`v' = `v' - eu_`v'
}
order year daily eu_daily diff_daily weekly eu_weekly diff_weekly use3m eu_use3m diff_use3m
sort year
list, noobs abbreviate(12)
* the coding must reproduce Eurostat's published shares, which come from this survey
foreach v in daily weekly use3m {
    assert abs(diff_`v') < 0.1 if !missing(eu_`v')
}
export delimited using "$SO/tich_validation.csv", replace
restore

*------------------------------------------------------------------ B. samples
preserve
gen byte s1624 = inrange(edad, 16, 24) & cc <= 17
gen byte s1624f = s1624 & female
gen byte hh = !missing(cablefib) & cc <= 17
collapse (sum) n_all = s1624 n_women = s1624f n_households = hh (count) n_records = edad, by(year)
tempfile ns
save `ns'
use "$SD/tich_children.dta", clear
gen byte one = cc <= 17
collapse (sum) n_children = one, by(year)
merge 1:1 year using `ns', nogenerate
sort year
list, noobs
export delimited using "$SO/tich_samples.csv", replace
restore
* descriptive levels by year, for the log (children: child weights; connection: unweighted)
preserve
use "$SD/tich_children.dta", clear
drop if missing(cfw) | cfw <= 0
collapse (mean) c_int c_home c_mob [aw = cfw], by(year)
list, noobs
restore
tabstat cablefib if cc <= 17, by(year) statistics(mean n)
if "$T1_STAGE" == "data" {
    display as text "T1_STAGE = data: stopping before the estimates"
    exit
}

*------------------------------------------------------------------ C. instrument C_r (as in step 25)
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

*------------------------------------------------------------------ C. national change 2010-16 (Delta_s)
use "$SD/tich_persons.dta", clear
tempname D
postfile `D' str40 item double value using "$SO/tich_decision.dta", replace
foreach s in 0 1 {
    local lab = cond(`s', "women", "men")
    quietly summarize daily [aw = fp] if year == 2010 & inrange(edad, 16, 24) & female == `s'
    local m10 = r(mean)
    quietly summarize daily [aw = fp] if year == 2016 & inrange(edad, 16, 24) & female == `s'
    local m16 = r(mean)
    local Delta`s' = `m16' - `m10'
    post `D' ("daily 2010, `lab'") (`m10')
    post `D' ("daily 2016, `lab'") (`m16')
    post `D' ("Delta, `lab'") (`Delta`s'')
}

*------------------------------------------------------------------ C. first stage on use
capture program drop t1_fit
program define t1_fit
    * t1_fit y [if], post() outcome() sample() sex() years() reps() [delta()]
    syntax varname [if], post(string) outcome(string) sample(string) sex(string) years(string) ///
        reps(integer) [delta(real -999)]
    olsfe `varlist' Z `if', fe(rid year) cluster(rid) wild(Z) reps(`reps')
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
        quietly gen double `yt' = `varlist' - `delta' * Z
        olsfe `yt' Z if `s', fe(rid year) cluster(rid) wild(Z) reps(`reps')
        local pd = e(wild_p)
    }
    post `post' ("`outcome'") ("`sample'") ("`sex'") ("`years'") (`N') (`G') (`ym') (`b') (`se') ///
        (`b' - `t' * `se') (`b' + `t' * `se') (2 * ttail(`G' - 1, abs(`b' / `se'))) (`wp') (`dl') (`pd')
end

keep if cc <= 17
merge m:1 cc using `creg', assert(match) nogenerate
gen int rid = cc
gen double Z = Cz * (year >= 2010)
tempname R
postfile `R' str40 outcome str24 sample str6 sex str9 years double(N G ymean b se lo hi p wild_p delta wild_p_delta) ///
    using "$SO/tich_t1.dta", replace
local W "inrange(year, 2006, 2016)"
* primary: daily use, 16-24
foreach s in 1 0 {
    local lab = cond(`s', "women", "men")
    t1_fit daily if `W' & inrange(edad, 16, 24) & female == `s', post(`R') outcome("daily") ///
        sample("16-24") sex("`lab'") years("2006-16") reps(`B') delta(`Delta`s'')
}
t1_fit daily if `W' & inrange(edad, 16, 24), post(`R') outcome("daily") sample("16-24") sex("all") ///
    years("2006-16") reps(`B')
* (v) women minus men
preserve
keep if `W' & inrange(edad, 16, 24)
gen double ZF = Z * female
egen int rid_f = group(rid female)
egen int yr_f  = group(year female)
olsfe daily Z ZF, fe(rid_f yr_f) cluster(rid) wild(ZF) reps(`B')
local b  = _b[ZF]
local se = _se[ZF]
local t  = invttail(e(N_clust) - 1, 0.025)
post `R' ("daily: women minus men") ("16-24") ("diff") ("2006-16") (e(N)) (e(N_clust)) (.) (`b') (`se') ///
    (`b' - `t' * `se') (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (e(wild_p)) (.) (.)
restore
* (vi) person weights
foreach s in 1 0 {
    local lab = cond(`s', "women", "men")
    quietly regress daily Z i.rid i.year [pw = fp] if `W' & inrange(edad, 16, 24) & female == `s', vce(cluster rid)
    local b  = _b[Z]
    local se = _se[Z]
    local t  = invttail(e(N_clust) - 1, 0.025)
    post `R' ("daily (person weights)") ("16-24") ("`lab'") ("2006-16") (e(N)) (e(N_clust)) (.) (`b') (`se') ///
        (`b' - `t' * `se') (`b' + `t' * `se') (2 * ttail(e(N_clust) - 1, abs(`b' / `se'))) (.) (.) (.)
}
* (i) and (ii)
foreach y in use3m weekly {
    foreach s in 1 0 {
        local lab = cond(`s', "women", "men")
        t1_fit `y' if `W' & inrange(edad, 16, 24) & female == `s', post(`R') outcome("`y'") ///
            sample("16-24") sex("`lab'") years("2006-16") reps(`B')
    }
}
foreach s in 1 0 {
    local lab = cond(`s', "women", "men")
    t1_fit daily if `W' & inrange(edad, 16, 18) & female == `s', post(`R') outcome("daily") ///
        sample("16-18") sex("`lab'") years("2006-16") reps(`B')
}
* (iv) cable or fibre at home, all households
t1_fit cablefib if inrange(year, 2007, 2016), post(`R') outcome("cablefib") sample("all households") ///
    sex("all") years("2007-16") reps(`B')
save "$SD/tich_persons_t1.dta", replace

* (iii) children 10-15
use "$SD/tich_children.dta", clear
keep if cc <= 17
merge m:1 cc using `creg', assert(match) nogenerate
gen int rid = cc
gen double Z = Cz * (year >= 2010)
foreach y in c_int c_home c_mob {
    foreach s in 1 0 {
        local lab = cond(`s', "girls", "boys")
        t1_fit `y' if inrange(year, 2007, 2016) & female == `s', post(`R') outcome("`y'") ///
            sample("children 10-15") sex("`lab'") years("2007-16") reps(`B')
    }
    t1_fit `y' if inrange(year, 2007, 2016), post(`R') outcome("`y'") sample("children 10-15") ///
        sex("all") years("2007-16") reps(`B')
}
postclose `R'
save "$SD/tich_children_t1.dta", replace
preserve
use "$SO/tich_t1.dta", clear
export delimited using "$SO/tich_t1.csv", replace
list outcome sample sex years N b se lo hi wild_p delta wild_p_delta, noobs abbreviate(12)
restore

*------------------------------------------------------------------ D. event studies (base 2009)
tempname E
postfile `E' str12 outcome str16 sample str6 sex int year double(b se pre_wild_p) using "$SO/tich_t1_es.dta", replace
forvalues y = 2007/2018 {
    gen double cz`y' = Cz * (year == `y')
}
local ESc "cz2007 cz2008 cz2010 cz2011 cz2012 cz2013 cz2014 cz2015 cz2016 cz2017 cz2018"
foreach y in c_int c_home {
    olsfe `y' `ESc' if inrange(year, 2007, 2018), fe(rid year) cluster(rid) wild(cz2007 cz2008) reps(`B')
    local pp = e(wild_p)
    foreach v of local ESc {
        post `E' ("`y'") ("children 10-15") ("all") (real(substr("`v'", 3, 4))) (_b[`v']) (_se[`v']) (`pp')
    }
    post `E' ("`y'") ("children 10-15") ("all") (2009) (0) (0) (`pp')
}
use "$SD/tich_persons_t1.dta", clear
forvalues y = 2006/2026 {
    gen double cz`y' = Cz * (year == `y')
}
olsfe cablefib `ESc' if inrange(year, 2007, 2018), fe(rid year) cluster(rid) wild(cz2007 cz2008) reps(`B')
local pp = e(wild_p)
foreach v of local ESc {
    post `E' ("cablefib") ("all households") ("all") (real(substr("`v'", 3, 4))) (_b[`v']) (_se[`v']) (`pp')
}
post `E' ("cablefib") ("all households") ("all") (2009) (0) (0) (`pp')
local ESd ""
forvalues y = 2006/2026 {
    if `y' != 2009 local ESd "`ESd' cz`y'"
}
foreach s in 1 0 {
    local lab = cond(`s', "women", "men")
    olsfe daily `ESd' if inrange(edad, 16, 24) & female == `s', fe(rid year) cluster(rid) ///
        wild(cz2006 cz2007 cz2008) reps(`B')
    local pp = e(wild_p)
    foreach v of local ESd {
        post `E' ("daily") ("16-24") ("`lab'") (real(substr("`v'", 3, 4))) (_b[`v']) (_se[`v']) (`pp')
    }
    post `E' ("daily") ("16-24") ("`lab'") (2009) (0) (0) (`pp')
}
postclose `E'
preserve
use "$SO/tich_t1_es.dta", clear
sort outcome sex year
export delimited using "$SO/tich_t1_es.csv", replace
restore

*------------------------------------------------------------------ E. decision (TIC-H half of T1)
use "$SO/tich_t1.dta", clear
keep if outcome == "daily" & sample == "16-24" & inlist(sex, "women", "men")
foreach s in women men {
    foreach k in b wild_p lo hi delta wild_p_delta {
        quietly summarize `k' if sex == "`s'", meanonly
        local `k'_`s' = r(mean)
    }
}
local p1 = (`b_women' > 0 & `wild_p_women' < 0.05) | (`b_men' > 0 & `wild_p_men' < 0.05)
local p0 = (`wild_p_women' >= 0.05 & `wild_p_men' >= 0.05) & ///
    (`wild_p_delta_women' < 0.05 & `b_women' < `delta_women') & ///
    (`wild_p_delta_men' < 0.05 & `b_men' < `delta_men')
local verdict = cond(`p1', 1, cond(`p0', 0, .))
foreach s in women men {
    post `D' ("b, `s'") (`b_`s'')
    post `D' ("wild p, `s'") (`wild_p_`s'')
    post `D' ("95% low, `s'") (`lo_`s'')
    post `D' ("95% high, `s'") (`hi_`s'')
    post `D' ("wild p of b = Delta, `s'") (`wild_p_delta_`s'')
}
post `D' ("P1 (1 = yes)") (`p1')
post `D' ("P0 (1 = yes)") (`p0')
postclose `D'
use "$SO/tich_decision.dta", clear
export delimited using "$SO/tich_decision.csv", replace
list, noobs
display as result "TIC-H half of T1: " cond(`p1', "P1 (use rose with the rollout)", cond(`p0', "P0 (use did not rise)", "inconclusive"))
if !`p1' display as text "Not P1: the two-sample IV is not run."

*------------------------------------------------------------------ F. figure
use "$SO/tich_t1_es.dta", clear
sort outcome sex year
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
gen double yr = year + cond(sex == "women", -0.15, cond(sex == "men", 0.15, 0))
twoway (rcap lo hi year if outcome == "cablefib", lcolor("`BLUE'")) ///
       (connected b year if outcome == "cablefib", lcolor("`BLUE'") mcolor("`BLUE'") msymbol(O) msize(3pt) lwidth(1pt)), ///
       `ZERO' xline(2009.5, lcolor("`INK2'") lpattern(dash)) xscale(range(2006.4 2018.6) `AX') ///
       xlabel(2007(2)2017, labsize(8.5pt) labcolor("`INK2'") nogrid) ///
       ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.0f) `GRD') yscale(`AX') ///
       xtitle("") ytitle("Percentage points", size(9pt) color("`INK'")) ///
       title("Households connected by cable or fibre", size(10pt) color("`INK'") position(11)) legend(off) ///
       `GOPT' name(pA, replace) nodraw
twoway (rcap lo hi yr if outcome == "daily" & sex == "women", lcolor("`ORANGE'")) ///
       (connected b yr if outcome == "daily" & sex == "women", lcolor("`ORANGE'") mcolor("`ORANGE'") msymbol(O) msize(3pt) lwidth(1pt)) ///
       (rcap lo hi yr if outcome == "daily" & sex == "men", lcolor("`AQUA'")) ///
       (connected b yr if outcome == "daily" & sex == "men", lcolor("`AQUA'") mcolor("`AQUA'") msymbol(D) msize(3pt) lwidth(1pt)), ///
       `ZERO' xline(2009.5, lcolor("`INK2'") lpattern(dash)) xscale(range(2005.4 2026.6) `AX') ///
       xlabel(2006(4)2026, labsize(8.5pt) labcolor("`INK2'") nogrid) ///
       ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.0f) `GRD') yscale(`AX') ///
       xtitle("") ytitle("Percentage points", size(9pt) color("`INK'")) ///
       title("Daily internet use, ages 16-24", size(10pt) color("`INK'") position(11)) ///
       legend(order(2 "Women" 4 "Men") rows(1) position(6) size(8pt) `LEG') ///
       `GOPT' name(pB, replace) nodraw
graph combine pA pB, cols(2) iscale(1) imargin(0 0 0 0) graphregion(color(white)) xsize(7.6) ysize(3.0) ///
    note("Source: INE, Encuesta TIC-H microdata 2006-2026; CNMC.", `NOTE')
graph export "$FIG/fig_tich_t1.png", width(2280) replace
capture graph close _all
capture graph drop _all
