*==============================================================================
* main.do -- Scrolling Apart: replication package (Stata 19 MP)
*
* Run from the package folder, the one that holds README.md:
*     cd "<package folder>"
*     do code/main.do
*
* Parts, in this order
*   build    code/build: the CNMC, INE and Eurostat JSON files converted to the CSV files the
*            analysis reads, and the TIC-H, PISA and ESS archives unpacked (data/derived)
*   b2009    code/run_steps.do with the CIS barometers from January 2009 (FID4542):
*            steps 01-22; data/derived/b2009, results/b2009
*   b2000    code/run_steps.do with the CIS barometers from January 2000 (FID4553):
*            steps 01-37; data/derived/b2000, results/b2000 (step 23 reads the barometer file
*            of b2009)
*   figures  code/paper_figures.do: Figures 1-3 of the paper from results/b2000 (results/paper)
* To run some parts only, set the global PARTS before calling this file, for example
*     global PARTS "b2000 figures"
* Each part needs the ones before it to have run once.
*==============================================================================
version 19
clear all
set more off
set varabbrev off

*------------------------------------------------------------------ the package folder
* the current folder, or its parent if Stata was started in code/
local here = subinstr(`"`c(pwd)'"', "\", "/", .)
local PKG ""
capture confirm file "`here'/README.md"
if !_rc {
    capture confirm file "`here'/code/main.do"
    if !_rc local PKG "`here'"
}
if "`PKG'" == "" {
    local up = substr("`here'", 1, strrpos("`here'", "/") - 1)
    capture confirm file "`up'/README.md"
    if !_rc {
        capture confirm file "`up'/code/main.do"
        if !_rc local PKG "`up'"
    }
}
if "`PKG'" == "" {
    display as error "Run main.do from the package folder (the one with README.md):"
    display as error `"    cd "<package folder>""'
    display as error "    do code/main.do"
    exit 601
}
global PKG "`PKG'"
global RAW "$PKG/data/raw"
global DER "$PKG/data/derived"
global ST  "$PKG/code/analysis"
global RES "$PKG/results"
capture mkdir "$DER"
capture mkdir "$RES"
capture mkdir "$RES/logs"

* settings meant for test runs, which would change the results, are cleared
foreach g in STEPS MN_REPS CN_REPS T5_REPS T1_STAGE T3_STAGE T3EB_STAGE GT_MINUS RUN_FAILED RUN_STOPPED {
    global `g'
}
* steps 22, 32 and 34 estimate every piece afresh
global ES_REDO 1

local parts "$PARTS"
if "`parts'" == "" local parts "build b2009 b2000 figures"
foreach p of local parts {
    if !inlist("`p'", "build", "b2009", "b2000", "figures") {
        display as error "global PARTS: `p' is not one of build, b2009, b2000, figures"
        exit 198
    }
}
local start "`c(current_date)' `c(current_time)'"
local report

*------------------------------------------------------------------ build
if `: list posof "build" in parts' {
    do "$PKG/code/build/tools.do"
    foreach f in unzip cnmc ine eurostat {
        capture log close build
        log using "$RES/logs/build_`f'.log", replace text name(build)
        capture noisily do "$PKG/code/build/`f'.do"
        local rc = _rc
        capture log close build
        if `rc' {
            display as error "code/build/`f'.do failed with r(`rc'); see results/logs/build_`f'.log"
            exit `rc'
        }
    }
    local report "`report' build:ok"
}

*------------------------------------------------------------------ the two runs
foreach run in b2009 b2000 {
    if !`: list posof "`run'" in parts' continue
    global STEPS
    global BAR = cond("`run'" == "b2000", "4553", "4542")
    do "$PKG/code/run_steps.do"
    if "$RUN_STOPPED" == "1" {
        display as error "`run' stopped in a data-building step (see results/`run'/logs/FAILED.txt)"
        exit 459
    }
    if "$RUN_FAILED" == "" local report "`report' `run':ok"
    else                   local report "`report' `run':see_results/`run'/logs/FAILED.txt"
}

*------------------------------------------------------------------ figures of the paper
if `: list posof "figures" in parts' {
    capture log close build
    log using "$RES/logs/paper_figures.log", replace text name(build)
    capture noisily do "$PKG/code/paper_figures.do"
    local rc = _rc
    capture log close build
    if `rc' {
        display as error "code/paper_figures.do failed with r(`rc'); see results/logs/paper_figures.log"
        exit `rc'
    }
    local report "`report' figures:ok"
}

foreach g in BAR STEPS ES_REDO RUN_FAILED RUN_STOPPED {
    global `g'
}
display as text _n "==== main.do: started `start', finished `c(current_date)' `c(current_time)'"
foreach r of local report {
    display as text "  " subinstr("`r'", ":", ": ", 1)
}
