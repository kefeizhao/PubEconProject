*==============================================================================
* unzip.do -- the archives the analysis reads, unpacked
*
* Input   $RAW/tich/datos_<year>.zip, 2006-2026: INE TIC-H microdata; each holds a second
*           archive with the survey files and, for 2006-2018, the record layout (Excel)
*         $RAW/pisa/PUF_SPSS_COMBINED_CMB_STU_QQQ.zip (PISA 2015, OECD student file)
*         $RAW/pisa/SPSS_STU_QQQ.zip (PISA 2018, OECD student file)
*         $RAW/ess/ESS8e02_3-ESS9e03_3-ESS10e03_3-ESS10SCe03_2-ESS11e04_2.zip (ESS rounds 8-11)
*         $RAW/ess/ESS country data - ES.zip (ESS, Spain, all rounds)
* Output  $DER/tich/extracted/<year>/: the layout and datos_tich<year>/ (2006-2018), or
*           FicheroCuestionario/ (household and person file, 2019-2026)
*         $DER/pisa/extracted/2015/ and $DER/pisa/extracted/2018/STU/
*         $DER/ess/extracted/ (rounds 8-11) and $DER/ess/es_only/ (Spain)
*==============================================================================
version 19

* unzip_to "<archive>" "<folder>": unpack the archive into the folder (made if needed)
capture program drop unzip_to
program define unzip_to
    args zip dir
    confirm file `"`zip'"'
    local here `"`c(pwd)'"'
    capture mkdir `"`dir'"'
    quietly cd `"`dir'"'
    capture noisily unzipfile `"`zip'"', replace
    local rc = _rc
    quietly cd `"`here'"'
    if `rc' exit `rc'
end

*------------------------------------------------------------------ TIC-H
capture mkdir "$DER/tich"
capture mkdir "$DER/tich/extracted"
forvalues y = 2006/2026 {
    local Y "$DER/tich/extracted/`y'"
    unzip_to "$RAW/tich/datos_`y'.zip" "`Y'"
    if `y' <= 2018 unzip_to "`Y'/datos_tich`y'.zip" "`Y'/datos_tich`y'"
    else           unzip_to "`Y'/FicheroCuestionario.zip" "`Y'/FicheroCuestionario"
}

*------------------------------------------------------------------ PISA 2015 and 2018
capture mkdir "$DER/pisa"
capture mkdir "$DER/pisa/extracted"
unzip_to "$RAW/pisa/PUF_SPSS_COMBINED_CMB_STU_QQQ.zip" "$DER/pisa/extracted/2015"
unzip_to "$RAW/pisa/SPSS_STU_QQQ.zip" "$DER/pisa/extracted/2018"

*------------------------------------------------------------------ ESS
capture mkdir "$DER/ess"
unzip_to "$RAW/ess/ESS8e02_3-ESS9e03_3-ESS10e03_3-ESS10SCe03_2-ESS11e04_2.zip" "$DER/ess/extracted"
unzip_to "$RAW/ess/ESS country data - ES.zip" "$DER/ess/es_only"

* the files the steps read
forvalues y = 2006/2018 {
    local t "$DER/tich/extracted/`y'/datos_tich`y'/Fichero Cuestionario `y'.txt"
    capture confirm file "`t'"
    if _rc confirm file "$DER/tich/extracted/`y'/datos_tich`y'/datos_tich`y'/Fichero Cuestionario `y'.txt"
}
forvalues y = 2019/2026 {
    confirm file "$DER/tich/extracted/`y'/FicheroCuestionario/STATA/TICHcuestionario_`y'.dta"
}
confirm file "$DER/pisa/extracted/2015/CY6_MS_CMB_STU_QQQ.sav"
confirm file "$DER/pisa/extracted/2018/STU/CY07_MSU_STU_QQQ.sav"
confirm file "$DER/ess/extracted/ESS8e02_3-ESS9e03_3-ESS10e03_3-ESS10SCe03_2-ESS11e04_2.dta"
confirm file "$DER/ess/es_only/ESS country data - ES.dta"
display as text "unzip.do: TIC-H 2006-2026, PISA 2015 and 2018, ESS unpacked in $DER"
