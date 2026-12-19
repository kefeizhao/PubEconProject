*==============================================================================
* ine.do -- the INE data in the files the analysis reads
*
* Input   $RAW/ine/ine_03003_2007_2022.json: INE table 03003, Padron (population on 1 January)
*           by province, age, nationality and sex, 2007-2022
*         $RAW/ine/ine_65349_2007.json  EPA: activity and unemployment rates by province and
*           sex (quarters of 2007)
*         $RAW/ine/ine_80152_2007.json  regional accounts: employment by province and branch
*         $RAW/ine/ine_2917_2007.json   Padron: population by province and municipality size
*         $RAW/ine/ine_82285_2007.json  regional accounts: GDP per head by province
*         $DER/cnmc/cnmc_population.dta (build/cnmc.do)
* Output  $DER/ine/ine_padron_province_year_total.csv: population of each province on 1 January
*           2007-2022 (total, men, women) and the population implied by the CNMC penetration
*           rates; the CNMC name of a province is its INE name without the two-digit code
*         $DER/ine/ine_province_covariates_2007.csv: for INE codes 1-52, 2007 values of
*           unemp    unemployment rate, both sexes, %, mean of the four quarters (65349)
*           factr    activity rate of women, %, mean of the four quarters (65349)
*           constr   construction's share of total employment, % (80152)
*           urban50  share of the population in municipalities over 50,000, %, 1 January (2917)
*           gdppc    GDP per head, current euros (82285)
*==============================================================================
version 19
capture mkdir "$DER/ine"

*------------------------------------------------------------------ programs
* ine_series using <file>: one observation per series of an INE table: s (its position in
*   the file), name, nv (the number of values of 2007) and v1, v2, ... (those values, in file
*   order; a value of 2007 has Anyo 2007 and a Valor that is not null)
capture program drop ine_series
program define ine_series
    syntax using/
    json_load using `"`using'"', keys(Nombre Anyo Valor)
    quietly gen long s = real(substr(path, 1, strpos(path, "/") - 1))
    quietly gen rest = substr(path, strpos(path, "/") + 1, .)
    assert !missing(s)
    tempfile N
    preserve
    quietly keep if rest == "Nombre"
    isid s
    keep s value
    rename value name
    quietly save `N'
    restore
    quietly drop if rest == "Nombre"
    assert substr(rest, 1, 5) == "Data/"
    quietly gen long k = real(substr(rest, 6, strpos(substr(rest, 6, .), "/") - 1))
    quietly gen field = substr(rest, 6 + strpos(substr(rest, 6, .), "/"), .)
    assert inlist(field, "Anyo", "Valor") & !missing(k)
    isid s k field
    quietly gen byte y07 = field == "Anyo" & type == "n" & real(value) == 2007
    quietly bysort s k: egen byte in07 = max(y07)
    quietly keep if field == "Valor" & type != "z" & in07
    assert type == "n"
    quietly gen double v = real(value)
    assert !missing(v)
    sort s k
    quietly by s: gen int j = _n
    keep s j v
    quietly reshape wide v, i(s) j(j)
    quietly merge 1:1 s using `N', nogenerate
    quietly egen int nv = rownonmiss(v*)
    sort s
end

* ine_parts <name>, gen(p): the parts of a series name:
*   the name without surrounding white space and trailing dots, split at ". ", each part
*   without surrounding white space: p0, p1, ... and np (the number of parts)
capture program drop ine_parts
program define ine_parts
    syntax varname(string), gen(name) [max(integer 8)]
    tempvar rest at more
    quietly gen strL `rest' = ustrregexrf(ustrtrim(`varlist'), "\.+$", "")
    quietly gen byte `more' = 1
    quietly gen byte `gen'n = 0
    forvalues k = 0/`=`max' - 1' {
        quietly gen long `at' = strpos(`rest', ". ")
        quietly gen `gen'`k' = ""
        quietly replace `gen'`k' = ustrtrim(cond(`at' > 0, substr(`rest', 1, `at' - 1), `rest')) if `more'
        quietly replace `gen'n = `k' + 1 if `more'
        quietly replace `more' = 0 if `at' == 0
        quietly replace `rest' = substr(`rest', `at' + 2, .) if `at' > 0
        drop `at'
    }
    assert `more' == 0
end

*------------------------------------------------------------------ INE province codes
* codes 1-52 and their names, and the names of the
* single-province communities in the regional accounts
clear
input byte prov str40 pname
 1 "Araba/Álava"
 2 "Albacete"
 3 "Alicante/Alacant"
 4 "Almería"
 5 "Ávila"
 6 "Badajoz"
 7 "Balears, Illes"
 8 "Barcelona"
 9 "Burgos"
10 "Cáceres"
11 "Cádiz"
12 "Castellón/Castelló"
13 "Ciudad Real"
14 "Córdoba"
15 "Coruña, A"
16 "Cuenca"
17 "Girona"
18 "Granada"
19 "Guadalajara"
20 "Gipuzkoa"
21 "Huelva"
22 "Huesca"
23 "Jaén"
24 "León"
25 "Lleida"
26 "Rioja, La"
27 "Lugo"
28 "Madrid"
29 "Málaga"
30 "Murcia"
31 "Navarra"
32 "Ourense"
33 "Asturias"
34 "Palencia"
35 "Palmas, Las"
36 "Pontevedra"
37 "Salamanca"
38 "Santa Cruz de Tenerife"
39 "Cantabria"
40 "Segovia"
41 "Sevilla"
42 "Soria"
43 "Tarragona"
44 "Teruel"
45 "Toledo"
46 "Valencia/València"
47 "Valladolid"
48 "Bizkaia"
49 "Zamora"
50 "Zaragoza"
51 "Ceuta"
52 "Melilla"
end
tempfile PNAME CODE
quietly save `PNAME'
clear
input byte prov str40 pname
33 "Asturias, Principado de"
28 "Madrid, Comunidad de"
30 "Murcia, Región de"
31 "Navarra, Comunidad Foral de"
end
append using `PNAME'
* a name matches if it is the same after Unicode decomposition (NFKD), keeping only letters
* and digits, in lower case
gen ckey = lower(ustrregexra(ustrnormalize(pname, "nfkd"), "[^A-Za-z0-9]", ""))
isid ckey
keep ckey prov
quietly save `CODE'

* code_of <name>, codes(<file>): prov, the INE code of an area name (missing if the area is
*   not a province)
capture program drop code_of
program define code_of
    syntax varname(string), codes(string)
    confirm new variable prov ckey
    quietly gen ckey = lower(ustrregexra(ustrnormalize(`varlist', "nfkd"), "[^A-Za-z0-9]", ""))
    quietly merge m:1 ckey using `"`codes'"', keep(master match) nogenerate
    drop ckey
end

*------------------------------------------------------------------ 1. Padron, 1 January 2007-2022
json_load using "$RAW/ine/ine_03003_2007_2022.json", keys(Nombre NombrePeriodo Valor)
quietly gen long s = real(substr(path, 1, strpos(path, "/") - 1))
quietly gen rest = substr(path, strpos(path, "/") + 1, .)
assert !missing(s)

* the series: "<area>, <age>, <nationality>, <sex>" (an area may hold a comma); kept: all ages
* (TOTAL EDADES), all nationalities (TOTAL)
tempfile S
preserve
quietly keep if rest == "Nombre"
isid s
keep s value
rename value name
gen sex = ""
foreach x in "Ambos sexos" "Hombres" "Mujeres" {
    quietly replace sex = "`x'" if sex == "" & substr(name, -strlen(", `x'"), .) == ", `x'"
}
assert sex != ""
gen r = substr(name, 1, strlen(name) - strlen(", " + sex))
gen nat = ""
foreach x in "TOTAL" "Españoles" "Extranjeros" {
    quietly replace nat = "`x'" if nat == "" & substr(r, -strlen(", `x'"), .) == ", `x'"
}
assert nat != ""
quietly replace r = substr(r, 1, strlen(r) - strlen(", " + nat))
gen long at = strrpos(r, ", ")
assert at > 0
gen area = substr(r, 1, at - 1)
gen age = substr(r, at + 2, .)
assert age == "TOTAL EDADES" | ustrregexm(age, "^[0-9]+( |$)")
quietly keep if age == "TOTAL EDADES" & nat == "TOTAL"
keep s area sex
quietly save `S'
restore

quietly drop if rest == "Nombre"
quietly merge m:1 s using `S', keep(match) nogenerate
assert substr(rest, 1, 5) == "Data/"
quietly gen long k = real(substr(rest, 6, strpos(substr(rest, 6, .), "/") - 1))
quietly gen field = substr(rest, 6 + strpos(substr(rest, 6, .), "/"), .)
assert inlist(field, "NombrePeriodo", "Valor") & !missing(k)
* every value comes with its period
bysort s k (field): assert _N == 2 & field[1] == "NombrePeriodo" & field[2] == "Valor"
by s k: gen period = value[1]
quietly by s k: keep if _n == 2
quietly drop if type == "z"
assert type == "n"
gen double pop = real(value)
gen int year = real(period)
assert !missing(pop, year)
isid area sex year
gen sx = cond(sex == "Ambos sexos", "total", cond(sex == "Hombres", "men", "women"))
keep area year sx pop
quietly reshape wide pop, i(area year) j(sx) string

* the CNMC name: the INE name without its code ("02  Albacete" -> "Albacete")
gen province = cond(strpos(area, "  "), substr(area, strpos(area, "  ") + 2, .), area)
tempfile P
preserve
use "$DER/cnmc/cnmc_population.dta", clear
rename pop cnmc_pop
quietly save `P'
keep province
quietly duplicates drop
assert _N == 50
tempfile P50
quietly save `P50'
restore
quietly merge m:1 province using `P50'
assert _merge != 2
quietly keep if _merge == 3
drop _merge
assert _N == 50 * 16
assert inrange(year, 2007, 2022) & !missing(poptotal, popmen, popwomen)
quietly merge 1:1 province year using `P', keep(master match) nogenerate

foreach v in poptotal popmen popwomen cnmc_pop {
    npround `v', dec(0)
    gen t_`v' = cond(missing(`v'), "", strtrim(string(`v', "%20.0f")))
}
csvfield province, gen(pq)
csvfield area, gen(aq)
gen strL line = pq + "," + aq + "," + strtrim(string(year, "%4.0f")) + "," + t_poptotal + "," ///
    + t_popmen + "," + t_popwomen + "," + t_cnmc_pop
sort province year
lines_write line using "$DER/ine/ine_padron_province_year_total.csv", ///
    header(province_cnmc,province_ine,year_1jan,pop_total,pop_men,pop_women,cnmc_implied_pop)

*------------------------------------------------------------------ 2. provinces in 2007
tempfile COV
* 65349: "<rate>. <sex>. <area>. Total" (sex and area may change places)
ine_series using "$RAW/ine/ine_65349_2007.json"
ine_parts name, gen(p)
assert pn >= 3
gen byte sx1 = inlist(p1, "Ambos sexos", "Hombres", "Mujeres")
gen byte sx2 = inlist(p2, "Ambos sexos", "Hombres", "Mujeres")
assert sx1 + sx2 == 1
gen sex = cond(sx1, p1, p2)
gen area = cond(sx1, p2, p1)
code_of area, codes(`CODE')
assert nv == 4 if !missing(prov)
gen double val = (((v1 + v2) + v3) + v4) / 4
gen variable = ""
quietly replace variable = "unemp" if p0 == "Tasa de paro de la población" & sex == "Ambos sexos"
quietly replace variable = "factr" if p0 == "Tasa de actividad" & sex == "Mujeres"
quietly keep if variable != "" & !missing(prov)
isid variable prov
gen long table = 65349
keep variable prov val table
quietly save `COV'

* 80152: "<area>. <branch>. <magnitude>"; a later series of the same area and branch replaces
* an earlier one
ine_series using "$RAW/ine/ine_80152_2007.json"
ine_parts name, gen(p)
code_of p0, codes(`CODE')
quietly keep if !missing(prov) & p2 == "Empleo total (miles de personas)" & inlist(p1, "Construcción", "Total CNAE")
assert nv >= 1
bysort prov p1 (s): keep if _n == _N
gen byte b = cond(p1 == "Construcción", 1, 2)
gen double e = v1
keep prov b e
quietly reshape wide e, i(prov) j(b)
assert _N == 52 & !missing(e1, e2)
gen double val = 100 * e1 / e2
gen variable = "constr"
gen long table = 80152
keep variable prov val table
quietly append using `COV'
quietly save `COV', replace

* 2917: "<area>. <size of municipality>. Personas. Total"
ine_series using "$RAW/ine/ine_2917_2007.json"
ine_parts name, gen(p)
code_of p0, codes(`CODE')
quietly keep if !missing(prov)
assert nv >= 1
bysort prov p1 (s): keep if _n == _N
gen byte b = 0
quietly replace b = 1 if p1 == "De 50.001 a 100.000"
quietly replace b = 2 if p1 == "De 100.001 a 500.000"
quietly replace b = 3 if p1 == "Más de 500.000"
quietly replace b = 4 if p1 == "Total"
quietly keep if b > 0
gen double x = v1
keep prov b x
quietly reshape wide x, i(prov) j(b)
assert _N == 52 & !missing(x4)
forvalues j = 1/3 {
    capture confirm variable x`j'
    if _rc gen double x`j' = 0
    quietly replace x`j' = 0 if missing(x`j')
}
gen double val = 100 * (((0 + x1) + x2) + x3) / x4
gen variable = "urban50"
gen long table = 2917
keep variable prov val table
quietly append using `COV'
quietly save `COV', replace

* 82285: "<area>. <measure>. <indicator>. <prices>"
ine_series using "$RAW/ine/ine_82285_2007.json"
ine_parts name, gen(p)
code_of p0, codes(`CODE')
quietly keep if !missing(prov) & p1 == "Dato base"
assert nv >= 1
isid prov
gen double val = v1
gen variable = "gdppc"
gen long table = 82285
keep variable prov val table
quietly append using `COV'

* every variable covers the 50 provinces of the analysis
foreach v in unemp factr constr urban50 gdppc {
    quietly count if variable == "`v'" & inrange(prov, 1, 50)
    assert r(N) == 50
}
isid variable prov
quietly merge m:1 prov using `PNAME', assert(match using) keep(match) nogenerate
pyfloat val, gen(t) dec(6)
csvfield pname, gen(pq)
gen strL line = strtrim(string(prov, "%2.0f")) + "," + pq + "," + variable + ",2007," + t + "," ///
    + strtrim(string(table, "%6.0f"))
sort variable prov
lines_write line using "$DER/ine/ine_province_covariates_2007.csv", ///
    header(prov,province,variable,year,value,table)
display as text "ine.do: 2 CSV files written to $DER/ine"
