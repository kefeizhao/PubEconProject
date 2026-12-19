*==============================================================================
* programs.do -- helper programs for the Scrolling Apart pipeline (Stata 19 MP)
*
* Built-in Stata only (no SSC packages). Fixed effects are absorbed by
* alternating projections in Mata. Coefficients then come from ivregress/regress on the
* demeaned variables (Frisch-Waugh-Lovell), so they equal the full
* dummy-variable estimates. Standard errors are clustered by province with the
* reghdfe-type small-sample factor
*     c = G/(G-1) * (N-1)/(N-k-k_fe),
* where k = number of regressors and k_fe = fixed-effect parameters NOT nested
* in the clusters. Stata's -small- option gives G/(G-1)*(N-1)/(N-k); the
* programs multiply the variance by (N-k)/(N-k-k_fe) on top.
*==============================================================================

*------------------------------------------------------------------ singletons
capture program drop drop_singletons
program define drop_singletons
    * Iteratively set touse = 0 for observations alone in any fixed-effect cell.
    syntax varname, fe(varlist)
    local touse `varlist'
    local changed 1
    while `changed' {
        local changed 0
        foreach f of local fe {
            tempvar n
            quietly bysort `f': egen long `n' = total(`touse')
            quietly count if `touse' & `n' == 1
            if r(N) > 0 {
                quietly replace `touse' = 0 if `touse' & `n' == 1
                local changed 1
            }
            drop `n'
        }
    }
end

*------------------------------------------------------------------ k_fe
capture program drop count_kfe
program define count_kfe, rclass
    * Number of fixed-effect parameters not nested in the cluster variable.
    syntax, fe(varlist) touse(varname) cluster(varname)
    local k 0
    foreach f of local fe {
        tempvar dif first
        quietly bysort `touse' `f' (`cluster'): gen byte `dif' = (`cluster'[1] != `cluster'[_N]) if `touse'
        quietly count if `touse' & `dif' == 1
        if r(N) > 0 {
            quietly bysort `touse' `f': gen byte `first' = (_n == 1) & `touse'
            quietly count if `first'
            local k = `k' + r(N) - 1
            drop `first'
        }
        drop `dif'
    }
    return scalar kfe = `k'
end

*------------------------------------------------------------------ Mata
mata:

// Demean each variable in vlist by the fixed effects in felist (alternating
// projections), within touse != 0. New variables are named prefix + var.
void fe_demean(string scalar vlist, string scalar felist, string scalar tousevar,
               string scalar prefix)
{
    vars = tokens(vlist)
    idx  = selectindex(st_data(., tousevar) :!= 0)
    X    = st_data(idx, vars)
    F    = st_data(idx, tokens(felist))
    N = rows(X); nf = cols(F)
    P = J(1, nf, NULL); G = J(1, nf, NULL); I = J(1, nf, NULL); C = J(1, nf, NULL)
    for (k = 1; k <= nf; k++) {
        p  = order(F[., k], 1)
        fs = F[p, k]
        g  = runningsum(1 \ (fs[|2 \ N|] :!= fs[|1 \ N-1|]))
        info = panelsetup(g, 1)
        P[k] = &(p :* 1)                // pointers to copies: p, g, info are overwritten next pass
        G[k] = &(g :* 1)
        I[k] = &(info :* 1)
        C[k] = &(panelsum(J(N, 1, 1), info))
    }
    for (j = 1; j <= cols(X); j++) {
        x = X[., j]
        for (it = 1; it <= 5000; it++) {
            old = x
            for (k = 1; k <= nf; k++) {
                xs = x[*P[k]]
                m  = panelsum(xs, *I[k]) :/ *C[k]
                xs = xs - m[*G[k]]
                x[*P[k]] = xs
            }
            if (max(abs(x - old)) < 1e-11 * (1 + max(abs(old)))) break
        }
        nv = prefix + vars[j]
        (void) st_addvar("double", nv)
        st_store(idx, nv, x)
    }
}

// Anderson-Rubin 95% set for one endogenous regressor and one instrument,
// on demeaned variables. Cluster-robust t-test of the reduced form of
// y - b0*d on z, with c = G/(G-1)*(N-1)/(N-1-kfe); t(G-1) critical value.
real rowvector ar_set(string scalar yv, string scalar dv, string scalar zv,
                      string scalar cv, string scalar tv, real scalar kfe,
                      real scalar lo, real scalar hi, real scalar step)
{
    idx = selectindex(st_data(., tv) :!= 0)
    y = st_data(idx, yv); d = st_data(idx, dv); z = st_data(idx, zv); cl = st_data(idx, cv)
    N = rows(y)
    p = order(cl, 1)
    info = panelsetup(cl[p], 1)
    Gn = rows(info)
    A  = panelsum((z :* y)[p], info)
    B  = panelsum((z :* d)[p], info)
    Cc = panelsum((z :* z)[p], info)
    SA = sum(A); SB = sum(B); SC = sum(Cc)
    c = Gn / (Gn - 1) * (N - 1) / (N - 1 - kfe)
    crit = invttail(Gn - 1, 0.025)
    grid = range(lo, hi, step)
    acc = J(rows(grid), 1, 0)
    for (i = 1; i <= rows(grid); i++) {
        b0 = grid[i]
        bz = (SA - b0 * SB) / SC
        S  = A - b0 * B - bz * Cc
        V  = c * sum(S :^ 2) / SC^2
        acc[i] = abs(bz / sqrt(V)) < crit
    }
    sel = selectindex(acc)
    if (rows(sel) == 0) return((., ., 0))
    closed = (min(sel) > 1) & (max(sel) < rows(grid))
    gaps   = (rows(sel) < max(sel) - min(sel) + 1)
    return((grid[min(sel)], grid[max(sel)], closed & !gaps))
}

// Cluster-robust Wald statistic for H0: b[ir] = 0 (sandwich without the small-sample
// constant, which cancels in the bootstrap comparison). Data sorted by cluster.
real scalar wald_stat(real colvector b, real colvector e, real matrix X,
                      real matrix XXi, real matrix info, real rowvector ir)
{
    S = panelsum(X :* e, info)
    V = XXi * cross(S, S) * XXi
    r = b[ir]
    return(r' * invsym(V[ir, ir]) * r)
}

// Wild cluster bootstrap (Rademacher weights, null imposed) of the joint test that
// the coefficients on rvl are zero in an OLS of yv on xvl (demeaned variables).
// Returns (W, bootstrap p-value, reps). The fixed effects are partialled out once,
// as boottest does after absorbing them.
real rowvector wcb_wald(string scalar yv, string scalar xvl, string scalar rvl,
                        string scalar cv, string scalar tv, real scalar B, real scalar seed)
{
    idx = selectindex(st_data(., tv) :!= 0)
    xs = tokens(xvl); rs = tokens(rvl)
    y = st_data(idx, yv); X = st_data(idx, xs); cl = st_data(idx, cv)
    N = rows(y)
    p = order(cl, 1)
    y = y[p]; X = X[p, .]; cl = cl[p]
    info = panelsetup(cl, 1)
    G = rows(info)
    gid = runningsum(1 \ (cl[|2 \ N|] :!= cl[|1 \ N-1|]))
    sel = J(1, cols(xs), 0)
    for (j = 1; j <= cols(xs); j++) {
        for (r = 1; r <= cols(rs); r++) {
            if (xs[j] == rs[r]) sel[j] = 1
        }
    }
    ir = selectindex(sel)
    iu = selectindex(!sel)
    XXi = invsym(cross(X, X))
    b = XXi * cross(X, y)
    W = wald_stat(b, y - X * b, X, XXi, info, ir)
    if (cols(iu) > 0) {
        Xr = X[., iu]
        yhat = Xr * (invsym(cross(Xr, Xr)) * cross(Xr, y))
    }
    else yhat = J(N, 1, 0)
    u = y - yhat
    rseed(seed)
    cnt = 0
    for (rep = 1; rep <= B; rep++) {
        v  = 2 :* (runiform(G, 1) :< 0.5) :- 1
        ys = yhat + u :* v[gid]
        bs = XXi * cross(X, ys)
        cnt = cnt + (wald_stat(bs, ys - X * bs, X, XXi, info, ir) >= W)
    }
    return((W, cnt / B, B))
}
end

*------------------------------------------------------------------ demean wrapper
capture program drop demean
program define demean
    syntax varlist, fe(varlist) touse(varname) [prefix(string)]
    if "`prefix'" == "" local prefix "dm_"
    foreach v of local varlist {
        capture drop `prefix'`v'
    }
    mata: fe_demean("`varlist'", "`fe'", "`touse'", "`prefix'")
end

*------------------------------------------------------------------ 2SLS with absorbed FE
capture program drop ivfe
program define ivfe, rclass
    * ivfe y d z [if], fe(fe ids) cluster(prov) [ar grid(lo hi step)]
    * One endogenous regressor d, one instrument z. Also returns first stage,
    * reduced form, OLS and (optionally) the Anderson-Rubin set.
    syntax varlist(min=3 max=3) [if], fe(varlist) cluster(varname) [ar arlo(real -2) arhi(real 2) arstep(real 0.001)]
    tokenize `varlist'
    local y `1'
    local d `2'
    local z `3'
    tempvar touse
    marksample touse, novarlist
    quietly replace `touse' = 0 if missing(`y', `d', `z', `cluster')
    foreach f of local fe {
        quietly replace `touse' = 0 if missing(`f')
    }
    drop_singletons `touse', fe(`fe')
    count_kfe, fe(`fe') touse(`touse') cluster(`cluster')
    local kfe = r(kfe)
    demean `y' `d' `z', fe(`fe') touse(`touse') prefix(dm_)
    quietly count if `touse'
    local N = r(N)
    local adj = (`N' - 1) / (`N' - 1 - `kfe')
    * 2SLS
    quietly ivregress 2sls dm_`y' (dm_`d' = dm_`z') if `touse', noconstant small vce(cluster `cluster')
    local G = e(N_clust)
    local b  = _b[dm_`d']
    local se = _se[dm_`d'] * sqrt(`adj')
    local p  = 2 * ttail(`G' - 1, abs(`b' / `se'))
    * first stage
    quietly regress dm_`d' dm_`z' if `touse', noconstant vce(cluster `cluster')
    local fs_b  = _b[dm_`z']
    local fs_se = _se[dm_`z'] * sqrt(`adj')
    local F = (`fs_b' / `fs_se')^2
    * reduced form
    quietly regress dm_`y' dm_`z' if `touse', noconstant vce(cluster `cluster')
    local rf_b  = _b[dm_`z']
    local rf_se = _se[dm_`z'] * sqrt(`adj')
    local rf_p  = 2 * ttail(`G' - 1, abs(`rf_b' / `rf_se'))
    * OLS
    quietly regress dm_`y' dm_`d' if `touse', noconstant vce(cluster `cluster')
    local ols_b  = _b[dm_`d']
    local ols_se = _se[dm_`d'] * sqrt(`adj')
    * means
    quietly summarize `y' if `touse'
    local ymean = r(mean)
    local ar_lo = .
    local ar_hi = .
    local ar_closed = .
    if "`ar'" != "" {
        mata: st_matrix("__ar", ar_set("dm_`y'", "dm_`d'", "dm_`z'", "`cluster'", "`touse'", `kfe', `arlo', `arhi', `arstep'))
        local ar_lo = __ar[1, 1]
        local ar_hi = __ar[1, 2]
        local ar_closed = __ar[1, 3]
    }
    foreach s in N G kfe b se p fs_b fs_se F rf_b rf_se rf_p ols_b ols_se ymean ar_lo ar_hi ar_closed {
        return scalar `s' = ``s''
    }
    capture drop dm_`y' dm_`d' dm_`z'
end

*------------------------------------------------------------------ OLS with absorbed FE (several regressors)
capture program drop olsfe
program define olsfe, eclass
    * olsfe y x1 x2 ... [if], fe() cluster() [wild(varlist) reps() seed()]: regress on demeaned
    * variables; reports reghdfe-type clustered variance (posted in e(V)); keeps the estimation
    * sample in e(sample). wild() adds a wild cluster bootstrap p-value (Rademacher, null
    * imposed) for the joint test that the listed coefficients are zero: e(wild_p), e(wild_W).
    syntax varlist(min=2) [if], fe(varlist) cluster(varname) [wild(varlist) reps(integer 999) seed(integer 20261125)]
    gettoken y xs : varlist
    tempvar touse
    marksample touse, novarlist
    quietly replace `touse' = 0 if missing(`cluster')
    foreach v of varlist `varlist' `fe' {
        quietly replace `touse' = 0 if missing(`v')
    }
    drop_singletons `touse', fe(`fe')
    count_kfe, fe(`fe') touse(`touse') cluster(`cluster')
    local kfe = r(kfe)
    demean `varlist', fe(`fe') touse(`touse') prefix(dm_)
    local dmx
    foreach v of local xs {
        local dmx `dmx' dm_`v'
    }
    quietly regress dm_`y' `dmx' if `touse', noconstant vce(cluster `cluster')
    local N = e(N)
    local k : word count `xs'
    local adj = (`N' - `k') / (`N' - `k' - `kfe')
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V) * `adj'
    local G = e(N_clust)
    local wild_p = .
    local wild_W = .
    if "`wild'" != "" {
        local dmw
        foreach v of local wild {
            local dmw `dmw' dm_`v'
        }
        mata: st_matrix("__wcb", wcb_wald("dm_`y'", "`dmx'", "`dmw'", "`cluster'", "`touse'", `reps', `seed'))
        local wild_W = __wcb[1, 1]
        local wild_p = __wcb[1, 2]
    }
    matrix colnames `b' = `xs'
    matrix colnames `V' = `xs'
    matrix rownames `V' = `xs'
    ereturn post `b' `V', esample(`touse') obs(`N') dof(`=`G'-1')
    ereturn scalar N_clust = `G'
    ereturn scalar kfe = `kfe'
    ereturn scalar wild_p = `wild_p'
    ereturn scalar wild_W = `wild_W'
    ereturn local cmd "olsfe"
    foreach v of local varlist {
        capture drop dm_`v'
    }
end

*------------------------------------------------------------------ 2SLS with several endogenous regressors
capture program drop ivfem
program define ivfem, eclass
    * ivfem y [if], endog(d1 d2 ...) instr(z1 z2 ...) fe() cluster()
    syntax varname [if], endog(varlist) instr(varlist) fe(varlist) cluster(varname)
    local y `varlist'
    tempvar touse
    marksample touse, novarlist
    quietly replace `touse' = 0 if missing(`cluster')
    foreach v of varlist `y' `endog' `instr' `fe' {
        quietly replace `touse' = 0 if missing(`v')
    }
    drop_singletons `touse', fe(`fe')
    count_kfe, fe(`fe') touse(`touse') cluster(`cluster')
    local kfe = r(kfe)
    demean `y' `endog' `instr', fe(`fe') touse(`touse') prefix(dm_)
    local de
    foreach v of local endog {
        local de `de' dm_`v'
    }
    local dz
    foreach v of local instr {
        local dz `dz' dm_`v'
    }
    * first-stage cluster-robust Wald F for each endogenous regressor (excluded instruments jointly)
    local nz : word count `instr'
    local Fs
    foreach v of local endog {
        quietly regress dm_`v' `dz' if `touse', noconstant vce(cluster `cluster')
        quietly test `dz'
        local Nfs = e(N)
        local adjfs = (`Nfs' - `nz') / (`Nfs' - `nz' - `kfe')
        local Fs `Fs' `=r(F) / `adjfs''
    }
    quietly ivregress 2sls dm_`y' (`de' = `dz') if `touse', noconstant small vce(cluster `cluster')
    local N = e(N)
    local k : word count `endog'
    local adj = (`N' - `k') / (`N' - `k' - `kfe')
    local G = e(N_clust)
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V) * `adj'
    * over-identification: Hansen's J from two-step GMM with a cluster-robust weight
    * matrix (estat overid after 2SLS has no cluster-robust version in Stata)
    local overid_p = .
    local overid_J = .
    if `nz' > `k' {
        capture quietly ivregress gmm dm_`y' (`de' = `dz') if `touse', noconstant wmatrix(cluster `cluster')
        if _rc == 0 {
            capture quietly estat overid
            if _rc == 0 {
                local overid_p = r(p_HansenJ)
                local overid_J = r(HansenJ)
            }
        }
    }
    matrix colnames `b' = `endog'
    matrix colnames `V' = `endog'
    matrix rownames `V' = `endog'
    ereturn post `b' `V', esample(`touse') obs(`N') dof(`=`G'-1')
    ereturn scalar N_clust = `G'
    ereturn scalar kfe = `kfe'
    ereturn scalar overid_p = `overid_p'
    ereturn scalar overid_J = `overid_J'
    ereturn local firstF "`Fs'"
    ereturn local cmd "ivfem"
    foreach v of varlist `y' `endog' `instr' {
        capture drop dm_`v'
    }
end

*------------------------------------------------------------------ estimators on already-demeaned variables
* Used when many models share one sample (12_dose_response.do): the fixed effects are
* partialled out once with -demean- (dm_ variables); these programs then apply the same
* variance scaling and diagnostics as ivfem/olsfe. Coefficient names drop the dm_ prefix.
capture program drop ivdm
program define ivdm, eclass
    * ivdm dm_y, endog(dm_d1 ...) instr(dm_z1 ...) touse() cluster() kfe()
    syntax varname, endog(varlist) instr(varlist) touse(varname) cluster(varname) kfe(integer)
    local y `varlist'
    local nz : word count `instr'
    local k : word count `endog'
    local Fs
    foreach v of local endog {
        quietly regress `v' `instr' if `touse', noconstant vce(cluster `cluster')
        quietly test `instr'
        local Nfs = e(N)
        local adjfs = (`Nfs' - `nz') / (`Nfs' - `nz' - `kfe')
        local Fs `Fs' `=r(F) / `adjfs''
    }
    quietly ivregress 2sls `y' (`endog' = `instr') if `touse', noconstant small vce(cluster `cluster')
    local N = e(N)
    local adj = (`N' - `k') / (`N' - `k' - `kfe')
    local G = e(N_clust)
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V) * `adj'
    local overid_p = .
    local overid_J = .
    if `nz' > `k' {
        capture quietly ivregress gmm `y' (`endog' = `instr') if `touse', noconstant wmatrix(cluster `cluster')
        if _rc == 0 {
            capture quietly estat overid
            if _rc == 0 {
                local overid_p = r(p_HansenJ)
                local overid_J = r(HansenJ)
            }
        }
    }
    local names : subinstr local endog "dm_" "", all
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    tempvar es
    quietly gen byte `es' = `touse'
    ereturn post `b' `V', esample(`es') obs(`N') dof(`=`G'-1')
    ereturn scalar N_clust = `G'
    ereturn scalar kfe = `kfe'
    ereturn scalar overid_p = `overid_p'
    ereturn scalar overid_J = `overid_J'
    ereturn local firstF "`Fs'"
    ereturn local cmd "ivdm"
end

capture program drop olsdm
program define olsdm, eclass
    * olsdm dm_y dm_x1 ..., touse() cluster() kfe()
    syntax varlist(min=2), touse(varname) cluster(varname) kfe(integer)
    gettoken y xs : varlist
    quietly regress `y' `xs' if `touse', noconstant vce(cluster `cluster')
    local N = e(N)
    local k : word count `xs'
    local adj = (`N' - `k') / (`N' - `k' - `kfe')
    local G = e(N_clust)
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V) * `adj'
    local names : subinstr local xs "dm_" "", all
    matrix colnames `b' = `names'
    matrix colnames `V' = `names'
    matrix rownames `V' = `names'
    tempvar es
    quietly gen byte `es' = `touse'
    ereturn post `b' `V', esample(`es') obs(`N') dof(`=`G'-1')
    ereturn scalar N_clust = `G'
    ereturn scalar kfe = `kfe'
    ereturn local cmd "olsdm"
end
