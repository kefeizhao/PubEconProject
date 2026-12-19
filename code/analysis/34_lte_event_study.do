*==============================================================================
* 34_lte_event_study.do -- T4b: event study in the age at which 4G reached the province
*
* Question. Step 22 dated the arrival of FIXED fast broadband and found no change in the
* young gender gap with the number of teen years it covered. Teenagers reach social media on
* smartphones over mobile broadband, so this step repeats the design with 4G (LTE). If the
* internet acts as a channel through adolescent use, cohorts with more teen years under 4G
* should have a larger (more negative) women-minus-men gap. If it is only the medium of a
* political shock after 2018 that reaches every young adult alike, there is no cohort gradient
* (T4). Base stations (step 18, A5) cannot date arrival: by that measure 4G arrives in 2013 or
* 2014 in every province, and stations per head are highest in the emptiest provinces.
* Population coverage is used.
*
* Data     Government broadband coverage reports ("Informe de cobertura de banda ancha en
*          Espana", digital.gob.es), Annex III: LTE coverage, % of the population, by
*          province. Editions Q1 2014, Q1 2015, Q1 2016, mid-2016, 30 June 2017, 30 June 2018
*          and 30 June 2019, transcribed into data/raw/cobertura/lte_coverage_reports.csv
*          (values as printed; the reports are in data/raw/cobertura).
*          Dates: Q1 editions = 31 March; mid-2016 = 30 June 2016. The first-half 2013 edition
*          has no LTE figures (commercial 4G started in May-July 2013), so coverage is set to 0
*          on 30 June 2013.
* Coverage at the end of each year 2013-2018: linear in days between the surrounding dates.
* Arrival year A_p(t): first year at whose end LTE covered at least t% of the province's
*   population. t = 75 (main) and 90 (sensitivity). At 50%, 29 of 50 provinces arrive in
*   2014; at 60%, arrival spans only three years; 75% is the lowest round threshold at which
*   arrival spans four years with no year holding more than half of the provinces (8, 21, 17
*   and 4 provinces in 2014-2017); at 90%: 1, 11, 20, 14 and 4 in 2014-2018. Section 1
*   tabulates all four thresholds again.
* Event time, in cohort units: K = c - (A_p - 18) = 18 - (age at arrival), as in step 22.
*   K = -1: 19 at arrival (reference). K = 0,...,5: arrived at 18,...,13 (1 to 6 teen years
*   under 4G). Endpoints binned, not dropped: K >= 6 (before 13) and K <= -10 (28 or later).
* Sample: pooled pre-election surveys and barometers, left-right answered, ages 19-30,
*   cohorts $ES0-2007. 4G reached the provinces in 2014-2018, so the cohorts with teen years
*   under it were born about 1996-2007; 2007 is the last cohort aged 19 by 2026 (step 22
*   stopped at 2003).
* Regressors: Female x 1[K = k]; fixed effects as in step 22 (province x cohort, province x
*   sex, cohort x sex, province x year, survey x sex); 50 province clusters.
* Estimators: (i) TWFE, one coefficient per event time; pre-event test also by wild cluster
*   bootstrap (999 draws). (ii) Sun-Abraham interaction-weighted (IW), as in step 22: control
*   group = the last two arrival years, kept only for cohorts born before its first exposed
*   cohort. Because 4G reached every province within four years, IW identifies only k <= 1
*   (75%) or k <= 2 (90%); its mean is over the event times k >= 0 it identifies.
* Tests: pre-event (k <= -2) jointly zero; mean of k = 0-5; that mean = -0.25; slope across
*   k = 0-5; the k >= 6 bin.
*
* Decision rule (TWFE, 75%), applied in this order:
*   1. Uninformative if the pre-event coefficients are jointly non-zero (wild p < 0.05).
*   2. Supported (teen years under 4G widen the gap) if the mean of k = 0-5 is < 0 at 5%.
*   3. Rejected if the test of mean = -0.25 rejects at 5% with the mean above -0.25: 1-6
*      teen years under 4G widen the gap by less than 0.25 points on the 1-10 scale.
*   4. Otherwise inconclusive.
*   The benchmark 0.25 is about a quarter of the 19-24 gap in the Jan 2024 -
*   Oct 2026 barometers (-0.97, windows.csv). Tests 2-3: cluster-robust, t with 49 df.
*   Reported with the decision, without changing it: the same rule at 90%, and whether the
*   IW mean (75%) is significant at 5% with the opposite sign to the TWFE mean.
* Checks, all reported: (c1) dose: Female x E_lte, E_lte = average year-end LTE coverage
*   (share, 0-1) at ages 13-18, 0 before 2013 and the June 2019 value from 2019 on; OLS, same
*   fixed effects and sample. (c2) TWFE at 75% with cohorts $ES0-2003, step 22's sample.
*
* Checkpoints: each piece is saved to $SO/lte_parts/ when it ends, and a rerun skips the
*   pieces already saved (set global ES_REDO 1 to redo them).
* Output: $SD/lte_coverage.dta, $SD/lte_arrival.dta, $SD/lte_dose.dta, $SO/lte_arrival.csv,
*         $SO/lte_es.csv, $SO/lte_es_tests.csv, $SO/lte_decision.csv, $FIG/fig_lte_es.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "34_lte_event_study runs in the long run only; skipped"
    exit
}
local FE fe_pc fe_pf fe_cf fe_py fe_sf
local THRS 75 90
local BENCH = -0.25
local CLAST 2007
capture mkdir "$SO/lte_parts"

*------------------------------------------------------------------ 0. helpers
capture program drop es_name
program define es_name, rclass
    * variable-name suffix for event time k: m10 ... m2, p0 ... p6
    args k
    if `k' < 0 return local nm "m`=abs(`k')'"
    else       return local nm "p`k'"
end

capture program drop lte_sample
program define lte_sample
    * load the event-study sample for one threshold and last cohort; attach A, K, Kb
    args thr clast
    use "$SD/analysis.dta", clear
    keep if inlist(source, 1, 2) & inrange(age, 19, 30) & inrange(cohort_modal, $ES0, `clast') & !missing(ideol)
    merge m:1 prov using "$SD/lte_arrival.dta", keepusing(A_`thr') assert(match using) keep(match) nogenerate
    rename A_`thr' A
    gen int K  = cohort_modal - (A - 18)
    gen int Kb = max(min(K, 6), -10)
end

capture program drop lte_get
program define lte_get, rclass
    * one posted test of a saved piece: lte_get PIECE "start of its name" -> r(b) r(se) r(p)
    args piece lab
    preserve
    use "$SO/lte_parts/`piece'.dta", clear
    quietly keep if kind == "test" & strpos(name, `"`lab'"') == 1
    assert _N == 1
    return scalar b  = b[1]
    return scalar se = se[1]
    return scalar p  = p[1]
    restore
end

*------------------------------------------------------------------ 1. coverage, arrival year and teen dose by province
import delimited using "$RAW/cobertura/lte_coverage_reports.csv", varnames(1) encoding("utf-8") asdouble clear
gen int date = .
replace date = mdy(3, 31, 2014) if report == "cobertura-ba-1trimestre2014"
replace date = mdy(3, 31, 2015) if report == "cobertura-ba-1trimestre2015"
replace date = mdy(3, 31, 2016) if report == "cobertura-ba-1trimestre2016"
replace date = mdy(6, 30, 2016) if report == "cobertura-ba-mediados2016"
replace date = mdy(6, 30, 2017) if report == "cobertura-ba-2017"
replace date = mdy(6, 30, 2018) if report == "cobertura-ba-2018"
replace date = mdy(6, 30, 2019) if report == "cobertura-ba-2019"
assert !missing(date)
format date %td
merge m:1 province using "$SD/province.dta", keepusing(prov) assert(match) nogenerate
rename lte_pct lte
keep prov province date lte
isid prov date
assert _N == 350 & inrange(lte, 0, 100)
* 30 June 2013: no LTE figures yet (commercial 4G started in May-July 2013), coverage 0
expand 2 if date == mdy(3, 31, 2014), generate(_new)
replace date = mdy(6, 30, 2013) if _new
replace lte  = 0 if _new
drop _new
sort prov date
label variable lte  "LTE coverage, % of the population (coverage report)"
label variable date "Reference date of the coverage report"
save "$SD/lte_coverage.dta", replace
table date, statistic(min lte) statistic(p50 lte) statistic(max lte) nformat(%5.1f)

* coverage at the end of each year 2013-2018, linear in days between report dates
preserve
keep prov province
bysort prov: keep if _n == 1
expand 6
bysort prov: gen int date = mdy(12, 31, 2012 + _n)
gen byte yearend = 1
tempfile ye
save `ye'
restore
gen byte yearend = 0
append using `ye'
bysort prov (date): ipolate lte date, generate(cov)
keep if yearend
gen int year = year(date)
assert !missing(cov) & inrange(year, 2013, 2018)
keep prov province year cov
tempfile yearend
save `yearend'

* arrival year at four thresholds (75 and 90 are used; 50 and 60 document the choice)
foreach t in 50 60 75 90 {
    bysort prov: egen int A_`t' = min(cond(cov >= `t', year, .))
    assert !missing(A_`t')
    label variable A_`t' "First year at whose end LTE covered >= `t'% of the population"
}
reshape wide cov, i(prov province A_50 A_60 A_75 A_90) j(year)
forvalues y = 2013/2018 {
    label variable cov`y' "LTE coverage at 31 December `y', % (interpolated)"
}
order prov province A_50 A_60 A_75 A_90
sort prov
save "$SD/lte_arrival.dta", replace
export delimited using "$SO/lte_arrival.csv", replace
foreach t in 50 60 75 90 {
    tab A_`t'
}
tab A_75 A_90
list prov province A_75 A_90 cov2014 cov2015 cov2016 cov2017, noobs sep(0) abbreviate(10)

* province x year coverage 1980-2026 for the dose (c1): 0 before 2013, June 2019 value from 2019
use "$SD/lte_coverage.dta", clear
keep if date == mdy(6, 30, 2019)
keep prov lte
rename lte cov19
tempfile c19
save `c19'
clear
set obs 50
gen int prov = _n
expand 47
bysort prov: gen int year = 1979 + _n
merge 1:1 prov year using `yearend', keepusing(cov) assert(master match) nogenerate
merge m:1 prov using `c19', assert(match) nogenerate
replace cov = 0     if year < 2013
replace cov = cov19 if year >= 2019
assert !missing(cov)
keep prov year cov
tempfile covyear
save `covyear'
clear
set obs 50
gen int prov = _n
expand `=`CLAST' - $ES0 + 1'
bysort prov: gen int cohort_modal = $ES0 - 1 + _n
gen double E_lte = 0
forvalues a = 13/18 {
    gen int year = cohort_modal + `a'
    quietly merge m:1 prov year using `covyear', assert(match using) keep(match) nogenerate
    quietly replace E_lte = E_lte + cov / 100 / 6
    drop year cov
}
label variable E_lte "LTE coverage at ages 13-18, average of year-end shares (0-1)"
isid prov cohort_modal
save "$SD/lte_dose.dta", replace
table cohort_modal if inrange(cohort_modal, 1994, 2007), statistic(min E_lte) statistic(mean E_lte) statistic(max E_lte) nformat(%4.2f)

*------------------------------------------------------------------ 2. TWFE event study (75%, 90%; c2: 75% with cohorts up to 2003)
foreach spec in "75 `CLAST' twfe" "90 `CLAST' twfe" "75 2003 twfe03" {
    tokenize `spec'
    local thr `1'
    local clast `2'
    local est `3'
    capture confirm file "$SO/lte_parts/`est'_`thr'.dta"
    if !_rc & "$ES_REDO" != "1" {
        display as text "`est', threshold `thr': saved piece found, skipped"
        continue
    }
    lte_sample `thr' `clast'
    local xs
    local pre
    forvalues k = -10/6 {
        if `k' == -1 continue
        es_name `k'
        quietly gen double E_`r(nm)' = female * (Kb == `k')
        local xs `xs' E_`r(nm)'
        if `k' <= -2 local pre `pre' E_`r(nm)'
    }
    olsfe ideol `xs', fe(`FE') cluster(prov) wild(`pre') reps(999)
    local wp = e(wild_p)
    local N  = e(N)
    tempname P
    postfile `P' int thr str6 est str8 kind int k str60 name double(b se p) long n using "$SO/lte_parts/`est'_`thr'.dta", replace
    forvalues k = -10/6 {
        if `k' == -1 {
            post `P' (`thr') ("`est'") ("coef") (`k') ("") (0) (0) (.) (.)
            continue
        }
        es_name `k'
        local v E_`r(nm)'
        quietly count if e(sample) & female == 1 & Kb == `k'
        post `P' (`thr') ("`est'") ("coef") (`k') ("") (_b[`v']) (_se[`v']) (2 * ttail(e(df_r), abs(_b[`v'] / _se[`v']))) (r(N))
    }
    quietly test `pre'
    post `P' (`thr') ("`est'") ("test") (.) ("pre-event k <= -2 jointly zero, cluster-robust Wald") (.) (.) (r(p)) (`N')
    post `P' (`thr') ("`est'") ("test") (.) ("pre-event k <= -2 jointly zero, wild cluster bootstrap") (.) (.) (`wp') (`N')
    quietly lincom (E_p0 + E_p1 + E_p2 + E_p3 + E_p4 + E_p5) / 6
    post `P' (`thr') ("`est'") ("test") (.) ("mean of k = 0-5 (1-6 teen years)") (r(estimate)) (r(se)) (r(p)) (`N')
    * mean = -0.25 is the same as the sum of the six coefficients = -1.5
    quietly test E_p0 + E_p1 + E_p2 + E_p3 + E_p4 + E_p5 = `=6 * `BENCH''
    post `P' (`thr') ("`est'") ("test") (.) ("mean of k = 0-5 = -0.25") (.) (.) (r(p)) (`N')
    quietly lincom (-2.5*E_p0 - 1.5*E_p1 - 0.5*E_p2 + 0.5*E_p3 + 1.5*E_p4 + 2.5*E_p5) / 17.5
    post `P' (`thr') ("`est'") ("test") (.) ("slope across k = 0-5, per teen year") (r(estimate)) (r(se)) (r(p)) (`N')
    quietly lincom E_p6
    post `P' (`thr') ("`est'") ("test") (.) ("k >= 6 (arrived before 13)") (r(estimate)) (r(se)) (r(p)) (`N')
    postclose `P'
    display as result "`est', threshold `thr', cohorts up to `clast': N = `N', pre-event wild bootstrap p = " %5.3f `wp'
}

*------------------------------------------------------------------ 3. Sun-Abraham interaction-weighted (75%, 90%)
foreach thr of local THRS {
    capture confirm file "$SO/lte_parts/iw_`thr'.dta"
    if !_rc & "$ES_REDO" != "1" {
        display as text "iw, threshold `thr': saved piece found, skipped"
        continue
    }
    lte_sample `thr' `CLAST'
    quietly levelsof A, local(Avals)
    local nA : word count `Avals'
    local actrl : word `=`nA' - 1' of `Avals'              // control: the last two arrival years
    local clast = `actrl' - 18 - 1                         // last cohort before the control is exposed
    keep if cohort_modal <= `clast'
    quietly levelsof A if A < `actrl', local(groups)
    * one dummy per (arrival group, event time) cell that has women in it
    local xs
    forvalues k = -10/5 {
        if `k' == -1 continue
        es_name `k'
        local nm `r(nm)'
        foreach g of local groups {
            quietly count if female == 1 & A == `g' & Kb == `k'
            if r(N) == 0 continue
            quietly gen double I_`g'_`nm' = female * (A == `g') * (Kb == `k')
            local xs `xs' I_`g'_`nm'
        }
    }
    olsfe ideol `xs', fe(`FE') cluster(prov)
    local N = e(N)
    tempname P
    postfile `P' int thr str6 est str8 kind int k str60 name double(b se p) long n using "$SO/lte_parts/iw_`thr'.dta", replace
    local tests
    local mean
    local nk 0
    local kmax .
    forvalues k = -10/5 {
        if `k' == -1 {
            post `P' (`thr') ("iw") ("coef") (`k') ("") (0) (0) (.) (.)
            continue
        }
        es_name `k'
        local nm `r(nm)'
        * weights: share of each estimated group cell among treated women at event time k
        local tot 0
        local cells
        foreach g of local groups {
            capture confirm variable I_`g'_`nm'
            if _rc continue
            if _se[I_`g'_`nm'] == 0 continue                // omitted as collinear
            quietly count if e(sample) & I_`g'_`nm' == 1
            local n_`g' = r(N)
            local tot = `tot' + r(N)
            local cells `cells' `g'
        }
        if `tot' == 0 continue
        local expr
        foreach g of local cells {
            local w = string(`n_`g'' / `tot', "%12.10f")
            if "`expr'" == "" local expr `w'*I_`g'_`nm'
            else              local expr `expr' + `w'*I_`g'_`nm'
        }
        quietly lincom `expr'
        post `P' (`thr') ("iw") ("coef") (`k') ("") (r(estimate)) (r(se)) (r(p)) (`tot')
        if `k' <= -2 local tests `tests' (`expr' = 0)
        if `k' >= 0 {
            if "`mean'" == "" local mean (`expr')
            else              local mean `mean' + (`expr')
            local ++nk
            local kmax `k'
        }
    }
    quietly test `tests'
    post `P' (`thr') ("iw") ("test") (.) ("pre-event k <= -2 jointly zero, cluster-robust Wald") (.) (.) (r(p)) (`N')
    assert `nk' == `kmax' + 1
    quietly lincom (`mean') / `nk'
    post `P' (`thr') ("iw") ("test") (.) ("mean of identified k = 0-`kmax'") (r(estimate)) (r(se)) (r(p)) (`N')
    post `P' (`thr') ("iw") ("test") (.) ("control: arrival in `actrl' or later; cohorts up to `clast'") (.) (.) (.) (`N')
    postclose `P'
    display as result "iw, threshold `thr': N = `N', control arrival >= `actrl', cohorts <= `clast', k = 0-`kmax'"
}

*------------------------------------------------------------------ 4. c1: teen-years dose of 4G coverage
capture confirm file "$SO/lte_parts/dose.dta"
if _rc | "$ES_REDO" == "1" {
    lte_sample 75 `CLAST'
    merge m:1 prov cohort_modal using "$SD/lte_dose.dta", keepusing(E_lte) assert(match using) keep(match) nogenerate
    gen double F_lte = female * E_lte
    olsfe ideol F_lte, fe(`FE') cluster(prov)
    local N = e(N)
    tempname P
    postfile `P' int thr str6 est str8 kind int k str60 name double(b se p) long n using "$SO/lte_parts/dose.dta", replace
    post `P' (.) ("dose") ("test") (.) ("c1: Female x LTE coverage at 13-18 (share 0-1)") (_b[F_lte]) (_se[F_lte]) (2 * ttail(e(df_r), abs(_b[F_lte] / _se[F_lte]))) (`N')
    quietly summarize E_lte if e(sample)
    post `P' (.) ("dose") ("test") (.) ("c1: E_lte in the sample, mean (b) and sd (se)") (r(mean)) (r(sd)) (.) (r(N))
    quietly summarize E_lte if e(sample) & inrange(E_lte, 0.001, 0.999)
    post `P' (.) ("dose") ("test") (.) ("c1: respondents with E_lte strictly between 0 and 1") (.) (.) (.) (r(N))
    postclose `P'
    display as result "c1 dose: b = " %6.3f _b[F_lte] " (" %5.3f _se[F_lte] "), N = `N'"
}
else display as text "dose: saved piece found, skipped"

*------------------------------------------------------------------ 5. combine the pieces
clear
foreach f in twfe_75 twfe_90 twfe03_75 iw_75 iw_90 dose {
    append using "$SO/lte_parts/`f'.dta"
}
preserve
keep if kind == "test"
drop kind k
export delimited using "$SO/lte_es_tests.csv", replace
list thr est name b se p n, noobs abbreviate(20) sep(0)
restore
keep if kind == "coef"
drop kind name
save "$SO/lte_es.dta", replace
export delimited using "$SO/lte_es.csv", replace
list if thr == 75 & inlist(est, "twfe", "iw"), noobs sep(0)

*------------------------------------------------------------------ 6. decision
local t49 = invttail(49, 0.025)
foreach thr of local THRS {
    lte_get twfe_`thr' "pre-event k <= -2 jointly zero, wild"
    local wp_`thr' = r(p)
    lte_get twfe_`thr' "mean of k = 0-5 ("
    local m_`thr'  = r(b)
    local ms_`thr' = r(se)
    local mp_`thr' = r(p)
    lte_get twfe_`thr' "mean of k = 0-5 = -0.25"
    local bp_`thr' = r(p)
    local dec_`thr' 0
    local txt_`thr' "inconclusive"
    if `wp_`thr'' < 0.05 {
        local dec_`thr' 9
        local txt_`thr' "uninformative: the pre-event coefficients are not zero"
    }
    else if `m_`thr'' < 0 & `mp_`thr'' < 0.05 {
        local dec_`thr' 1
        local txt_`thr' "supported: teen years under 4G widen the gap"
    }
    else if `m_`thr'' > `BENCH' & `bp_`thr'' < 0.05 {
        local dec_`thr' -1
        local txt_`thr' "rejected: 1-6 teen years under 4G widen the gap by less than 0.25 points"
    }
}
lte_get iw_75 "mean of identified k"
local iw_m = r(b)
local iw_s = r(se)
local iw_p = r(p)
local iw_conflict = (`iw_p' < 0.05) & (sign(`iw_m') != sign(`m_75'))
lte_get dose "c1: Female x"
local d_b = r(b)
local d_s = r(se)
local d_p = r(p)
tempname D
postfile `D' str80 item double value using "$SO/lte_decision.dta", replace
foreach thr of local THRS {
    post `D' ("`thr'%: pre-event wild p") (`wp_`thr'')
    post `D' ("`thr'%: mean of k = 0-5") (`m_`thr'')
    post `D' ("`thr'%: mean, 95% low") (`m_`thr'' - `t49' * `ms_`thr'')
    post `D' ("`thr'%: mean, 95% high") (`m_`thr'' + `t49' * `ms_`thr'')
    post `D' ("`thr'%: mean p") (`mp_`thr'')
    post `D' ("`thr'%: p of mean = -0.25") (`bp_`thr'')
    post `D' ("`thr'%: decision (1 supported, -1 rejected, 0 inconclusive, 9 uninformative)") (`dec_`thr'')
}
post `D' ("IW 75%: mean of identified k >= 0") (`iw_m')
post `D' ("IW 75%: se") (`iw_s')
post `D' ("IW 75%: p") (`iw_p')
post `D' ("IW 75%: significant with the opposite sign to TWFE (1 = yes)") (`iw_conflict')
post `D' ("c1 dose: b (gap change, full coverage at 13-18 vs none)") (`d_b')
post `D' ("c1 dose: se") (`d_s')
post `D' ("c1 dose: p") (`d_p')
postclose `D'
preserve
use "$SO/lte_decision.dta", clear
export delimited using "$SO/lte_decision.csv", replace
list, noobs abbreviate(80)
restore
display as result "T4b (4G arrival), 75% (decision): `txt_75'"
display as result "T4b, same rule at 90% (reported): `txt_90'"
if `iw_conflict' display as result "IW mean (75%) is significant with the opposite sign: estimators disagree"

*------------------------------------------------------------------ 7. figure: 75%, both estimators
graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local INK    "11 11 11"
local INK2   "82 81 78"
local BASE   "140 139 134"
local GOLD   "212 160 23"
local GRID   "230 229 225"
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG  region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)
local NOTE size(7.5pt) color("`INK2'") position(7)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
use "$SO/lte_es.dta", clear
keep if thr == 75 & inlist(est, "twfe", "iw")
gen double lo = b - `t49' * se
gen double hi = b + `t49' * se
gen double x = k + cond(est == "twfe", -0.15, 0.15)
quietly summarize lo
local ylo = round(min(-0.8, floor(r(min) / 0.4) * 0.4), 0.1)
quietly summarize hi
local yhi = round(max(0.8, ceil(r(max) / 0.4) * 0.4), 0.1)
local N = _N
set obs `=`N' + 2'
gen double bx  = cond(_n == `N' + 1, -0.5, cond(_n == `N' + 2, 5.5, .))
gen double blo = `ylo' - 0.1 if !missing(bx)
gen double bhi = `yhi' + 0.1 if !missing(bx)
twoway (rarea blo bhi bx, fcolor("`GOLD'%13") lwidth(none)) ///
       (rspike lo hi x if est == "twfe", lcolor("`BASE'") lwidth(0.9pt)) ///
       (scatter b x if est == "twfe", msymbol(O) msize(3.3pt) mcolor("`BASE'") mlcolor(white) mlwidth(0.3pt)) ///
       (rspike lo hi x if est == "iw", lcolor("`BLUE'") lwidth(0.9pt)) ///
       (scatter b x if est == "iw", msymbol(O) msize(3.3pt) mcolor("`BLUE'") mlcolor(white) mlwidth(0.3pt)), ///
       yline(0, lcolor("`INK2'") lwidth(0.6pt)) ///
       xscale(range(-10.5 6.5) `AX') ///
       xlabel(-10 "28+" -9 "27" -8 "26" -7 "25" -6 "24" -5 "23" -4 "22" -3 "21" -2 "20" -1 "19" ///
              0 "18" 1 "17" 2 "16" 3 "15" 4 "14" 5 "13" 6 "<13", labsize(9pt) labcolor("`INK2'") nogrid) ///
       yscale(range(`=`ylo' - 0.1' `=`yhi' + 0.1') `AX') ylabel(`ylo'(0.4)`yhi', labsize(9pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') ///
       text(`yhi' 2.5 "teen years under 4G", size(8.5pt) color("`INK2'")) ///
       xtitle("Age when 4G covered 75% of the population of the province; base: 19", size(9.5pt) color("`INK'")) ///
       ytitle("Women - men, left-right", size(9.5pt) color("`INK'")) ///
       legend(order(3 "Two-way fixed effects" 5 "Sun-Abraham, interaction-weighted") rows(1) position(7) ring(0) size(8.5pt) `LEG') ///
       note("Source: CIS pre-election surveys and barometers (FID$BAR); government broadband coverage reports, 2014-2019.", `NOTE') `GOPT' xsize(7.6) ysize(2.9)
graph export "$FIG/fig_lte_es.png", width(2280) replace
capture graph close _all
capture graph drop _all
