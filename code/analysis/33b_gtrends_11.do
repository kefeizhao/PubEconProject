*==============================================================================
* 33b_gtrends_11.do -- T2c with 11 communities: feminismo
*
* In step 33 a term is analysed only if at least 12 of the 17 communities have a usable
* series. In the export without Vox, feminismo is usable in 11 (Andalucia, Aragon, Canarias,
* Castilla y Leon, Castilla-La Mancha, Cataluna, Comunitat Valenciana, Galicia, Madrid,
* Murcia, Pais Vasco); the other six have more than 10% zero months (Google's privacy
* threshold). So step 33 does not analyse feminismo and its Part B does not run.
*
* What changes. Only the number of communities needed to analyse a term: 11 instead of 12.
* This file sets the global GT_MINUS to 11 and runs 33_gtrends.do unchanged otherwise: the same
* usable-series rule (at most 10% zero months and a highest month of at least 20 in
* 2015-2024), the same windows, statistics, seed and reading rules A and B. 11 is the number
* of usable feminismo series; no other threshold is run. Outputs carry the suffix _c11, so
* the files of step 33 are not overwritten.
*
* Reading. Rules A and B of step 33, with 11 in place of 12. With 11 communities a two-sided
* test at 5% detects only a large rank correlation (about |rho| > 0.6). Violencia de genero
* stays below 11 usable communities (6), so its pairs do not run.
*
* Output: $SD/gt_series_c11.dta, $SD/gt_regional_c11.dta, $SO/gt_quality_c11.csv,
*         $SO/gt_timing_c11.csv, $SO/gt_regional_c11.csv, $SO/gt_tests_c11.csv,
*         $SO/gt_halfyear_c11.csv, $SO/gt_decision_c11.csv, $FIG/fig_gt_timing_c11.png
*==============================================================================
if "$BAR" != "4553" {
    display as text "33b_gtrends_11 runs in the long run only; skipped"
    exit
}
global GT_MINUS 11
capture noisily do "$ST/33_gtrends.do"
local rc = _rc
global GT_MINUS
if `rc' exit `rc'
display as result "33b: outputs in $SO/gt_*_c11.csv"
