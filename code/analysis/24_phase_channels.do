*==============================================================================
* 24_phase_channels.do -- one test for each phase of the post-2018 change
*
* Long run only (the 2016-26 barometers are the same in both extracts, so running it
* twice would only duplicate the output).
*
* A. Women's phase (2018-19): did young women's move to the left run through feminist
*    self-identification? Pre-election surveys 3117 (Nov 2015) and 3141 (May 2016) against
*    3242 (Mar 2019) and 3263 (2019). For each group (young 19-24, and 19-30 for precision;
*    older 35-64) the change in mean placement is split exactly into
*       composition   (s1 - s0) x (m_f0 - m_n0)   change in the share who define themselves
*                                                  as feminist
*       feminists     s1 x (m_f1 - m_f0)           feminists moving
*       others        (1 - s1) x (m_n1 - m_n0)     non-feminists moving
*    (s share feminist; m_f, m_n mean placement of feminists and of the others; 0 before,
*    1 after), and each part is compared with the older group (young minus older).
*    Women, and the same for men. CIS weights. Bayesian bootstrap over the 50 provinces
*    (999 draws of exponential province weights): SEs and 95% percentile intervals.
*    Predictions: identity salience -> parts 1 and/or 2 carry the move and
*    non-feminists stay put; a general shift to the left -> non-feminists move as well.
* B. Men's phase (2024-26):
*    B1 barometers Jan 2016 - Feb 2018 against Jan 2024 - Oct 2026: don't know / no answer
*       share and distribution of answers, young (19-24) and older (35-64) men (women shown
*       for comparison). Newly politicised men -> young men's DK share falls and the new
*       answers sit at 6-8. Changes and young-minus-older differences: OLS, barometer clusters.
*    B2 Lee-style bound: remove from 2024-26 the extra share of young men who answer, taking
*       them from the right of the distribution. Does the trimmed mean still move right
*       relative to older men? Bayesian bootstrap over barometers (999 draws).
*    B3 pre-election 3411 (Jun 2023) against 3584 (Oct 2026), men: did the placement gap
*       between young men whose main political news source is social networks and other
*       young men widen, compared with the same gap among older men? CIS weights, province
*       clusters. Social-media use is chosen by the respondent: suggestive only.
* Output: $SO/phase_women.csv, $SO/phase_men_dk.csv, $SO/phase_men_bound.csv,
*         $SO/phase_men_social.csv
*==============================================================================
if "$BAR" != "4553" {
    display as text "24_phase_channels runs in the long run only (FID4553); skipped"
    exit
}
local R 999
if "$MN_REPS" != "" local R $MN_REPS      // a smaller number only for test runs

* drop this step's Mata functions if an earlier run in the same Stata session defined them
foreach fn in ph_dec colpct ph_boot trim_top bound_stats bound_boot {
    capture mata: mata drop `fn'()
}
mata:
// Exact three-part split of the change in a group's mean placement (weighted).
// Returns: young parts (total, composition, feminists, others), older parts, young minus
// older parts, then levels (s0 s1 mf0 mf1 mn0 mn1 m0 m1) for young and for older.
real rowvector ph_dec(real colvector y, real colvector f, real colvector young,
                      real colvector older, real colvector post, real colvector w)
{
    res = J(1, 0, .)
    lev = J(1, 0, .)
    for (gi = 1; gi <= 2; gi++) {
        G = (gi == 1 ? young : older)
        for (p = 0; p <= 1; p++) {
            ws = w :* G :* (post :== p)
            S  = quadsum(ws)
            sF = quadsum(ws :* f)
            s  = sF / S
            mf = quadsum(ws :* f :* y) / sF
            mn = quadsum(ws :* (1 :- f) :* y) / (S - sF)
            m  = quadsum(ws :* y) / S
            if (p == 0) {
                s0 = s; mf0 = mf; mn0 = mn; m0 = m
            }
            else {
                s1 = s; mf1 = mf; mn1 = mn; m1 = m
            }
        }
        res = res, (m1 - m0, (s1 - s0) * (mf0 - mn0), s1 * (mf1 - mf0), (1 - s1) * (mn1 - mn0))
        lev = lev, (s0, s1, mf0, mf1, mn0, mn1, m0, m1)
    }
    return((res, res[(1..4)] - res[(5..8)], lev))
}

// Column-wise percentile of a matrix of bootstrap draws (missing draws dropped).
real rowvector colpct(real matrix D, real scalar q)
{
    out = J(1, cols(D), .)
    for (j = 1; j <= cols(D); j++) {
        x = select(D[., j], D[., j] :< .)
        if (rows(x) == 0) continue
        x = sort(x, 1)
        out[j] = x[max((1, ceil(q * rows(x))))]
    }
    return(out)
}

// Point estimate and Bayesian bootstrap over clusters (exponential weights): returns the
// matrix (point \ SD of draws \ 2.5th pct \ 97.5th pct) in st_matrix(outname).
void ph_boot(string scalar vars, string scalar touse, string scalar clus,
             real scalar R, real scalar seed, string scalar outname)
{
    X = st_data(., tokens(vars), touse)
    cl = st_data(., clus, touse)
    y = X[., 1]; f = X[., 2]; young = X[., 3]; older = X[., 4]; post = X[., 5]; w = X[., 6]
    pt = ph_dec(y, f, young, older, post, w)
    G = max(cl)
    rseed(seed)
    D = J(R, cols(pt), .)
    for (r = 1; r <= R; r++) {
        v = rexponential(G, 1, 1)
        D[r, .] = ph_dec(y, f, young, older, post, w :* v[cl])
    }
    sd = sqrt(diagonal(variance(D)))'
    st_matrix(outname, (pt \ sd \ colpct(D, 0.025) \ colpct(D, 0.975)))
}

// Weighted mean after removing the top share q of the weight (largest values first).
real scalar trim_top(real colvector y, real colvector w, real scalar q)
{
    if (q <= 0) return(quadsum(w :* y) / quadsum(w))
    p = order(-y, 1)
    ys = y[p]; ws = w[p]
    cut = q * quadsum(ws)
    prev = runningsum(ws) - ws
    rem = rowmin((ws, rowmax((J(rows(ws), 1, 0), cut :- prev))))
    wk = ws - rem
    return(quadsum(wk :* ys) / quadsum(wk))
}

// Lee-style bound for young men. y = left-right (0 for DK, not used), ans = answered,
// young = 1 young / 0 older, post = 0/1, w = weights. Returns
// (r0y r1y r0o r1o qy qo m0y m1y t1y m0o m1o t1o dy dty do dto did did_t did_tt)
real rowvector bound_stats(real colvector y, real colvector ans, real colvector young,
                           real colvector post, real colvector w)
{
    r = J(2, 2, .); m = J(2, 2, .)
    for (g = 0; g <= 1; g++) {
        for (p = 0; p <= 1; p++) {
            sel = (young :== g) :* (post :== p)
            r[g + 1, p + 1] = quadsum(w :* sel :* ans) / quadsum(w :* sel)
            m[g + 1, p + 1] = quadsum(w :* sel :* ans :* y) / quadsum(w :* sel :* ans)
        }
    }
    // row 2 = young, row 1 = older; column 1 = before, 2 = after
    qy = (r[2, 2] > r[2, 1] ? (r[2, 2] - r[2, 1]) / r[2, 2] : 0)
    qo = (r[1, 2] > r[1, 1] ? (r[1, 2] - r[1, 1]) / r[1, 2] : 0)
    iy = selectindex((young :== 1) :& (post :== 1) :& (ans :== 1))
    io = selectindex((young :== 0) :& (post :== 1) :& (ans :== 1))
    t1y = trim_top(y[iy], w[iy], qy)
    t1o = trim_top(y[io], w[io], qo)
    dy = m[2, 2] - m[2, 1]; dty = t1y - m[2, 1]
    dol = m[1, 2] - m[1, 1]; dto = t1o - m[1, 1]
    return((r[2, 1], r[2, 2], r[1, 1], r[1, 2], qy, qo, m[2, 1], m[2, 2], t1y, m[1, 1], m[1, 2], t1o,
            dy, dty, dol, dto, dy - dol, dty - dol, dty - dto))
}

void bound_boot(string scalar vars, string scalar touse, string scalar clus,
                real scalar R, real scalar seed, string scalar outname)
{
    X = st_data(., tokens(vars), touse)
    cl = st_data(., clus, touse)
    y = X[., 1]; ans = X[., 2]; young = X[., 3]; post = X[., 4]; w = X[., 5]
    pt = bound_stats(y, ans, young, post, w)
    G = max(cl)
    rseed(seed)
    D = J(R, cols(pt), .)
    for (r = 1; r <= R; r++) {
        v = rexponential(G, 1, 1)
        D[r, .] = bound_stats(y, ans, young, post, w :* v[cl])
    }
    sd = sqrt(diagonal(variance(D)))'
    st_matrix(outname, (pt \ sd \ colpct(D, 0.025) \ colpct(D, 0.975)))
}
end

*==============================================================================
* A. Women's phase: feminist self-identification, 2015-16 against 2019
*==============================================================================
use "$SD/preelection.dta", clear
keep if inlist(study, 3117, 3141, 3242, 3263) & !missing(ideol, feminist)
gen byte post = inlist(study, 3242, 3263)
egen int pid = group(prov)
gen byte older = inrange(age, 35, 64)
tempname PW
postfile `PW' str6 sex str6 young str12 group str14 part double(b se lo hi) using "$SO/phase_women.dta", replace
local parts total composition feminists others
local levs s0 s1 mf0 mf1 mn0 mn1 m0 m1
foreach g in 1 0 {
    local sx = cond(`g' == 1, "women", "men")
    foreach yhi in 24 30 {
        gen byte young = inrange(age, 19, `yhi')
        gen byte tu = female == `g' & (young | older)
        quietly count if tu & young & post == 0
        local ny0 = r(N)
        quietly count if tu & young & post == 1
        local ny1 = r(N)
        quietly count if tu & older & post == 0
        local no0 = r(N)
        quietly count if tu & older & post == 1
        local no1 = r(N)
        mata: ph_boot("ideol feminist young older post weight", "tu", "pid", `R', 20261203, "__P")
        local j 0
        foreach grp in young older diff {
            foreach pa of local parts {
                local ++j
                post `PW' ("`sx'") ("19-`yhi'") ("`grp'") ("`pa'") (__P[1, `j']) (__P[2, `j']) (__P[3, `j']) (__P[4, `j'])
            }
        }
        foreach grp in young older {
            foreach l of local levs {
                local ++j
                post `PW' ("`sx'") ("19-`yhi'") ("`grp'") ("`l'") (__P[1, `j']) (__P[2, `j']) (__P[3, `j']) (__P[4, `j'])
            }
        }
        post `PW' ("`sx'") ("19-`yhi'") ("young") ("n before") (`ny0') (.) (.) (.)
        post `PW' ("`sx'") ("19-`yhi'") ("young") ("n after") (`ny1') (.) (.) (.)
        post `PW' ("`sx'") ("19-`yhi'") ("older") ("n before") (`no0') (.) (.) (.)
        post `PW' ("`sx'") ("19-`yhi'") ("older") ("n after") (`no1') (.) (.) (.)
        drop young tu
    }
}
postclose `PW'
preserve
use "$SO/phase_women.dta", clear
export delimited using "$SO/phase_women.csv", replace
list if inlist(part, "total", "composition", "feminists", "others"), noobs sepby(sex young group) abbreviate(12)
restore

*==============================================================================
* B1. Men's phase: don't know / no answer and the distribution of answers
*==============================================================================
use "$SD/barometers.dta", clear
gen int tm = ym(year, month)
gen byte post = .
replace post = 0 if inrange(tm, tm(2016m1), tm(2018m2))
replace post = 1 if inrange(tm, tm(2024m1), tm(2026m10))
gen byte young = cond(inrange(age, 19, 24), 1, cond(inrange(age, 35, 64), 0, .))
keep if !missing(post, young, ideol_dk)
gen byte ans = 1 - ideol_dk
* shares of all respondents (DK counted in the denominator)
gen byte c_dk  = ideol_dk
gen byte c_l13 = inrange(ideol, 1, 3)
gen byte c_m45 = inrange(ideol, 4, 5)
gen byte c_r68 = inrange(ideol, 6, 8)
gen byte c_r910 = inrange(ideol, 9, 10)
* among those who answer
gen double a_mean = ideol
gen byte a_r68 = inrange(ideol, 6, 8) if !missing(ideol)
gen byte a_r610 = inrange(ideol, 6, 10) if !missing(ideol)
gen byte a_l13 = inrange(ideol, 1, 3) if !missing(ideol)
gen byte yp = young * post
tempname DK
postfile `DK' str6 sex str10 outcome double(young0 young1 dyoung dyoung_se older0 older1 dolder dolder_se did did_se did_p N) ///
    using "$SO/phase_men_dk.dta", replace
foreach g in 0 1 {
    local sx = cond(`g' == 1, "women", "men")
    foreach v in c_dk c_l13 c_m45 c_r68 c_r910 a_mean a_r68 a_r610 a_l13 {
        foreach yy in 0 1 {
            foreach p in 0 1 {
                quietly summarize `v' if female == `g' & young == `yy' & post == `p'
                local m`yy'`p' = r(mean)
            }
        }
        quietly regress `v' post if female == `g' & young == 1, vce(cluster study)
        local dy = _b[post]
        local dys = _se[post]
        quietly regress `v' post if female == `g' & young == 0, vce(cluster study)
        local do = _b[post]
        local dos = _se[post]
        quietly regress `v' post young yp if female == `g', vce(cluster study)
        post `DK' ("`sx'") ("`v'") (`m10') (`m11') (`dy') (`dys') (`m00') (`m01') (`do') (`dos') ///
            (_b[yp]) (_se[yp]) (2 * ttail(e(df_r), abs(_b[yp] / _se[yp]))) (e(N))
    }
}
postclose `DK'
preserve
use "$SO/phase_men_dk.dta", clear
export delimited using "$SO/phase_men_dk.csv", replace
list, noobs sepby(sex) abbreviate(10)
restore

*==============================================================================
* B2. Lee-style bound: trim the extra answerers from the right of young men's 2024-26 answers
*==============================================================================
egen int bid = group(study)
gen double y0 = cond(missing(ideol), 0, ideol)
gen double w1 = 1
gen byte tu = female == 0
mata: bound_boot("y0 ans young post w1", "tu", "bid", `R', 20261203, "__B")
tempname BD
postfile `BD' str48 item double(b se lo hi) using "$SO/phase_men_bound.dta", replace
local names `" "young men: answer rate before" "young men: answer rate after" "older men: answer rate before" "older men: answer rate after" "young men: share trimmed (q)" "older men: share trimmed (q)" "young men: mean before" "young men: mean after" "young men: trimmed mean after" "older men: mean before" "older men: mean after" "older men: trimmed mean after" "young men: change" "young men: change, trimmed" "older men: change" "older men: change, trimmed" "young minus older: change" "young (trimmed) minus older" "young (trimmed) minus older (trimmed)" "'
local j 0
foreach nm of local names {
    local ++j
    post `BD' ("`nm'") (__B[1, `j']) (__B[2, `j']) (__B[3, `j']) (__B[4, `j'])
}
postclose `BD'
preserve
use "$SO/phase_men_bound.dta", clear
export delimited using "$SO/phase_men_bound.csv", replace
list, noobs abbreviate(40)
restore

*==============================================================================
* B3. Pre-election 2023 against 2026: young men whose main political news source is
*     social networks against other young men, compared with older men
*==============================================================================
use "$SD/preelection.dta", clear
keep if inlist(study, 3411, 3584) & female == 0 & !missing(ideol, medio_social)
gen byte young = inrange(age, 19, 24)
keep if young | inrange(age, 35, 64)
gen byte y26 = study == 3584
tempname SC
postfile `SC' str60 item double(b se p N) using "$SO/phase_men_social.dta", replace
foreach yy in 1 0 {
    local gl = cond(`yy' == 1, "young men 19-24", "older men 35-64")
    foreach t in 0 1 {
        local yr = cond(`t' == 1, "2026", "2023")
        quietly summarize medio_social [aw = weight] if young == `yy' & y26 == `t'
        post `SC' ("`gl': share with social networks as main source, `yr'") (r(mean)) (.) (.) (r(N))
    }
}
regress ideol i.young##i.medio_social##i.y26 [pw = weight], vce(cluster prov)
local NN = e(N)
lincom 1.medio_social + 1.young#1.medio_social
post `SC' ("young men: social minus other, 2023") (r(estimate)) (r(se)) (r(p)) (`NN')
lincom 1.medio_social + 1.young#1.medio_social + 1.medio_social#1.y26 + 1.young#1.medio_social#1.y26
post `SC' ("young men: social minus other, 2026") (r(estimate)) (r(se)) (r(p)) (`NN')
lincom 1.medio_social
post `SC' ("older men: social minus other, 2023") (r(estimate)) (r(se)) (r(p)) (`NN')
lincom 1.medio_social + 1.medio_social#1.y26
post `SC' ("older men: social minus other, 2026") (r(estimate)) (r(se)) (r(p)) (`NN')
lincom 1.medio_social#1.y26 + 1.young#1.medio_social#1.y26
post `SC' ("young men: change in the gradient, 2023 to 2026") (r(estimate)) (r(se)) (r(p)) (`NN')
lincom 1.medio_social#1.y26
post `SC' ("older men: change in the gradient, 2023 to 2026") (r(estimate)) (r(se)) (r(p)) (`NN')
lincom 1.young#1.medio_social#1.y26
post `SC' ("young minus older: change in the gradient (the test)") (r(estimate)) (r(se)) (r(p)) (`NN')
postclose `SC'
use "$SO/phase_men_social.dta", clear
export delimited using "$SO/phase_men_social.csv", replace
list, noobs abbreviate(60)
