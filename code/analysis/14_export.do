*==============================================================================
* 14_export.do -- CSV copies of analysis data ($SD/export)
*==============================================================================
use "$SD/preelection.dta", clear
sort study row_in_study
export delimited using "$SD/export/preelection_stata.csv", replace nolabel

use "$SD/analysis.dta", clear
keep if inlist(source, 1, 2) & inrange(age, 19, 30) & cohort_modal <= 2003
keep source study year prov female age cohort_modal ideol ideol_dk E_modal W_modal Cz D_modal Z_modal Zlev
export delimited using "$SD/export/analysis_19_30.csv", replace nolabel
display "exported rows: " _N
