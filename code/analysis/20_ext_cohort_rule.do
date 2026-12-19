*==============================================================================
* 20_ext_cohort_rule.do -- the 19-30 sample without the cohorts whose teen years fell
*                          entirely after 2016
*
* Cohorts whose teen years fell entirely after 2016 are not used as unexposed controls.
* The 19-30 sample of 10_main keeps them (born 2004-07, W_c = 0, interviewed 2023-26).
* Here they are dropped; everything else is as in 10_main and 15_describe (same model,
* fixed effects, clusters, AR sets, whole-gap benchmark).
* Output: $SO/ext_cohort_rule.csv (one row per sample: pre, bar, pool)
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30) & cohort_modal <= 2003
local FE fe_pc fe_pf fe_cf fe_py fe_sf

tempname H
postfile `H' str6 sample N F b se p ar_lo ar_hi rf_b rf_se ols_b ols_se gap Ebar bstar mde80 power bound ///
    using "$SO/ext_cohort_rule.dta", replace
foreach smp in pre bar pool {
    if "`smp'" == "pre"  local cond "source == 1"
    if "`smp'" == "bar"  local cond "source == 2"
    if "`smp'" == "pool" local cond "inlist(source, 1, 2)"
    ivfe ideol D_modal Z_modal if `cond', fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
    local N = r(N)
    local F = r(F)
    local b = r(b)
    local se = r(se)
    local p = r(p)
    local lo = r(ar_lo)
    local up = r(ar_hi)
    local rfb = r(rf_b)
    local rfse = r(rf_se)
    local olsb = r(ols_b)
    local olsse = r(ols_se)
    local ok "`cond' & !missing(ideol, D_modal, Z_modal, prov)"
    quietly summarize ideol if `ok' & female == 1
    local mf = r(mean)
    quietly summarize ideol if `ok' & female == 0
    local mm = r(mean)
    quietly summarize E_modal if `ok'
    local Eb = r(mean)
    local bs = (`mf' - `mm') / `Eb'
    local mde = (invnormal(0.975) + invnormal(0.80)) * `se'
    local pw = normal(abs(`bs') / `se' - invnormal(0.975)) + normal(-abs(`bs') / `se' - invnormal(0.975))
    local bd = abs(`lo') / abs(`bs')
    post `H' ("`smp'") (`N') (`F') (`b') (`se') (`p') (`lo') (`up') (`rfb') (`rfse') (`olsb') (`olsse') ///
        (`mf' - `mm') (`Eb') (`bs') (`mde') (`pw') (`bd')
    display as result "`smp' 19-30, cohorts <= 2003: N=`N'  2SLS " %7.4f `b' " (" %6.4f `se' ")  F=" %5.1f `F' ///
        "  AR [" %6.3f `lo' ", " %6.3f `up' "]  beta*=" %7.4f `bs' "  bound=" %5.3f `bd'
}
postclose `H'
use "$SO/ext_cohort_rule.dta", clear
export delimited using "$SO/ext_cohort_rule.csv", replace
list, noobs abbreviate(8)
