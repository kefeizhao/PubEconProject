*==============================================================================
* eurostat.do -- the Eurostat data in the file the analysis reads
*
* Input   $RAW/eurostat/isoc_r_iuse_i.json, isoc_r_broad_h.json, isoc_r_iacc_h.json:
*           Eurostat regional ICT tables for Spain and its NUTS-2 regions (JSON-stat 2.0)
* Output  $DER/eurostat/eurostat_regional_ict_ES.csv: one row per value: table, indicator
*           (households for the two household tables), unit, geo, year, value, flag
* Rules   A value's position in the table gives its category in each dimension, the last
*         dimension changing fastest. Rows are sorted by table, indicator, geo and year.
*==============================================================================
version 19
capture mkdir "$DER/eurostat"

tempfile ALL
local first 1
foreach t in isoc_r_iuse_i isoc_r_broad_h isoc_r_iacc_h {
    json_load using "$RAW/eurostat/`t'.json"

    * the dimensions, in order, and their sizes
    quietly count if ustrregexm(path, "^id/[0-9]+$")
    local J = r(N)
    local ids
    local sizes
    forvalues j = 0/`=`J' - 1' {
        quietly levelsof value if path == "id/`j'", local(x) clean
        assert `: word count `x'' == 1
        local ids `ids' `x'
        quietly levelsof value if path == "size/`j'", local(x) clean
        assert `: word count `x'' == 1
        local sizes `sizes' `x'
    }

    * the position of each category in its dimension
    tempfile C F
    preserve
    quietly keep if ustrregexm(path, "^dimension/[^/]+/category/index/[^/]+$")
    gen dim  = ustrregexs(1) if ustrregexm(path, "^dimension/([^/]+)/category/index/([^/]+)$")
    gen code = ustrregexs(2) if ustrregexm(path, "^dimension/([^/]+)/category/index/([^/]+)$")
    assert type == "n"
    gen long pos = real(value)
    keep dim code pos
    isid dim pos
    quietly save `C'
    restore

    * the flags of the values that have one
    preserve
    quietly keep if ustrregexm(path, "^status/[^/]+$")
    gen fk = substr(path, 8, .)
    rename value flag
    keep fk flag
    isid fk
    quietly save `F'
    restore

    * the values
    quietly keep if ustrregexm(path, "^value/[^/]+$")
    gen fk = substr(path, 7, .)
    isid fk
    quietly merge 1:1 fk using `F', keep(master match) nogenerate
    quietly replace flag = "" if missing(flag)
    assert ustrregexm(fk, "^[0-9]+$")
    gen double n = real(fk)
    local J : word count `ids'
    forvalues j = `J'(-1)1 {
        local k : word `j' of `ids'
        local z : word `j' of `sizes'
        gen long pos_`k' = mod(n, `z')
        quietly replace n = floor(n / `z')
    }
    foreach k of local ids {
        gen dim = "`k'"
        rename pos_`k' pos
        quietly merge m:1 dim pos using `C', keep(master match)
        assert _merge == 3
        drop _merge dim pos
        rename code c_`k'
    }
    gen table = "`t'"
    local has : list posof "indic_is" in ids
    if `has' gen indicator = c_indic_is
    else     gen indicator = "households"
    local has : list posof "unit" in ids
    if `has' gen unit = c_unit
    else     gen unit = ""
    gen geo = c_geo
    gen int year = real(c_time)
    assert !missing(year) & year == floor(year)

    * the value as Python wrote the number it read (28.50 -> 28.5)
    assert inlist(type, "n", "z")
    gen vtext = cond(type == "n", value, "")
    assert ustrregexm(vtext, "^-?[0-9]{1,15}$") | ustrregexm(vtext, "^-?[0-9]{1,10}\.[0-9]{1,5}$") if type == "n"
    assert real(vtext) == 0 | abs(real(vtext)) >= 0.0001 if type == "n"
    quietly replace vtext = ustrregexrf(vtext, "0+$", "") if strpos(vtext, ".")
    quietly replace vtext = vtext + "0" if substr(vtext, -1, 1) == "."
    keep table indicator unit geo year vtext flag
    if !`first' quietly append using `ALL'
    quietly save `ALL', replace
    local first 0
}

isid table indicator geo year
sort table indicator geo year
foreach v in table indicator unit geo flag {
    csvfield `v', gen(q_`v')
}
gen strL line = q_table + "," + q_indicator + "," + q_unit + "," + q_geo + "," ///
    + strtrim(string(year, "%4.0f")) + "," + vtext + "," + q_flag
lines_write line using "$DER/eurostat/eurostat_regional_ict_ES.csv", ///
    header(table,indicator,unit,geo,year,value,flag)
display as text "eurostat.do: " _N " rows written to $DER/eurostat/eurostat_regional_ict_ES.csv"
