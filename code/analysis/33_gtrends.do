*==============================================================================
* 33_gtrends.do -- T2c: Google Trends by autonomous community (descriptive)
*
* Question. Did search interest in gender-political terms rise around the end of 2018, when
* the young women-minus-men gap in left-right placement widened (steps 13 and 23), and did it
* grow more in the communities where the young gap widened more? Search interest measures
* demand for this content and cannot separate demand from supply. Descriptive: nothing here
* changes the verdict of another step.
*
* Data. Manual exports from trends.google.com, one CSV per query in data/raw/gtrends/, named
*   time_series_ES-XX_<from>_<exported>.csv (XX: region code), monthly, 2010-2026. Other files
*   in the folder are skipped. Google scales each query so that its highest month over all its
*   terms is 100, so levels are not comparable across regions or queries. Only scale-free
*   statistics are used: ratios within one series, and months.
*   "<1" is read as 0.5. Ceuta and Melilla are dropped (not among the barometers' 50 provinces).
*   Months used: Jan 2010 - Nov 2026 (December 2026, the export month, is partial).
*   When several files hold the same region and term (first export, re-export), the series
*   comes from the file in which that term's highest month is highest (best resolution); ties
*   go to the later file.
* Usable series (a resolution rule on the search data only): in Jan 2015 - Dec 2024 at most
*   10% of months are zero (Google reports months below its privacy threshold as 0), and the
*   highest month is at least 20 (one index point is then at most 5% of the peak). A term is
*   analysed if at least 12 of the 17 communities have a usable series (11 in step 33b).
*   The exports contain whole numbers only and no "<1", so a 0 is either a month below
*   Google's privacy threshold or a month below 0.5% of the query's highest month. With Vox
*   in the same query the second case is common, so feminismo is also exported without Vox.
*   Without Vox in the query feminismo still has more than 10% zero months in six communities
*   (Asturias, Baleares, Cantabria, Extremadura, Navarra, La Rioja), so it is usable in 11 of 17
*   and is not analysed here: Part B does not run (step 33b runs it with 11). These zeros are
*   Google's privacy threshold, so another export of the same term cannot remove them.
*
* Part A, timing (every analysed term). For each usable series: centred 2x12 moving average MA
*   (weight 1/24 on t-6 and t+6, 1/12 on t-5 ... t+5); pre = mean of the monthly index in
*   Jan 2015 - Dec 2017; top = highest MA in Jan 2015 - Dec 2024; half-rise month = first month
*   from Jan 2015 with MA >= pre + 0.5 x (top - pre). For a lasting step at month T the centred
*   MA reaches half the step at T; for a one-month spike it can cross up to six months earlier.
*   Also reported: the month of the highest raw value in 2015-2024.
*   Rule A: a term "rose around the end of 2018" if its half-rise month falls in Jul 2018 -
*   Jun 2019 in at least two-thirds of its usable communities; otherwise "not concentrated
*   there". The median month is reported (the lower middle one when the number is even).
*   Order (communities usable for both feminismo and Vox, at least 12 of them): d = half-rise
*   month of feminismo minus that of Vox. "Feminismo first" if the median d < 0 and d < 0 in at
*   least two-thirds of them; "Vox first" if the median d > 0 and d > 0 in at least two-thirds;
*   otherwise "no clear order".
*
* Part B, regional link (feminismo; violencia de genero as a second term).
*   Windows (w1 and w3 as in step 23): pre Jan 2016 - Feb 2018; w1 Dec 2018 - Mar 2020;
*   w3 Jan 2024 - Oct 2026.
*   Search growth in community r: g_w = ln(mean index in w / mean index in pre).
*   Young gap: barometers (FID$BAR), ages 19-30, left-right answered, unweighted (the barometers
*   carry no weights); gap = mean of women - mean of men, pooled over the barometers of the
*   window; province -> community as in step 32. V = s_f^2/n_f + s_m^2/n_m;
*   D_w = gap_w - gap_pre; Var(D_w) = V_w + V_pre.
*   Main pair: feminismo g_1 with D_1. Other pairs, reported only: feminismo g_3 with D_3;
*   violencia de genero with D_1 and with D_3. D_3 also carries the switch from face-to-face to
*   telephone interviews in April 2020 (common to every community).
*   Statistic: Spearman rho over the communities usable for the term; two-sided permutation p
*   from 10,000 random permutations of D across communities (seed 20261205),
*   p = (1 + #{|rho*| >= |rho|}) / 10,001. The slope of D on g by WLS (weights 1/Var(D)),
*   robust SE, is reported and not used in the reading.
*   Reliability of D across communities: 1 - mean of Var(D_r) / variance of D_r across r.
*   Rule B (main pair), in this order: "link" (more growth in feminismo searches, larger
*   widening: D more negative) if rho < 0 with p < 0.05; "opposite" if rho > 0 with p < 0.05;
*   "uninformative" if reliability < 0.2 (most of the spread in D is sampling noise);
*   otherwise "no link detected".
*   Vox is not used in Part B: before 2018 searches for "vox" are mostly not about the party
*   (founded Dec 2013; also a common word and a brand name), so its pre-window mean is no
*   baseline for interest in the party.
* Part C, figure: by half-year, the young gap (19-30, all communities pooled) and, for each
*   analysed term, the mean over its usable communities of the index scaled to each series'
*   own highest month (= 100).
*
* Output: $SD/gt_series.dta, $SD/gt_regional.dta, $SO/gt_quality.csv, $SO/gt_timing.csv,
*         $SO/gt_regional.csv, $SO/gt_tests.csv, $SO/gt_halfyear.csv, $SO/gt_decision.csv,
*         $FIG/fig_gt_timing.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "33_gtrends runs in the long run only; skipped"
    exit
}
local GT     "$RAW/gtrends"
local MINUS  12            // communities with a usable series needed to analyse a term
local ZMAX   0.10          // largest share of zero months in 2015-2024
local TMIN   20            // smallest highest month in 2015-2024
local REPS   10000
local SEED   20261205
local RELMIN 0.2
* Step 33b: when the global GT_MINUS is 11, this same code runs with 11 communities instead
* of 12 and writes every output with the suffix _c11.
local SFX ""
if "$GT_MINUS" != "" {
    assert "$GT_MINUS" == "11"
    local MINUS 11
    local SFX "_c11"
    display as result "Step 33b: a term is analysed with at least 11 usable communities"
}
local NM = tm(2026m11) - tm(2010m1) + 1
local L_fem "feminismo"
local L_vox "Vox"
local L_vdg "violencia de género"
local L_den "denuncias falsas"

*------------------------------------------------------------------ 0. permutation test (Mata)
capture mata: mata drop gt_perm()
mata:
// Spearman rho from the ranks in xv and yv (rows with tv != 0) and its two-sided permutation
// p: the ranks in yv are shuffled across rows reps times; p = (1 + #{|rho*| >= |rho|}) /
// (1 + reps). Returns (rho, p, n). Uses Stata's random-number generator (set seed first).
real rowvector gt_perm(string scalar xv, string scalar yv, string scalar tv, real scalar reps)
{
    idx = selectindex(st_data(., tv) :!= 0)
    x = st_data(idx, xv)
    y = st_data(idx, yv)
    n = rows(x)
    x = x :- mean(x)
    y = y :- mean(y)
    den = sqrt(cross(x, x) * cross(y, y))
    r0 = cross(x, y) / den
    c = 0
    for (i = 1; i <= reps; i++) {
        yp = jumble(y)
        c = c + (abs(cross(x, yp) / den) >= abs(r0) - 1e-12)
    }
    return((r0, (1 + c) / (1 + reps), n))
}
end

*------------------------------------------------------------------ 1. communities
* province -> community (INE code cc) as in step 32, checked against the INE province codes
import delimited using "$RAW/phone_bans/phone_bans.csv", varnames(1) encoding("utf-8") stringcols(_all) clear
destring ccaa_ine, replace
rename ccaa_ine cc
keep region cc
assert _N == 17
isid cc
isid region
tempfile regs
save `regs'
use "$SD/province.dta", clear
keep prov region
merge m:1 region using `regs', assert(match) nogenerate
gen byte cc_chk = .
replace cc_chk = 1  if inlist(prov, 4, 11, 14, 18, 21, 23, 29, 41)
replace cc_chk = 2  if inlist(prov, 22, 44, 50)
replace cc_chk = 3  if prov == 33
replace cc_chk = 4  if prov == 7
replace cc_chk = 5  if inlist(prov, 35, 38)
replace cc_chk = 6  if prov == 39
replace cc_chk = 7  if inlist(prov, 5, 9, 24, 34, 37, 40, 42, 47, 49)
replace cc_chk = 8  if inlist(prov, 2, 13, 16, 19, 45)
replace cc_chk = 9  if inlist(prov, 8, 17, 25, 43)
replace cc_chk = 10 if inlist(prov, 3, 12, 46)
replace cc_chk = 11 if inlist(prov, 6, 10)
replace cc_chk = 12 if inlist(prov, 15, 27, 32, 36)
replace cc_chk = 13 if prov == 28
replace cc_chk = 14 if prov == 30
replace cc_chk = 15 if prov == 31
replace cc_chk = 16 if inlist(prov, 1, 20, 48)
replace cc_chk = 17 if prov == 26
assert _N == 50 & cc == cc_chk
keep prov cc
tempfile pcc
save `pcc'

* Google Trends region codes (ISO 3166-2:ES) -> INE community code
clear
input str2 rgc byte cc
"AN" 1
"AR" 2
"AS" 3
"IB" 4
"CN" 5
"CB" 6
"CL" 7
"CM" 8
"CT" 9
"VC" 10
"EX" 11
"GA" 12
"MD" 13
"MC" 14
"NC" 15
"PV" 16
"RI" 17
end
merge 1:1 cc using `regs', assert(match) nogenerate
tempfile gcode
save `gcode'

*------------------------------------------------------------------ 2. Google Trends files
local files : dir "`GT'" files "*.csv", respectcase
local files : list sort files
clear
tempfile gt
save `gt', emptyok
local k 0
foreach f of local files {
    if !ustrregexm("`f'", "^time_series_ES-([A-Za-z]{2})_") {
        display as text "`f': not a regional export (time_series_ES-XX_...), skipped"
        continue
    }
    local rg = ustrupper(ustrregexs(1))
    import delimited using "`GT'/`f'", varnames(nonames) stringcols(_all) encoding("utf-8") clear
    if _N < 2 {
        * header only: an export that came out empty (Madrid, Vox-only query)
        display as text "`f': no data rows, skipped"
        continue
    }
    if !ustrregexm(ustrtrim(v1[1]), "Time$") {
        display as error "`f': the first column is not Time (unexpected export format)"
        exit 459
    }
    ds v1, not
    foreach v in `r(varlist)' {
        local t = ustrlower(ustrtrim(`v'[1]))
        local key
        if "`t'" == "feminismo"        local key fem
        if "`t'" == "vox"              local key vox
        if "`t'" == "denuncias falsas" local key den
        if ustrregexm("`t'", "^violencia de g.nero$") local key vdg
        if "`key'" == "" {
            display as text "`f': term `t' not used"
            drop `v'
        }
        else {
            rename `v' x_`key'
        }
    }
    capture ds x_*
    if _rc {
        display as text "`f': no term used, skipped"
        continue
    }
    local ++k
    drop in 1
    rename v1 time
    drop if ustrtrim(time) == ""
    gen int tm = mofd(date(time, "YMD"))
    replace tm = monthly(substr(time, 1, 7), "YM") if missing(tm)
    assert !missing(tm)
    drop time
    isid tm
    reshape long x_, i(tm) j(term) string
    gen double v = cond(ustrtrim(x_) == "<1", 0.5, real(ustrtrim(x_)))
    assert !missing(v) & v >= 0
    drop x_
    gen str2 rgc = "`rg'"
    gen int file = `k'
    gen fname = "`f'"
    append using `gt'
    save `gt', replace
}
if `k' == 0 {
    display as error "no Google Trends file in `GT'"
    exit 601
}

*------------------------------------------------------------------ 3. one series per region and term; usable series
use `gt', clear
display as text "regional files read: `k'"
drop if inlist(rgc, "CE", "ML")
merge m:1 rgc using `gcode'
assert _merge != 1
quietly count if _merge == 2
if r(N) {
    display as text "communities without a file:"
    list region if _merge == 2, noobs
}
keep if _merge == 3
drop _merge
keep if inrange(tm, tm(2010m1), tm(2026m11))
bysort rgc term file: egen double fmax = max(v)
preserve
keep rgc term file fname fmax
duplicates drop
bysort rgc term (fmax file): gen byte best = _n == _N
list rgc term fmax best fname, noobs sepby(rgc) abbreviate(10)
keep if best
keep rgc term file
tempfile bestf
save `bestf'
restore
merge m:1 rgc term file using `bestf', keep(match) nogenerate
isid rgc term tm
bysort rgc term: gen int nm = _N
quietly count if nm != `NM'
if r(N) {
    display as error "a series does not cover Jan 2010 - Nov 2026 (export 2010-01 to 2026-12)"
    exit 459
}
drop nm
gen byte in1524 = inrange(tm, tm(2015m1), tm(2024m12))
bysort rgc term: egen double zsh  = mean(cond(in1524, v == 0, .))
bysort rgc term: egen double vtop = max(cond(in1524, v, .))
bysort rgc term: egen double pre0 = mean(cond(inrange(tm, tm(2016m1), tm(2018m2)), v, .))
gen byte usable = zsh <= `ZMAX' + 1e-9 & vtop >= `TMIN'
bysort term: egen int nus = total(usable * (tm == tm(2015m1)))
gen byte analysed = nus >= `MINUS'
drop in1524
format tm %tm
label variable v        "Google Trends index (from the file with the term's highest maximum)"
label variable fmax     "Highest month of the term in its file, Jan 2010 - Nov 2026"
label variable zsh      "Share of zero months, Jan 2015 - Dec 2024"
label variable vtop     "Highest month, Jan 2015 - Dec 2024"
label variable pre0     "Mean index, Jan 2016 - Feb 2018"
label variable usable   "Usable: zero share <= 0.10 and highest month >= 20"
label variable nus      "Communities with a usable series for the term"
label variable analysed "Term analysed: at least `MINUS' usable communities"
sort term cc tm
save "$SD/gt_series`SFX'.dta", replace

preserve
keep if tm == tm(2015m1)
keep term cc rgc region usable zsh vtop fmax pre0 nus analysed fname
order term cc rgc region usable zsh vtop fmax pre0 nus analysed fname
sort term cc
export delimited using "$SO/gt_quality`SFX'.csv", replace
list term rgc usable zsh vtop pre0, noobs sepby(term) abbreviate(8)
foreach t in fem vox vdg den {
    quietly count if term == "`t'" & usable
    local u_`t' = r(N)
    local an_`t' = `u_`t'' >= `MINUS'
    display as text "`L_`t'': usable in `u_`t'' communities; analysed: " cond(`an_`t'', "yes", "no")
}
restore

*------------------------------------------------------------------ 4. Part A: timing
foreach t in fem vox vdg den {
    local n_`t' 0
    local s_`t' .
    local m_`t' .
    local mt_`t' "none"
    local a_`t' .
}
local n_ord 0
local md_ord .
local sf_ord .
local sv_ord .
local ord .
use "$SD/gt_series`SFX'.dta", clear
keep if usable & analysed
local anyA = _N > 0
if `anyA' {
    egen long sid = group(cc term)
    tsset sid tm
    gen double ma = (0.5 * L6.v + L5.v + L4.v + L3.v + L2.v + L1.v + v + F1.v + F2.v + F3.v + F4.v + F5.v + 0.5 * F6.v) / 12
    bysort sid: egen double pre  = mean(cond(inrange(tm, tm(2015m1), tm(2017m12)), v, .))
    bysort sid: egen double top  = max(cond(inrange(tm, tm(2015m1), tm(2024m12)), ma, .))
    gen double thr = pre + 0.5 * (top - pre)
    bysort sid: egen int half = min(cond(tm >= tm(2015m1) & !missing(ma) & ma >= thr, tm, .))
    bysort sid: egen double rtop = max(cond(inrange(tm, tm(2015m1), tm(2024m12)), v, .))
    bysort sid: egen int peak = min(cond(inrange(tm, tm(2015m1), tm(2024m12)) & v == rtop, tm, .))
    by sid: keep if _n == 1
    quietly count if missing(half)
    if r(N) display as text "series whose MA never reaches the half-rise level: " r(N)
    gen byte in_w = inrange(half, tm(2018m7), tm(2019m6))
    format half peak %tm
    gen str8 half_m = string(half, "%tm")
    gen str8 peak_m = string(peak, "%tm")
    keep term cc rgc region half_m peak_m in_w pre top thr half peak
    order term cc rgc region half_m peak_m in_w pre top thr half peak
    sort term half cc
    export delimited using "$SO/gt_timing`SFX'.csv", replace
    list term rgc half_m peak_m in_w pre top, noobs sepby(term) abbreviate(8)
    gen long r_ = _n
    foreach t in fem vox vdg den {
        quietly count if term == "`t'"
        if r(N) == 0 continue
        local n_`t' = r(N)
        quietly count if term == "`t'" & in_w
        local s_`t' = r(N) / `n_`t''
        quietly summarize r_ if term == "`t'", meanonly
        local m_`t' = half[r(min) + ceil(`n_`t'' / 2) - 1]
        local mt_`t' = string(`m_`t'', "%tm")
        local a_`t' = `s_`t'' >= 2 / 3 - 1e-9
        display as result "`L_`t'': half-rise in Jul 2018 - Jun 2019 in " %4.2f `s_`t'' ///
            " of `n_`t'' communities; median month `mt_`t''; rose around the end of 2018: " cond(`a_`t'', "yes", "no")
    }
    drop r_
    * order of feminismo and Vox
    if `n_fem' > 0 & `n_vox' > 0 {
        keep if inlist(term, "fem", "vox")
        keep cc term half
        reshape wide half, i(cc) j(term) string
        keep if !missing(halffem, halfvox)
        local n_ord = _N
        if `n_ord' >= `MINUS' {
            gen int d = halffem - halfvox
            sort d cc
            local md_ord = d[ceil(_N / 2)]
            quietly count if d < 0
            local sf_ord = r(N) / _N
            quietly count if d > 0
            local sv_ord = r(N) / _N
            local ord 0
            if `md_ord' < 0 & `sf_ord' >= 2 / 3 - 1e-9 local ord 1
            if `md_ord' > 0 & `sv_ord' >= 2 / 3 - 1e-9 local ord -1
            list cc halffem halfvox d, noobs sep(0)
        }
    }
}
else {
    display as text "Part A: no term has at least `MINUS' usable communities"
}
local otxt "not assessed (feminismo and Vox both need at least `MINUS' usable communities)"
if `ord' == 1  local otxt "feminismo rose first"
if `ord' == -1 local otxt "Vox rose first"
if `ord' == 0  local otxt "no clear order"

*------------------------------------------------------------------ 5. Part B: regional link
* young sample of the barometers (also used for the figure)
use "$SD/barometers.dta", clear
keep if inrange(age, 19, 30) & !missing(ideol, female, prov)
assert inlist(female, 0, 1)
merge m:1 prov using `pcc', assert(match using) keep(match) nogenerate
gen int tm = ym(year, month)
format tm %tm
keep tm year month mode cc female ideol
tempfile young
save `young'

gen byte w = .
replace w = 0 if inrange(tm, tm(2016m1), tm(2018m2))
replace w = 1 if inrange(tm, tm(2018m12), tm(2020m3))
replace w = 3 if inrange(tm, tm(2024m1), tm(2026m10))
keep if !missing(w)
tab w mode
collapse (mean) m = ideol (sd) s = ideol (count) n = ideol, by(cc w female)
reshape wide m s n, i(cc w) j(female)
assert !missing(n0, n1) & n0 >= 2 & n1 >= 2
gen double gap = m1 - m0
gen double vg  = s1^2 / n1 + s0^2 / n0
rename (n0 n1) (nmen nwom)
keep cc w gap vg nmen nwom
reshape wide gap vg nmen nwom, i(cc) j(w)
assert _N == 17 & !missing(gap0, gap1, gap3)
gen double D1  = gap1 - gap0
gen double VD1 = vg1 + vg0
gen double D3  = gap3 - gap0
gen double VD3 = vg3 + vg0
label variable D1 "Change in the young gap (women - men), w1 minus pre"
label variable D3 "Change in the young gap (women - men), w3 minus pre"
tempfile gaps
save `gaps'

* search growth by community (usable series of analysed terms)
use "$SD/gt_series`SFX'.dta", clear
keep if inlist(term, "fem", "vdg") & usable & analysed
local anyB = _N > 0
if `anyB' {
    gen byte w = .
    replace w = 0 if inrange(tm, tm(2016m1), tm(2018m2))
    replace w = 1 if inrange(tm, tm(2018m12), tm(2020m3))
    replace w = 3 if inrange(tm, tm(2024m1), tm(2026m10))
    keep if !missing(w)
    collapse (mean) v, by(cc term w)
    reshape wide v, i(cc term) j(w)
    gen double g1 = ln(v1 / v0) if v0 > 0 & v1 > 0
    gen double g3 = ln(v3 / v0) if v0 > 0 & v3 > 0
    keep cc term g1 g3
    reshape wide g1 g3, i(cc) j(term) string
    merge 1:1 cc using `gaps', assert(match using) nogenerate
}
else {
    use `gaps', clear
}
merge 1:1 cc using `regs', assert(match) nogenerate
order cc region
sort cc
save "$SD/gt_regional`SFX'.dta", replace
export delimited using "$SO/gt_regional`SFX'.csv", replace
list, noobs abbreviate(8) sep(0)

tempname T
postfile `T' str4 term byte w str6 role int n double(rho p_perm rel slope se_slope p_slope) byte reading ///
    using "$SO/gt_tests`SFX'.dta", replace
foreach pr in "fem 1 main" "fem 3 other" "vdg 1 other" "vdg 3 other" {
    tokenize `pr'
    local t `1'
    local w `2'
    local role `3'
    capture confirm variable g`w'`t'
    if _rc {
        post `T' ("`t'") (`w') ("`role'") (0) (.) (.) (.) (.) (.) (.) (.)
        continue
    }
    tempvar tu rkg rkd
    gen byte `tu' = !missing(g`w'`t', D`w', VD`w')
    quietly count if `tu'
    local n = r(N)
    if `n' < `MINUS' {
        post `T' ("`t'") (`w') ("`role'") (`n') (.) (.) (.) (.) (.) (.) (.)
        drop `tu'
        continue
    }
    egen double `rkg' = rank(g`w'`t') if `tu'
    egen double `rkd' = rank(D`w') if `tu'
    set seed `SEED'
    mata: st_local("res", invtokens(strofreal(gt_perm("`rkg'", "`rkd'", "`tu'", `REPS'), "%21.15g")))
    local rho : word 1 of `res'
    local pp  : word 2 of `res'
    quietly spearman D`w' g`w'`t' if `tu'
    assert reldif(r(rho), `rho') < 1e-8
    quietly summarize D`w' if `tu'
    local vD = r(Var)
    quietly summarize VD`w' if `tu', meanonly
    local rel = 1 - r(mean) / `vD'
    quietly regress D`w' g`w'`t' [aweight = 1 / VD`w'] if `tu', vce(robust)
    local sl = _b[g`w'`t']
    local ss = _se[g`w'`t']
    local sp = 2 * ttail(e(df_r), abs(`sl' / `ss'))
    local rdg = cond(`rho' < 0 & `pp' < 0.05, 1, cond(`rho' > 0 & `pp' < 0.05, -1, cond(`rel' < `RELMIN', 9, 0)))
    post `T' ("`t'") (`w') ("`role'") (`n') (`rho') (`pp') (`rel') (`sl') (`ss') (`sp') (`rdg')
    drop `tu' `rkg' `rkd'
}
postclose `T'
use "$SO/gt_tests`SFX'.dta", clear
label define rdg 1 "link" -1 "opposite" 0 "no link detected" 9 "uninformative", replace
label values reading rdg
save "$SO/gt_tests`SFX'.dta", replace
export delimited using "$SO/gt_tests`SFX'.csv", replace
list, noobs abbreviate(10) sep(0)
gen long r_ = _n
quietly summarize r_ if term == "fem" & w == 1, meanonly
local i = r(min)
local B_n   = n[`i']
local B_rho = rho[`i']
local B_p   = p_perm[`i']
local B_rel = rel[`i']
local B_sl  = slope[`i']
local B_rd  = reading[`i']
local Btxt "not run: feminismo has fewer than `MINUS' usable communities (zero months from Google's privacy threshold in the smaller communities)"
if `B_rd' == 1  local Btxt "link: more growth in feminismo searches, larger widening of the young gap"
if `B_rd' == -1 local Btxt "opposite: more growth in feminismo searches, smaller widening of the young gap"
if `B_rd' == 0  local Btxt "no link detected"
if `B_rd' == 9  local Btxt "uninformative: the change in the gap by community is mostly sampling noise"

*------------------------------------------------------------------ 6. decision file
tempname D
postfile `D' str90 item double value using "$SO/gt_decision`SFX'.dta", replace
foreach t in fem vox vdg den {
    post `D' ("`L_`t'': communities with a usable series") (`u_`t'')
    post `D' ("`L_`t'': analysed (1 = at least `MINUS' usable)") (`an_`t'')
    post `D' ("`L_`t'': share of half-rise months in Jul 2018 - Jun 2019") (`s_`t'')
    post `D' ("`L_`t'': median half-rise month (`mt_`t'')") (`m_`t'')
    post `D' ("`L_`t'': rose around the end of 2018 (1 yes, 0 no)") (`a_`t'')
}
post `D' ("order: communities usable for feminismo and Vox") (`n_ord')
post `D' ("order: median of feminismo minus Vox half-rise month (months)") (`md_ord')
post `D' ("order: share with feminismo earlier") (`sf_ord')
post `D' ("order: share with Vox earlier") (`sv_ord')
post `D' ("order (1 feminismo first, -1 Vox first, 0 no clear order)") (`ord')
post `D' ("B main (feminismo, w1): communities") (`B_n')
post `D' ("B main: Spearman rho") (`B_rho')
post `D' ("B main: permutation p, two-sided") (`B_p')
post `D' ("B main: reliability of the change in the gap") (`B_rel')
post `D' ("B main: WLS slope (not used in the reading)") (`B_sl')
post `D' ("B main reading (1 link, -1 opposite, 0 none detected, 9 uninformative)") (`B_rd')
postclose `D'
preserve
use "$SO/gt_decision`SFX'.dta", clear
export delimited using "$SO/gt_decision`SFX'.csv", replace
list, noobs abbreviate(90) sep(0)
restore
foreach t in fem vox vdg den {
    local atxt "not analysed (fewer than `MINUS' usable communities)"
    if `a_`t'' == 1 local atxt "rose around the end of 2018 (median `mt_`t'')"
    if `a_`t'' == 0 local atxt "not concentrated around the end of 2018 (median `mt_`t'')"
    display as result "T2c Part A, `L_`t'': `atxt'"
}
display as result "T2c Part A, order: `otxt'"
display as result "T2c Part B (feminismo, Dec 2018 - Mar 2020): `Btxt'"

*------------------------------------------------------------------ 7. figure: search interest and the young gap by half-year
use "$SD/gt_series`SFX'.dta", clear
keep if usable & analysed
local anyC = _N > 0
if `anyC' {
    bysort cc term: egen double smax = max(v)
    gen double sv = 100 * v / smax
    collapse (mean) sv, by(term tm)
    gen double hx = year(dofm(tm)) + cond(month(dofm(tm)) <= 6, 0.25, 0.75)
    collapse (mean) sv, by(term hx)
    reshape wide sv, i(hx) j(term) string
    tempfile sh
    save `sh'
}
use `young', clear
keep if inrange(tm, tm(2010m1), tm(2026m10))
gen double hx = year + cond(month <= 6, 0.25, 0.75)
collapse (mean) ideol (count) n = ideol, by(hx female)
reshape wide ideol n, i(hx) j(female)
gen double gap = ideol1 - ideol0
if `anyC' {
    merge 1:1 hx using `sh', nogenerate
}
sort hx
export delimited using "$SO/gt_halfyear`SFX'.csv", replace

graph set window fontface "Arial"
set scheme stcolor
local BLUE   "42 120 214"
local ORANGE "235 104 52"
local AQUA   "27 175 122"
local GOLD   "212 160 23"
local INK    "11 11 11"
local INK2   "82 81 78"
local GRID   "230 229 225"
local C_fem "`BLUE'"
local C_vox "`ORANGE'"
local C_vdg "`AQUA'"
local C_den "`GOLD'"
local AX   lcolor("`INK2'") lwidth(0.5pt)
local GOPT graphregion(color(white) margin(1 4 1 1)) plotregion(color(white) lstyle(none) margin(1 1 1 1))
local GRD  grid glcolor("`GRID'") glwidth(0.4pt) glpattern(solid)
local LEG  region(lstyle(none) fcolor(none)) symxsize(8pt) rowgap(0.3pt)
local NOTE size(7.5pt) color("`INK2'") position(7)
local XL   xscale(range(2010 2027) `AX') xlabel(2010(2)2026, labsize(8.5pt) labcolor("`INK2'") nogrid)
local BRK  xline(2018.917, lcolor("`INK2'") lpattern(dash) lwidth(0.5pt))
if `anyC' {
    local plots
    local leg
    local j 0
    foreach t in fem vox vdg den {
        capture confirm variable sv`t'
        if _rc continue
        local ++j
        local plots `plots' (line sv`t' hx, lcolor("`C_`t''") lwidth(1.2pt))
        local leg `"`leg' `j' "`L_`t''""'
    }
    twoway `plots', `XL' `BRK' ///
        yscale(range(0 100) `AX') ylabel(0(25)100, labsize(8.5pt) labcolor("`INK2'") angle(0) `GRD') ///
        xtitle("") ytitle("Index, each series' peak = 100", size(9pt) color("`INK'")) ///
        title("Search interest, mean over communities", size(10pt) color("`INK'") position(11)) ///
        legend(on order(`leg') rows(1) position(6) size(8pt) `LEG') `GOPT' name(gA, replace) nodraw
}
twoway (connected gap hx, lcolor("`INK2'") mcolor("`INK2'") msymbol(O) msize(2.5pt) lwidth(1pt)), ///
    `XL' `BRK' xline(2020.25, lcolor("`INK2'") lpattern(shortdash) lwidth(0.5pt)) ///
    yline(0, lcolor("`INK2'") lwidth(0.6pt) lpattern(solid)) ///
    ylabel(, labsize(8.5pt) labcolor("`INK2'") angle(0) format(%3.1f) `GRD') yscale(`AX') ///
    xtitle("") ytitle("Women - men, left-right scale", size(9pt) color("`INK'")) ///
    title("Young gap, ages 19-30", size(10pt) color("`INK'") position(11)) legend(off) ///
    `GOPT' name(gB, replace) nodraw
local SRC "Source: Google Trends (manual exports by autonomous community); CIS barometers (FID$BAR)."
if `anyC' {
    graph combine gA gB, cols(2) iscale(1) imargin(0 0 0 0) graphregion(color(white)) xsize(7.6) ysize(3.0) ///
        note("`SRC'", `NOTE')
}
else {
    graph combine gB, cols(1) iscale(1) imargin(0 0 0 0) graphregion(color(white)) xsize(3.8) ysize(3.0) ///
        note("`SRC'", `NOTE')
}
graph export "$FIG/fig_gt_timing`SFX'.png", width(2280) replace
capture graph close _all
capture graph drop _all
