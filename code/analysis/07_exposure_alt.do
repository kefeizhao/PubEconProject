*==============================================================================
* 07_exposure_alt.do -- alternative measures of teen exposure, built in Stata from
* the raw CNMC records (data/derived/cnmc/cnmc_records.csv, a flat copy of the raw
* JSON made by code/build/cnmc.do without changing any value)
*
* Province x year series (population implied by the CNMC penetration rates, as in
* the main measure):
*   H_fast  fast lines per 100: FTTH lines + HFC lines from 2010 (the main series; audit only)
*   H_inst  installed fast accesses per 100: FTTH/FTTN + HFC DOCSIS 3.0 (availability)
*   H_any   all fixed-broadband lines per 100 (FTTH, HFC, xDSL, other)
*   S_3g    UMTS (3G) base stations per 100,000 people
*   S_4g    LTE (4G) base stations per 100,000 people (from 2013)
* Province x cohort exposure (sum over ages 13-18 of the series, divided by 6):
*   E_inst, E_any      only teen years in the 2010-16 window (as the main measure)
*   E_fastall          fast lines, all teen years 2007-2025
*   E_3g, E_4g         all teen years 2007-2025 (series start: UMTS 2007, LTE 2013)
* Years outside the CNMC data (before 2007, after 2025) count as zero.
* Output: $SD/exposure_alt.dta (prov x cohort 1975-2007)
*==============================================================================
import delimited using "$DER/cnmc/cnmc_records.csv", varnames(1) encoding("utf-8") ///
    stringcols(3/12) clear
rename (anno provincia) (year province)
drop if inlist(province, "Ceuta", "Melilla")
gen double v = cond(missing(lineas_o_accesos), 0, lineas_o_accesos)
gen double st = cond(missing(estaciones_base), 0, estaciones_base)
gen byte bbf = servicio == "Banda ancha fija"
gen double ftth  = v  * (bbf & tecnologia_de_acceso_baf == "Líneas banda ancha FTTH")
gen double hfc   = v  * (bbf & tecnologia_de_acceso_baf == "Líneas banda ancha HFC")
gen double anybb = v  * bbf
gen double inst  = v  * (servicio == "Accesos instalados")
gen double umts  = st * (servicio == "Estaciones Base" & tipo_de_estaciones_base == "Estaciones base UMTS")
gen double lte   = st * (servicio == "Estaciones Base" & tipo_de_estaciones_base == "Estaciones base LTE")
* population implied by the published penetration rates (as in code/build/cnmc.do)
gen byte _r = !missing(tasa_de_penetracion) & tasa_de_penetracion != 0 & ///
    inlist(servicio, "Banda ancha fija", "Telefonía móvil", "Telefonía fija")
gen double popl = v * _r
gen double popr = cond(_r, tasa_de_penetracion / 100, 0)
collapse (sum) ftth hfc anybb inst umts lte popl popr, by(province year)
gen double pop = popl / popr
quietly count if missing(pop) | pop <= 0
assert r(N) == 0
gen double H_fast = (ftth + hfc * (year >= 2010)) / pop * 100
gen double H_inst = inst / pop * 100
gen double H_any  = anybb / pop * 100
gen double S_3g   = umts / pop * 1e5
gen double S_4g   = lte / pop * 1e5
merge m:1 province using "$SD/province.dta", keepusing(prov) assert(match) nogenerate
keep prov year H_fast H_inst H_any S_3g S_4g pop
isid prov year
save "$SD/exposure_series.dta", replace
display "province-years: " _N

* national means by year (information)
preserve
collapse (mean) H_fast H_inst H_any S_3g S_4g, by(year)
list, noobs sep(0) abbreviate(8)
restore

*------------------------------------------------------------------ province x cohort
tempfile series
save `series'
clear
set obs 50
gen int prov = _n
expand 33
bysort prov: gen int cohort = 1974 + _n
foreach v in fastwin inst any fastall 3g 4g {
    gen double E_`v' = 0
}
forvalues a = 13/18 {
    gen int year = cohort + `a'
    quietly merge m:1 prov year using `series', keep(master match) keepusing(H_fast H_inst H_any S_3g S_4g) nogenerate
    foreach s in H_fast H_inst H_any S_3g S_4g {
        quietly replace `s' = 0 if missing(`s')
    }
    gen byte _win = inrange(year, 2010, 2016)
    quietly replace E_fastwin = E_fastwin + H_fast / 6 * _win
    quietly replace E_inst    = E_inst    + H_inst / 6 * _win
    quietly replace E_any     = E_any     + H_any  / 6 * _win
    quietly replace E_fastall = E_fastall + H_fast / 6
    quietly replace E_3g      = E_3g      + S_3g   / 6
    quietly replace E_4g      = E_4g      + S_4g   / 6
    drop year H_fast H_inst H_any S_3g S_4g _win
}
* audit: the main measure re-built here vs the stored E_pc (stored to 3 decimals)
merge 1:1 prov cohort using "$SD/exposure_pc.dta", keep(master match) nogenerate
replace E = 0 if missing(E)
gen double _d = abs(E_fastwin - E)
summarize _d
assert r(max) < 0.001
drop _d E E_fastwin
label variable E_inst    "Installed fast accesses per 100, teen average, 2010-16 window"
label variable E_any     "All fixed-broadband lines per 100, teen average, 2010-16 window"
label variable E_fastall "Fast lines per 100, teen average, all teen years 2007-2025"
label variable E_3g      "UMTS (3G) base stations per 100,000, teen average, all teen years"
label variable E_4g      "LTE (4G) base stations per 100,000, teen average, all teen years"
compress
save "$SD/exposure_alt.dta", replace
summarize E_inst E_any E_fastall E_3g E_4g if inrange(cohort, 1985, 2003)
correlate E_inst E_any E_fastall E_3g E_4g if inrange(cohort, 1985, 2003)
