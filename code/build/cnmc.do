*==============================================================================
* cnmc.do -- the CNMC data in the files the analysis reads
*
* Input   $RAW/cnmc/part_0.json, part_32000.json: CNMC open data, Telecomunicaciones
*         Geografico (lines, accesses and base stations by province, operator and technology,
*         2007-2025), two pages of the API response (records 1-32,000 and 32,001-33,128)
* Output  $DER/cnmc/cnmc_records.csv: every record and field as delivered (null -> empty)
*         $DER/cnmc/province_market_structure_2007.csv: province, region, Movistar's and its
*           rivals' shares of fixed broadband lines and the cable share in 2007, population
*         $DER/cnmc/province_year_highspeed.csv: fast lines (fiber + cable from 2010) per 100
*           people and 4G (LTE) base stations per 100,000 people, province x year
*         $DER/cnmc/province_cohort_rollout_exposure.csv: teen exposure E_pc and W_c by
*           province and birth year 1980-2007
*         $DER/cnmc/cnmc_population.dta: the population implied by the penetration rates,
*           province x year (read by build/ine.do)
* Rules   Population: the lines of the records of fixed broadband, mobile and fixed telephony
*         that carry a penetration rate, over the sum of their rates / 100, added in record
*         order. Ceuta and Melilla are left out. Rounding as in the original files: shares to
*         4 decimals, lines and stations per head to 3, population to whole people (ties to
*         even).
*==============================================================================
version 19
capture mkdir "$DER/cnmc"

local F _id anno provincia ccaa servicio concepto operador tecnologia_de_acceso_baf ///
    tecnologia_de_acceso tipo_de_estaciones_base tipo_de_ba_mayorista unidades ///
    lineas_o_accesos estaciones_base tasa_de_penetracion
local F : list retokenize F

*------------------------------------------------------------------ 1. the records, in file order
tempfile R
local k 0
foreach f in part_0 part_32000 {
    json_load using "$RAW/cnmc/`f'.json"
    quietly keep if substr(path, 1, 15) == "result/records/"
    quietly gen long rec = real(substr(path, 16, strpos(substr(path, 16, .), "/") - 1))
    quietly gen str40 field = substr(path, 16 + strpos(substr(path, 16, .), "/"), .)
    quietly gen byte part = `k'
    keep part rec field type value
    if `k' > 0 append using `R'
    quietly save `R', replace
    local ++k
}
use `R', clear
bysort part rec: assert _N == 15
gen byte known = 0
foreach f of local F {
    quietly replace known = 1 if field == "`f'"
}
assert known
drop known
rename (type value) (t v)
quietly reshape wide t v, i(part rec) j(field) string
sort part rec
assert _N == 33128
foreach f of local F {
    assert inlist(t`f', "s", "n", "z")
}

*------------------------------------------------------------------ 2. cnmc_records.csv
* each field as Python's csv module wrote it: null empty; text quoted only if it holds a comma
* or a quote; numbers with a decimal point as Python prints a float (3249.00000 -> 3249.0,
* 0.20000 -> 0.2, 0.00004 -> 4e-05)
gen strL line = ""
local first 1
foreach f of local F {
    quietly gen strL s = v`f'
    quietly replace s = "" if t`f' == "z"
    assert !ustrregexm(s, "[eE]") if t`f' == "n"
    quietly replace s = ustrregexrf(s, "0+$", "") if t`f' == "n" & strpos(s, ".")
    quietly replace s = s + "0" if t`f' == "n" & substr(s, -1, 1) == "."
    quietly gen byte tiny = t`f' == "n" & ustrregexm(s, "^-?0\.0000[1-9]$")
    quietly replace s = cond(substr(s, 1, 1) == "-", "-", "") + substr(s, -1, 1) + "e-05" if tiny
    drop tiny
    csvfield s, gen(c)
    quietly replace s = c if t`f' == "s"
    drop c
    if `first' quietly replace line = s
    else       quietly replace line = line + "," + s
    local first 0
    drop s
}
quietly compress line
local H : subinstr local F " " ",", all
lines_write line using "$DER/cnmc/cnmc_records.csv", header(`H')
drop line

*------------------------------------------------------------------ 3. province x year totals
* numbers as Python read them (the double nearest to the text)
gen double v = cond(tlineas_o_accesos == "n", real(vlineas_o_accesos), 0)
gen double stations = cond(testaciones_base == "n", real(vestaciones_base), 0)
gen double rate = cond(ttasa_de_penetracion == "n", real(vtasa_de_penetracion), .)
gen int year = real(vanno)
rename (vprovincia vccaa vservicio voperador vtecnologia_de_acceso_baf vtipo_de_estaciones_base) ///
    (province region servicio operador tech_baf tipo_estaciones)
keep part rec province region servicio operador tech_baf tipo_estaciones year v stations rate
drop if inlist(province, "Ceuta", "Melilla")
assert inrange(year, 2007, 2025)
* the region of a province is the same in every record
bysort province (region): assert region[1] == region[_N]

gen byte baf = servicio == "Banda ancha fija"
gen double l_all  = v * baf
gen double l_mov  = v * (baf & operador == "Movistar")
gen double l_hfc  = v * (baf & tech_baf == "Líneas banda ancha HFC")
gen double l_ftth = v * (baf & tech_baf == "Líneas banda ancha FTTH")
gen double s_lte  = stations * (servicio == "Estaciones Base" & tipo_estaciones == "Estaciones base LTE")
gen byte inpop = !missing(rate) & rate != 0 & ///
    inlist(servicio, "Banda ancha fija", "Telefonía móvil", "Telefonía fija")
gen double p_lines = cond(inpop, v, 0)
gen double p_rate  = cond(inpop, rate / 100, 0)

* sums within province x year, added in record order
sort province year part rec
by province year: gen long g = (_n == 1)
quietly replace g = sum(g)
runsum l_all l_mov l_hfc l_ftth s_lte p_lines p_rate, by(g) prefix(S_)
quietly by province year: keep if _n == _N
keep province region year S_*
assert _N == 50 * 19
gen double pop = S_p_lines / S_p_rate if S_p_rate > 0
gen double H   = ((S_l_ftth + S_l_hfc * (year >= 2010)) / pop) * 100
gen double LTE = (S_s_lte / pop) * 100000
quietly replace H   = 0 if missing(H)
quietly replace LTE = 0 if missing(LTE)
csvfield province, gen(pq)
csvfield region, gen(rq)
sort province year

preserve
keep province year pop
save "$DER/cnmc/cnmc_population.dta", replace
restore

*------------------------------------------------------------------ 4. market structure in 2007
preserve
quietly keep if year == 2007
gen double movistar = S_l_mov / S_l_all
gen double rivals   = 1 - movistar
gen double cable    = S_l_hfc / S_l_all
gen double popr     = pop
npround movistar, dec(4)
npround rivals, dec(4)
npround cable, dec(4)
npround popr, dec(0)
pyfloat movistar, gen(t1) dec(4)
pyfloat rivals,   gen(t2) dec(4)
pyfloat cable,    gen(t3) dec(4)
gen str20 t4 = strtrim(string(popr, "%20.0f"))
gen strL line = pq + "," + rq + "," + t1 + "," + t2 + "," + t3 + "," + t4
sort province
lines_write line using "$DER/cnmc/province_market_structure_2007.csv", ///
    header(province,region,movistar_share_2007,rivals_share_2007,cable_share_2007,population_2007)
keep province rivals
rename rivals rivals_share_2007
tempfile M
save `M'
restore

*------------------------------------------------------------------ 5. fast lines and 4G stations per head
gen double Hr = H
gen double Lr = LTE
npround Hr, dec(3)
npround Lr, dec(3)
preserve
pyfloat Hr, gen(t1) dec(3)
pyfloat Lr, gen(t2) dec(3)
gen strL line = pq + "," + strtrim(string(year, "%4.0f")) + "," + t1 + "," + t2
sort province year
lines_write line using "$DER/cnmc/province_year_highspeed.csv", ///
    header(province,year,highspeed_lines_per100,lte_stations_per100k)
restore

*------------------------------------------------------------------ 6. teen exposure by birth year
* E_pc: fast lines per 100 people as written above (3 decimals), summed over the teen years
* 13-18 that fall in 2010-2016, in calendar order, and divided by 6; W_c: the number of such
* years
keep province pq year Hr
quietly reshape wide Hr, i(province) j(year)
quietly expand 28
bysort province: gen int cohort = 1979 + _n
gen double S = 0
gen byte W = 0
forvalues a = 13/18 {
    forvalues y = 2010/2016 {
        quietly replace S = S + Hr`y' if cohort + `a' == `y'
        quietly replace W = W + 1 if cohort + `a' == `y'
    }
}
gen double E = S / 6
npround E, dec(3)
merge m:1 province using `M', assert(match) nogenerate
pyfloat E, gen(t1) dec(3)
pyfloat rivals_share_2007, gen(t2) dec(4)
gen strL line = pq + "," + strtrim(string(cohort, "%4.0f")) + "," + t1 + "," + strtrim(string(W, "%1.0f")) + "," + t2
sort province cohort
* the original file also holds the standardized C_p x W_c, which no step reads
lines_write line using "$DER/cnmc/province_cohort_rollout_exposure.csv", ///
    header(province,birth_year,rollout_exposure_13_18,W_c,rivals_share_2007)
display as text "cnmc.do: 4 CSV files and cnmc_population.dta written to $DER/cnmc"
