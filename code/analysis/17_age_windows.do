*==============================================================================
* 17_age_windows.do -- the main 2SLS for every upper age limit from 24 to 30
*
* The full grid is estimated and reported: upper age 24, 25, ..., 30; two cohort
* rules (all cohorts, with unexposed cohorts as controls; only cohorts with W_c > 0);
* three samples (pre-election, barometers, pooled). No window is selected.
* Same model as 10_main: Y = left-right; D = Female x E_pc; Z = Female x C_p x W_c;
* FE province x cohort, province x sex, cohort x sex, province x year, survey x sex;
* province clusters; Anderson-Rubin sets.
* Benchmark (as 15_describe): beta* = (women - men gap in the sample) / mean E.
* Output: $SO/age_windows.csv
*==============================================================================
use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30)
local FE fe_pc fe_pf fe_cf fe_py fe_sf

tempname H
postfile `H' str6 sample str8 cohorts byte age_hi N F b se p rf_b rf_se ar_lo ar_hi gap Ebar bstar power bound ///
    using "$SO/age_windows.dta", replace
foreach smp in pre bar pool {
    if "`smp'" == "pre"  local cond "source == 1"
    if "`smp'" == "bar"  local cond "source == 2"
    if "`smp'" == "pool" local cond "inlist(source, 1, 2)"
    foreach coh in all exposed {
        forvalues hi = 24/30 {
            local s2 "inrange(age, 19, `hi')"
            if "`coh'" == "exposed" local s2 "`s2' & W_modal > 0"
            ivfe ideol D_modal Z_modal if `cond' & `s2', fe(`FE') cluster(prov) ar arlo(-1.5) arhi(1.5) arstep(0.001)
            local N = r(N)
            local F = r(F)
            local b = r(b)
            local se = r(se)
            local p = r(p)
            local rfb = r(rf_b)
            local rfse = r(rf_se)
            local lo = r(ar_lo)
            local up = r(ar_hi)
            local ok "`cond' & `s2' & !missing(ideol, D_modal, Z_modal, prov)"
            quietly summarize ideol if `ok' & female == 1
            local mf = r(mean)
            quietly summarize ideol if `ok' & female == 0
            local mm = r(mean)
            quietly summarize E_modal if `ok'
            local Eb = r(mean)
            local bs = (`mf' - `mm') / `Eb'
            local pw = normal(abs(`bs') / `se' - invnormal(0.975)) + normal(-abs(`bs') / `se' - invnormal(0.975))
            local bd = cond(`bs' < 0, abs(`lo') / abs(`bs'), .)
            post `H' ("`smp'") ("`coh'") (`hi') (`N') (`F') (`b') (`se') (`p') (`rfb') (`rfse') (`lo') (`up') ///
                (`mf' - `mm') (`Eb') (`bs') (`pw') (`bd')
            display as result "`smp' `coh' 19-`hi': N=`N'  2SLS " %7.4f `b' " (" %6.4f `se' ")  p=" %5.3f `p' ///
                "  F=" %5.1f `F' "  AR [" %6.3f `lo' ", " %6.3f `up' "]  beta*=" %7.3f `bs'
        }
    }
}
postclose `H'
use "$SO/age_windows.dta", clear
export delimited using "$SO/age_windows.csv", replace
list sample cohorts age_hi N b se p F ar_lo ar_hi bstar bound, noobs sep(7) abbreviate(10)
