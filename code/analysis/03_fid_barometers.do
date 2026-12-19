*==============================================================================
* 03_fid_barometers.do -- FID extract FID4542: CIS monthly barometers
*   185 barometers, Jan 2009 - Oct 2026, 565,226 interviews (FID collection
*   "FID_BAROMETRO MENSUAL"). Delivered as Stata .dta.
*   Kept: 184 barometers, 557,589 interviews. Dropped: study 3567 (Jun 2026, delivered
*   without age), 1,252 interviews without province (studies 2788, 2794), 2,349 in
*   Ceuta and Melilla (outside the exposure measure). Study 2997 (Sep 2013) did not ask left-right,
*   so 183 barometers carry the outcome.
*
* Every variable in the extract, with its FID catalogue code and the name used here:
*   pos  FID name   FID code   content                                          new name
*    1   ESTUDIO    --         CIS study number                                  study
*    2   ANOMES     --         year and month of the study (yyyymm)              yyyymm
*    3   ANO        --         year of the study                                 year
*    4   MES        --         month of the study                                month
*    5   NUMENTR    --         unique respondent number                          resp_id
*    6   A_1        A.1        autonomous community (1-19)                       ccaa
*    7   A_2        A.2        municipality size (1 <=2,000 ... 7 >1,000,000)    tamuni
*    8   A_3        A.3        sex (1 man, 2 woman, 9 NA)                        sex_raw
*    9   A_4        A.4        age (18-98; 99 NA)                                age_raw
*   10   A_5        A.5        province, INE code (1-52)                         prov_raw
*   11   A_9_1      A.9.1      nationality (1 Spanish, 2 Spanish+other, 3 other)  nat_raw
*   12   A_9_3      A.9.3      Spanish nationality since birth (1) / acquired (2); 0 not applicable   nat_acq_raw
*   13   A_9_6      A.9.6      country of birth (1 Spain, 2 other), May 2024 on   birth_country_raw
*   14   C_3_1      C.3.1      left-right self-placement 1-10; 98 DK, 99 NA      ideol_raw
*   15-22 C_3_2_x   C.3.2.x    turnout recall, general elections 2008-2023       turnout_ge2008 ... turnout_ge2023
*   23   E_2_1_2    E.2.1      education, 6 groups (100 none ... 500 university)  edu_fid5
*   24   E_2_1      E.2.1      education, detailed (101-999)                      edu_fid_detail
*   25   H_1        H.1        national weight (from 2021) -- stored ROUNDED to integers in the
*                              extract (25% zeros), so it cannot be used; weight is set to 1
* (the FID file stores "ANOMES"/"ANO" with the letter N-tilde; they are renamed by position)
* Output: $SD/barometers.dta and $SO/variables_barometers.csv (coverage of each variable)
*==============================================================================

* FID4553 (global BAR = 4553): the same collection extended back to Jan 2000. 283 barometers,
*   808,717 interviews, 22 variables. It has no A_1, A_2, A_9_3, A_9_6 (none enters an
*   estimate: they are set to missing below) and adds A_6 (municipality code, kept as muni_raw).
*   For the 185 barometers of 2009-26 it is identical to FID4542 on every shared variable.
if "$BAR" == "4553" {
    use "$RAW/cis/FID4553.dta", clear
    quietly ds
    local orig `r(varlist)'
    local expect "ESTUDIO . . MES NUMENTR A_3 A_4 A_5 A_6 A_9_1 C_3_1 C_3_2_1 C_3_2_2 C_3_2_3 C_3_2_4 C_3_2_5 C_3_2_6_1 C_3_2_6_2 C_3_2_7 E_2_1_2 E_2_1 H_1"
    assert `: word count `orig'' == 22
    forvalues i = 1/22 {
        local e : word `i' of `expect'
        local o : word `i' of `orig'
        if "`e'" != "." assert "`o'" == "`e'"
    }
    rename (*) (study yyyymm year month resp_id sex_raw age_raw prov_raw muni_raw nat_raw ///
                ideol_raw turnout_ge2008 turnout_ge2011 turnout_ge2015 turnout_ge2016 ///
                turnout_ge2019apr turnout_ge2019nov_v1 turnout_ge2019nov_v2 turnout_ge2023 edu_fid5 ///
                edu_fid_detail weight_h1_int)
    foreach v in ccaa tamuni nat_acq_raw birth_country_raw {
        gen int `v' = .                                          // not in FID4553
    }
    label variable ccaa "Autonomous community (FID A.1; not in FID4553)"
    label variable tamuni "Municipality size (FID A.2; not in FID4553)"
    label variable nat_acq_raw "FID A.9.3 (not in FID4553)"
    label variable birth_country_raw "FID A.9.6 (not in FID4553)"
}
else {
    use "$RAW/cis/FID4542.dta", clear
    quietly ds
    local orig `r(varlist)'
    local expect "ESTUDIO . . MES NUMENTR A_1 A_2 A_3 A_4 A_5 A_9_1 A_9_3 A_9_6 C_3_1 C_3_2_1 C_3_2_2 C_3_2_3 C_3_2_4 C_3_2_5 C_3_2_6_1 C_3_2_6_2 C_3_2_7 E_2_1_2 E_2_1 H_1"
    assert `: word count `orig'' == 25
    forvalues i = 1/25 {
        local e : word `i' of `expect'
        local o : word `i' of `orig'
        if "`e'" != "." assert "`o'" == "`e'"
    }
    rename (*) (study yyyymm year month resp_id ccaa tamuni sex_raw age_raw prov_raw nat_raw nat_acq_raw ///
                birth_country_raw ideol_raw turnout_ge2008 turnout_ge2011 turnout_ge2015 turnout_ge2016 ///
                turnout_ge2019apr turnout_ge2019nov_v1 turnout_ge2019nov_v2 turnout_ge2023 edu_fid5 ///
                edu_fid_detail weight_h1_int)
}
assert yyyymm == year * 100 + month
display "interviews: " _N "   barometers: "
quietly tab study
display r(r)

*------------------------------------------------------------------ variable coverage (before any sample rule)
tempname C
postfile `C' str24 name str120 label str10 fid_code double nonmissing first last using "$SO/variables_barometers.dta", replace
local codes "study:-- yyyymm:-- year:-- month:-- resp_id:-- ccaa:A.1 tamuni:A.2 sex_raw:A.3 age_raw:A.4 prov_raw:A.5 nat_raw:A.9.1 nat_acq_raw:A.9.3 birth_country_raw:A.9.6 ideol_raw:C.3.1 turnout_ge2008:C.3.2.1 turnout_ge2011:C.3.2.2 turnout_ge2015:C.3.2.3 turnout_ge2016:C.3.2.4 turnout_ge2019apr:C.3.2.5 turnout_ge2019nov_v1:C.3.2.6.1 turnout_ge2019nov_v2:C.3.2.6.2 turnout_ge2023:C.3.2.7 edu_fid5:E.2.1(groups) edu_fid_detail:E.2.1 weight_h1_int:H.1"
foreach pair of local codes {
    tokenize "`pair'", parse(":")
    quietly summarize yyyymm if !missing(`1')
    local lab : variable label `1'
    local lab = ustrfrom(`"`lab'"', "latin1", 1)          // FID labels are Latin-1: convert to UTF-8
    post `C' ("`1'") (`"`lab'"') ("`3'") (r(N)) (r(min)) (r(max))
}
if "$BAR" == "4553" {
    quietly summarize yyyymm if !missing(muni_raw)
    post `C' ("muni_raw") ("Municipio (FID4553 only)") ("A.6") (r(N)) (r(min)) (r(max))
}
postclose `C'

*------------------------------------------------------------------ harmonised variables
drop if missing(prov_raw) | inlist(prov_raw, 51, 52)           // Ceuta, Melilla: outside the 50-province exposure measure
drop if !inlist(sex_raw, 1, 2)
gen int prov = prov_raw
gen byte female = sex_raw == 2
gen int age = age_raw if inrange(age_raw, 18, 98)
drop if missing(age)
gen byte source = 2
gen str4 mode = cond(yyyymm >= 202004, "CATI", "F2F")           // CIS switched to telephone interviews in April 2020
gen int day = 15                                                 // day not in the extract: mid-month
gen long idate = mdy(month, day, year)
gen int doy = doy(idate)
gen double pr_older = 1 - doy / 365.25
gen int cohort_naive = year - age
gen int cohort_modal = cond(pr_older > 0.5, year - age - 1, year - age)
gen double ideol = ideol_raw if inrange(ideol_raw, 1, 10)
gen byte ideol_dk = inlist(ideol_raw, 98, 99) if !missing(ideol_raw)   // missing where the question was not asked (Sep 2013)
gen int edu5 = edu_fid5 if inrange(edu_fid5, 100, 600)
gen byte univ = edu_fid5 == 500 if inrange(edu_fid5, 100, 600)
gen byte spanish = inlist(nat_raw, 1, 2) if inlist(nat_raw, 1, 2, 3)
gen byte nat_since_birth = nat_acq_raw == 1 if inlist(nat_acq_raw, 1, 2)
gen byte born_spain = birth_country_raw == 1 if inlist(birth_country_raw, 1, 2)
gen byte urban = tamuni >= 5 if !missing(tamuni)
gen double weight = 1

do "$ST/merge_exposure.do"

label variable study "CIS study number (barometer)"
label variable yyyymm "Barometer year and month (yyyymm)"
label variable year "Barometer year"
label variable month "Barometer month"
label variable resp_id "FID unique respondent number"
label variable ccaa "Autonomous community (FID A.1)"
label variable tamuni "Municipality size 1-7 (FID A.2)"
label variable prov "Province, INE code (FID A.5)"
label variable female "Woman (FID A.3 = 2)"
label variable age "Age in years (FID A.4)"
label variable source "Data source: 1 pre-election survey, 2 FID barometer"
label variable mode "Interview mode: F2F until Mar 2020, CATI from Apr 2020"
label variable day "Interview day (not in the extract; 15 assumed)"
label variable pr_older "P(born in year - age - 1), mid-month interview"
label variable cohort_naive "Birth cohort = year - age"
label variable cohort_modal "Birth cohort, modal given a mid-month interview"
label variable ideol "Left-right self-placement 1-10 (FID C.3.1)"
label variable ideol_dk "Left-right: don't know / no answer (FID C.3.1 = 98, 99)"
label variable edu5 "Education group (FID E.2.1, 100 none ... 500 university, 600 other)"
label variable univ "University education (FID E.2.1 = 500)"
label variable spanish "Spanish nationality (FID A.9.1 = 1 or 2)"
label variable nat_since_birth "Spanish since birth (FID A.9.3 = 1), Apr 2009 on"
label variable born_spain "Born in Spain (FID A.9.6 = 1), May 2024 on"
label variable urban "Municipality over 100,000 (FID A.2 >= 5)"
label variable weight "Weight (set to 1: FID H.1 is rounded to integers)"
label variable weight_h1_int "FID H.1 national weight as delivered (rounded to integers; not used)"
label variable turnout_ge2008 "Turnout recall, general election 2008 (FID C.3.2.1; not used)"
label variable turnout_ge2011 "Turnout recall, general election 2011 (FID C.3.2.2; not used)"
label variable turnout_ge2015 "Turnout recall, general election 2015 (FID C.3.2.3; not used)"
label variable turnout_ge2016 "Turnout recall, general election 2016 (FID C.3.2.4; not used)"
label variable turnout_ge2019apr "Turnout recall, general election Apr 2019 (FID C.3.2.5; not used)"
label variable turnout_ge2019nov_v1 "Turnout recall, general election Nov 2019, version I (FID C.3.2.6.1; not used)"
label variable turnout_ge2019nov_v2 "Turnout recall, general election Nov 2019, version II (FID C.3.2.6.2; not used)"
label variable turnout_ge2023 "Turnout recall, general election 2023 (FID C.3.2.7; not used)"
* raw FID variables kept for reference (English labels; the FID wording is in $SO/variables_barometers.dta)
label variable sex_raw "FID A.3 sex as delivered (1 man, 2 woman)"
label variable age_raw "FID A.4 age as delivered"
label variable prov_raw "FID A.5 province as delivered (INE code)"
label variable nat_raw "FID A.9.1 nationality as delivered"
label variable nat_acq_raw "FID A.9.3 when Spanish nationality was acquired, as delivered (Apr 2009 on)"
label variable birth_country_raw "FID A.9.6 country of birth, as delivered (May 2024 on)"
capture label variable muni_raw "FID A.6 municipality code as delivered (FID4553 only; not used)"
label variable ideol_raw "FID C.3.1 left-right scale as delivered (1-10; 98 don't know, 99 no answer)"
label variable edu_fid5 "FID E.2.1 education, grouped codes as delivered (100-600)"
label variable edu_fid_detail "FID E.2.1 education, detailed codes as delivered"
drop sex_raw age_raw prov_raw idate doy
order study source yyyymm year month day mode prov province region ccaa female age cohort_naive cohort_modal pr_older ideol ideol_dk
sort study resp_id
compress
save "$SD/barometers.dta", replace
display "barometer analysis rows: " _N
tab year
