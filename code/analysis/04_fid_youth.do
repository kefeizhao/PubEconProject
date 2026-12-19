*==============================================================================
* 04_fid_youth.do -- FID extract FID4543: CIS youth surveys ("Sondeos sobre la juventud")
*   25 surveys, Mar 2002 - Nov 2009, ages 15-29, 36,587 interviews. All before the
*   2010-16 fast-broadband rollout, so they measure the later-exposed cohorts
*   before exposure (an anticipation placebo) and extend the gap series back.
*
*   pos  FID name   FID code   content                                              new name
*    1   ESTUDIO    --         CIS study number                                      study
*    2   ANOMES     --         year and month (yyyymm)                               yyyymm
*    3   ANO        --         year                                                  year
*    4   MES        --         month                                                 month
*    5   NUMENTR    --         unique respondent number                              resp_id
*    6   A_1        A.1        autonomous community (1-17)                           ccaa
*    7   A_2        A.2        municipality size 1-7                                 tamuni
*    8   A_3        A.3        sex (1 man, 2 woman)                                  sex_raw
*    9   A_4        A.4        age (15-34; 99 NA)                                    age_raw
*   10   A_5        A.5        province, INE code (1-50)                             prov_raw
*   11   A_8_1      A.8.1      nationality, version I (1 Spanish; 2-86 foreign), Jan 2006 - Feb 2008   nat_v1_raw
*   12   A_8_2      A.8.2      nationality, version II (1 Spanish, 2 Spanish+other, 3 other), Sep 2008 - Nov 2009   nat_v2_raw
*   13   A_8_3      A.8.3      foreign nationality (version II follow-up)            nat_foreign_raw
*   14   C_1_1      C.1.1      left-right 1-10, version I (98 DK, 99 NA), Mar 2002 - Sep 2008     ideol_v1_raw
*   15   C_1_2      C.1.2      left-right 1-10, version II (97 none, 98 DK, 99 NA), Oct-Nov 2009  ideol_v2_raw
*   16   C_2_3_1    C.2.3.1    education, version I (14 categories), Oct 2002 - Oct 2004          edu_v1_raw
*   17   C_2_3_2    C.2.3.2    education, version II (11 categories), Dec 2004 - Nov 2009         edu_v2_raw
* Output: $SD/youth.dta and $SO/variables_youth.dta
*==============================================================================

use "$RAW/cis/FID4543.dta", clear
quietly ds
local orig `r(varlist)'
local expect "ESTUDIO . . MES NUMENTR A_1 A_2 A_3 A_4 A_5 A_8_1 A_8_2 A_8_3 C_1_1 C_1_2 C_2_3_1 C_2_3_2"
assert `: word count `orig'' == 17
forvalues i = 1/17 {
    local e : word `i' of `expect'
    local o : word `i' of `orig'
    if "`e'" != "." assert "`o'" == "`e'"
}
rename (*) (study yyyymm year month resp_id ccaa tamuni sex_raw age_raw prov_raw nat_v1_raw nat_v2_raw ///
            nat_foreign_raw ideol_v1_raw ideol_v2_raw edu_v1_raw edu_v2_raw)
assert yyyymm == year * 100 + month

tempname C
postfile `C' str24 name str120 label str10 fid_code double nonmissing first last using "$SO/variables_youth.dta", replace
local codes "study:-- yyyymm:-- year:-- month:-- resp_id:-- ccaa:A.1 tamuni:A.2 sex_raw:A.3 age_raw:A.4 prov_raw:A.5 nat_v1_raw:A.8.1 nat_v2_raw:A.8.2 nat_foreign_raw:A.8.3 ideol_v1_raw:C.1.1 ideol_v2_raw:C.1.2 edu_v1_raw:C.2.3.1 edu_v2_raw:C.2.3.2"
foreach pair of local codes {
    tokenize "`pair'", parse(":")
    quietly summarize yyyymm if !missing(`1')
    local lab : variable label `1'
    local lab = ustrfrom(`"`lab'"', "latin1", 1)          // FID labels are Latin-1: convert to UTF-8
    post `C' ("`1'") (`"`lab'"') ("`3'") (r(N)) (r(min)) (r(max))
}
postclose `C'

drop if missing(prov_raw) | inlist(prov_raw, 51, 52)
drop if !inlist(sex_raw, 1, 2)
gen int prov = prov_raw
gen byte female = sex_raw == 2
gen int age = age_raw if inrange(age_raw, 15, 34)
drop if missing(age)
gen byte source = 3
gen str4 mode = "F2F"
gen int day = 15
gen long idate = mdy(month, day, year)
gen int doy = doy(idate)
gen double pr_older = 1 - doy / 365.25
gen int cohort_naive = year - age
gen int cohort_modal = cond(pr_older > 0.5, year - age - 1, year - age)
* left-right: version I until Sep 2008, version II (adds 97 "none") in Oct-Nov 2009
gen double ideol = ideol_v1_raw if inrange(ideol_v1_raw, 1, 10)
replace ideol = ideol_v2_raw if missing(ideol) & inrange(ideol_v2_raw, 1, 10)
gen byte ideol_dk = inlist(ideol_v1_raw, 98, 99) | inlist(ideol_v2_raw, 97, 98, 99) if !missing(ideol_v1_raw) | !missing(ideol_v2_raw)
* university education: version I codes 7-13 (technical/short-cycle degrees to postgraduate); version II codes 7-11
gen byte univ = .
replace univ = inrange(edu_v1_raw, 7, 13) if inrange(edu_v1_raw, 1, 14)
replace univ = inrange(edu_v2_raw, 7, 11) if inrange(edu_v2_raw, 1, 11)
* Spanish nationality: version I code 1; version II codes 1-2
gen byte spanish = .
replace spanish = nat_v1_raw == 1 if inrange(nat_v1_raw, 1, 86)
replace spanish = inlist(nat_v2_raw, 1, 2) if inlist(nat_v2_raw, 1, 2, 3)
gen byte urban = tamuni >= 5 if !missing(tamuni)
gen double weight = 1

do "$ST/merge_exposure.do"

label variable study "CIS study number (youth survey)"
label variable yyyymm "Survey year and month (yyyymm)"
label variable prov "Province, INE code (FID A.5)"
label variable female "Woman (FID A.3 = 2)"
label variable age "Age in years (FID A.4)"
label variable source "Data source: 3 FID youth survey"
label variable ideol "Left-right self-placement 1-10 (FID C.1.1 to Sep 2008, C.1.2 in 2009)"
label variable ideol_dk "Left-right: none / don't know / no answer"
label variable univ "University education (FID C.2.3.1 codes 7-13 or C.2.3.2 codes 7-11)"
label variable spanish "Spanish nationality (FID A.8.1 = 1 or A.8.2 = 1, 2)"
label variable cohort_modal "Birth cohort, modal given a mid-month interview"
label variable W_modal "Future teen years in 2010-16 (exposure had not yet happened at interview)"
label variable year "Survey year"
label variable month "Survey month"
label variable resp_id "FID unique respondent number"
label variable ccaa "Autonomous community (FID A.1)"
label variable tamuni "Municipality size 1-7 (FID A.2)"
label variable mode "Interview mode (all face to face)"
label variable day "Interview day (not in the extract; 15 assumed)"
label variable pr_older "P(born in year - age - 1), mid-month interview"
label variable cohort_naive "Birth cohort = year - age"
label variable urban "Municipality over 100,000 (FID A.2 >= 5)"
label variable weight "Weight (set to 1)"
* raw FID variables kept for reference (English labels; the FID wording is in $SO/variables_youth.dta)
label variable sex_raw "FID A.3 sex as delivered (1 man, 2 woman)"
label variable age_raw "FID A.4 age as delivered"
label variable prov_raw "FID A.5 province as delivered (INE code)"
label variable nat_v1_raw "FID A.8.1 nationality, version I, as delivered"
label variable nat_v2_raw "FID A.8.2 nationality, version II, as delivered"
label variable nat_foreign_raw "FID A.8.3 foreign nationality, as delivered"
label variable ideol_v1_raw "FID C.1.1 left-right scale, version I (to Sep 2008; 98 don't know, 99 no answer)"
label variable ideol_v2_raw "FID C.1.2 left-right scale, version II (2009; 97 none, 98 don't know, 99 no answer)"
label variable edu_v1_raw "FID C.2.3.1 education, version I, as delivered"
label variable edu_v2_raw "FID C.2.3.2 education, version II, as delivered"
drop sex_raw age_raw prov_raw idate doy
order study source yyyymm year month prov province region female age cohort_modal ideol ideol_dk
compress
save "$SD/youth.dta", replace
display "youth analysis rows: " _N
tab year
