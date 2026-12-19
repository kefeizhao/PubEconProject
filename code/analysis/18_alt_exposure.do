*==============================================================================
* 18_alt_exposure.do -- the main test with five alternative exposure measures
*
* Measures (07_exposure_alt.do); all are reported:
*   A1 E_inst     installed fast accesses per 100, 2010-16 window      2SLS
*   A2 E_any      all fixed-broadband lines per 100, 2010-16 window    2SLS
*   A3 E_fastall  fast lines per 100, all teen years                   2SLS
*   A4 E_3g       3G base stations per 100,000, all teen years         OLS
*   A5 E_4g       4G base stations per 100,000, all teen years         OLS
* 2SLS: D = Female x E, instrument Female x C_p x W_c (as 10_main). The 2007 fixed
* market structure is not a credible instrument for mobile networks, so A4-A5 are
* the triple difference by OLS (same FE), with a wild cluster bootstrap p-value.
* FE: province x cohort, province x sex, cohort x sex, province x year, survey x sex.
* Samples: pre-election, barometers, pooled; ages 19-30 and 19-24, all cohorts.
* The theory predicts a negative coefficient (women move left relative to men).
* 95% sets (ci_lo, ci_hi): Anderson-Rubin for 2SLS (grid -3..3; an edge value means unbounded),
* cluster-robust t for OLS. Bound = |ci_lo| / |beta*|, beta* = in-sample gap / mean E.
* Output: $SO/alt_exposure.csv
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30)
rename cohort_modal cohort
merge m:1 prov cohort using "$SD/exposure_alt.dta", keep(master match) nogenerate
rename cohort cohort_modal
foreach v in inst any fastall 3g 4g {
    quietly replace E_`v' = 0 if missing(E_`v')        // cohorts before 1975: no teen years in the data
    gen double D_`v' = female * E_`v'
}
local FE fe_pc fe_pf fe_cf fe_py fe_sf

tempname H
postfile `H' str8 measure str6 method str6 sample byte age_hi N F b se p wild_p ci_lo ci_hi ///
    Emean Esd b_sd gap bstar bound using "$SO/alt_exposure.dta", replace
foreach m in inst any fastall 3g 4g {
    local method = cond(inlist("`m'", "3g", "4g"), "OLS", "2SLS")
    foreach smp in pre bar pool {
        if "`smp'" == "pre"  local cond "source == 1"
        if "`smp'" == "bar"  local cond "source == 2"
        if "`smp'" == "pool" local cond "inlist(source, 1, 2)"
        foreach hi in 30 24 {
            local s2 "`cond' & inrange(age, 19, `hi')"
            local F = .
            local lo = .
            local up = .
            local wp = .
            if "`method'" == "2SLS" {
                ivfe ideol D_`m' Z_modal if `s2', fe(`FE') cluster(prov) ar arlo(-3) arhi(3) arstep(0.001)
                local N = r(N)
                local F = r(F)
                local b = r(b)
                local se = r(se)
                local p = r(p)
                local lo = r(ar_lo)
                local up = r(ar_hi)
            }
            else {
                olsfe ideol D_`m' if `s2', fe(`FE') cluster(prov) wild(D_`m')
                local N = e(N)
                local b = _b[D_`m']
                local se = _se[D_`m']
                local p = 2 * ttail(e(N_clust) - 1, abs(`b' / `se'))
                local wp = e(wild_p)
                local lo = `b' - invttail(e(N_clust) - 1, 0.025) * `se'
                local up = `b' + invttail(e(N_clust) - 1, 0.025) * `se'
            }
            local ok "`s2' & !missing(ideol, D_`m', prov)"
            quietly summarize E_`m' if `ok'
            local Em = r(mean)
            local Es = r(sd)
            quietly summarize ideol if `ok' & female == 1
            local mf = r(mean)
            quietly summarize ideol if `ok' & female == 0
            local mm = r(mean)
            local bs = (`mf' - `mm') / `Em'
            * bound: |lower end of the 95% set| / |beta*|; missing if the set is unbounded (AR set
            * reaching the grid edge, i.e. a weak first stage) or the lower end is positive
            local bd = cond(`bs' < 0 & `lo' < 0 & `lo' > -2.999, abs(`lo') / abs(`bs'), .)
            post `H' ("`m'") ("`method'") ("`smp'") (`hi') (`N') (`F') (`b') (`se') (`p') (`wp') (`lo') (`up') ///
                (`Em') (`Es') (`b' * `Es') (`mf' - `mm') (`bs') (`bd')
            display as result "`m' `method' `smp' 19-`hi': N=`N'  b " %8.4f `b' " (" %7.4f `se' ")  p=" %5.3f `p' ///
                "  F=" %5.1f `F' "  AR [" %6.3f `lo' ", " %6.3f `up' "]  wild p=" %5.3f `wp' "  b*SD=" %7.4f `b' * `Es'
        }
    }
}
postclose `H'
use "$SO/alt_exposure.dta", clear
export delimited using "$SO/alt_exposure.csv", replace
list measure method sample age_hi N b se p F wild_p ci_lo ci_hi b_sd bound, noobs sep(6) abbreviate(8)
