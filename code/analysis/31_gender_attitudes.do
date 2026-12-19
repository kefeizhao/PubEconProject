*==============================================================================
* 31_gender_attitudes.do -- T5: gender attitudes before placement (CIS data only)
*
* Questions (T5; the model's prediction Q4):
*   A. Did gender attitudes diverge by age before left-right placement did? Did teen
*      exposure to fast broadband move them? Did attitudes map into placement only after
*      2018 (activation)? Pre-election surveys with the feminist self-definition item.
*   B. Study 3428 (November 2023): attitude gaps against the placement gap by age, the
*      counter-identity among young and older men (the cross-sectional side of Q4), and
*      how strongly attitudes go with placement at each age.
* A3 is a reduced form only.
*
* A. Pre-election surveys 3117 (Nov 2015), 3141 (May 2016) -> period 2015-16; 3242 (Mar
*    2019), 3263 (Oct 2019) -> period 2019 ($SD/preelection.dta). feminist = defines self
*    as feminist (code 9 in either mention of the ideological self-definition; step 02).
*    Sample as step 24: left-right and feminist both answered. CIS weights, province
*    clusters (t with G-1 df). Young 19-30 (main) and 19-24; older 35-64.
*   A1 (test). In each period, regress y on Female x Young (y = feminist, then ideol):
*        a = (women - men, young) - (women - men, older) in the feminist share
*        p = the same difference in mean placement.
*      Channel ("attitudes before placement", cohorts with more internet exposure): in
*      2015-16 a > 0 while p is not yet negative. Medium (a shock after 2018 that reaches
*      all ages): a close to 0 in 2015-16; attitudes and placement move together by 2019.
*      The changes of a and p from 2015-16 to 2019 are reported.
*   A2 (reported). Placement of feminists minus others, by sex, young and older, each
*      period, and its change (activation predicts a larger difference in 2019).
*   A3 (reported). Reduced form of the main design (step 10) on ages 19-30 in these four
*      surveys: feminist on Female x C_p x W_c (Z_modal) with province x cohort, province
*      x sex, cohort x sex, province x year and survey x sex fixed effects, unweighted,
*      wild bootstrap p (999); the same regression for ideol on the same sample.
*
* Decision rule (A1, young 19-30 against older 35-64, period 2015-16), in this order:
*   1. Supported (attitudes diverged by age before placement) if a > 0 with p < 0.05 and
*      the placement difference p is not negative at 5%.
*   2. Rejected if a < 0.05 and the test of a = 0.05 has p < 0.05: young women's lead
*      over young men in feminist self-definition exceeded older women's lead over older
*      men by less than 5 points.
*   3. Otherwise inconclusive.
*   The benchmark of 5 points is about a fifth of the 26-point rise in young women's share
*   between 2015-16 and 2019 (step 24).
*
* B. Study 3428, "Percepciones sobre la igualdad entre hombres y mujeres y estereotipos de
*    genero", 6-23 November 2023 (data/raw/cis/MD3428/DA3428): telephone,
*    residents aged 16+, 4,005 interviews, weight PESO (by community, municipality size,
*    sex and age). One cross-section: every comparison across ages mixes cohort and life
*    cycle, so B is descriptive, with the readings below.
*    Items: femscale  ESCFEMINIS, 0 (not at all feminist) - 10 (very feminist)
*           femsym    P3_3, sympathy with feminists, 0-10
*           counter   P6_2 agree (very or quite) that "the promotion of women's equality has
*                     gone so far that men are now discriminated against" (1-2 = 1; 3 not
*                     read out, 4-5 = 0): the counter-identity marker
*           jokes     P11_3 agree (very or quite) that criticism of sexist jokes is
*                     exaggerated (1-2 = 1; 3-4 = 0)
*           ideol     ESCIDEOL, left-right 1-10
*    Don't know / no answer = missing. Ceuta and Melilla dropped. Weighted (PESO), province
*    clusters.
*   B1 Gaps (women - men) at 19-24, 19-30 and 35-64, raw and in standard deviations of
*      the item (ages 18+), and young (19-30) minus older. Reading: an internet channel
*      working through attitudes predicts young attitude gaps larger, in SD units, than
*      the young placement gap.
*   B2 Q4 in one cross-section, men (women for comparison): young (19-30; 19-24 shown)
*      against older (35-64). Mean placement split exactly into
*        composition  (s_y - s_o) x (mH_o - mN_o)   more holders of the counter-identity
*        holders      s_y x (mH_y - mH_o)
*        non-holders  (1 - s_y) x (mN_y - mN_o)
*      (s share agreeing with P6_2; mH, mN mean placement of holders and non-holders).
*      Bootstrap over provinces (999 draws). Reading: Q4 predicts s_y > s_o for men and a
*      non-holders part that is not positive; a positive non-holders part at 5% (young
*      non-holder men to the right of older ones) goes against Q4. Life-cycle differences
*      in placement enter every part, which is why women are shown.
*   B3 Within sex, slope of placement on femscale and on counter, young (19-30) and older
*      (35-64), and the difference. Reading: activation (gender mapped into left-right)
*      predicts clearly negative slopes on femscale at all ages in 2023.
*
* Output: $SD/cis3428.dta, $SO/t5_results.csv, $SO/t5_decision.csv, $SO/t5_q4.csv,
*         $FIG/fig_t5_gaps_2023.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "31_gender_attitudes runs in the long run only (FID4553); skipped"
    exit
}
local R 999
if "$T5_REPS" != "" local R $T5_REPS      // a smaller number only for test runs

tempname P
postfile `P' str4 part str10 item str12 group str6 sex str8 period str10 est ///
    double(b se p lo hi sd) long(N G) using "$SO/t5_results.dta", replace

* post the result of the last lincom
capture program drop t5post
program define t5post
    args P part item group sex period est N G sd
    if "`sd'" == "" local sd .
    post `P' ("`part'") ("`item'") ("`group'") ("`sex'") ("`period'") ("`est'") ///
        (r(estimate)) (r(se)) (r(p)) (r(lb)) (r(ub)) (`sd') (`N') (`G')
end

*==============================================================================
* A. Pre-election surveys, 2015-16 against 2019
*==============================================================================
use "$SD/preelection.dta", clear
keep if inlist(study, 3117, 3141, 3242, 3263) & !missing(ideol, feminist)
gen byte post    = inlist(study, 3242, 3263)
gen byte young30 = inrange(age, 19, 30)
gen byte young24 = inrange(age, 19, 24)
gen byte older   = inrange(age, 35, 64)
tab study female

* A1 ----------------------------------------------------------------------------
foreach y in young30 young24 {
    foreach t in 0 1 {
        local per = cond(`t' == 0, "2015-16", "2019")
        foreach v in feminist ideol {
            quietly regress `v' i.female##i.`y' [pw = weight] if post == `t' & (`y' == 1 | older == 1), vce(cluster prov)
            local N = e(N)
            local G = e(N_clust)
            quietly lincom 1.female
            t5post `P' A1 `v' `y' all `per' gap_older `N' `G'
            quietly lincom 1.female + 1.female#1.`y'
            t5post `P' A1 `v' `y' all `per' gap_young `N' `G'
            quietly lincom 1.female#1.`y'
            t5post `P' A1 `v' `y' all `per' diff `N' `G'
            if "`v'" == "feminist" {
                local bb = _b[1.female#1.`y']
                local ss = _se[1.female#1.`y']
                quietly test _b[1.female#1.`y'] = 0.05
                post `P' ("A1") ("`v'") ("`y'") ("all") ("`per'") ("diff=.05") ///
                    (`bb') (`ss') (r(p)) (.) (.) (.) (`N') (`G')
            }
        }
    }
    foreach v in feminist ideol {
        quietly regress `v' i.female##i.`y'##i.post [pw = weight] if `y' == 1 | older == 1, vce(cluster prov)
        local N = e(N)
        local G = e(N_clust)
        quietly lincom 1.female#1.`y'#1.post
        t5post `P' A1 `v' `y' all change diff `N' `G'
    }
}

* A2 ----------------------------------------------------------------------------
foreach g in 0 1 {
    local sx = cond(`g' == 1, "women", "men")
    foreach y in young30 older {
        quietly regress ideol i.feminist##i.post [pw = weight] if female == `g' & `y' == 1, vce(cluster prov)
        local N = e(N)
        local G = e(N_clust)
        quietly lincom 1.feminist
        t5post `P' A2 ideol `y' `sx' 2015-16 fem_minus `N' `G'
        quietly lincom 1.feminist + 1.feminist#1.post
        t5post `P' A2 ideol `y' `sx' 2019 fem_minus `N' `G'
        quietly lincom 1.feminist#1.post
        t5post `P' A2 ideol `y' `sx' change fem_minus `N' `G'
    }
    quietly regress ideol i.feminist##i.post##i.young30 [pw = weight] if female == `g' & (young30 == 1 | older == 1), vce(cluster prov)
    local N = e(N)
    local G = e(N_clust)
    quietly lincom 1.feminist#1.post#1.young30
    t5post `P' A2 ideol y30_minus_o `sx' change fem_minus `N' `G'
}

* A3 ----------------------------------------------------------------------------
use "$SD/analysis.dta", clear
keep if source == 1 & inlist(study, 3117, 3141, 3242, 3263) & inrange(age, 19, 30) ///
    & cohort_modal <= 2003 & !missing(ideol, feminist)
foreach v in feminist ideol {
    olsfe `v' Z_modal, fe(fe_pc fe_pf fe_cf fe_py fe_sf) cluster(prov) wild(Z_modal) reps(`R')
    local df = e(df_r)
    post `P' ("A3") ("`v'") ("young30") ("all") ("2015-19") ("rf_Z") (_b[Z_modal]) (_se[Z_modal]) ///
        (e(wild_p)) (_b[Z_modal] - invttail(`df', 0.025) * _se[Z_modal]) ///
        (_b[Z_modal] + invttail(`df', 0.025) * _se[Z_modal]) (.) (e(N)) (e(N_clust))
}

*==============================================================================
* B. Study 3428, November 2023
*==============================================================================
infix prov 17-18 sex 30 age 31-32 p3_3 40-41 p6_2 49 p11_3 71 escfem 96-97 ///
      ideol_raw 158-159 str peso_s 398-404 ///
      using "$RAW/cis/MD3428/DA3428.", clear
assert _N == 4005
quietly count if sex == 1
assert r(N) == 2013
quietly count if p6_2 == 1
assert r(N) == 754
quietly count if escfem == 10
assert r(N) == 439
quietly count if ideol_raw == 99
assert r(N) == 153
gen double weight = real(subinstr(peso_s, ",", ".", 1))     // PESO is written with a decimal comma
assert !missing(weight) & weight > 0
drop peso_s
gen int study = 3428
drop if inlist(prov, 51, 52) | missing(prov) | prov < 1        // Ceuta, Melilla
drop if !inlist(sex, 1, 2) | missing(age) | age > 98
gen byte female = sex == 2
gen double ideol    = ideol_raw if inrange(ideol_raw, 1, 10)
gen double femscale = escfem if inrange(escfem, 0, 10)
gen double femsym   = p3_3 if inrange(p3_3, 0, 10)
gen byte counter = inlist(p6_2, 1, 2) if inrange(p6_2, 1, 5)
gen byte jokes   = inlist(p11_3, 1, 2) if inrange(p11_3, 1, 4)
gen byte young30 = inrange(age, 19, 30)
gen byte young24 = inrange(age, 19, 24)
gen byte older   = inrange(age, 35, 64)
label variable ideol    "Left-right self-placement, 1-10 (ESCIDEOL)"
label variable femscale "Feminist self-placement, 0-10 (ESCFEMINIS)"
label variable femsym   "Sympathy with feminists, 0-10 (P3_3)"
label variable counter  "Agrees men are now discriminated against (P6_2 = 1-2)"
label variable jokes    "Agrees criticism of sexist jokes is exaggerated (P11_3 = 1-2)"
label variable weight   "CIS weight PESO"
compress
save "$SD/cis3428.dta", replace
tab female if age >= 18

* B1 ----------------------------------------------------------------------------
foreach v in femscale femsym counter jokes ideol {
    quietly summarize `v' [aw = weight] if age >= 18
    local sd = r(sd)
    foreach y in young24 young30 older {
        quietly regress `v' i.female [pw = weight] if `y' == 1, vce(cluster prov)
        local N = e(N)
        local G = e(N_clust)
        quietly lincom 1.female
        t5post `P' B1 `v' `y' all 2023 gap `N' `G' `sd'
    }
    quietly regress `v' i.female##i.young30 [pw = weight] if young30 == 1 | older == 1, vce(cluster prov)
    local N = e(N)
    local G = e(N_clust)
    quietly lincom 1.female#1.young30
    t5post `P' B1 `v' y30_minus_o all 2023 diff `N' `G' `sd'
}

* B3 ----------------------------------------------------------------------------
foreach g in 0 1 {
    local sx = cond(`g' == 1, "women", "men")
    foreach v in femscale counter {
        quietly regress ideol c.`v'##i.young30 [pw = weight] if female == `g' & (young30 == 1 | older == 1), vce(cluster prov)
        local N = e(N)
        local G = e(N_clust)
        quietly lincom `v'
        t5post `P' B3 `v' older `sx' 2023 slope `N' `G'
        quietly lincom `v' + 1.young30#c.`v'
        t5post `P' B3 `v' young30 `sx' 2023 slope `N' `G'
        quietly lincom 1.young30#c.`v'
        t5post `P' B3 `v' y30_minus_o `sx' 2023 slope `N' `G'
    }
}
postclose `P'

* B2: decomposition, bootstrap over provinces ------------------------------------
capture program drop q4dec
program define q4dec, rclass
    * needs yg (young), older, counter, ideol, weight in memory
    foreach a in y o {
        local c = cond("`a'" == "y", "yg == 1", "older == 1")
        quietly summarize counter [aw = weight] if `c', meanonly
        local s`a' = r(mean)
        quietly summarize ideol [aw = weight] if `c' & counter == 1, meanonly
        local h`a' = r(mean)
        quietly summarize ideol [aw = weight] if `c' & counter == 0, meanonly
        local n`a' = r(mean)
        quietly summarize ideol [aw = weight] if `c', meanonly
        local m`a' = r(mean)
    }
    return scalar total = `my' - `mo'
    return scalar comp  = (`sy' - `so') * (`ho' - `no')
    return scalar hold  = `sy' * (`hy' - `ho')
    return scalar non   = (1 - `sy') * (`ny' - `no')
    return scalar ds    = `sy' - `so'
    return scalar s_y   = `sy'
    return scalar s_o   = `so'
    return scalar mH_y  = `hy'
    return scalar mH_o  = `ho'
    return scalar mN_y  = `ny'
    return scalar mN_o  = `no'
end

tempname Q
postfile `Q' str6 sex str8 group str6 part double(b se p lo hi) long(N reps) ///
    using "$SO/t5_q4.dta", replace
local parts total comp hold non ds s_y s_o mH_y mH_o mN_y mN_o
foreach g in 0 1 {
    local sx = cond(`g' == 1, "women", "men")
    foreach y in young30 young24 {
        preserve
        keep if female == `g' & (`y' == 1 | older == 1) & !missing(ideol, counter)
        gen byte yg = `y'
        local N = _N
        q4dec
        local bexp
        foreach k of local parts {
            local bexp `bexp' `k'=r(`k')
        }
        bootstrap `bexp', reps(`R') seed(20261205) cluster(prov) nodots: q4dec
        foreach k of local parts {
            local b  = _b[`k']
            local se = _se[`k']
            post `Q' ("`sx'") ("`y'") ("`k'") (`b') (`se') (2 * normal(-abs(`b' / `se'))) ///
                (`b' - invnormal(0.975) * `se') (`b' + invnormal(0.975) * `se') (`N') (e(N_reps))
        }
        restore
    }
}
postclose `Q'

*==============================================================================
* Outputs and decision
*==============================================================================
use "$SO/t5_q4.dta", clear
export delimited using "$SO/t5_q4.csv", replace
format b se p lo hi %8.3f
list, noobs sepby(sex group) abbreviate(8)

use "$SO/t5_results.dta", clear
gen double b_sd  = b / sd if !missing(sd)
gen double lo_sd = lo / sd if !missing(sd)
gen double hi_sd = hi / sd if !missing(sd)
export delimited using "$SO/t5_results.csv", replace
format b se p lo hi sd b_sd %8.3f
list part item group sex period est b se p N, noobs sepby(part item) abbreviate(10)

* decision (A1, 19-30, 2015-16)
foreach v in feminist ideol {
    quietly summarize b if part == "A1" & item == "`v'" & group == "young30" & period == "2015-16" & est == "diff"
    local b_`v' = r(mean)
    quietly summarize p if part == "A1" & item == "`v'" & group == "young30" & period == "2015-16" & est == "diff"
    local p_`v' = r(mean)
}
quietly summarize p if part == "A1" & item == "feminist" & group == "young30" & period == "2015-16" & est == "diff=.05"
local p_a05 = r(mean)
local verdict "inconclusive"
if `b_feminist' < 0.05 & `p_a05' < 0.05 local verdict "rejected"
if `b_feminist' > 0 & `p_feminist' < 0.05 & !(`b_ideol' < 0 & `p_ideol' < 0.05) local verdict "supported"
preserve
clear
set obs 1
gen str44 test = "T5-A1: attitudes before placement, 2015-16"
gen str12 verdict = "`verdict'"
gen double a = `b_feminist'
gen double a_p = `p_feminist'
gen double a05_p = `p_a05'
gen double placement = `b_ideol'
gen double placement_p = `p_ideol'
export delimited using "$SO/t5_decision.csv", replace
list, noobs abbreviate(12)
restore

* figure: 2023 gaps in SD units -------------------------------------------------
keep if part == "B1" & est == "gap"
gen byte k = cond(item == "femscale", 1, cond(item == "femsym", 2, cond(item == "counter", 3, cond(item == "jokes", 4, 5))))
gen double yp = k + cond(group == "young24", -0.2, cond(group == "young30", 0, 0.2))
twoway (rcap lo_sd hi_sd yp if group == "young24", horizontal lcolor(navy)) ///
       (scatter yp b_sd if group == "young24", mcolor(navy) msymbol(circle)) ///
       (rcap lo_sd hi_sd yp if group == "young30", horizontal lcolor(teal)) ///
       (scatter yp b_sd if group == "young30", mcolor(teal) msymbol(diamond)) ///
       (rcap lo_sd hi_sd yp if group == "older", horizontal lcolor(maroon)) ///
       (scatter yp b_sd if group == "older", mcolor(maroon) msymbol(square)), ///
       xline(0, lcolor(gs10)) yscale(reverse range(0.5 5.5)) ///
       ylabel(1 "Feminist (0-10)" 2 "Sympathy with feminists" 3 "Men now discriminated (agree)" ///
              4 "Sexist-joke criticism exaggerated (agree)" 5 "Left-right (1-10)", angle(0) noticks) ///
       ytitle("") xtitle("Women minus men, standard deviations") ///
       legend(order(2 "19-24" 4 "19-30" 6 "35-64") rows(1) position(6)) ///
       note("Source: CIS study 3428 (November 2023).") ///
       graphregion(color(white)) plotregion(color(white))
graph export "$FIG/fig_t5_gaps_2023.png", replace width(1600)
