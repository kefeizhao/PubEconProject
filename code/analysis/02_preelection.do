*==============================================================================
* 02_preelection.do -- the 8 CIS pre-election surveys, read from the raw ASCII
*
* Each block reads one study with -infix-. Column positions come from the SPSS
* syntax file shipped with the study (data/raw/cis/MD<study>/ES<study>, DATA LIST); the
* question meanings come from the questionnaire and codebook in the same folder.
* All raw variables get the same standard names across studies:
*   sex        1 man, 2 woman
*   age        age in years
*   ideol_raw  left-right self-placement, 1 (left) .. 10 (right); 98 DK, 99 NA
*   vote       vote intention + sympathy ("voto+simpatia"), study-specific party codes
*   edu_raw    ESTUDIOS recode (2008/2011 use the older 7-category scheme)
*   sitlab     employment status; code 6 = student
*   prov       province (INE code); ccaa region; tamuni municipality size (1-7)
*   peso_str   national weight PESO as text (comma decimal mark; implied decimals)
*   optional:  day_raw/month_raw interview date; interest_raw interest in politics;
*              fem1/fem2 ideological self-definition (code 9 = feminist);
*              internet_raw internet use; born_raw born in Spain (1 yes, 2 no);
*              birthreg_raw region of birth; birthprov_raw province of birth;
*              religion_raw religiosity; medio_raw main source of political news;
*              redes_raw social network used for political news
* Output: $SD/preelection.dta (one row per respondent)
*==============================================================================

tempfile s2750 s2915 s3117 s3141 s3242 s3263 s3411 s3584

*--- 2750: pre-election general (and Andalusian) election 2008, panel wave 1. Fieldwork 21 Jan - 4 Feb 2008
*    No interview-date variable: fieldwork midpoint 28 Jan 2008 is used.
infix ccaa 10-11 prov 12-13 tamuni 17 ///
      ideol_raw 138-139 /// P31  left-right self-placement
      sex 164 ///           P34  sex
      age 165-166 ///       P35  age
      sitlab 169 ///        P37  employment status
      vote 191-192 ///      VOTOSIM  vote intention + sympathy (general election)
      edu_raw 195 ///       ESTUDIOS (older scheme)
      str peso_str 196-200 /// PESO (3 implied decimals)
      using "$RAW/cis/MD2750/DA2750.", clear
gen long row_in_study = _n
gen int study = 2750
gen int year = 2008
gen byte fixed_month = 1
gen byte fixed_day = 28
gen byte peso_dec = 3
gen byte old_edu = 1
save `s2750'

*--- 2915: pre-election general election 2011, panel wave 1. Fieldwork 6-23 Oct 2011 (midpoint 14 Oct)
infix ccaa 10-11 prov 12-13 tamuni 17 ///
      ideol_raw 142-143 /// P25  left-right self-placement
      sex 176 ///           P30  sex
      age 177-178 ///       P31  age
      sitlab 181 ///        P33  employment status
      born_raw 188 ///      P35  born in Spain (1) or abroad (2)
      birthreg_raw 189-190 /// P35A region of birth
      str peso_str 215-220 /// PESO (4 implied decimals)
      vote 223-224 ///      VOTOSIM
      edu_raw 229 ///       ESTUDIOS (older scheme)
      using "$RAW/cis/MD2915_mod/DA2915.", clear
gen long row_in_study = _n
gen int study = 2915
gen int year = 2011
gen byte fixed_month = 10
gen byte fixed_day = 14
gen byte peso_dec = 4
gen byte old_edu = 1
save `s2915'

*--- 3117: pre-election general election 2015 (Nov 2015)
infix ccaa 10-11 prov 12-13 tamuni 17 ///
      interest_raw 32 ///   P1   interest in politics (1 a lot .. 4 none)
      ideol_raw 170-171 /// P21  left-right self-placement
      fem1 206-207 ///      P23  ideological self-definition, first mention (9 = feminist)
      fem2 208-209 ///      P23A second mention
      sex 215 ///           P27  sex
      age 216-217 ///       P28  age
      sitlab 221 ///        P30  employment status
      born_raw 223 ///      P32  born in Spain
      birthreg_raw 224-225 /// P32A region of birth
      internet_raw 228 ///  P33  uses the internet (1 yes, 2 no)
      day_raw 236-237 ///   E101 interview day
      month_raw 238-239 /// E102 interview month
      vote 257-258 ///      VOTOSIM
      edu_raw 263 ///       ESTUDIOS
      str peso_str 264-268 /// PESO (3 implied decimals)
      using "$RAW/cis/MD3117_A/DA3117.", clear
gen long row_in_study = _n
gen int study = 3117
gen int year = 2015
gen byte peso_dec = 3
save `s3117'

*--- 3141: pre-election general election 2016 (May-Jun 2016)
infix ccaa 10-11 prov 12-13 tamuni 17 ///
      interest_raw 31 ///   P1
      ideol_raw 134-135 /// P15
      fem1 168-169 ///      P17
      fem2 170-171 ///      P17A
      sex 177 ///           P21
      age 178-179 ///       P22
      sitlab 183 ///        P24
      born_raw 185 ///      P26
      birthreg_raw 186-187 /// P26A
      internet_raw 190 ///  P27
      day_raw 197-198 ///   E101
      month_raw 199-200 /// E102
      vote 222-223 ///      VOTOSIMG
      edu_raw 232 ///       ESTUDIOS
      str peso_str 233-239 /// PESO (5 implied decimals)
      using "$RAW/cis/MD3141/DA3141.", clear
gen long row_in_study = _n
gen int study = 3141
gen int year = 2016
gen byte peso_dec = 5
save `s3141'

*--- 3242: pre-election general election April 2019 (fieldwork Mar 2019)
infix ccaa 10-11 prov 12-13 tamuni 17 ///
      interest_raw 29 ///   P1
      ideol_raw 139-140 /// P19
      fem1 181-182 ///      P21
      fem2 183-184 ///      P21A
      sex 185 ///           P22
      age 186-187 ///       P23
      sitlab 191 ///        P25
      religion_raw 194 ///  P26  religiosity (1-2 Catholic)
      day_raw 201-202 ///   E101
      month_raw 203-204 /// E102
      str peso_str 214-220 /// PESO (5 implied decimals)
      vote 229-230 ///      VOTOSIMG
      edu_raw 245 ///       ESTUDIOS
      using "$RAW/cis/MD3242/DA3242.", clear
gen long row_in_study = _n
gen int study = 3242
gen int year = 2019
gen byte peso_dec = 5
save `s3242'

*--- 3263: pre-election general election November 2019 (fieldwork Oct 2019)
infix ccaa 10-11 prov 12-13 tamuni 17 ///
      interest_raw 29 ///   P1
      ideol_raw 136-137 /// P18
      fem1 192-193 ///      P21
      fem2 194-195 ///      P21A
      sex 208 ///           P23
      age 209-210 ///       P24
      sitlab 214 ///        P26
      religion_raw 217 ///  P27
      day_raw 227-228 ///   E101
      month_raw 229-230 /// E102
      vote 256-257 ///      VOTOSIMG
      edu_raw 270 ///       ESTUDIOS
      str peso_str 271-277 /// PESO (5 implied decimals)
      using "$RAW/cis/MD3263/DA3263.", clear
gen long row_in_study = _n
gen int study = 3263
gen int year = 2019
gen byte peso_dec = 5
save `s3263'

*--- 3411: pre-election general election 2023 (Jun-Jul 2023), telephone (CATI)
infix ccaa 16-17 prov 18-19 tamuni 24 ///
      sex 30 ///            SEXO
      age 31-32 ///         EDAD
      medio_raw 36-37 ///   MEDIO_1 main source of political information (4 = social networks)
      vote 173-176 ///      VOTOSIMG
      ideol_raw 177-178 /// ESCIDEOL
      edu_raw 222 ///       ESTUDIOS
      religion_raw 223 ///  RELIGION
      sitlab 226 ///        SITLAB
      born_raw 236 ///      LUGARNACIMIENTO (1 Spain, 2 abroad)
      birthprov_raw 237-238 /// PROVNACIMIENTO
      str peso_str 258-264 /// PESO (5 implied decimals)
      day_raw 454-455 ///   IA_E1_DIA interview day
      month_raw 456-457 /// IA_E1_MES interview month
      using "$RAW/cis/MD3411/DA3411.", clear
gen long row_in_study = _n
gen int study = 3411
gen int year = 2023
gen byte peso_dec = 5
save `s3411'

*--- 3584: pre-election general election 2026 (Oct 2026), telephone (CATI); advance microdata release
infix ccaa 16-17 prov 18-19 tamuni 23 ///
      sex 31 ///            SEXO
      age 32-34 ///         EDADEXACTA
      born_raw 38 ///       PAISNAC (1 Spain, 2 abroad)
      medio_raw 42 ///      MEDIO_1
      redes_raw 44-45 ///   REDES social network used for political news
      ideol_raw 161-162 /// ESCIDEOL
      religion_raw 167 ///  RELIGION
      sitlab 169 ///        SITLAB
      day_raw 313-314 ///   IA_E1_DIA
      month_raw 315-316 /// IA_E1_MES
      vote 368-371 ///      VOTOSIMG
      edu_raw 398 ///       ESTUDIOS
      str peso_str 402-409 /// PESO (5 implied decimals)
      using "$RAW/cis/MD3584/DA3584.", clear
gen long row_in_study = _n
gen int study = 3584
gen int year = 2026
gen byte peso_dec = 5
save `s3584'

*------------------------------------------------------------------ stack
use `s2750', clear
foreach s in 2915 3117 3141 3242 3263 3411 3584 {
    append using `s`s''
}
display "raw rows: " _N

*------------------------------------------------------------------ sample rules
drop if inlist(prov, 51, 52)                                   // Ceuta, Melilla: outside the 50-province exposure measure
drop if !inlist(sex, 1, 2) | missing(age) | age < 16 | age > 98
gen byte female = sex == 2
gen str4 mode = cond(inlist(study, 3411, 3584), "CATI", "F2F")
gen byte source = 1

*------------------------------------------------------------------ interview date and birth cohort
gen int month = cond(!missing(fixed_month), fixed_month, cond(!missing(month_raw), month_raw, 6))
gen int day   = cond(!missing(fixed_day), fixed_day, cond(!missing(day_raw) & day_raw <= 31, day_raw, 15))
gen long idate = mdy(month, day, year)
replace idate = mdy(month, 15, year) if missing(idate)
gen int doy = doy(idate)
gen double pr_older = 1 - doy / 365.25        // probability of being born in year - age - 1
gen int cohort_naive = year - age
gen int cohort_modal = cond(pr_older > 0.5, year - age - 1, year - age)

*------------------------------------------------------------------ outcomes
gen double ideol = ideol_raw if inrange(ideol_raw, 1, 10)
gen byte ideol_dk = inlist(ideol_raw, 98, 99)

* vote intention + sympathy, grouped into party families (codes from each study's ESTUDIO syntax labels)
local f2750 "psoe=1 pp=2 left=3 cs=18 none=97 dk=98 nc=99"
local f2915 "psoe=1 pp=2 left=3,11 cs=17 right_reg=13 none=77,96,97 dk=98 nc=99"
local f3117 "pp=1 psoe=2 left=3,6,20,43,45 cs=5 none=95,96,97 dk=98 nc=99"
local f3141 "pp=1 psoe=2 left=3,5,6,10,31 cs=4 right_reg=15,16 vox=34 none=35,95,96,97 dk=98 nc=99"
local f3242 "pp=1 psoe=2 left=3,6,10 cs=4 right_reg=14 vox=18 none=77,96,97 dk=98 nc=99"
local f3263 "pp=1 psoe=2 left=3,5,6,10,21,22,30,37,50,56,67 cs=4 right_reg=14 vox=18 none=27,77,96,97 dk=98 nc=99"
local f3411 "psoe=1 pp=2 vox=3 left=4,7,8,9,11,21,204,903,1004,1202,1203 cs=5,1603 right_reg=1501 none=13,8996,9977,9997 dk=9998 nc=9999"
local f3584 "psoe=1 pp=2,1501 vox=3 left=8,30 salf=28 none=13,8996,9977,9997 dk=9998 nc=9999"
gen str9 vote_family = "other"
foreach s in 2750 2915 3117 3141 3242 3263 3411 3584 {
    foreach pair of local f`s' {
        tokenize "`pair'", parse("=")
        quietly replace vote_family = "`1'" if study == `s' & inlist(vote, `3')
    }
}

* interest in politics (2015-19): 1 = a lot / quite a lot
gen byte interest_high = cond(inlist(interest_raw, 1, 2), 1, cond(inlist(interest_raw, 3, 4), 0, .))
* feminist self-definition (2015-19): code 9 in either mention; missing if no answer (99)
gen byte feminist = .
replace feminist = (fem1 == 9 | fem2 == 9) if inlist(study, 3117, 3141, 3242, 3263)
replace feminist = . if fem1 == 99
* internet use (2015-16)
gen byte internet = cond(internet_raw == 1, 1, cond(internet_raw == 2, 0, .))

*------------------------------------------------------------------ background
gen int edu = edu_raw
recode edu (3 = 34) (4 = 5) (5 = 6) if old_edu == 1      // older scheme -> current one (34 = secondary, stage unknown)
gen byte univ = cond(edu == 9, ., edu == 6)
gen byte student = sitlab == 6
gen byte urban = tamuni >= 5 if !missing(tamuni)
gen byte catholic = .
replace catholic = inlist(religion_raw, 1, 2) if inlist(study, 3242, 3263, 3411, 3584)
replace catholic = . if inlist(religion_raw, 8, 9)
gen byte born_spain = cond(born_raw == 1, 1, cond(born_raw == 2, 0, .))
gen byte stayer_region = .
replace stayer_region = (birthreg_raw == ccaa) if born_spain == 1 & inlist(study, 2915, 3117, 3141)
replace stayer_region = . if inlist(birthreg_raw, 0, 99) & born_spain == 1
gen byte birth_prov = birthprov_raw if born_spain == 1 & inrange(birthprov_raw, 1, 50) & study == 3411
gen byte stayer_prov = (birth_prov == prov) if !missing(birth_prov)
gen byte medio_social = (medio_raw == 4) if inlist(study, 3411, 3584)
replace medio_social = . if inlist(medio_raw, 8, 9)
gen byte redes = redes_raw

*------------------------------------------------------------------ weight (comma decimal mark; implied decimals if none)
gen str20 peso_txt = subinstr(strtrim(peso_str), ",", ".", .)
gen double weight = real(peso_txt)
replace weight = weight / 10^peso_dec if strpos(peso_txt, ".") == 0 & !missing(weight)

*------------------------------------------------------------------ exposure and instrument
do "$ST/merge_exposure.do"

*------------------------------------------------------------------ tidy
keep study source year month day mode prov ccaa female age cohort_naive cohort_modal pr_older ///
     ideol ideol_dk vote_family interest_high feminist internet univ edu student urban tamuni ///
     catholic born_spain stayer_region birth_prov stayer_prov medio_social redes weight ///
     E_modal E_naive E_prob W_modal W_naive W_prob Cz C cablez province region row_in_study
order study source year month day mode prov province region ccaa female age cohort_naive cohort_modal pr_older ///
      ideol ideol_dk vote_family
label variable study "CIS study number"
label variable source "Data source: 1 pre-election survey, 2 FID barometer"
label variable year "Interview year"
label variable month "Interview month"
label variable day "Interview day (15 if unknown; fieldwork midpoint for 2008 and 2011)"
label variable mode "Interview mode: F2F face to face, CATI telephone"
label variable ccaa "Autonomous community (CIS code)"
label variable prov "Province, INE code"
label variable female "Woman (1) / man (0)"
label variable age "Age in years"
label variable cohort_naive "Birth cohort = interview year - age"
label variable cohort_modal "Birth cohort, modal given the interview date"
label variable pr_older "P(born in year - age - 1) given the interview date"
label variable ideol "Left-right self-placement, 1 (left) to 10 (right)"
label variable ideol_dk "Left-right: don't know / no answer"
label variable vote_family "Vote intention + sympathy, party family"
label variable interest_high "High interest in politics (2015-19 surveys)"
label variable feminist "Defines self as feminist (2015-19 surveys)"
label variable internet "Uses the internet (2015-16 surveys)"
label variable univ "University degree"
label variable edu "Education, harmonised ESTUDIOS code (34 = secondary, stage unknown)"
label variable student "Student"
label variable urban "Municipality over 100,000"
label variable tamuni "Municipality size (1-7)"
label variable catholic "Catholic (2019-26 surveys)"
label variable born_spain "Born in Spain (where asked)"
label variable stayer_region "Lives in region of birth (2011, 2015, 2016)"
label variable birth_prov "Province of birth (2023)"
label variable stayer_prov "Lives in province of birth (2023)"
label variable medio_social "Social networks are main political news source (2023-26)"
label variable redes "Social network used for political news (2026, raw code)"
label variable weight "National weight PESO"
label variable row_in_study "Row number in the study's raw file"
sort study row_in_study
compress
save "$SD/preelection.dta", replace
tab study
