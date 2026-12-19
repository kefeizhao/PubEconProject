*==============================================================================
* 37_design_checks.do -- three checks of the design: balance of the instrument, exposure
*                        windows, and the timing of the break in ESS Spain   [long run only]
*
* Notes. (i) The audit of B1 asks for the same N as Table 1, column 2 and b within 1e-3: E13
*   is rebuilt here at full precision, while E_pc is stored with 3 decimals. (ii) In the ESS
*   Spain file, region (NUTS-2) is empty in rounds 1-4, where the same codes are in regiones
*   (rounds 1-2) and regioaes (rounds 3-4); the clusters combine the three, with Ceuta and
*   Melilla as one region, as rounds 1-2 code them.
*
* A. Balance of the instrument and province controls (Goldsmith-Pinkham, Sorkin and Swift 2020)
*    Data    $DER/ine/ine_province_covariates_2007.csv, built by code/build/ine.do (INE Tempus
*            API). Main: unemp (unemployment rate, 2007, EPA table 65349), constr (construction's
*            share of employment, 2007, regional accounts table 80152), urban50 (share of the
*            population in municipalities over 50,000, 1 Jan 2007, Padron table 2917). Secondary:
*            factr (activity rate of women, 2007, 65349), gdppc (GDP per head, 2007, table 82285,
*            in logs). Each is standardised across the 50 provinces. If the file is missing, Part A
*            is skipped and Parts B and C still run.
*    A1      Balance: Cz on each covariate across the 50 provinces (OLS, robust standard errors);
*            then on the three main covariates together and on all five (joint F, R2).
*    A2      The main 2SLS (pooled, ages 19-24, W > 0; 10_main.do) with controls. Main form:
*            X x female x cohort dummies (X x cohort and X x female are absorbed by the province x
*            cohort and province x sex effects). Secondary form: X x female x W_c, the same shape
*            as the instrument. For each covariate alone, the three main together, and all five.
*            Reported: 2SLS, first-stage F, Anderson-Rubin set, bound = AR lower end / beta*
*            (beta* = in-sample gap / mean E, as in Table 1), and the wild cluster bootstrap p of
*            the reduced form with the same controls.
*    Rule    With the three main covariates together (main form): the conclusion that, under
*            linearity, teen access cannot explain the whole gap at ages 19-24 holds if the AR set
*            excludes beta*, and does not hold if it contains beta*. A negative 2SLS estimate with
*            p < 0.05 in that model is reported as a change of sign.
*
* B. Exposure windows: does access at ages 19-24 matter?
*    Exposure from $SD/exposure_series.dta (step 07), fast lines per 100 people averaged over the
*    ages of a window, counting only the years 2010-2016, as E_pc:
*      E13   ages 13-18 (the main measure; audited against E_pc), W13 its years in 2010-16 (0-6)
*      E19   ages 19-24, W19 (0-6)
*      E1324 ages 13-24 (sum divided by 12), W1324 (0-7)
*    Sample: pooled pre-election surveys and barometers, ages 25-30 (after both windows), cohorts
*    with W > 0 for the window used. Instrument: female x Cz x W of the window. Fixed effects and
*    clusters as in 10_main.do.
*      B1 E13 (replicates Table 1, column 2)   B2 E19   B3 E1324 (main)
*      B4 E13 and E19 together, two instruments, cohorts with W1324 > 0 (no AR set)
*    Rule (B3), in this order: supported (access at 13-24 widened the gap) if the 2SLS estimate is
*            negative with p < 0.05 and the first-stage F is at least 10; rejected as a full
*            explanation if the AR set excludes beta*; uninformative if F < 10; else inconclusive.
*
* C. ESS Spain: the timing of the break outside CIS data
*    Data    data/derived/ess/es_only/ESS country data - ES.dta (rounds 1-11, 2002-2024).
*    Coding  y = lrscale (0 = left, 10 = right; other codes missing); women = gndr 2; young = agea
*            18-29; older = 35-64. Interview month from inwyys/inwmms (rounds 1-2: inwyr/inwmm).
*            post = interviewed from December 2018; respondents without a date are placed by
*            round (1-8 before, 10-11 after; round 9 without a date is dropped). Unweighted OLS,
*            as in the rest of the project; heteroskedasticity-robust standard errors.
*    C1      Young: y = FE(round) + female + post + theta * female x post.
*    C2      Young and older: y = FE(round x young) + FE(female x young) + FE(female x post)
*            + FE(young x post) + theta3 * female x young x post.
*    C3      Pre-period, young, interviews before December 2018: y = FE(round) + female
*            + slope * female x (interview year - 2010).
*    Rule    The break is confirmed outside CIS data if theta < 0 with p < 0.05 and the C3 slope is
*            not negative with p < 0.05; otherwise not confirmed.
*    Checks  (c1) without round 10, which Spain ran by self-completion; (c2) pspwght weights;
*            (c3) only rounds 1-9 (did the gap open by 2019?); (c4) wild cluster bootstrap p with
*            NUTS-2 regions as clusters. Descriptive: the young gap by round; the change in young
*            men's and young women's placement by domicile (big city or suburbs; town; village
*            or countryside), for comparison with Bernard and Jacobs (2025).
*
* Output  $SO/dc_balance.csv, dc_controls.csv, dc_windows.csv, dc_ess_rounds.csv,
*         dc_ess_tests.csv, dc_ess_domicil.csv, dc_decision.csv
* Option  global MN_REPS sets the wild bootstrap draws (default 999, as Table 2).
*==============================================================================
if "$BAR" != "4553" {
    display as text "37_design_checks runs in the long run only; skipped"
    exit
}
local B 999
if "$MN_REPS" != "" local B $MN_REPS
local FE fe_pc fe_pf fe_cf fe_py fe_sf

*------------------------------------------------------------------ 2SLS with controls
capture program drop ivfe_ctrl
program define ivfe_ctrl, rclass
    * ivfe_ctrl y d z [if], fe() cluster() [controls(varlist) arlo() arhi() arstep()]
    * As ivfe (programs.do), with exogenous controls: the fixed effects are absorbed first, the
    * controls are then partialled out of y, d and z (Frisch-Waugh-Lovell), and they count in the
    * small-sample factor like the fixed effects that are not nested in the clusters.
    syntax varlist(min=3 max=3) [if], fe(varlist) cluster(varname) [controls(varlist) ///
        arlo(real -1.5) arhi(real 1.5) arstep(real 0.001)]
    tokenize `varlist'
    local y `1'
    local d `2'
    local z `3'
    tempvar touse
    marksample touse, novarlist
    quietly replace `touse' = 0 if missing(`y', `d', `z', `cluster')
    foreach v of local controls {
        quietly replace `touse' = 0 if missing(`v')
    }
    foreach f of local fe {
        quietly replace `touse' = 0 if missing(`f')
    }
    drop_singletons `touse', fe(`fe')
    count_kfe, fe(`fe') touse(`touse') cluster(`cluster')
    local kfe = r(kfe)
    demean `y' `d' `z' `controls', fe(`fe') touse(`touse') prefix(dm_)
    local kc 0
    local dmc
    foreach v of local controls {
        local dmc `dmc' dm_`v'
    }
    foreach v in `y' `d' `z' {
        capture drop rx_`v'
        if "`controls'" != "" {
            quietly regress dm_`v' `dmc' if `touse', noconstant
            local kc = e(rank)
            quietly predict double rx_`v' if `touse', residuals
        }
        else quietly gen double rx_`v' = dm_`v' if `touse'
    }
    local kall = `kfe' + `kc'
    quietly count if `touse'
    local N = r(N)
    local adj = (`N' - 1) / (`N' - 1 - `kall')
    quietly ivregress 2sls rx_`y' (rx_`d' = rx_`z') if `touse', noconstant small vce(cluster `cluster')
    local G = e(N_clust)
    local b  = _b[rx_`d']
    local se = _se[rx_`d'] * sqrt(`adj')
    local p  = 2 * ttail(`G' - 1, abs(`b' / `se'))
    quietly regress rx_`d' rx_`z' if `touse', noconstant vce(cluster `cluster')
    local fs_b  = _b[rx_`z']
    local fs_se = _se[rx_`z'] * sqrt(`adj')
    local F = (`fs_b' / `fs_se')^2
    quietly regress rx_`y' rx_`z' if `touse', noconstant vce(cluster `cluster')
    local rf_b  = _b[rx_`z']
    local rf_se = _se[rx_`z'] * sqrt(`adj')
    mata: st_matrix("__ar", ar_set("rx_`y'", "rx_`d'", "rx_`z'", "`cluster'", "`touse'", `kall', `arlo', `arhi', `arstep'))
    local ar_lo = __ar[1, 1]
    local ar_hi = __ar[1, 2]
    local ar_closed = __ar[1, 3]
    foreach s in N G kfe kc b se p fs_b fs_se F rf_b rf_se ar_lo ar_hi ar_closed {
        return scalar `s' = ``s''
    }
    capture drop dm_`y' dm_`d' dm_`z' rx_`y' rx_`d' rx_`z'
    foreach v of local controls {
        capture drop dm_`v'
    }
end

* bound and exclusion of beta*, from an AR set on the grid [-1.5, 1.5] (an edge value = unbounded)
capture program drop dc_bound
program define dc_bound, rclass
    args lo hi bstar
    local open = missing(`lo') | `lo' <= -1.4995 | `hi' >= 1.4995
    local bd = .
    if !`open' & `bstar' < 0 local bd = cond(`lo' < 0, `lo' / `bstar', 0)
    local ex = cond(`open', ., (`bstar' < `lo') | (`bstar' > `hi'))
    return scalar bound = `bd'
    return scalar excl = `ex'
end

tempname DEC
postfile `DEC' str2 part str48 test str90 verdict using "$SO/dc_decision.dta", replace

*==============================================================================
* A. Balance and controls
*==============================================================================
local COV "$DER/ine/ine_province_covariates_2007.csv"
capture confirm file "`COV'"
local doA = (_rc == 0)
if !`doA' {
    display as text "Part A skipped: `COV' not found (run code/build/ine.do first)"
    post `DEC' ("A") ("all") ("not run: covariate file missing")
}
if `doA' {
    import delimited using "`COV'", varnames(1) encoding("utf-8") asdouble clear
    keep prov variable value
    keep if inrange(prov, 1, 50)
    reshape wide value, i(prov) j(variable) string
    rename value* *
    quietly count
    assert r(N) == 50
    foreach v in unemp constr urban50 factr gdppc {
        assert !missing(`v')
    }
    replace gdppc = ln(gdppc)
    foreach v in unemp constr urban50 factr gdppc {
        quietly summarize `v'
        gen double z_`v' = (`v' - r(mean)) / r(sd)
    }
    merge 1:1 prov using "$SD/province.dta", keepusing(Cz) assert(match) nogenerate
    tempfile XP
    save `XP'

    *-------------------------------------------------------------- A1 balance
    tempname BAL
    postfile `BAL' str10 model str8 covariate b se p r2 F Fp N using "$SO/dc_balance.dta", replace
    foreach v in unemp constr urban50 factr gdppc {
        quietly regress Cz z_`v', vce(robust)
        post `BAL' ("single") ("`v'") (_b[z_`v']) (_se[z_`v']) ///
            (2 * ttail(e(df_r), abs(_b[z_`v'] / _se[z_`v']))) (e(r2)) (.) (.) (e(N))
        display as result "balance `v': " %7.3f _b[z_`v'] " (" %5.3f _se[z_`v'] ")  R2 " %5.3f e(r2)
    }
    foreach m in main3 all5 {
        local L unemp constr urban50
        if "`m'" == "all5" local L unemp constr urban50 factr gdppc
        local zl
        foreach v of local L {
            local zl `zl' z_`v'
        }
        quietly regress Cz `zl', vce(robust)
        local r2 = e(r2)
        local nn = e(N)
        foreach v of local L {
            post `BAL' ("`m'") ("`v'") (_b[z_`v']) (_se[z_`v']) ///
                (2 * ttail(e(df_r), abs(_b[z_`v'] / _se[z_`v']))) (`r2') (.) (.) (`nn')
        }
        quietly test `zl'
        post `BAL' ("`m'") ("joint") (.) (.) (.) (`r2') (r(F)) (r(p)) (`nn')
        display as result "balance `m': joint F " %6.2f r(F) "  p " %5.3f r(p) "  R2 " %5.3f `r2'
    }
    postclose `BAL'
    preserve
    use "$SO/dc_balance.dta", clear
    export delimited using "$SO/dc_balance.csv", replace
    list, noobs sep(5) abbreviate(10)
    restore

    *-------------------------------------------------------------- A2 controls in the main 2SLS
    use "$SD/analysis.dta", clear
    keep if inlist(source, 1, 2) & inrange(age, 19, 24) & W_modal > 0 & cohort_modal <= 2003
    merge m:1 prov using `XP', keepusing(z_unemp z_constr z_urban50 z_factr z_gdppc) keep(master match) nogenerate
    gen byte ok = !missing(ideol, D_modal, Z_modal, prov)
    levelsof cohort_modal if ok, local(cohs)
    local c0 : word 1 of `cohs'
    foreach v in unemp constr urban50 factr gdppc {
        local CC_`v'
        foreach c of local cohs {
            if `c' == `c0' continue
            quietly gen double k`v'_`c' = z_`v' * female * (cohort_modal == `c')
            local CC_`v' `CC_`v'' k`v'_`c'
        }
        quietly gen double w`v' = z_`v' * female * W_modal
    }
    * benchmark on the sample before singleton drops, as Table 1
    quietly summarize ideol if ok & female == 1
    local mf = r(mean)
    quietly summarize ideol if ok & female == 0
    local mm = r(mean)
    quietly summarize E_modal if ok
    local Eb = r(mean)
    local gap = `mf' - `mm'
    local bstar = `gap' / `Eb'
    display as result "benchmark: gap " %7.4f `gap' "  mean E " %6.4f `Eb' "  beta* " %7.4f `bstar'

    * audit: without controls, ivfe_ctrl reproduces ivfe and step 10 (main_results.csv, pool main)
    ivfe ideol D_modal Z_modal if ok, fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
    local b0 = r(b)
    local se0 = r(se)
    local lo0 = r(ar_lo)
    local hi0 = r(ar_hi)
    ivfe_ctrl ideol D_modal Z_modal if ok, fe(`FE') cluster(prov)
    local b1 = r(b)
    local se1 = r(se)
    local lo1 = r(ar_lo)
    local hi1 = r(ar_hi)
    assert reldif(`b1', `b0') < 1e-9 & reldif(`se1', `se0') < 1e-9
    assert reldif(`lo1', `lo0') < 1e-9 & reldif(`hi1', `hi0') < 1e-9
    preserve
    import delimited using "$SO/main_results.csv", varnames(1) clear
    keep if sample == "pool" & spec == "main"
    assert _N == 1
    local bmain = b[1]
    restore
    assert reldif(`b0', `bmain') < 1e-6
    display as text "audit passed: no-control model = ivfe = main_results.csv (pool main)"

    tempname CT
    postfile `CT' str8 controls str6 form N kc F b se p ar_lo ar_hi ar_closed rf_b rf_se rf_wild_p ///
        gap Ebar bstar bound excl using "$SO/dc_controls.dta", replace
    foreach s in none unemp constr urban50 main3 factr gdppc all5 {
        foreach form in cohort W {
            if "`s'" == "none" & "`form'" == "W" continue
            local list `s'
            if "`s'" == "none"  local list
            if "`s'" == "main3" local list unemp constr urban50
            if "`s'" == "all5"  local list unemp constr urban50 factr gdppc
            local ctrl
            foreach v of local list {
                if "`form'" == "cohort" local ctrl `ctrl' `CC_`v''
                else local ctrl `ctrl' w`v'
            }
            local copt
            if "`ctrl'" != "" local copt controls(`ctrl')
            ivfe_ctrl ideol D_modal Z_modal if ok, fe(`FE') cluster(prov) `copt'
            local N = r(N)
            local kc = r(kc)
            local F = r(F)
            local b = r(b)
            local se = r(se)
            local p = r(p)
            local lo = r(ar_lo)
            local hi = r(ar_hi)
            local cl = r(ar_closed)
            local rb = r(rf_b)
            local rs = r(rf_se)
            olsfe ideol Z_modal `ctrl' if ok, fe(`FE') cluster(prov) wild(Z_modal) reps(`B')
            local rw = e(wild_p)
            dc_bound `lo' `hi' `bstar'
            local bd = r(bound)
            local ex = r(excl)
            post `CT' ("`s'") ("`form'") (`N') (`kc') (`F') (`b') (`se') (`p') (`lo') (`hi') (`cl') ///
                (`rb') (`rs') (`rw') (`gap') (`Eb') (`bstar') (`bd') (`ex')
            display as result "controls `s' (`form'): N=`N'  2SLS " %7.4f `b' " (" %6.4f `se' ")  F=" %5.1f `F' ///
                "  AR [" %6.3f `lo' ", " %6.3f `hi' "]  bound " %5.2f `bd' "  RF wild p " %5.3f `rw'
            if "`s'" == "main3" & "`form'" == "cohort" {
                local v1 = cond(missing(`ex'), "AR set unbounded: no verdict", ///
                    cond(`ex', "holds: the AR set excludes beta*", "does not hold: the AR set contains beta*"))
                if `b' < 0 & `p' < 0.05 local v1 "`v1'; change of sign (negative, p < 0.05)"
                post `DEC' ("A") ("main three covariates, cohort form") ("`v1'")
            }
        }
    }
    postclose `CT'
    use "$SO/dc_controls.dta", clear
    export delimited using "$SO/dc_controls.csv", replace
    list controls form N F b se p ar_lo ar_hi bound rf_wild_p, noobs sep(2) abbreviate(9)
}

*==============================================================================
* B. Exposure windows
*==============================================================================
use "$SD/exposure_series.dta", clear
keep prov year H_fast
tempfile ser
save `ser'
clear
set obs 50
gen int prov = _n
expand 33
bysort prov: gen int cohort = 1974 + _n                  // 1975-2007, as step 07
foreach w in 13 19 1324 {
    gen double E`w' = 0
    gen byte W`w' = 0
}
forvalues a = 13/24 {
    gen int year = cohort + `a'
    quietly merge m:1 prov year using `ser', keep(master match) keepusing(H_fast) nogenerate
    quietly replace H_fast = 0 if missing(H_fast)
    gen byte _win = inrange(year, 2010, 2016)
    if `a' <= 18 {
        quietly replace E13 = E13 + H_fast / 6 * _win
        quietly replace W13 = W13 + _win
    }
    else {
        quietly replace E19 = E19 + H_fast / 6 * _win
        quietly replace W19 = W19 + _win
    }
    quietly replace E1324 = E1324 + H_fast / 12 * _win
    quietly replace W1324 = W1324 + _win
    drop year H_fast _win
}
* audit: E13 is the stored E_pc (3 decimals)
merge 1:1 prov cohort using "$SD/exposure_pc.dta", keep(master match) nogenerate
replace E = 0 if missing(E)
gen double _d = abs(E13 - E)
quietly summarize _d
assert r(max) < 0.001
drop _d E
summarize E13 E19 E1324 if inrange(cohort, 1986, 2003)
tempfile EXW
save `EXW'

use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 25, 30) & cohort_modal <= 2003
rename cohort_modal cohort
merge m:1 prov cohort using `EXW', keep(master match) nogenerate
rename cohort cohort_modal
foreach w in 13 19 1324 {
    quietly replace E`w' = 0 if missing(E`w')
    quietly replace W`w' = 0 if missing(W`w')
    gen double D`w' = female * E`w'
    gen double Z`w' = female * Cz * W`w'
}
assert W13 == W_modal if !missing(W_modal) & inrange(prov, 1, 50)
assert abs(E13 - E_modal) < 0.001 if !missing(E_modal) & inrange(prov, 1, 50)
tempname WN
postfile `WN' str6 spec str6 endog N F b se p ar_lo ar_hi ar_closed gap Ebar bstar bound excl ///
    using "$SO/dc_windows.dta", replace
foreach w in 13 19 1324 {
    local s "W`w' > 0 & !missing(ideol, D`w', Z`w', prov)"
    ivfe ideol D`w' Z`w' if `s', fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
    local N = r(N)
    local F = r(F)
    local b = r(b)
    local se = r(se)
    local p = r(p)
    local lo = r(ar_lo)
    local hi = r(ar_hi)
    local cl = r(ar_closed)
    quietly summarize ideol if `s' & female == 1
    local mf = r(mean)
    quietly summarize ideol if `s' & female == 0
    local mm = r(mean)
    quietly summarize E`w' if `s'
    local Eb = r(mean)
    local bs = (`mf' - `mm') / `Eb'
    dc_bound `lo' `hi' `bs'
    local bd = r(bound)
    local ex = r(excl)
    local spec = cond(`w' == 13, "B1", cond(`w' == 19, "B2", "B3"))
    post `WN' ("`spec'") ("E`w'") (`N') (`F') (`b') (`se') (`p') (`lo') (`hi') (`cl') ///
        (`mf' - `mm') (`Eb') (`bs') (`bd') (`ex')
    display as result "`spec' E`w' (ages 25-30): N=`N'  2SLS " %7.4f `b' " (" %6.4f `se' ")  F=" %5.1f `F' ///
        "  AR [" %6.3f `lo' ", " %6.3f `hi' "]  beta* " %7.4f `bs' "  bound " %5.2f `bd'
    if `w' == 13 {
        * audit: B1 is Table 1, column 2 (main_results.csv, pool b25): the same sample and, up to
        * the 3 decimals with which E_pc was stored, the same estimate
        preserve
        import delimited using "$SO/main_results.csv", varnames(1) case(lower) clear
        keep if sample == "pool" & spec == "b25"
        assert _N == 1
        local b25 = b[1]
        local N25 = n[1]
        restore
        assert `N' == `N25'
        assert reldif(`b', `b25') < 1e-3
        display as text "audit passed: B1 = main_results.csv (pool b25): N " `N' ///
            ", b " %10.7f `b' " here, " %10.7f `b25' " in Table 1"
    }
    if `w' == 1324 {
        local v3 "inconclusive"
        if `F' < 10 local v3 "uninformative: first-stage F below 10"
        if `ex' == 1 local v3 "rejected as a full explanation: the AR set excludes beta*"
        if `b' < 0 & `p' < 0.05 & `F' >= 10 local v3 "supported: negative with p < 0.05"
        post `DEC' ("B") ("B3: access at ages 13-24, outcome at 25-30") ("`v3'")
    }
}
ivfem ideol if W1324 > 0, endog(D13 D19) instr(Z13 Z19) fe(`FE') cluster(prov)
local Fs `e(firstF)'
local j 0
foreach w in 13 19 {
    local ++j
    local Fw : word `j' of `Fs'
    local bw = _b[D`w']
    local sw = _se[D`w']
    post `WN' ("B4") ("E`w'") (e(N)) (`Fw') (`bw') (`sw') (2 * ttail(e(N_clust) - 1, abs(`bw' / `sw'))) ///
        (.) (.) (.) (.) (.) (.) (.) (.)
    display as result "B4 joint, E`w': " %7.4f `bw' " (" %6.4f `sw' ")  first-stage F " %6.1f `Fw'
}
postclose `WN'
use "$SO/dc_windows.dta", clear
export delimited using "$SO/dc_windows.csv", replace
list, noobs abbreviate(8)

*==============================================================================
* C. ESS Spain
*==============================================================================
local ESF "$DER/ess/es_only/ESS country data - ES.dta"
capture confirm file "`ESF'"
if _rc {
    display as text "Part C skipped: `ESF' not found"
    post `DEC' ("C") ("all") ("not run: ESS Spain file missing")
}
else {
    use essround cntry gndr agea lrscale pspwght domicil region regiones regioaes inwyys inwmms ///
        inwyr inwmm using "`ESF'", clear
    assert cntry == "ES"
    keep if inlist(gndr, 1, 2) & inrange(lrscale, 0, 10)
    gen byte female = gndr == 2
    gen byte young = cond(inrange(agea, 18, 29), 1, cond(inrange(agea, 35, 64), 0, .))
    keep if !missing(young)
    gen int iy = inwyys
    replace iy = inwyr if missing(iy) | !inrange(iy, 2002, 2025)
    replace iy = . if !inrange(iy, 2002, 2025)
    gen int im = inwmms
    replace im = inwmm if missing(im) | !inrange(im, 1, 12)
    replace im = . if !inrange(im, 1, 12)
    gen int tm = ym(iy, im)
    gen byte post = tm >= ym(2018, 12) if !missing(tm)
    replace post = 0 if missing(post) & essround <= 8
    replace post = 1 if missing(post) & essround >= 10
    count if missing(post)
    drop if missing(post)
    tab essround post
    gen double tt = cond(missing(iy), 2000 + 2 * essround, iy) - 2010
    gen double ftt = female * tt
    gen byte fpost = female * post
    gen byte fyp = female * young * post
    egen long fe_r  = group(essround)
    egen long fe_ry = group(essround young)
    egen long fe_fy = group(female young)
    egen long fe_fp = group(female post)
    egen long fe_yp = group(young post)
    * NUTS-2 region (clusters of c4): region ("ES11"-"ES70", rounds 5-11), regiones (rounds 1-2) and
    * regioaes (rounds 3-4) hold the same codes; Ceuta (63) and Melilla (64) form one region
    gen int reg = real(substr(region, 3, 2)) if essround >= 5
    replace reg = regiones if essround <= 2
    replace reg = regioaes if inlist(essround, 3, 4)
    replace reg = 63 if reg == 64
    assert inlist(reg, 11, 12, 13, 21, 22, 23, 24, 30, 41, 42, 43, 51, 52, 53, 61, 62, 63, 70) if !missing(reg)
    count if missing(reg)
    if r(N) > 0 tab essround if missing(reg)
    gen byte area = cond(inlist(domicil, 1, 2), 1, cond(domicil == 3, 2, cond(inlist(domicil, 4, 5), 3, .)))
    label define area 1 "big city or suburbs" 2 "town or small city" 3 "village or countryside", replace
    label values area area

    * descriptive: the young gap by round
    tempname RD
    postfile `RD' byte essround b se N year_lo year_hi using "$SO/dc_ess_rounds.dta", replace
    forvalues r = 1/11 {
        quietly count if young & essround == `r'
        if r(N) == 0 continue
        quietly regress lrscale female if young & essround == `r', vce(robust)
        local bb = _b[female]
        local ss = _se[female]
        local nn = e(N)
        quietly summarize iy if young & essround == `r'
        post `RD' (`r') (`bb') (`ss') (`nn') (r(min)) (r(max))
    }
    postclose `RD'

    tempname ET
    postfile `ET' str24 model str6 term b se p_robust p_wild N using "$SO/dc_ess_tests.dta", replace
    * C1 and its checks (robust p; wild cluster p by region, c4)
    foreach m in C1 c1_noR10 c2_weighted c3_R1to9 {
        local cond "young == 1"
        local wt
        if "`m'" == "c1_noR10"    local cond "young == 1 & essround != 10"
        if "`m'" == "c2_weighted" local wt "[pw = pspwght]"
        if "`m'" == "c3_R1to9"    local cond "young == 1 & essround <= 9"
        quietly regress lrscale female post fpost i.essround if `cond' `wt', vce(robust)
        local bb = _b[fpost]
        local ss = _se[fpost]
        local pr = 2 * ttail(e(df_r), abs(`bb' / `ss'))
        local nn = e(N)
        local pw = .
        if "`m'" == "C1" {
            olsfe lrscale female post fpost if `cond' & !missing(reg), fe(fe_r) cluster(reg) wild(fpost) reps(`B')
            local pw = e(wild_p)
            local thC1 = `bb'
            local pC1 = `pr'
        }
        post `ET' ("`m'") ("fpost") (`bb') (`ss') (`pr') (`pw') (`nn')
        display as result "`m': theta " %7.3f `bb' " (" %5.3f `ss' ")  p " %5.3f `pr' "  wild p " %5.3f `pw' "  N `nn'"
    }
    * C2
    quietly regress lrscale fyp i.fe_ry i.fe_fy i.fe_fp i.fe_yp, vce(robust)
    local bb = _b[fyp]
    local ss = _se[fyp]
    local pr = 2 * ttail(e(df_r), abs(`bb' / `ss'))
    local nn = e(N)
    olsfe lrscale fyp if !missing(reg), fe(fe_ry fe_fy fe_fp fe_yp) cluster(reg) wild(fyp) reps(`B')
    post `ET' ("C2") ("fyp") (`bb') (`ss') (`pr') (e(wild_p)) (`nn')
    display as result "C2: theta3 " %7.3f `bb' " (" %5.3f `ss' ")  p " %5.3f `pr' "  wild p " %5.3f e(wild_p)
    * C3
    quietly regress lrscale female ftt i.essround if young == 1 & post == 0, vce(robust)
    local sl = _b[ftt]
    local ssl = _se[ftt]
    local psl = 2 * ttail(e(df_r), abs(`sl' / `ssl'))
    post `ET' ("C3 pre-period slope") ("ftt") (`sl') (`ssl') (`psl') (.) (e(N))
    display as result "C3: pre-period slope of the young gap per year " %7.4f `sl' " (" %6.4f `ssl' ")  p " %5.3f `psl'
    postclose `ET'
    local vC "not confirmed"
    if `thC1' < 0 & `pC1' < 0.05 & !(`sl' < 0 & `psl' < 0.05) local vC "confirmed outside CIS data"
    post `DEC' ("C") ("ESS Spain: timing of the break") ("`vC'")

    * descriptive: change in young men's and women's placement by domicile
    tempname DM
    postfile `DM' byte female byte area b se N using "$SO/dc_ess_domicil.dta", replace
    forvalues f = 0/1 {
        forvalues k = 1/3 {
            quietly regress lrscale post if young & female == `f' & area == `k', vce(robust)
            post `DM' (`f') (`k') (_b[post]) (_se[post]) (e(N))
        }
    }
    postclose `DM'
    foreach f in dc_ess_rounds dc_ess_tests dc_ess_domicil {
        use "$SO/`f'.dta", clear
        export delimited using "$SO/`f'.csv", replace
        list, noobs abbreviate(10)
    }
}

postclose `DEC'
use "$SO/dc_decision.dta", clear
export delimited using "$SO/dc_decision.csv", replace
list, noobs abbreviate(12)
