*==============================================================================
* 06_audit.do -- independent checks of the data built in steps 01-05
*
* Each check re-derives a variable from its source, or tests a mapping against
* information the build did not use. Nothing here changes the data.
*   A. FID barometer codes (sex, age, province, left-right) from the FID labels
*   B. Province mapping: CNMC region of each INE province code vs the CIS / FID
*      autonomous-community code of the same respondents (not used in the build)
*   C. Survey-level sanity: N, share of women, age range, left-right answers
*   D. Birth cohort, W_c and E_pc re-derived from the province x year series
*   E. C_p re-derived from the 2007 market shares; D and Z re-derived
* Output: $SO/audit_checks.csv (one row per check: name, value, expected, pass)
*==============================================================================
tempname A
postfile `A' str90 check double value str40 expected byte pass using "$SO/audit_checks.dta", replace

*------------------------------------------------------------------ A. FID codes
use "$RAW/cis/FID$BAR.dta", clear
if "$BAR" == "4553" {
    rename (*) (study yyyymm year month resp_id sex_raw age_raw prov_raw muni_raw nat_raw ///
                ideol_raw t1 t2 t3 t4 t5 t6 t7 t8 edu5 edu_d h1)
    gen int ccaa = .                                  // A.1 is not in FID4553
}
else {
    rename (*) (study yyyymm year month resp_id ccaa tamuni sex_raw age_raw prov_raw nat_raw nat_acq_raw ///
                birth_country_raw ideol_raw t1 t2 t3 t4 t5 t6 t7 t8 edu5 edu_d h1)
}
foreach v in sex_raw prov_raw ideol_raw ccaa {
    local lab : value label `v'
    if "`lab'" != "" label list `lab'
}
quietly count if !inlist(sex_raw, 1, 2, 9, .)
post `A' ("FID A.3 sex: codes other than 1, 2, 9") (r(N)) ("0") (r(N) == 0)
quietly count if !missing(ideol_raw) & !inrange(ideol_raw, 1, 10) & !inlist(ideol_raw, 98, 99)
post `A' ("FID C.3.1 left-right: codes other than 1-10, 98, 99") (r(N)) ("0") (r(N) == 0)
quietly count if !missing(prov_raw) & !inrange(prov_raw, 1, 52)
post `A' ("FID A.5 province: codes outside 1-52") (r(N)) ("0") (r(N) == 0)
quietly summarize sex_raw if inlist(sex_raw, 1, 2)
post `A' ("FID: share coded 2 (woman) among 1/2") (r(mean) - 1) ("about 0.51") (inrange(r(mean) - 1, 0.48, 0.54))

*------------------------------------------------------------------ B. province mapping
use "$SD/analysis.dta", clear
* every INE province code must sit in one CIS/FID autonomous community
bysort prov ccaa: gen byte _first = _n == 1 & !missing(ccaa)
by prov: egen _nccaa = total(_first)
drop _first
quietly count if _nccaa > 1 & !missing(_nccaa)
post `A' ("respondents whose province has more than one CIS region code") (r(N)) ("0") (r(N) == 0)
drop _nccaa
* the CNMC region name attached to the province must match the CIS region code
gen str40 cis_region = ""
local names `" "Andalucía" "Aragón" "Asturias" "Balears" "Canarias" "Cantabria" "Castilla - La Mancha" "Castilla y León" "Catalu" "Valenciana" "Extremadura" "Galicia" "Madrid" "Murcia" "Navarra" "País Vasco" "Rioja" "'
forvalues k = 1/17 {
    local nm : word `k' of `names'
    quietly replace cis_region = "`nm'" if ccaa == `k'
}
gen byte _match = strpos(region, cis_region) > 0 if cis_region != ""
quietly count if _match == 0
post `A' ("respondents whose CNMC region does not match the CIS region code") (r(N)) ("0") (r(N) == 0)
preserve
contract prov province region ccaa
list prov province region ccaa, noobs sep(0) abbreviate(10)
restore
drop cis_region _match

*------------------------------------------------------------------ C. survey-level sanity
preserve
gen byte has_ideol = !missing(ideol)
collapse (count) n = age (mean) women = female (min) age_min = age (max) age_max = age ///
         (mean) answered = has_ideol (mean) ideol_mean = ideol (min) ideol_min = ideol (max) ideol_max = ideol, by(source study)
list if source == 1, noobs sep(0) abbreviate(10)
quietly count if !inrange(women, 0.45, 0.56)
post `A' ("surveys with a share of women outside 0.45-0.56") (r(N)) ("0") (r(N) == 0)
quietly count if (ideol_min < 1 | ideol_max > 10) & !missing(ideol_min)
post `A' ("surveys with left-right outside 1-10") (r(N)) ("0") (r(N) == 0)
quietly count if answered < 0.6 & study != 2997
post `A' ("surveys (not 2997) where under 60% answer left-right") (r(N)) ("0") (r(N) == 0)
quietly summarize women if source == 2
post `A' ("barometers: lowest share of women") (r(min)) ("> 0.45") (r(min) > 0.45)
quietly summarize ideol_mean if source == 2
post `A' ("barometers: range of mean left-right, low") (r(min)) ("4-5") (inrange(r(min), 4, 5))
post `A' ("barometers: range of mean left-right, high") (r(max)) ("4-5.5") (inrange(r(max), 4, 5.5))
restore

*------------------------------------------------------------------ D. cohort, W_c, E_pc
quietly count if !inlist(cohort_modal, year - age, year - age - 1)
post `A' ("cohort_modal not equal to year-age or year-age-1") (r(N)) ("0") (r(N) == 0)
gen byte _W = 0
forvalues a = 13/18 {
    quietly replace _W = _W + inrange(cohort_modal + `a', 2010, 2016)
}
quietly count if _W != W_modal
post `A' ("W_c differs from the count of teen years in 2010-16") (r(N)) ("0") (r(N) == 0)
drop _W
quietly count if W_modal == 0 & E_modal != 0
post `A' ("E_pc nonzero for cohorts with W_c = 0") (r(N)) ("0") (r(N) == 0)
quietly count if W_modal > 0 & E_modal <= 0 & !(prov == 44 & cohort_modal == 1992)
post `A' ("E_pc zero with W_c > 0 (Teruel 1992 excepted: 0.0005 rounds to 0)") (r(N)) ("0") (r(N) == 0)

* re-derive E_pc from the province x year series of fast lines per 100 people
preserve
import delimited using "$DER/cnmc/province_year_highspeed.csv", varnames(1) encoding("utf-8") asdouble clear
merge m:1 province using "$SD/province.dta", keepusing(prov) assert(match) nogenerate
keep prov year highspeed_lines_per100
tempfile H
save `H'
clear
set obs 50
gen int prov = _n
expand 28
bysort prov: gen int cohort = 1979 + _n
gen double E_check = 0
forvalues a = 13/18 {
    gen int year = cohort + `a'
    quietly merge m:1 prov year using `H', keep(master match) nogenerate
    quietly replace E_check = E_check + highspeed_lines_per100 / 6 if inrange(year, 2010, 2016)
    drop year highspeed_lines_per100
}
merge 1:1 prov cohort using "$SD/exposure_pc.dta", nogenerate
gen double _d = abs(E_check - E)
quietly summarize _d
post `A' ("E_pc: max |stored - re-derived| over 50 x 28 cells (stored to 3 decimals)") (r(max)) ("<= 5e-4") (r(max) <= 5.0001e-4)
quietly summarize E if inrange(cohort, 1995, 2000)
post `A' ("E_pc, cohorts 1995-2000: mean fast lines per 100") (r(mean)) ("info") (1)
restore
* the E_pc attached to each respondent equals the stored cell
preserve
keep prov cohort_modal E_modal W_modal
rename cohort_modal cohort
merge m:1 prov cohort using "$SD/exposure_pc.dta", keep(master match)
gen double _d = abs(E_modal - cond(_merge == 3, E, 0))
quietly summarize _d
post `A' ("respondent E_modal vs stored E_pc: max difference") (r(max)) ("0") (r(max) < 1e-9)
restore

*------------------------------------------------------------------ E. C_p, D, Z
preserve
import delimited using "$DER/cnmc/province_market_structure_2007.csv", varnames(1) encoding("utf-8") asdouble clear
gen double _d = abs((1 - movistar_share_2007) - rivals_share_2007)
quietly summarize _d
post `A' ("C_p = 1 - Movistar share: max difference") (r(max)) ("< 1e-3") (r(max) < 1e-3)
quietly correlate rivals_share_2007 cable_share_2007
post `A' ("corr(C_p, cable share 2007) across 50 provinces") (r(rho)) ("info") (1)
use "$SD/province.dta", clear
quietly summarize Cz
post `A' ("Cz: mean") (r(mean)) ("0") (abs(r(mean)) < 1e-9)
post `A' ("Cz: SD") (r(sd)) ("1") (abs(r(sd) - 1) < 1e-9)
quietly count
post `A' ("provinces") (r(N)) ("50") (r(N) == 50)
restore
gen double _dD = abs(D_modal - female * E_modal)
gen double _dZ = abs(Z_modal - female * Cz * W_modal)
quietly summarize _dD
post `A' ("D = Female x E: max difference") (r(max)) ("0") (r(max) < 1e-12)
quietly summarize _dZ
post `A' ("Z = Female x C_p x W: max difference") (r(max)) ("0") (r(max) < 1e-12)
quietly count if missing(Cz) | missing(prov)
post `A' ("respondents without C_p or province") (r(N)) ("0") (r(N) == 0)

*------------------------------------------------------------------ sample sizes by age window (information)
forvalues hi = 24/30 {
    quietly count if inlist(source, 1, 2) & inrange(age, 19, `hi') & !missing(ideol)
    post `A' ("pooled respondents with left-right, ages 19-`hi'") (r(N)) ("info") (1)
}

postclose `A'
use "$SO/audit_checks.dta", clear
export delimited using "$SO/audit_checks.csv", replace
list, noobs sep(0) abbreviate(40)
quietly count if pass == 0
display as result "checks failed: " r(N)
