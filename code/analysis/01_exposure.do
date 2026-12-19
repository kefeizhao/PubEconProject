*==============================================================================
* 01_exposure.do -- province attributes and province x cohort teen exposure
*
* Inputs (built by code/build/cnmc.do from the CNMC Telecomunicaciones Geografico
* records in data/raw/cnmc, and INE table 03003):
*   $DER/cnmc/province_market_structure_2007.csv
*       province, region, movistar_share_2007, rivals_share_2007 (= C_p),
*       cable_share_2007, population_2007
*   $DER/cnmc/province_cohort_rollout_exposure.csv
*       province, birth_year, rollout_exposure_13_18 (= E_pc: FTTH + HFC-from-2010
*       lines per 100 people averaged over ages 13-18, counting only 2010-16), W_c
*   $DER/ine/ine_padron_province_year_total.csv
*       province_cnmc (CNMC name), province_ine ("01  Araba/Alava" -> INE code 01)
* Outputs:
*   $SD/province.dta     prov (INE code), province, region, C, Cz, cable, cablez
*   $SD/exposure_pc.dta  prov x cohort (1980-2007): E (zero outside these cohorts)
*==============================================================================

import delimited using "$DER/ine/ine_padron_province_year_total.csv", varnames(1) encoding("utf-8") stringcols(_all) clear
gen int prov = real(substr(province_ine, 1, 2))
keep prov province_cnmc
duplicates drop
isid prov
rename province_cnmc province
tempfile codes
save `codes'

import delimited using "$DER/cnmc/province_market_structure_2007.csv", varnames(1) encoding("utf-8") asdouble clear
rename rivals_share_2007 C
rename cable_share_2007 cable
quietly summarize C
gen double Cz = (C - r(mean)) / r(sd)
quietly summarize cable
gen double cablez = (cable - r(mean)) / r(sd)
merge 1:1 province using `codes', assert(match) nogenerate
label variable prov     "Province (INE code 01-50)"
label variable province "Province name (CNMC spelling)"
label variable region   "Autonomous community"
label variable C        "C_p: rivals' (non-Movistar) share of fixed broadband lines, 2007"
label variable Cz       "C_p standardised across the 50 provinces (mean 0, SD 1)"
label variable cable    "Cable operators' share of fixed broadband lines, 2007"
label variable cablez   "Cable share standardised"
keep prov province region C Cz cable cablez
order prov province region C Cz cable cablez
sort prov
compress
save "$SD/province.dta", replace
display "provinces: " _N

import delimited using "$DER/cnmc/province_cohort_rollout_exposure.csv", varnames(1) encoding("utf-8") asdouble clear
rename birth_year cohort
rename rollout_exposure_13_18 E
keep province cohort E
merge m:1 province using "$SD/province.dta", keepusing(prov) assert(match) nogenerate
keep prov cohort E
label variable cohort "Birth year"
label variable E      "E_pc: teen-average fast lines per 100 people (FTTH + HFC from 2010), 2010-16 window"
isid prov cohort
sort prov cohort
compress
save "$SD/exposure_pc.dta", replace
summarize E
