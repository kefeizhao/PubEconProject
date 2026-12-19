*==============================================================================
* 21_age_bands.do -- age-matched panels
*
* Cohort and interview year move together, so in the pooled 19-30 sample exposed and
* unexposed cohorts differ in age and in period. These panels compare them at the same
* ages. Every row is reported:
*   b25exp  ages 25-30, exposed cohorts only (W_c > 0): the main design at older ages
*   b25all  ages 25-30, exposed cohorts plus unexposed cohorts born 1977-91 at the same ages
*   b19all  ages 19-24, the main sample plus unexposed cohorts born up to 1991 at the same ages
* All: cohorts born up to 2003 (no cohort whose teen years all fall after 2016); same
* model, FE, clusters and AR sets as 10_main; whole-gap benchmark as 15_describe.
* Output: $SO/age_bands.csv
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & cohort_modal <= 2003
local FE fe_pc fe_pf fe_cf fe_py fe_sf

tempname H
postfile `H' str6 sample str8 panel N n_exp n_unexp c_lo c_hi y_lo y_hi F b se p ar_lo ar_hi gap Ebar bstar power bound ///
    using "$SO/age_bands.dta", replace
foreach pn in b25exp b25all b19all {
    if "`pn'" == "b25exp" local s "inrange(age, 25, 30) & W_modal > 0"
    if "`pn'" == "b25all" local s "inrange(age, 25, 30)"
    if "`pn'" == "b19all" local s "inrange(age, 19, 24)"
    foreach smp in pre bar pool {
        if "`smp'" == "pre"  local cond "source == 1"
        if "`smp'" == "bar"  local cond "source == 2"
        if "`smp'" == "pool" local cond "inlist(source, 1, 2)"
        ivfe ideol D_modal Z_modal if `cond' & `s', fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
        local N = r(N)
        local F = r(F)
        local b = r(b)
        local se = r(se)
        local p = r(p)
        local lo = r(ar_lo)
        local up = r(ar_hi)
        local ok "`cond' & `s' & !missing(ideol, D_modal, Z_modal, prov)"
        quietly count if `ok' & W_modal > 0
        local ne = r(N)
        quietly count if `ok' & W_modal == 0
        local nu = r(N)
        quietly summarize cohort_modal if `ok'
        local c1 = r(min)
        local c2 = r(max)
        quietly summarize year if `ok'
        local y1 = r(min)
        local y2 = r(max)
        quietly summarize ideol if `ok' & female == 1
        local mf = r(mean)
        quietly summarize ideol if `ok' & female == 0
        local mm = r(mean)
        quietly summarize E_modal if `ok'
        local Eb = r(mean)
        local bs = (`mf' - `mm') / `Eb'
        local pw = normal(abs(`bs') / `se' - invnormal(0.975)) + normal(-abs(`bs') / `se' - invnormal(0.975))
        local bd = cond(`bs' < 0 & `lo' < 0, abs(`lo') / abs(`bs'), .)
        post `H' ("`smp'") ("`pn'") (`N') (`ne') (`nu') (`c1') (`c2') (`y1') (`y2') (`F') (`b') (`se') (`p') (`lo') (`up') ///
            (`mf' - `mm') (`Eb') (`bs') (`pw') (`bd')
        display as result "`pn' `smp': N=`N' (exposed `ne', unexposed `nu'), cohorts `c1'-`c2', years `y1'-`y2'  2SLS " ///
            %7.4f `b' " (" %6.4f `se' ")  p=" %5.3f `p' "  F=" %5.1f `F' "  AR [" %6.3f `lo' ", " %6.3f `up' "]  bound=" %5.2f `bd'
    }
}
postclose `H'
use "$SO/age_bands.dta", clear
export delimited using "$SO/age_bands.csv", replace
list sample panel N n_exp n_unexp c_lo c_hi y_lo y_hi b se p F ar_lo ar_hi bound, noobs sep(3) abbreviate(8)
