*==============================================================================
* 15_describe.do -- sample counts and a machine-readable variable dictionary
* Output: $SO/sample_description.csv  (sample counts)
*         $SO/variable_dictionary.csv (every variable of the four data files:
*                                      type, label, non-missing count, min, max)
*         last section (descriptions of the instrument and of the estimation sample):
*         $SO/instrument_summary.csv   C_p and the 2007 cable share across the 50 provinces
*         $SO/rollout_by_C.csv         fast lines per 100 people by year and third of C_p
*         $SO/exposure_by_cohort_C.csv W_c and mean E_pc by birth year and third of C_p
*         $SO/panel_structure.csv      the pooled estimation samples of Table 1, totals
*         $SO/panel_by_cohort.csv      the same at ages 19-24, by birth year
*==============================================================================
tempname D V
postfile `D' str12 file str90 item double value using "$SO/sample_description.dta", replace
postfile `V' str12 file str32 name str10 type str160 label double nonmiss double min double max ///
    using "$SO/variable_dictionary.dta", replace

*------------------------------------------------------------------ dictionary
foreach f in preelection barometers youth analysis {
    use "$SD/`f'.dta", clear
    foreach v of varlist _all {
        local t : type `v'
        local l : variable label `v'
        quietly count if !missing(`v')
        local nm = r(N)
        local mn = .
        local mx = .
        capture confirm numeric variable `v'
        if _rc == 0 {
            quietly summarize `v'
            local mn = r(min)
            local mx = r(max)
        }
        post `V' ("`f'") ("`v'") ("`t'") (`"`l'"') (`nm') (`mn') (`mx')
    }
}

*------------------------------------------------------------------ barometers (FID4542)
use "$SD/barometers.dta", clear
quietly levelsof study
post `D' ("barometers") ("CIS barometers in the extract") (r(r))
quietly levelsof yyyymm
post `D' ("barometers") ("distinct months") (r(r))
quietly summarize yyyymm
post `D' ("barometers") ("first month (yyyymm)") (r(min))
post `D' ("barometers") ("last month (yyyymm)") (r(max))
bysort study: egen long n_ideol = count(ideol)
quietly levelsof study if n_ideol == 0, local(noq)
quietly levelsof study if n_ideol == 0
post `D' ("barometers") ("barometers without left-right answers (studies `noq')") (r(r))
quietly levelsof study if n_ideol > 0
post `D' ("barometers") ("barometers with left-right answers") (r(r))
quietly levelsof study if mode == "CATI"
post `D' ("barometers") ("telephone (CATI) barometers, Apr 2020 on") (r(r))
quietly count
post `D' ("barometers") ("respondents") (r(N))
quietly count if !missing(ideol)
post `D' ("barometers") ("respondents with a left-right answer (1-10)") (r(N))
quietly count if ideol_dk == 1
post `D' ("barometers") ("respondents answering don't know / no answer") (r(N))
quietly count if inrange(age, 19, 24) & !missing(ideol)
post `D' ("barometers") ("aged 19-24 with a left-right answer") (r(N))
quietly count if inrange(age, 19, 30) & W_modal > 0 & !missing(ideol)
post `D' ("barometers") ("aged 19-30, exposed as teens (W > 0), with a left-right answer") (r(N))
quietly count if missing(prov)
post `D' ("barometers") ("respondents without a province (Ceuta, Melilla, missing)") (r(N))

*------------------------------------------------------------------ youth surveys (FID4543)
use "$SD/youth.dta", clear
quietly levelsof study
post `D' ("youth") ("CIS youth surveys in the extract") (r(r))
quietly summarize year
post `D' ("youth") ("first year") (r(min))
post `D' ("youth") ("last year") (r(max))
quietly count
post `D' ("youth") ("respondents") (r(N))
quietly count if !missing(ideol)
post `D' ("youth") ("respondents with a left-right answer") (r(N))
quietly count if inrange(age, 15, 29) & !missing(ideol)
post `D' ("youth") ("aged 15-29 with a left-right answer") (r(N))
quietly count if W_modal > 0 & !missing(ideol)
post `D' ("youth") ("in cohorts with teen years in 2010-16 (W > 0), with an answer") (r(N))

*------------------------------------------------------------------ estimation samples (before singleton drops)
use "$SD/analysis.dta", clear
foreach s in 1 2 {
    local lab = cond(`s' == 1, "pre-election", "barometers")
    quietly count if source == `s' & inrange(age, 19, 24) & W_modal > 0 & !missing(ideol, prov)
    post `D' ("analysis") ("`lab': ages 19-24 with W > 0 and an answer") (r(N))
    quietly count if source == `s' & inrange(age, 19, 30) & W_modal > 0 & !missing(ideol, prov)
    post `D' ("analysis") ("`lab': ages 19-30, exposed as teens (W > 0), with an answer") (r(N))
    quietly levelsof study if source == `s'
    post `D' ("analysis") ("`lab': surveys") (r(r))
}

*------------------------------------------------------------------ whole-gap benchmark
* beta* = (women - men gap in the sample) / (mean exposure): the 2SLS coefficient if teen
* exposure, acting linearly and persistently, had produced the whole in-sample gap
foreach smp in pre bar pool {
    if "`smp'" == "pre"  local c "source == 1"
    if "`smp'" == "bar"  local c "source == 2"
    if "`smp'" == "pool" local c "inlist(source, 1, 2)"
    foreach spec in main b25 ext {
        if "`spec'" == "main" local a "inrange(age, 19, 24) & W_modal > 0"
        if "`spec'" == "b25"  local a "inrange(age, 25, 30) & W_modal > 0"
        if "`spec'" == "ext"  local a "inrange(age, 19, 30) & W_modal > 0"
        local ok "`c' & `a' & !missing(ideol, D_modal, Z_modal, prov)"
        quietly summarize ideol if `ok' & female == 1
        local mf = r(mean)
        quietly summarize ideol if `ok' & female == 0
        local mm = r(mean)
        quietly summarize E_modal if `ok'
        local Eb = r(mean)
        post `D' ("benchmark") ("`smp' `spec': gap, women minus men") (`mf' - `mm')
        post `D' ("benchmark") ("`smp' `spec': mean exposure E") (`Eb')
        post `D' ("benchmark") ("`smp' `spec': beta* = gap / mean E") ((`mf' - `mm') / `Eb')
        local g_`smp'_`spec' = `mf' - `mm'
        local e_`smp'_`spec' = `Eb'
    }
}

*------------------------------------------------------------------ what the estimates rule out (Table 4)
* mde80: minimum detectable effect, 5% two-sided test, 80% power; power: power of that test
* against beta*; bound: |lower end of the AR set| / |beta*| (beta* < 0), the largest share of the
* in-sample gap compatible with the data under a linear persistent effect (times 1/eps_E);
* rf_star: reduced form implied by beta* (beta* x first stage)
use "$SO/main_results.dta", clear
gen double gap = .
gen double Ebar = .
foreach smp in pre bar pool {
    foreach spec in main b25 ext {
        replace gap = `g_`smp'_`spec'' if sample == "`smp'" & spec == "`spec'"
        replace Ebar = `e_`smp'_`spec'' if sample == "`smp'" & spec == "`spec'"
    }
}
gen double bstar = gap / Ebar
gen double mde80 = (invnormal(0.975) + invnormal(0.80)) * se
gen double power = normal(abs(bstar) / se - invnormal(0.975)) + normal(-abs(bstar) / se - invnormal(0.975))
gen double bound = abs(ar_lo) / abs(bstar)
gen double rf_star = bstar * fs_b
keep sample spec N b se ar_lo ar_hi fs_b rf_b rf_se gap Ebar bstar mde80 power bound rf_star
save "$SO/bounds.dta", replace
export delimited using "$SO/bounds.csv", replace
list sample spec gap Ebar bstar mde80 power bound, noobs
quietly summarize rf_star if sample == "pool" & spec == "ext"
local rfstar = r(mean)
quietly summarize rf_se if sample == "pool" & spec == "main"
local rfse = r(mean)
use "$SO/checks.dta", clear
quietly summarize b if sample == "pool" & strpos(name, "placebo 2002-08: all surveys to 2012") == 1
post `D' ("derived") ("placebo, all surveys to 2012: coefficient / benchmark reduced form (pooled 19-30)") (r(mean) / `rfstar')
quietly summarize se if sample == "youth" & strpos(name, "anticipation placebo") == 1 & strpos(name, "ages 15-29") > 0
post `D' ("derived") ("youth placebo SE (15-29) / reduced-form SE, pooled 19-24") (r(mean) / `rfse')

postclose `D'
postclose `V'
use "$SO/sample_description.dta", clear
export delimited using "$SO/sample_description.csv", replace
list, noobs abbreviate(20) separator(0)
use "$SO/variable_dictionary.dta", clear
export delimited using "$SO/variable_dictionary.csv", replace
display "dictionary rows: " _N

* FID coverage tables written by 03/04 (original FID wording, FID code, first and last month)
foreach f in barometers youth {
    use "$SO/variables_`f'.dta", clear
    export delimited using "$SO/variables_`f'.csv", replace
}

*------------------------------------------------------------------ the instrument and the estimation panel
* Descriptions of the instrument and of the estimation sample. Telecom data and sample
* counts only: no outcome enters and nothing here is a test.

*---- 1. thirds of the provinces by C_p, and C_p and the cable share across provinces
use prov province C cable using "$SD/province.dta", clear
assert _N == 50
xtile C3 = C, nquantiles(3)
label variable C3 "Third of the 50 provinces by C_p (1 = lowest)"
tempname S
postfile `S' str60 item double value str40 province using "$SO/instrument_summary.dta", replace
quietly summarize C
post `S' ("C_p: mean") (r(mean)) ("")
post `S' ("C_p: standard deviation") (r(sd)) ("")
sort C prov
post `S' ("C_p: minimum") (C[1]) (province[1])
post `S' ("C_p: maximum") (C[_N]) (province[_N])
quietly summarize cable
post `S' ("cable share 2007: mean") (r(mean)) ("")
gsort -cable prov
post `S' ("cable share 2007: maximum") (cable[1]) (province[1])
quietly count if cable == 0
post `S' ("provinces with no cable lines in 2007") (r(N)) ("")
quietly correlate C cable
post `S' ("correlation of C_p and the 2007 cable share") (r(rho)) ("")
forvalues k = 1/3 {
    quietly summarize C if C3 == `k'
    post `S' ("third `k' of C_p: provinces") (r(N)) ("")
    post `S' ("third `k' of C_p: lowest C_p") (r(min)) ("")
    post `S' ("third `k' of C_p: highest C_p") (r(max)) ("")
    post `S' ("third `k' of C_p: mean C_p") (r(mean)) ("")
    quietly summarize cable if C3 == `k'
    post `S' ("third `k' of C_p: mean cable share 2007") (r(mean)) ("")
    quietly count if C3 == `k' & cable == 0
    post `S' ("third `k' of C_p: provinces with no cable lines in 2007") (r(N)) ("")
}
postclose `S'
keep prov C3
tempfile c3
save `c3'

*---- 2. fiber and cable lines in the 50 provinces, by year (raw CNMC records, as step 07)
import delimited using "$DER/cnmc/cnmc_records.csv", varnames(1) encoding("utf-8") ///
    stringcols(3/12) clear
rename (anno provincia) (year province)
drop if inlist(province, "Ceuta", "Melilla")
keep if servicio == "Banda ancha fija"
gen double v = cond(missing(lineas_o_accesos), 0, lineas_o_accesos)
gen double ftth  = v * (strpos(tecnologia_de_acceso_baf, "banda ancha FTTH") > 0)
gen double hfc   = v * (strpos(tecnologia_de_acceso_baf, "banda ancha HFC") > 0)
gen double allbb = v
collapse (sum) ftth hfc allbb, by(province year)
assert _N == 50 * 19
merge m:1 province using "$SD/province.dta", keepusing(prov cable) assert(match) nogenerate
* check: the 2007 cable share recomputed here is the one behind C_p (stored to 4 decimals)
assert abs(hfc / allbb - cable) < 0.0000501 if year == 2007
collapse (sum) ftth hfc, by(year)
gen double hfc_fast = hfc * (year >= 2010)
gen double cable_share_fast = hfc_fast / (ftth + hfc_fast) if ftth + hfc_fast > 0
label variable ftth             "Fiber-to-the-home lines, 50 provinces"
label variable hfc              "Cable (HFC) lines, 50 provinces"
label variable hfc_fast         "Cable lines counted as fast (from 2010)"
label variable cable_share_fast "Cable share of fast lines"
keep year ftth hfc hfc_fast cable_share_fast
tempfile nat
save `nat'

*---- 3. fast lines per 100 people by year: slope on C_p and means by third
import delimited using "$DER/cnmc/province_year_highspeed.csv", varnames(1) encoding("utf-8") asdouble clear
merge m:1 province using "$SD/province.dta", keepusing(prov Cz) assert(match) nogenerate
merge m:1 prov using `c3', assert(match) nogenerate
assert _N == 50 * 19
tempname R
postfile `R' int year double(b se lo hi m_low m_mid m_high) using "$SO/rollout_by_C.dta", replace
forvalues y = 2007/2025 {
    quietly regress highspeed_lines_per100 Cz if year == `y', vce(robust)
    local b  = _b[Cz]
    local se = _se[Cz]
    local tq = invttail(e(df_r), 0.025)
    forvalues k = 1/3 {
        quietly summarize highspeed_lines_per100 if year == `y' & C3 == `k', meanonly
        local m`k' = r(mean)
    }
    post `R' (`y') (`b') (`se') (`b' - `tq' * `se') (`b' + `tq' * `se') (`m1') (`m2') (`m3')
}
postclose `R'
use "$SO/rollout_by_C.dta", clear
merge 1:1 year using `nat', assert(match) nogenerate
gen double gap_high_low = m_high - m_low
label variable b            "Slope of fast lines per 100 on C_p (1 SD), 50 provinces"
label variable se           "Robust standard error of the slope"
label variable lo           "95% interval, t(48), lower end"
label variable hi           "95% interval, t(48), upper end"
label variable m_low        "Mean fast lines per 100, lowest third of C_p"
label variable m_mid        "Mean fast lines per 100, middle third of C_p"
label variable m_high       "Mean fast lines per 100, highest third of C_p"
label variable gap_high_low "Highest-third mean minus lowest-third mean"
save "$SO/rollout_by_C.dta", replace
export delimited using "$SO/rollout_by_C.csv", replace
list year b se m_low m_mid m_high gap_high_low cable_share_fast, noobs abbreviate(16) separator(0)

*---- 4. teen exposure E_pc by birth year and third of C_p
use "$SD/exposure_pc.dta", clear
merge m:1 prov using `c3', assert(match) nogenerate
collapse (mean) E, by(cohort C3)
reshape wide E, i(cohort) j(C3)
rename (E1 E2 E3) (E_low E_mid E_high)
gen byte W = 0
forvalues a = 13/18 {
    quietly replace W = W + inrange(cohort + `a', 2010, 2016)
}
gen double E_gap = E_high - E_low
label variable W      "W_c: teen years (13-18) in 2010-16"
label variable E_low  "Mean E_pc, lowest third of C_p"
label variable E_mid  "Mean E_pc, middle third of C_p"
label variable E_high "Mean E_pc, highest third of C_p"
label variable E_gap  "Highest-third mean minus lowest-third mean"
order cohort W E_low E_mid E_high E_gap
save "$SO/exposure_by_cohort_C.dta", replace
export delimited using "$SO/exposure_by_cohort_C.csv", replace
list, noobs abbreviate(10) separator(0)

*---- 5. the pooled estimation samples of Table 1 (exactly as ivfe in 10_main)
use "$SO/main_results.dta", clear
foreach sp in main b25 ext {
    quietly summarize N if sample == "pool" & spec == "`sp'", meanonly
    local N_`sp' = r(mean)
}
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30) & cohort_modal <= 2003
local FE fe_pc fe_pf fe_cf fe_py fe_sf
tempname P
postfile `P' str6 spec str60 item double value using "$SO/panel_structure.dta", replace
foreach sp in main b25 ext {
    if "`sp'" == "main" local s2 "inrange(age, 19, 24) & W_modal > 0"
    if "`sp'" == "b25"  local s2 "inrange(age, 25, 30) & W_modal > 0"
    if "`sp'" == "ext"  local s2 "inrange(age, 19, 30) & W_modal > 0"
    capture drop touse
    gen byte touse = `s2' & !missing(ideol, D_modal, Z_modal, prov)
    foreach f of local FE {
        quietly replace touse = 0 if missing(`f')
    }
    drop_singletons touse, fe(`FE')
    quietly count if touse
    assert r(N) == `N_`sp''
    post `P' ("`sp'") ("respondents") (`N_`sp'')
    forvalues s = 1/2 {
        quietly count if touse & source == `s'
        post `P' ("`sp'") ("respondents, source `s'") (r(N))
        tempvar ts
        egen byte `ts' = tag(study) if touse & source == `s'
        quietly count if `ts' == 1
        post `P' ("`sp'") ("surveys, source `s'") (r(N))
        drop `ts'
    }
    quietly count if touse & female
    post `P' ("`sp'") ("women") (r(N))
    quietly summarize cohort_modal if touse
    post `P' ("`sp'") ("first birth year") (r(min))
    post `P' ("`sp'") ("last birth year") (r(max))
    quietly summarize year if touse
    post `P' ("`sp'") ("first interview year") (r(min))
    post `P' ("`sp'") ("last interview year") (r(max))
    tempvar tc nw nm nc
    egen byte `tc' = tag(fe_pc) if touse
    bysort fe_pc: egen long `nc' = total(touse)
    bysort fe_pc: egen long `nw' = total(touse & female)
    bysort fe_pc: egen long `nm' = total(touse & !female)
    quietly count if `tc' == 1
    post `P' ("`sp'") ("province x cohort cells") (r(N))
    quietly count if `tc' == 1 & `nw' > 0 & `nm' > 0
    post `P' ("`sp'") ("province x cohort cells with women and men") (r(N))
    quietly summarize `nc' if `tc' == 1, detail
    post `P' ("`sp'") ("respondents per cell: mean") (r(mean))
    post `P' ("`sp'") ("respondents per cell: median") (r(p50))
    post `P' ("`sp'") ("respondents per cell: minimum") (r(min))
    post `P' ("`sp'") ("respondents per cell: maximum") (r(max))
    tempvar ty
    egen byte `ty' = tag(year) if touse
    quietly count if `ty' == 1
    post `P' ("`sp'") ("interview years") (r(N))
    drop `tc' `nw' `nm' `nc' `ty'
    if "`sp'" == "main" {
        preserve
        keep if touse
        gen long n_pre = source == 1
        gen long n_bar = source == 2
        gen long n_women = female == 1
        gen long n_men = female == 0
        gen long n = 1
        collapse (sum) n n_pre n_bar n_women n_men (min) y_first = year (max) y_last = year ///
            (mean) W = W_modal E_mean = E_modal, by(cohort_modal)
        rename cohort_modal cohort
        label variable n       "Respondents"
        label variable n_pre   "Respondents, pre-election surveys"
        label variable n_bar   "Respondents, barometers"
        label variable y_first "First interview year"
        label variable y_last  "Last interview year"
        label variable W       "W_c"
        label variable E_mean  "Mean E_pc over the cohort's respondents"
        save "$SO/panel_by_cohort.dta", replace
        export delimited using "$SO/panel_by_cohort.csv", replace
        list, noobs abbreviate(10) separator(0)
        restore
    }
}
postclose `P'
foreach f in instrument_summary panel_structure {
    use "$SO/`f'.dta", clear
    export delimited using "$SO/`f'.csv", replace
    list, noobs abbreviate(24) separator(0)
}
