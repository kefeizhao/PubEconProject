*==============================================================================
* run_steps.do -- the analysis steps of one run; called by main.do with the global BAR set
*
*   BAR 4542  CIS barometers from January 2009 (FID4542): steps 01-22
*             data in data/derived/b2009, results in results/b2009
*   BAR 4553  CIS barometers from January 2000 (FID4553): steps 01-37
*             data in data/derived/b2000, results in results/b2000
* Everything else is the same in the two runs.
*
* Steps (code/analysis)
*   01_exposure        province attributes and province x cohort teen exposure E_pc
*   02_preelection     8 CIS pre-election surveys (2008-2026), read from the raw ASCII files
*   03_fid_barometers  CIS barometers (FID4542: Jan 2009 - Oct 2026; FID4553: Jan 2000 - Oct 2026)
*   04_fid_youth       FID4543: 25 CIS youth surveys (ages 15-29), 2002-2009
*   05_analysis_data   pre-election surveys and barometers stacked; treatment, instrument, FE ids
*   06_audit           checks of the built data (codes, province mapping, E_pc, C_p, D, Z)
*   07_exposure_alt    alternative exposure measures from the CNMC records
*   10_main            first stage, reduced form, 2SLS, OLS, AR sets
*   11_checks          event study, same-age placebos, youth placebo, by sex, other outcomes
*   12_dose_response   marginal effect of exposure by dose
*   13_amplification   barometers: young and older series, the 2018 timing, the mode switch
*   14_export          the pre-election data and the ages 19-30 sample as CSV files
*                      (data/derived/<run>/export)
*   15_describe        sample counts, bounds, variable dictionary, rollout and panel tables
*   16_figures         figures of the main results (results/<run>/figures)
*   17_age_windows     main 2SLS for upper age limits 24-30, both cohort rules, all samples
*   18_alt_exposure    the main test with the alternative exposure measures of step 07
*   19_period_split    before and after December 2018
*   20_ext_cohort_rule  ages 19-30 without the cohorts whose teen years fell after 2016
*   21_age_bands       age-matched panels
*   22_exposure_event_study  event study in the age at which fast broadband reached the province
*   23_movers_newcomers  [BAR 4553] people adult before 2018 and newcomers; reads the barometer
*                      file of the FID4542 run (data/derived/b2009/barometers.dta)
*   24_phase_channels  [BAR 4553] feminist identity 2015-19; don't know; trimming bounds; social
*                      media gradient for men
*   25_usage_pilot     [BAR 4553] the rollout and internet use by region (Eurostat)
*   26_platform_pilot  [BAR 4553] platforms followed for political information (study 3584)
*   27_tich_usage      [BAR 4553] the rollout and young people's internet use (INE TIC-H 2006-2026)
*   28_pisa_usage      [BAR 4553] time online at 15 (PISA 2015 and 2018)
*   29_ess_usage       [BAR 4553] time online and the youth gender gap across Europe (ESS 8-11)
*   30_cis_internet    [BAR 4553] young social-network users and others, CIS barometers 2948,
*                      2987, 3038, 3168, and the 2023 and 2026 pre-election surveys
*   31_gender_attitudes  [BAR 4553] feminist self-definition 2015-19; study 3428 (November 2023)
*   32_phone_bans      [BAR 4553] school phone bans and the gap of the cohorts schooled under
*                      them; randomization inference; TIC-H first stage
*   33_gtrends         [BAR 4553] Google Trends by autonomous community
*   33b_gtrends_11     [BAR 4553] step 33 with 11 communities (outputs with the suffix _c11)
*   34_lte_event_study [BAR 4553] event study in the age at which 4G covered the province
*   35_pisa2012_pretrend [BAR 4553] PISA 2012 (INEE file) beside PISA 2015
*   36_eb_usage        [BAR 4553] daily social-network use and the youth gender gap across the
*                      EU, 13 autumn Standard Eurobarometer waves 2010-2025
*   36b_eb_eu27        [BAR 4553] step 36 with the 27 EU member states (suffix _eu27)
*   37_design_checks   [BAR 4553] balance of the 2007 instrument, exposure at ages 19-24 and
*                      13-24, timing of the break in the ESS Spain samples
* programs.do (estimation programs) and merge_exposure.do (attaches E_pc to a survey) are
* called by the steps.
*
* Each step writes its log in results/<run>/logs. A failed step does not stop the run, except
* the data-building steps 01-05; a step that reads the output files of a step that failed in
* this run is skipped. results/<run>/logs/RUN_SUMMARY.txt gives the status of every step, and
* FAILED.txt lists the steps that failed or were skipped.
*==============================================================================
version 19
clear all
set more off
set varabbrev off
set maxvar 10000

if !inlist("$BAR", "4542", "4553") {
    display as error "global BAR must be 4542 or 4553"
    exit 198
}
local run = cond("$BAR" == "4553", "b2000", "b2009")
global SD  "$DER/`run'"
global SO  "$RES/`run'/output"
global SL  "$RES/`run'/logs"
global FIG "$RES/`run'/figures"
global BAR0 = cond("$BAR" == "4553", 2000, 2009)     // first barometer year
global ES0  = cond("$BAR" == "4553", 1970, 1978)     // first cohort of the pooled event study:
                                                     // the first observed in two interview years at ages 19-30
capture mkdir "$DER"
capture mkdir "$RES"
capture mkdir "$RES/`run'"
capture mkdir "$SD"
capture mkdir "$SO"
capture mkdir "$SL"
capture mkdir "$SD/export"
capture mkdir "$FIG"

do "$ST/programs.do"

* set the global STEPS before calling this file to run a subset
if "$STEPS" == "" {
    global STEPS "01_exposure 02_preelection 03_fid_barometers 04_fid_youth 05_analysis_data 06_audit 07_exposure_alt 10_main 11_checks 12_dose_response 13_amplification 14_export 15_describe 16_figures 17_age_windows 18_alt_exposure 19_period_split 20_ext_cohort_rule 21_age_bands 22_exposure_event_study"
    if "$BAR" == "4553" global STEPS "$STEPS 23_movers_newcomers 24_phase_channels 25_usage_pilot 26_platform_pilot 27_tich_usage 28_pisa_usage 29_ess_usage 30_cis_internet 31_gender_attitudes 32_phone_bans 33_gtrends 33b_gtrends_11 34_lte_event_study 35_pisa2012_pretrend 36_eb_usage 36b_eb_eu27 37_design_checks"
}
* the data-building steps: if one fails, no later step can run
local BUILD "01_exposure 02_preelection 03_fid_barometers 04_fid_youth 05_analysis_data"
* steps that read the output files of another step (besides the data of steps 01-05); they are
* skipped if that step failed in this run
local N_15_describe          "10_main 11_checks"
local N_16_figures           "11_checks 12_dose_response 13_amplification"
local N_18_alt_exposure      "07_exposure_alt"
local N_28_pisa_usage        "27_tich_usage"
local N_32_phone_bans        "27_tich_usage"
local N_35_pisa2012_pretrend "28_pisa_usage"
local N_36b_eb_eu27       "36_eb_usage"
local N_37_design_checks     "07_exposure_alt 10_main"

capture erase "$SL/FAILED.txt"
local failed
local stopped 0
timer clear 100
timer on 100
file open runsum using "$SL/RUN_SUMMARY.txt", write replace
file write runsum "Scrolling Apart, FID$BAR, started `c(current_date)' `c(current_time)'" _n _n
file close runsum
foreach f of global STEPS {
    local need `N_`f''
    local miss : list need & failed
    if "`miss'" != "" {
        display as error "`f' skipped: it reads the output of `miss', which failed in this run"
        local failed `failed' `f'
        local why_`f' "skipped: it reads the output of `miss', which failed"
        file open runsum using "$SL/RUN_SUMMARY.txt", write append
        file write runsum "`f'" _col(28) "SKIPPED (`miss' failed)" _n
        file close runsum
        continue
    }
    capture log close step
    log using "$SL/`f'.log", replace text name(step)
    display as text "==== `f' ====  " c(current_date) " " c(current_time)
    timer clear 99
    timer on 99
    capture noisily do "$ST/`f'.do"
    local rc = _rc
    capture log close step
    timer off 99
    quietly timer list 99
    local mins = strtrim(string(r(t99) / 60, "%9.1f"))
    file open runsum using "$SL/RUN_SUMMARY.txt", write append
    if `rc' file write runsum "`f'" _col(28) "FAILED r(`rc')" _col(48) "`mins' min" _n
    else    file write runsum "`f'" _col(28) "ok" _col(48) "`mins' min" _n
    file close runsum
    if `rc' {
        display as error "`f' failed with r(`rc'); see `f'.log"
        local failed `failed' `f'
        local why_`f' "failed with r(`rc'); see `f'.log"
        if `: list f in BUILD' {
            local stopped 1
            display as error "`f' builds data that every later step reads: the run stops here"
            continue, break
        }
    }
}
timer off 100
quietly timer list 100
local hrs = strtrim(string(r(t100) / 3600, "%7.2f"))
file open runsum using "$SL/RUN_SUMMARY.txt", write append
file write runsum _n "Finished `c(current_date)' `c(current_time)' (`hrs' hours)." _n
if "`failed'" == "" file write runsum "Every step ran." _n
else                file write runsum "Did not run: `failed' (see FAILED.txt)." _n
if `stopped'        file write runsum "The run stopped after a data-building step failed; the steps after it did not run." _n
file close runsum
if "`failed'" != "" {
    file open errf using "$SL/FAILED.txt", write replace
    foreach f of local failed {
        file write errf "`f' `why_`f''" _n
    }
    if `stopped' file write errf "The run stopped there; the steps after it did not run." _n
    file close errf
}
global RUN_FAILED "`failed'"
global RUN_STOPPED "`stopped'"
type "$SL/RUN_SUMMARY.txt"
