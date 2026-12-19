*==============================================================================
* 30_cis_internet.do -- T2a: internet use and the youth gender gap before 2018
*
* Question. Before the December 2018 break, was the women-minus-men gap in left-right
* placement already present among young people who used social networks, and absent among
* the others (an internet channel already at work)? Or was there no gap whatever their use,
* with a gap after 2018 even among young people who do not get political news from social
* networks (a period shock that the internet only carries)?
* The model (Q5) lets teen hours matter only once gender is politically salient, so it does
* not itself predict a gap among users before 2018. The test here is the T2a prediction for
* an internet channel already at work before 2018.
*
* Data: CIS barometers read from the raw ASCII files (data/raw/cis/MD<study>/DA<study>).
*   Columns from each study's SPSS syntax (ES<study>) and questionnaire.
*   All four: face to face, national, ages 18+, about 2,450 interviews, no weights
*   ("Ponderacion: no procede"), so estimates are unweighted.
*     2948  June 2012       P16 used the internet in the last 3 months; P18 frequency;
*                           P23 last time on a social network; P25 the internet as a source
*                           of news (asked to users); P30 left-right; P32 sex; P33 age
*     2987  May 2013        P24 used the internet in the last 12 months; P24A frequency;
*                           P24B11 social networks among the main uses (item read out);
*                           P29 left-right; P31 sex; P32 age
*     3038  September 2014  P19_4 used social networks in the last 6 months (asked to all);
*                           P69 used the internet in the last 12 months; P47 left-right;
*                           P49 sex; P50 age
*     3168  February 2017   P21 used the internet in the last 3 months; P21A frequency;
*                           P21C18 social networks among the main uses (item read out);
*                           P27 left-right; P29 sex; P30 age
*   Ceuta and Melilla dropped, as in the rest of the pipeline.
*
* Measures:
*   soc    (main) uses social networks. 2948: on a social network in the last 30 days
*          (P23 = 1-3); 2987: P24B11; 3038: P19_4 = 1; 3168: P21C18. Non-users of the
*          internet = 0. "No answer" to the item (or to the whole list) = missing.
*   daily  uses the internet every day (2948: P18 = 1-2; 2987: P24A = 1; 3168: P21A = 1).
*          Not asked in 3038.
*   user   used the internet (window as asked: 3 months in 2948 and 3168, 12 in 2987 and 3038).
*   newsnet  2948 only: the internet is the respondent's main source of news (P25 = 1).
*   The windows and wordings differ by study; every model lets the use effect differ by
*   study (study x use fixed effects), and the gap is compared within study.
*
* Groups: young 19-30 (main, the project's age window), 19-24 (shown), older 35-64.
* Model (unweighted OLS, province clusters, 50 provinces at most):
*     ideol = (study x use FE) + gL x Female + d x Female x use + e
*   gL = gap among non-users, gH = gL + d = gap among users, d = extra gap among users.
*   Wild cluster bootstrap p (Rademacher, null imposed, 999 draws) for gL = 0, gH = 0,
*   d = 0, and d = -0.25 (the last by subtracting -0.25 x Female x use from ideol).
*
* Decision rule (soc, ages 19-30, all four studies), applied in this order:
*   1. Supported (a gap among young users already before 2018, larger than among other
*      young people) if d < 0 with wild p < 0.05 and gH < 0 with wild p < 0.05.
*   2. Rejected if d > -0.25 and the wild test of d = -0.25 has p < 0.05: before 2018 the
*      gap among young social-network users exceeded the gap among other young people by
*      less than 0.25 points.
*   3. Otherwise inconclusive.
*   The benchmark 0.25 is that of steps 32 and 34 (about a quarter of the 19-24 gap, -0.97,
*   in the Jan 2024 - Oct 2026 barometers).
*
* Reported, no rule: daily use (2948, 2987, 3168); ages 19-24; ages 35-64; 2012 news source
*   (2948); and the same split after 2018 in the pre-election surveys 3411 (Jun 2023) and
*   3584 (Oct 2026) with "social networks are the main source of political news"
*   (medio_social; CIS weights). That item is not the barometers' item, so the two periods
*   are set side by side, not tested against each other.
* Output: $SD/cis_net.dta, $SO/cis_net_shares.csv, $SO/cis_net_gaps.csv,
*         $SO/cis_net_decision.csv, $FIG/fig_cis_net_gaps.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "30_cis_internet runs in the long run only (FID4553); skipped"
    exit
}
local R 999
if "$CN_REPS" != "" local R $CN_REPS      // a smaller number only for test runs

*==============================================================================
* 1. Read the four barometers
*==============================================================================
tempfile b2948 b2987 b3038 b3168

* 2948, June 2012 ---------------------------------------------------------------
infix prov 12-13 p16 73 p18 76 p2112 107 p2119 114 p23 128 p25 146 ///
      ideol_raw 176-177 sex 181 age 182-183 ///
      using "$RAW/cis/MD2948/DA2948.", clear
assert _N == 2482
quietly count if p16 == 1
assert r(N) == 1579
quietly count if inlist(p23, 1, 2, 3)
assert r(N) == 1195
gen int study = 2948
gen byte user = (p16 == 1) if inlist(p16, 1, 2, 3)          // 3 = does not know what it is
gen byte soc = 0 if user == 0
replace soc = inlist(p23, 1, 2, 3) if user == 1 & inrange(p23, 1, 6)
gen byte daily = 0 if user == 0
replace daily = inlist(p18, 1, 2) if user == 1 & inrange(p18, 1, 6)
gen byte newsnet = 0 if user == 0
replace newsnet = (p25 == 1) if user == 1 & inrange(p25, 1, 4)
keep study prov sex age ideol_raw user soc daily newsnet
save `b2948'

* 2987, May 2013 ----------------------------------------------------------------
infix prov 12-13 p24 105 p24a 106 p24b11 117 p24b13 119 ///
      ideol_raw 161-162 sex 166 age 167-168 ///
      using "$RAW/cis/MD2987/DA2987.", clear
assert _N == 2467
quietly count if p24 == 1
assert r(N) == 1659
quietly count if p24b11 == 1
assert r(N) == 966
gen int study = 2987
gen byte user = (p24 == 1) if inlist(p24, 1, 2)
gen byte soc = 0 if user == 0
replace soc = (p24b11 == 1) if user == 1 & p24b13 != 1        // P24B13 = 1: no answer to the list
gen byte daily = 0 if user == 0
replace daily = (p24a == 1) if user == 1 & inrange(p24a, 1, 5)
gen byte newsnet = .
keep study prov sex age ideol_raw user soc daily newsnet
save `b2987'

* 3038, September 2014 ----------------------------------------------------------
infix prov 12-13 p1904 123 ideol_raw 399-400 sex 404 age 405-406 p69 490 ///
      using "$RAW/cis/MD3038/DA3038.", clear
assert _N == 2444
quietly count if p1904 == 1
assert r(N) == 1142
quietly count if p69 == 1
assert r(N) == 1649
gen int study = 3038
gen byte user = (p69 == 1) if inlist(p69, 1, 2)
gen byte soc = (p1904 == 1) if inlist(p1904, 1, 2, 3)         // asked to all; 3 = does not know what it is
gen byte daily = .
gen byte newsnet = .
keep study prov sex age ideol_raw user soc daily newsnet
save `b3038'

* 3168, February 2017 -----------------------------------------------------------
infix prov 12-13 p21 99 p21a 100 p21c18 125 p21c20 127 ///
      ideol_raw 181-182 sex 186 age 187-188 ///
      using "$RAW/cis/MD3168/DA3168.", clear
assert _N == 2487
quietly count if p21 == 1
assert r(N) == 1811
quietly count if p21c18 == 1
assert r(N) == 1166
gen int study = 3168
gen byte user = (p21 == 1) if inlist(p21, 1, 2)
gen byte soc = 0 if user == 0
replace soc = (p21c18 == 1) if user == 1 & p21c20 != 9        // P21C20 = 9: no answer to the list
gen byte daily = 0 if user == 0
replace daily = (p21a == 1) if user == 1 & inrange(p21a, 1, 5)
gen byte newsnet = .
keep study prov sex age ideol_raw user soc daily newsnet
save `b3168'

use `b2948', clear
append using `b2987' `b3038' `b3168'
drop if inlist(prov, 51, 52) | missing(prov) | prov < 1        // Ceuta, Melilla
drop if !inlist(sex, 1, 2) | missing(age) | age > 98           // 99 = no answer
gen byte female = sex == 2
gen double ideol = ideol_raw if inrange(ideol_raw, 1, 10)
gen int year = cond(study == 2948, 2012, cond(study == 2987, 2013, cond(study == 3038, 2014, 2017)))
gen byte young30 = inrange(age, 19, 30)
gen byte young24 = inrange(age, 19, 24)
gen byte older   = inrange(age, 35, 64)
label variable study   "CIS study (barometer)"
label variable prov    "Province, INE code"
label variable female  "Woman (1) / man (0)"
label variable age     "Age in years"
label variable ideol   "Left-right self-placement, 1 (left) to 10 (right)"
label variable user    "Used the internet (3 months: 2948, 3168; 12 months: 2987, 3038)"
label variable soc     "Uses social networks (study-specific item; see header)"
label variable daily   "Uses the internet every day (2948, 2987, 3168)"
label variable newsnet "The internet is the main source of news (2948)"
compress
save "$SD/cis_net.dta", replace
tab study female, missing

*==============================================================================
* 2. Shares of use by study, sex and age group (exposure only)
*==============================================================================
tempname SH
postfile `SH' int study str8 group byte female str8 measure double(share) long N ///
    using "$SO/cis_net_shares.dta", replace
foreach s in 2948 2987 3038 3168 {
    foreach g in young24 young30 older {
        foreach f in 0 1 {
            foreach m in user soc daily newsnet {
                quietly summarize `m' if study == `s' & `g' == 1 & female == `f'
                if r(N) > 0 post `SH' (`s') ("`g'") (`f') ("`m'") (r(mean)) (r(N))
            }
        }
    }
}
postclose `SH'
preserve
use "$SO/cis_net_shares.dta", clear
export delimited using "$SO/cis_net_shares.csv", replace
list if measure == "soc", noobs sepby(study) abbreviate(10)
restore

*==============================================================================
* 3. Gaps among users and non-users, 2012-17 barometers
*==============================================================================
tempname GP
postfile `GP' str14 piece str8 measure str8 group str10 period str6 est ///
    double(b se p p_wild lo hi) long(N G) using "$SO/cis_net_gaps.dta", replace

* fit: post gL, gH, d (and the wild test of d = -0.25 for the main piece) for one piece
capture program drop cn_fit
program define cn_fit
    args P piece m g R
    capture drop fnon fuse ss y0
    quietly gen byte fnon = female * (1 - `m')
    quietly gen byte fuse = female * `m'
    quietly egen long ss = group(study `m')
    local cond "`g' == 1 & !missing(ideol, `m')"
    * gL and gH
    foreach v in fnon fuse {
        olsfe ideol fnon fuse if `cond', fe(ss) cluster(prov) wild(`v') reps(`R')
        local est = cond("`v'" == "fnon", "gL", "gH")
        local df = e(df_r)
        post `P' ("`piece'") ("`m'") ("`g'") ("2012-17") ("`est'") (_b[`v']) (_se[`v']) ///
            (2 * ttail(`df', abs(_b[`v'] / _se[`v']))) (e(wild_p)) ///
            (_b[`v'] - invttail(`df', 0.025) * _se[`v']) (_b[`v'] + invttail(`df', 0.025) * _se[`v']) ///
            (e(N)) (e(N_clust))
    }
    * d
    olsfe ideol female fuse if `cond', fe(ss) cluster(prov) wild(fuse) reps(`R')
    local df = e(df_r)
    post `P' ("`piece'") ("`m'") ("`g'") ("2012-17") ("d") (_b[fuse]) (_se[fuse]) ///
        (2 * ttail(`df', abs(_b[fuse] / _se[fuse]))) (e(wild_p)) ///
        (_b[fuse] - invttail(`df', 0.025) * _se[fuse]) (_b[fuse] + invttail(`df', 0.025) * _se[fuse]) ///
        (e(N)) (e(N_clust))
    * d = -0.25
    quietly gen double y0 = ideol + 0.25 * fuse
    olsfe y0 female fuse if `cond', fe(ss) cluster(prov) wild(fuse) reps(`R')
    local df = e(df_r)
    post `P' ("`piece'") ("`m'") ("`g'") ("2012-17") ("d=-.25") (_b[fuse] - 0.25) (_se[fuse]) ///
        (2 * ttail(`df', abs(_b[fuse] / _se[fuse]))) (e(wild_p)) (.) (.) (e(N)) (e(N_clust))
    drop fnon fuse ss y0
end

use "$SD/cis_net.dta", clear
cn_fit `GP' main    soc   young30 `R'
cn_fit `GP' y24     soc   young24 `R'
cn_fit `GP' older   soc   older   `R'
cn_fit `GP' daily   daily young30 `R'

* 2012 news source (2948 only): descriptive, cluster-robust
foreach g in young30 older {
    quietly regress ideol i.newsnet##i.female if study == 2948 & `g' == 1, vce(cluster prov)
    local N = e(N)
    local G = e(N_clust)
    quietly lincom 1.female
    post `GP' ("news2012") ("newsnet") ("`g'") ("2012") ("gL") (r(estimate)) (r(se)) (r(p)) (.) (r(lb)) (r(ub)) (`N') (`G')
    quietly lincom 1.female + 1.newsnet#1.female
    post `GP' ("news2012") ("newsnet") ("`g'") ("2012") ("gH") (r(estimate)) (r(se)) (r(p)) (.) (r(lb)) (r(ub)) (`N') (`G')
    quietly lincom 1.newsnet#1.female
    post `GP' ("news2012") ("newsnet") ("`g'") ("2012") ("d") (r(estimate)) (r(se)) (r(p)) (.) (r(lb)) (r(ub)) (`N') (`G')
}

*==============================================================================
* 4. After 2018: pre-election 3411 (Jun 2023) and 3584 (Oct 2026), main political news
*    source = social networks; CIS weights, province clusters (descriptive)
*==============================================================================
use "$SD/preelection.dta", clear
keep if inlist(study, 3411, 3584) & !missing(ideol, medio_social)
gen byte young30 = inrange(age, 19, 30)
gen byte young24 = inrange(age, 19, 24)
gen byte older   = inrange(age, 35, 64)
foreach s in 3411 3584 {
    local per = cond(`s' == 3411, "2023", "2026")
    foreach g in young30 young24 older {
        quietly regress ideol i.medio_social##i.female [pw = weight] if study == `s' & `g' == 1, vce(cluster prov)
        local N = e(N)
        local G = e(N_clust)
        quietly lincom 1.female
        post `GP' ("medio`per'") ("medio") ("`g'") ("`per'") ("gL") (r(estimate)) (r(se)) (r(p)) (.) (r(lb)) (r(ub)) (`N') (`G')
        quietly lincom 1.female + 1.medio_social#1.female
        post `GP' ("medio`per'") ("medio") ("`g'") ("`per'") ("gH") (r(estimate)) (r(se)) (r(p)) (.) (r(lb)) (r(ub)) (`N') (`G')
        quietly lincom 1.medio_social#1.female
        post `GP' ("medio`per'") ("medio") ("`g'") ("`per'") ("d") (r(estimate)) (r(se)) (r(p)) (.) (r(lb)) (r(ub)) (`N') (`G')
    }
}
postclose `GP'

use "$SO/cis_net_gaps.dta", clear
export delimited using "$SO/cis_net_gaps.csv", replace
format b se p p_wild lo hi %8.3f
list piece measure group period est b se p p_wild N G, noobs sepby(piece) abbreviate(8)

*==============================================================================
* 5. Decision (soc, ages 19-30)
*==============================================================================
foreach e in d gH {
    quietly summarize b if piece == "main" & est == "`e'"
    local b_`e' = r(mean)
    quietly summarize p_wild if piece == "main" & est == "`e'"
    local pw_`e' = r(mean)
}
quietly summarize p_wild if piece == "main" & est == "d=-.25"
local pw_d25 = r(mean)
local verdict "inconclusive"
if `b_d' > -0.25 & `pw_d25' < 0.05 local verdict "rejected"
if `b_d' < 0 & `pw_d' < 0.05 & `b_gH' < 0 & `pw_gH' < 0.05 local verdict "supported"
clear
set obs 1
gen str40 test = "T2a: gap among young social-network users"
gen str12 verdict = "`verdict'"
gen double d = `b_d'
gen double d_pwild = `pw_d'
gen double gH = `b_gH'
gen double gH_pwild = `pw_gH'
gen double d25_pwild = `pw_d25'
export delimited using "$SO/cis_net_decision.csv", replace
list, noobs abbreviate(10)

*==============================================================================
* 6. Figure: gap among users and non-users, ages 19-30, before and after 2018
*==============================================================================
use "$SO/cis_net_gaps.dta", clear
keep if group == "young30" & inlist(est, "gL", "gH") & inlist(piece, "main", "medio2023", "medio2026")
gen double x = cond(piece == "main", 1, cond(piece == "medio2023", 2, 3)) + cond(est == "gH", 0.12, -0.12)
twoway (rcap lo hi x if est == "gH", lcolor(navy)) ///
       (scatter b x if est == "gH", mcolor(navy) msymbol(circle)) ///
       (rcap lo hi x if est == "gL", lcolor(maroon)) ///
       (scatter b x if est == "gL", mcolor(maroon) msymbol(square)), ///
       yline(0, lcolor(gs10)) ///
       xlabel(1 "2012-17: use social networks" 2 "2023: main news source" 3 "2026: main news source", noticks) ///
       xscale(range(0.6 3.4)) xtitle("") ytitle("Women minus men, left-right (1-10)") ///
       legend(order(2 "Social networks" 4 "Others") rows(1) position(6)) ///
       note("Source: CIS studies 2948, 2987, 3038, 3168 (barometers); 3411, 3584 (pre-election surveys). Ages 19-30.") ///
       graphregion(color(white)) plotregion(color(white))
graph export "$FIG/fig_cis_net_gaps.png", replace width(1600)
