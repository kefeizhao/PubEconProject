*==============================================================================
* 32_phone_bans.do -- T4a: school phone bans and the youth gender gap
*
* Question. If the internet acts as a channel through adolescent use (the model's Q5),
* cohorts that spent their secondary-school years under a school phone ban should have a
* smaller (less negative) women-minus-men gap as young adults. If the internet is only the
* medium of a political shock after 2018 that reaches every young adult alike, there is no
* difference (T4).
*
* Bans (data/raw/phone_bans/phone_bans.csv; texts checked in the official bulletins)
*   (1) Castilla-La Mancha: Ley 5/2014, art. 22.4 (DOCM 17/10/2014; BOE-A-2015-1624), in force
*       17/11/2014: no switched-on phones in schools unless the school's project allows it.
*       Repealed by Ley 7/2023 (in force 14/04/2023), whose text has no school phone clause:
*       end 13/04/2023.
*   (2) Galicia: Decreto 8/2015, art. 19.4 (DOG 27/01/2015), in force 16/02/2015 (twenty days
*       after publication): no phones as a means of communication during class periods, in
*       publicly funded schools.
*   (3) Madrid: Decreto 60/2020 (BOCM 31/07/2020), in force 01/08/2020: no phones during the
*       whole school day. Its first year, 2020-21, was partly taught at a distance.
*   Every other community: no ban before 2024 (press, 11 Nov 2023, names these three as the
*   only ones). The bans from December 2023 on reach only cohorts born 2006 or later, which
*   are left out.
*
* Exposure. Cohort c (cohort_modal) attends secondary school (ESO and Bachillerato) in the
*   six school years starting in September of c+12, ..., c+17. For each school year
*   (1 September - 30 June): share of its days with the ban in force. E_ban = sum over the six
*   years = school years under a ban, 0-6. From the dates alone:
*     Castilla-La Mancha: 0.75 (cohort 1997) rising by one a year to 5.75 (2002); 6 (2003-04);
*       5.74 (2005).
*     Galicia: 0.45 (1997) to 5.45 (2002); 6 from 2003.
*     Madrid: 1, 2, 3 (2003, 2004, 2005).
*   Section 1 asserts these values.
* Sample: as step 34. Pooled pre-election surveys and barometers, left-right answered, ages
*   19-30, cohorts $ES0-2005 (2005 is the last cohort whose secondary schooling ended before
*   the 2023-25 bans), 50 provinces.
* Model: ideol on Female x E_ban; fixed effects as in steps 22 and 34 (province x cohort,
*   province x sex, cohort x sex, province x year, survey x sex). theta = 6 x coefficient:
*   change in the gap for a full secondary schooling under a ban. The gap is negative, so
*   the channel predicts theta > 0; the medium predicts theta = 0.
* Inference: randomization inference over communities. The three ban schedules are assigned
*   to every ordered triple of distinct communities among the 17 (17 x 16 x 15 = 4,080
*   assignments, all enumerated). Statistic: the province-clustered t of the coefficient.
*   Two-sided p = share of assignments with |t| at least the observed |t|. Exact under the
*   sharp null of no effect. The test of theta = 0.25 subtracts 0.25/6 x Female x E_ban from
*   ideol and uses the same assignments. The cluster-robust p (t, 49 df) is reported alongside.
* Placebo (pre-trend): each schedule moved six years earlier, cohorts $ES0-1996 (no cohort up
*   to 1996 had a school year under a real ban); same model and inference.
* First stage: TIC-H children 10-15, 2007-2018 (step 27's file; Ceuta and Melilla dropped).
*   Child-level OLS with child weights of c_mob (has a mobile phone, %) and c_int (used the
*   internet in the last 3 months, %) on Ban_rt, community, year and age fixed effects and
*   sex. Ban_rt = 1 if a ban was in force on 1 April of year t. In 2007-2018 that is
*   Castilla-La Mancha and Galicia from 2015 (the same for any date from 16 February to
*   31 December; Madrid's ban comes after 2018). Inference: both schedules are assigned to
*   every pair of distinct communities (136). Statistic: t clustered by community. One-sided
*   p = share of pairs with t at most the observed t.
*   TIC-H asks only whether a child has a phone and has used the internet, not for how long.
*   A ban on school-hour use need not change either, so a null first stage here shows only
*   that the bans did not move these two margins.
*
* Decision rule, applied in this order:
*   1. Uninformative if the placebo has two-sided randomization p < 0.05.
*   2. No information on Q5 if the first stage is not shown: neither c_mob nor c_int falls with
*      one-sided randomization p < 0.025 (0.05 split over the two outcomes).
*   3. Supported (less teen exposure, smaller gap) if theta > 0 with two-sided randomization
*      p < 0.05.
*   4. Rejected if theta < 0.25 and the randomization test of theta = 0.25 has p < 0.05: a full
*      secondary schooling under a ban narrows the gap by less than 0.25 points.
*   5. Otherwise inconclusive.
*   Rules 3-5 are also reported when rule 1 or 2 applies, labelled "conditional on a first
*   stage". The benchmark 0.25 is T4b's (about a quarter of the 19-24 gap, -0.97, in the
*   Jan 2024 - Oct 2026 barometers). The bans cover school hours only (Galicia: class periods),
*   so even under the channel the effect may be a fraction of that of removing phones; a
*   rejection bounds the effect of these bans, not of teen phone use.
* Check, reported (c1): cohorts $ES0-2002, before any Madrid cohort was exposed.
*
* Checkpoints: each piece is saved to $SO/ban_parts/ when it ends; a rerun skips saved
*   pieces (set global ES_REDO 1 to redo them).
* Output: $SD/ban_schedule.dta, $SO/ban_exposure.csv, $SO/ban_tests.csv, $SO/ban_ri.dta,
*         $SO/ban_tich_means.csv, $SO/ban_decision.csv, $FIG/fig_ban_ri.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "32_phone_bans runs in the long run only; skipped"
    exit
}
local FE fe_pc fe_pf fe_cf fe_py fe_sf
local BENCH = 0.25
local CLAST 2005
local C1    2002
local CPL   1996
capture mkdir "$SO/ban_parts"

*------------------------------------------------------------------ 0. randomization inference (Mata)
capture mata: mata drop ban_ri()
mata:
// Enumerates every ordered triple (a, b, c) of distinct communities 1..R, builds the demeaned
// regressor as the sum of the basis columns (schedule 1 in a, 2 in b, 3 in c) and returns the
// coefficient and the province-clustered t for each. Demeaning is linear, so the sum of the
// demeaned basis columns equals the demeaned regressor. b0: null value of the coefficient,
// subtracted from y with the observed assignment. Returns (b_obs, t_obs, two-sided p, K);
// the K assignments are left in the Stata matrix __rid (a, b, c, b, t).
real rowvector ban_ri(string scalar yv, string scalar bvars, string scalar cv,
                      string scalar tv, real scalar R, real rowvector obs, real scalar b0)
{
    idx = selectindex(st_data(., tv) :!= 0)
    y  = st_data(idx, yv)
    B  = st_data(idx, tokens(bvars))
    cl = st_data(idx, cv)
    if (cols(B) != 3 * R) _error("ban_ri: expects 3 x R basis columns")
    p  = order(cl, 1)
    y = y[p]; B = B[p, .]; cl = cl[p]
    info = panelsetup(cl, 1)
    G = rows(info)
    xo = B[., obs[1]] + B[., R + obs[2]] + B[., 2 * R + obs[3]]
    y0 = y - b0 * xo
    K = R * (R - 1) * (R - 2)
    D = J(K, 5, .)
    n = 0
    for (a = 1; a <= R; a++) {
        for (b = 1; b <= R; b++) {
            if (b == a) continue
            for (c = 1; c <= R; c++) {
                if (c == a | c == b) continue
                x  = B[., a] + B[., R + b] + B[., 2 * R + c]
                xx = cross(x, x)
                bt = cross(x, y0) / xx
                e  = y0 - bt * x
                s  = panelsum(x :* e, info)
                n++
                D[n, .] = (a, b, c, bt, bt / sqrt(G / (G - 1) * cross(s, s) / xx^2))
            }
        }
    }
    io = selectindex((D[., 1] :== obs[1]) :& (D[., 2] :== obs[2]) :& (D[., 3] :== obs[3]))
    if (rows(io) != 1) _error("ban_ri: observed assignment not found")
    tob = D[io, 5]
    cnt = sum(abs(D[., 5]) :>= abs(tob) - 1e-9 * (1 + abs(tob)))
    st_matrix("__rid", D)
    return((D[io, 4], tob, cnt / K, K))
}
end

*------------------------------------------------------------------ 1. ban schedules and exposure by cohort
* communities: INE code (cc) and name as in province.dta (all 17 rows of the bans file)
import delimited using "$RAW/phone_bans/phone_bans.csv", varnames(1) encoding("utf-8") stringcols(_all) clear
destring ccaa_ine in_design verified, replace
rename ccaa_ine cc
assert _N == 17
isid cc
isid region
preserve
keep region cc
tempfile regs
save `regs'
use "$SD/province.dta", clear
keep prov region
merge m:1 region using `regs', assert(match) nogenerate
assert inrange(cc, 1, 17)
quietly levelsof cc
assert r(r) == 17
keep prov cc
save "$SD/ban_regions.dta", replace
restore

* the three schedules: 1 Castilla-La Mancha, 2 Galicia, 3 Madrid
keep if in_design == 1
assert _N == 3 & verified == 1
gen byte j = cond(cc == 8, 1, cond(cc == 12, 2, cond(cc == 13, 3, .)))
assert !missing(j)
gen long d0 = date(in_force, "YMD")
gen long d1 = cond(end_date == "", mdy(12, 31, 2099), date(end_date, "YMD"))
assert !missing(d0, d1) & d1 > d0
format d0 d1 %td
sort j
list j region cc d0 d1 article, noobs sep(0) abbreviate(12)
forvalues k = 1/3 {
    local cc`k' = cc[`k']
    local s`k'  = d0[`k']
    local e`k'  = d1[`k']
    * placebo: the same schedule six years earlier
    local sp`k' = mdy(month(d0[`k']), day(d0[`k']), year(d0[`k']) - 6)
    local ep`k' = cond(year(d1[`k']) == 2099, d1[`k'], mdy(month(d1[`k']), day(d1[`k']), year(d1[`k']) - 6))
}
assert `s1' == mdy(11, 17, 2014) & `e1' == mdy(4, 13, 2023)
assert `s2' == mdy(2, 16, 2015)
assert `s3' == mdy(8, 1, 2020)

* school years under each schedule, by cohort: Sr = real, Sp = placebo
clear
set obs `=`CLAST' - 1950 + 1'
gen int cohort_modal = 1949 + _n
forvalues k = 1/3 {
    gen double Sr`k' = 0
    gen double Sp`k' = 0
}
forvalues a = 12/17 {
    gen int sy = cohort_modal + `a'
    gen int y0 = mdy(9, 1, sy)
    gen int y1 = mdy(6, 30, sy + 1)
    forvalues k = 1/3 {
        quietly replace Sr`k' = Sr`k' + max(0, min(`e`k'', y1) - max(`s`k'', y0) + 1) / (y1 - y0 + 1)
        quietly replace Sp`k' = Sp`k' + max(0, min(`ep`k'', y1) - max(`sp`k'', y0) + 1) / (y1 - y0 + 1)
    }
    drop sy y0 y1
}
forvalues k = 1/3 {
    label variable Sr`k' "School years (12-17) under ban schedule `k' (1 CLM, 2 Galicia, 3 Madrid)"
    label variable Sp`k' "Same, schedule moved six years earlier (placebo)"
}
* the values stated in the header (the partial school years 2014-15 and 2022-23 have 303 days)
assert Sr1 == 0 & Sr2 == 0 if cohort_modal <= 1996
assert Sr3 == 0 if cohort_modal <= 2002
assert reldif(Sr1, 226 / 303) < 1e-12     if cohort_modal == 1997
assert reldif(Sr1, 5 + 226 / 303) < 1e-12 if cohort_modal == 2002
assert Sr1 == 6                           if inlist(cohort_modal, 2003, 2004)
assert reldif(Sr1, 5 + 225 / 303) < 1e-12 if cohort_modal == 2005
assert reldif(Sr2, 135 / 303) < 1e-12     if cohort_modal == 1997
assert reldif(Sr2, 5 + 135 / 303) < 1e-12 if cohort_modal == 2002
assert Sr2 == 6                           if inrange(cohort_modal, 2003, 2005)
assert Sr3 == cohort_modal - 2002         if inrange(cohort_modal, 2003, 2005)
* placebo: no exposure before 1991; Madrid's placebo reaches no cohort up to 1996
assert Sp1 == 0 & Sp2 == 0 if cohort_modal <= 1990
assert Sp3 == 0 if cohort_modal <= 1996
save "$SD/ban_schedule.dta", replace
list cohort_modal Sr1 Sr2 Sr3 Sp1 Sp2 if cohort_modal >= 1989, noobs sep(0)

* community x cohort exposure (observed schedules), for reference
use "$SD/ban_regions.dta", clear
keep cc
duplicates drop
expand `=`CLAST' - 1950 + 1'
bysort cc: gen int cohort_modal = 1949 + _n
merge m:1 cohort_modal using "$SD/ban_schedule.dta", keepusing(Sr1 Sr2 Sr3) assert(match) nogenerate
gen double E_ban = (cc == `cc1') * Sr1 + (cc == `cc2') * Sr2 + (cc == `cc3') * Sr3
keep cc cohort_modal E_ban
sort cc cohort_modal
export delimited using "$SO/ban_exposure.csv", replace

*------------------------------------------------------------------ 2. reduced form and placebo
* pieces: main (cohorts up to 2005), c1 (up to 2002), placebo (up to 1996, schedules six years earlier)
foreach spec in "main `CLAST' Sr" "c1 `C1' Sr" "placebo `CPL' Sp" {
    tokenize `spec'
    local pc    `1'
    local clast `2'
    local v     `3'
    capture confirm file "$SO/ban_parts/`pc'.dta"
    if !_rc & "$ES_REDO" != "1" {
        display as text "`pc': saved piece found, skipped"
        continue
    }
    use "$SD/analysis.dta", clear
    keep if inlist(source, 1, 2) & inrange(age, 19, 30) & inrange(cohort_modal, $ES0, `clast') & !missing(ideol)
    merge m:1 prov using "$SD/ban_regions.dta", assert(match using) keep(match) nogenerate
    merge m:1 cohort_modal using "$SD/ban_schedule.dta", keepusing(`v'1 `v'2 `v'3) assert(match using) keep(match) nogenerate
    gen double E_ban = (cc == `cc1') * `v'1 + (cc == `cc2') * `v'2 + (cc == `cc3') * `v'3
    gen double F_ban = female * E_ban
    olsfe ideol F_ban, fe(`FE') cluster(prov)
    local b  = _b[F_ban]
    local se = _se[F_ban]
    local pc_p = 2 * ttail(e(df_r), abs(`b' / `se'))
    local N  = e(N)
    gen byte es = e(sample)
    quietly count if es & female == 1 & E_ban > 0
    local n_exp = r(N)
    * basis: Female x 1[community r] x schedule k, k = 1-3, r = 1-17
    local basis
    local dmb
    forvalues k = 1/3 {
        forvalues r = 1/17 {
            quietly gen double X`k'_`r' = female * (cc == `r') * `v'`k'
            local basis `basis' X`k'_`r'
            local dmb `dmb' dm_X`k'_`r'
        }
    }
    demean ideol `basis', fe(`FE') touse(es) prefix(dm_)
    drop `basis'
    mata: st_matrix("__ris", ban_ri("dm_ideol", "`dmb'", "prov", "es", 17, (`cc1', `cc2', `cc3'), 0))
    assert abs(__ris[1, 1] - `b') < 1e-6 * (1 + abs(`b'))
    local ri_p = __ris[1, 3]
    local K    = __ris[1, 4]
    preserve
    clear
    svmat double __rid, names(c)
    rename (c1 c2 c3 c4 c5) (r1 r2 r3 b t)
    gen double theta = 6 * b
    gen str8 piece = "`pc'"
    gen byte null25 = 0
    gen byte observed = (r1 == `cc1' & r2 == `cc2' & r3 == `cc3')
    tempfile dist
    save `dist'
    restore
    local bp_p = .
    if "`pc'" == "main" {
        mata: st_matrix("__ris", ban_ri("dm_ideol", "`dmb'", "prov", "es", 17, (`cc1', `cc2', `cc3'), `BENCH' / 6))
        local bp_p = __ris[1, 3]
        preserve
        clear
        svmat double __rid, names(c)
        rename (c1 c2 c3 c4 c5) (r1 r2 r3 b t)
        gen double theta = 6 * b
        gen str8 piece = "`pc'"
        gen byte null25 = 1
        gen byte observed = (r1 == `cc1' & r2 == `cc2' & r3 == `cc3')
        append using `dist'
        save `dist', replace
        restore
        * the 1-6 and full-exposure cells, for the record
        quietly count if es & female == 1 & E_ban >= 5.5
        local n_full = r(N)
    }
    drop dm_*
    preserve
    use `dist', clear
    save "$SO/ban_parts/`pc'_ri.dta", replace
    restore
    tempname P
    postfile `P' str8 piece str70 name double(b se p ri_p) long(K n) using "$SO/ban_parts/`pc'.dta", replace
    post `P' ("`pc'") ("theta: Female x school years under a ban, x 6") (6 * `b') (6 * `se') (`pc_p') (`ri_p') (`K') (`N')
    post `P' ("`pc'") ("women with E_ban > 0 in the sample") (.) (.) (.) (.) (.) (`n_exp')
    if "`pc'" == "main" {
        post `P' ("`pc'") ("theta = 0.25") (.) (.) (.) (`bp_p') (`K') (`N')
        post `P' ("`pc'") ("women with E_ban >= 5.5 in the sample") (.) (.) (.) (.) (.) (`n_full')
    }
    postclose `P'
    display as result "`pc': theta = " %6.3f 6 * `b' " (" %5.3f 6 * `se' "), cluster p = " %5.3f `pc_p' ///
        ", randomization p = " %5.3f `ri_p' " (" `K' " assignments), N = `N'"
}

*------------------------------------------------------------------ 3. first stage: TIC-H children 10-15, 2007-2018
capture confirm file "$SO/ban_parts/fs.dta"
if _rc | "$ES_REDO" == "1" {
    use "$SD/tich_children.dta", clear
    keep if inrange(year, 2007, 2018) & inrange(cc, 1, 17)
    drop if missing(cfw) | cfw <= 0
    keep if !missing(female, cag)
    * ban in force on 1 April of the survey year, by schedule
    forvalues k = 1/3 {
        gen byte post`k' = inrange(mdy(4, 1, year), `s`k'', `e`k'')
    }
    assert post3 == 0
    assert post1 == post2
    assert post1 == (year >= 2015)
    * weighted means by group and year, for the record
    preserve
    gen byte grp = cond(cc == `cc1', 1, cond(cc == `cc2', 2, 0))
    gen byte one = 1
    collapse (mean) c_mob c_int (rawsum) n = one [aw = cfw], by(grp year)
    capture label drop grp
    label define grp 0 "other 15 communities" 1 "Castilla-La Mancha" 2 "Galicia"
    label values grp grp
    export delimited using "$SO/ban_tich_means.csv", replace
    list, noobs sep(0)
    restore
    tempname P
    postfile `P' str8 piece str70 name double(b se p ri_p) long(K n) using "$SO/ban_parts/fs.dta", replace
    foreach y in c_mob c_int {
        local tobs .
        local bobs .
        local seobs .
        local pobs .
        local nobs .
        local K 0
        tempname T
        matrix `T' = J(136, 3, .)
        forvalues a = 1/16 {
            forvalues b = `=`a' + 1'/17 {
                quietly gen byte ban = (cc == `a' | cc == `b') * post1
                quietly regress `y' ban i.cc i.year i.cag female [pw = cfw], vce(cluster cc)
                local ++K
                matrix `T'[`K', 1] = `a'
                matrix `T'[`K', 2] = `b'
                matrix `T'[`K', 3] = _b[ban] / _se[ban]
                if (`a' == min(`cc1', `cc2') & `b' == max(`cc1', `cc2')) {
                    local tobs  = _b[ban] / _se[ban]
                    local bobs  = _b[ban]
                    local seobs = _se[ban]
                    local pobs  = 2 * ttail(e(df_r), abs(`tobs'))
                    local nobs  = e(N)
                }
                drop ban
            }
        }
        assert `K' == 136 & !missing(`tobs')
        mata: T = st_matrix("`T'"); st_numscalar("__fsp", mean(T[., 3] :<= `tobs' + 1e-9 * (1 + abs(`tobs'))))
        post `P' ("fs") ("first stage `y': Ban, Castilla-La Mancha and Galicia from 2015") (`bobs') (`seobs') (`pobs') (__fsp) (`K') (`nobs')
        display as result "first stage `y': b = " %6.2f `bobs' " (" %5.2f `seobs' "), one-sided randomization p = " %5.3f __fsp ", N = `nobs'"
    }
    postclose `P'
}
else display as text "fs: saved piece found, skipped"

*------------------------------------------------------------------ 4. combine and decide
clear
foreach f in main c1 placebo fs {
    append using "$SO/ban_parts/`f'.dta"
}
export delimited using "$SO/ban_tests.csv", replace
list, noobs abbreviate(70) sep(0)
capture program drop ban_get
program define ban_get, rclass
    * ban_get PIECE "start of name" -> r(b) r(se) r(p) r(ri_p) r(n)
    args piece lab
    tempvar row
    quietly gen long `row' = _n
    quietly count if piece == "`piece'" & strpos(name, `"`lab'"') == 1
    assert r(N) == 1
    quietly summarize `row' if piece == "`piece'" & strpos(name, `"`lab'"') == 1, meanonly
    local i = r(min)
    return scalar b    = b[`i']
    return scalar se   = se[`i']
    return scalar p    = p[`i']
    return scalar ri_p = ri_p[`i']
    return scalar n    = n[`i']
end
ban_get main "theta: "
local th    = r(b)
local th_se = r(se)
local th_p  = r(p)
local th_ri = r(ri_p)
ban_get main "theta = 0.25"
local bp_ri = r(ri_p)
ban_get placebo "theta: "
local pl    = r(b)
local pl_ri = r(ri_p)
ban_get c1 "theta: "
local c1_b  = r(b)
local c1_ri = r(ri_p)
ban_get fs "first stage c_mob"
local fm_b  = r(b)
local fm_ri = r(ri_p)
ban_get fs "first stage c_int"
local fi_b  = r(b)
local fi_ri = r(ri_p)
local fs_shown = (`fm_b' < 0 & `fm_ri' < 0.025) | (`fi_b' < 0 & `fi_ri' < 0.025)
* rules 3-5 (conditional on a first stage)
local cdec 0
local ctxt "inconclusive"
if `th' > 0 & `th_ri' < 0.05 {
    local cdec 1
    local ctxt "supported: secondary schooling under a ban narrows the gap"
}
else if `th' < `BENCH' & `bp_ri' < 0.05 {
    local cdec -1
    local ctxt "rejected: a full secondary schooling under a ban narrows the gap by less than 0.25 points"
}
* rules 1-2
local dec `cdec'
local txt "`ctxt'"
if `pl_ri' < 0.05 {
    local dec 9
    local txt "uninformative: the placebo (schedules six years earlier) is not zero"
}
else if !`fs_shown' {
    local dec 8
    local txt "no information on Q5: the bans did not lower phone ownership or internet use in TIC-H"
}
tempname D
postfile `D' str90 item double value using "$SO/ban_decision.dta", replace
post `D' ("placebo: theta") (`pl')
post `D' ("placebo: randomization p") (`pl_ri')
post `D' ("first stage c_mob: b (percentage points)") (`fm_b')
post `D' ("first stage c_mob: one-sided randomization p") (`fm_ri')
post `D' ("first stage c_int: b (percentage points)") (`fi_b')
post `D' ("first stage c_int: one-sided randomization p") (`fi_ri')
post `D' ("first stage shown (1 = yes)") (`fs_shown')
post `D' ("theta (full secondary schooling under a ban)") (`th')
post `D' ("theta: se, cluster-robust") (`th_se')
post `D' ("theta: p, cluster-robust") (`th_p')
post `D' ("theta: two-sided randomization p") (`th_ri')
post `D' ("theta = 0.25: randomization p") (`bp_ri')
post `D' ("c1, cohorts up to 2002: theta") (`c1_b')
post `D' ("c1: randomization p") (`c1_ri')
post `D' ("conditional on a first stage (1 supported, -1 rejected, 0 inconclusive)") (`cdec')
post `D' ("decision (1, -1, 0; 9 uninformative; 8 no information)") (`dec')
postclose `D'
preserve
use "$SO/ban_decision.dta", clear
export delimited using "$SO/ban_decision.csv", replace
list, noobs abbreviate(90) sep(0)
restore
display as result "T4a (school phone bans), decision: `txt'"
display as result "T4a, conditional on a first stage (reported): `ctxt'"

* randomization distributions, one file
clear
foreach f in main c1 placebo {
    append using "$SO/ban_parts/`f'_ri.dta"
}
save "$SO/ban_ri.dta", replace

*------------------------------------------------------------------ 5. figure: randomization distribution of theta (main)
graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local INK    "11 11 11"
local INK2   "82 81 78"
local BASE   "140 139 134"
local GRID   "230 229 225"
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local NOTE size(7.5pt) color("`INK2'") position(7)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
use "$SO/ban_ri.dta", clear
keep if piece == "main" & null25 == 0
quietly summarize theta if observed
local tob = r(mean)
quietly summarize theta
local xlo = floor(min(r(min), `tob') * 2) / 2
local xhi = ceil(max(r(max), `tob') * 2) / 2
local stp = cond(`xhi' - `xlo' > 8, 2, cond(`xhi' - `xlo' > 4, 1, 0.5))
twoway (histogram theta, width(0.05) fcolor("`BASE'%60") lcolor(white) lwidth(0.2pt) frequency), ///
       xline(`tob', lcolor("`BLUE'") lwidth(1.2pt)) xline(0, lcolor("`INK2'") lwidth(0.5pt) lpattern(dash)) ///
       xscale(range(`xlo' `xhi') `AX') xlabel(`xlo'(`stp')`xhi', labsize(9pt) labcolor("`INK2'") format(%3.1f) nogrid) ///
       yscale(`AX') ylabel(, labsize(9pt) labcolor("`INK2'") angle(0) `GRD') ///
       text(0 `tob' "actual bans", place(ne) size(8.5pt) color("`BLUE'")) ///
       xtitle("Change in the women - men gap, full secondary schooling under a ban", size(9.5pt) color("`INK'")) ///
       ytitle("Assignments of the three bans to communities", size(9.5pt) color("`INK'")) ///
       legend(off) ///
       note("Source: CIS pre-election surveys and barometers (FID$BAR); ban dates from DOCM/BOE, DOG and BOCM.", `NOTE') `GOPT' xsize(7.6) ysize(2.9)
graph export "$FIG/fig_ban_ri.png", width(2280) replace
capture graph close _all
capture graph drop _all
