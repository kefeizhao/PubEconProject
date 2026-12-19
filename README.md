# Scrolling Apart: Replication Package

The package rebuilds every number, table and figure of the paper from the raw data with
Stata 19 MP. It uses no user-written Stata commands.

```text
README.md
data/raw/        the data as downloaded (Section 1)
data/derived/    files written by the code
code/            the do-files (Section 2)
results/         tables, figures and logs written by the code (Section 3)
```

## How to use

Open Stata in this folder, the one that holds this file, and run `code/main.do`:

```stata
cd "<path to this folder>"
do code/main.do
```

`main.do` runs four parts in this order: `build`, `b2009`, `b2000` and `figures`
(Section 2). To run some of them only, set the global `PARTS` first, for example
`global PARTS "b2000 figures"`; each part needs the parts before it to have run once.

The online copy of the package leaves out `data/derived` (written by the code) and two
groups of raw files. Download them from their sources and put them in these folders before
running `main.do`:

| Folder | Files | Source |
| --- | --- | --- |
| `data/raw/pisa/` | `PUF_SPSS_COMBINED_CMB_STU_QQQ.zip`, `SPSS_STU_QQQ.zip` | OECD, PISA 2015 and PISA 2018 databases (www.oecd.org/pisa), student questionnaire data, SPSS |
| `data/raw/eurobarometer/` | the 13 Stata files `ZA<number>_v*.dta` listed in `36_eb_usage.do` | GESIS (search.gesis.org/research_data/ZA<number>) |

## 1. Data

Every file in `data/raw` is as delivered by its source (the INE responses are stored
uncompressed), except two tables made for this paper from public documents:
`cobertura/lte_coverage_reports.csv` and `phone_bans/phone_bans.csv`. Each source's own
terms of use apply to its files (the ESS data are licensed under CC BY-NC-SA 4.0).

| Folder | Source | Files | What the code takes |
| --- | --- | --- | --- |
| `cis/` | Centro de Investigaciones Sociológicas (CIS), <www.cis.es> | `MD2750`, `MD2915_mod`, `MD3117_A`, `MD3141`, `MD3242`, `MD3263`, `MD3411`, `MD3584`: microdata of the pre-election surveys of the general elections of 2008, 2011, 2015, 2016, April 2019, November 2019, 2023 and 2026 (fixed-width data file `DA<study>`, SPSS syntax `ES<study>`, questionnaire and codebook) | sex, age, left-right self-placement, vote, education, employment status, province, weight and the items listed in `02_preelection.do`; column positions from the SPSS syntax |
| | | `MD2948`, `MD2987`, `MD3038`, `MD3168`: barometers of June 2012, May 2013, September 2014 and February 2017 | internet and social-network use (`30_cis_internet.do`) |
| | | `MD3428`: study 3428, November 2023 | gender-equality attitudes (`31_gender_attitudes.do`) |
| | | `FID4542.dta`, `FID4553.dta`: extracts of the CIS integrated data file (FID), collection of monthly barometers, January 2009 – October 2026 (185 barometers) and January 2000 – October 2026 (283 barometers) | the variables listed in `03_fid_barometers.do`; study 3567, interviews without province and interviews in Ceuta and Melilla are dropped |
| | | `FID4543.dta`: FID extract of 25 youth surveys (ages 15–29), March 2002 – November 2009 | the variables listed in `04_fid_youth.do` |
| `cnmc/` | Comisión Nacional de los Mercados y la Competencia, open data (catalogodatos.cnmc.es), resource `84ad8266-b922-47f9-8d06-25a9a6cefb35`, API `datastore_search`, 25 November 2026 | `part_0.json` (records 1–32,000), `part_32000.json` (32,001–33,128): lines, accesses and base stations by province, operator and technology, 2007–2025 | all records; 50 provinces (Ceuta and Melilla left out) |
| `ine/` | Instituto Nacional de Estadística, Tempus API (servicios.ine.es/wstempus) | `ine_03003_2007_2022.json`: table 03003, Padrón, population on 1 January by province, age, nationality and sex, 2007–2022 (25 November 2026) | total, men and women, all ages and nationalities |
| | | `ine_65349_2007.json` (EPA rates by province and sex), `ine_80152_2007.json` (regional accounts, employment by province and branch), `ine_2917_2007.json` (Padrón, population by province and municipality size), `ine_82285_2007.json` (regional accounts, GDP per head by province); year 2007 (17 December 2026) | unemployment rate, women's activity rate, construction's share of employment, share of the population in municipalities over 50,000, GDP per head |
| `eurostat/` | Eurostat dissemination API (JSON-stat) | `isoc_r_iuse_i.json` (indicators I_IDAY, I_IUSE, I_IU3, I_IUX, I_IUSNET, I_IUCPP; % of individuals), `isoc_r_broad_h.json`, `isoc_r_iacc_h.json` (% of households) | Spain and its NUTS-2 regions, all years |
| `tich/` | INE, survey on ICT equipment and use in households (TIC-H), microdata, <www.ine.es/ftp/microdatos/tich/> | `datos_2006.zip` … `datos_2026.zip` | community, sex, age, weight, home internet access, last and frequency of internet use, connection type; the children's module (from 2007) |
| `pisa/` | OECD, PISA student questionnaire files (SPSS) | `PUF_SPSS_COMBINED_CMB_STU_QQQ.zip` (2015), `SPSS_STU_QQQ.zip` (2018) | Spain: region, sex, birth year, weight and the ICT items listed in `28_pisa_usage.do` |
| `pisa/inee/` | Instituto Nacional de Evaluación Educativa, PISA 2012 Spain | `Alumnos SPSS_ESP_STU12_DEC03_SPSS.sav` | the same items for 2012 (`35_pisa2012_pretrend.do`) |
| `ess/` | European Social Survey (ESS ERIC), Stata files | `ESS8e02_3-ESS9e03_3-ESS10e03_3-ESS10SCe03_2-ESS11e04_2.zip` (integrated file, rounds 8–11), `ESS country data - ES.zip` (Spain, all rounds) | round, country, sex, age, left-right self-placement, internet use and minutes online, weights; interview date (Spain file) |
| `eurobarometer/` | Standard Eurobarometer, GESIS (search.gesis.org) | 13 autumn waves, `ZA5449` (EB 74.2, 2010) … `ZA9130` (EB 104.1, 2025); the list is in `36_eb_usage.do` | country, weight, social-network use, left-right self-placement, sex, age |
| `gtrends/` | Google Trends (trends.google.com), exports of 5 December 2026 | 58 CSV files `time_series_ES-<region>_…csv`: monthly search interest, 2010–2026, for the 17 autonomous communities, Ceuta and Melilla; three queries per region (feminismo, denuncias falsas, violencia de género and Vox; Vox; feminismo and violencia de género), four files for Madrid | the 17 communities |
| `cobertura/` | Ministry reports "Informe de cobertura de banda ancha en España" (digital.gob.es) | 8 PDF editions, first half of 2013 to 30 June 2019; `lte_coverage_reports.csv`: the 4G (LTE) coverage of each province as printed in those reports (report, page, province, % of the population) | the CSV |
| `phone_bans/` | regional laws and decrees (official bulletins) | `phone_bans.csv`: school phone rules of the 17 autonomous communities (instrument, article, bulletin, dates in force, school levels, source URL) | the dates in force |

## 2. Code

| File | What it does |
| --- | --- |
| `code/main.do` | finds the package folder, sets the paths and runs the parts `build`, `b2009`, `b2000` and `figures` |
| `code/build/tools.do` | programs of the build: a JSON reader (`json_load`) and the writing of CSV files with the number format and rounding of the original files |
| `code/build/unzip.do` | unpacks the TIC-H, PISA 2015 and 2018 and ESS archives into `data/derived/tich`, `pisa` and `ess` |
| `code/build/cnmc.do` | CNMC records → `data/derived/cnmc`: the records as CSV; Movistar's and its rivals' shares of fixed broadband and the cable share by province in 2007 (`C_p` is the rival share); fast lines (fiber, and cable from 2010) per 100 people and 4G stations per 100,000 people by province and year; teen exposure `E_pc`, the fast lines per 100 people summed over the ages 13–18 that fall in 2010–2016 and divided by 6, by province and birth year 1980–2007; the population implied by the penetration rates |
| `code/build/ine.do` | INE tables → `data/derived/ine`: population by province and year; five 2007 characteristics of the provinces |
| `code/build/eurostat.do` | Eurostat tables → `data/derived/eurostat/eurostat_regional_ict_ES.csv` |
| `code/run_steps.do` | runs the analysis steps of one run and writes `RUN_SUMMARY.txt` (and `FAILED.txt` if a step failed) in its log folder |
| `code/analysis/01_exposure.do` … `05_analysis_data.do` | the analysis data: province attributes and `E_pc` (01); the pre-election surveys (02), the barometers (03) and the youth surveys (04), each with teen exposure attached by `merge_exposure.do`; the stacked estimation file with treatment, instrument and fixed effects (05) |
| `code/analysis/06_audit.do` … `37_design_checks.do` | the estimates; each file states its question, inputs and outputs in its header, and `run_steps.do` lists them |
| `code/analysis/programs.do` | estimation programs (fixed effects, 2SLS, OLS) used by the steps |
| `code/paper_figures.do` | Figures 1–3 of the paper, redrawn from files in `results/b2000/output` |

The two runs differ only in the barometer extract:

| Run | Barometers | Steps | Data | Results |
| --- | --- | --- | --- | --- |
| `b2009` | FID4542, from January 2009 | 01–22 | `data/derived/b2009` | `results/b2009` |
| `b2000` | FID4553, from January 2000 | 01–37 | `data/derived/b2000` | `results/b2000` |

Step 23 of `b2000` also reads the barometer file of `b2009`. Every step fixes its random seeds.

## 3. Results

| Folder | Contents |
| --- | --- |
| `results/b2009/output`, `results/b2000/output` | result files of the steps (`.csv`, and `.dta` read by later steps) |
| `results/b2009/figures`, `results/b2000/figures` | figures of the steps (`.png`) |
| `results/b2009/logs`, `results/b2000/logs` | one log per step, `RUN_SUMMARY.txt` |
| `results/paper` | `Figure1`–`Figure3` (`.pdf`, `.png`) |
| `results/logs` | logs of the build and of `paper_figures.do` |

## 4. Exhibits of the paper

Files in `results/`; the step that writes each file is in brackets. `b2009` and `b2000` are
the two runs (Section 2).

| Exhibit | Files |
| --- | --- |
| Figure 1 | `paper/Figure1.pdf`, drawn by `paper_figures.do` from `b2000/output/amplification_barometers.dta` and `preelection_gaps.dta` [13] |
| Figure 2 | `paper/Figure2.pdf`, from `b2000/output/rollout_by_C.dta` (Panel A) and `exposure_by_cohort_C.dta` (Panel B) [15] |
| Figure 3 | `paper/Figure3.pdf`, from `b2000/output/movers_cohort_gap.dta` [23] |
| Table 1 | `b2009/output/main_results.csv` [10]; `bounds.csv`, `panel_structure.csv` [15] |
| Table 2 | Panel A: `b2009/output/age_windows.csv` [17]; Panel B: `b2009/output/alt_exposure.csv` [18] |
| Table 3 | Panels A–C: `b2009/output/checks.csv` and, for the rows with barometers from 2000, `b2000/output/checks.csv` [11]; Panel D: `b2000/output/dc_controls.csv` [37] |
| Table 4 | Panel A: `b2000/output/tich_t1.csv`, `tich_decision.csv` [27]; Panels B–C: `b2000/output/t5_results.csv`, `t5_decision.csv` [31] |
| Section I, numbers in the text | `b2009/output/instrument_summary.csv`, `rollout_by_C.csv`, `exposure_by_cohort_C.csv`, `panel_structure.csv`, `panel_by_cohort.csv` [15] |

Online appendix:

| Exhibit | Files |
| --- | --- |
| Figure OA1 | `b2009/figures/fig_dose_rf_segments.png` [16] |
| Table OA1 | `b2009/output/dose_results.csv` [12] |
| Table OA2 | `b2009/output/dose_results.csv` [12] |
| Table OA3 | `b2009/output/period_split.csv` [19] |
| Table OA4 | `b2009/output/ext_cohort_rule.csv` [20], `age_bands.csv` [21] |
| Table OA5 | `b2000/output/dc_windows.csv` [37] |
| Table OA6 | `b2000/output/dc_balance.csv` [37] |
| Table OA7 | `b2000/output/dc_controls.csv` [37] |
| Figure OA2 | `b2000/figures/fig_exposure_es.png`, `b2000/output/exposure_es_tests.csv` [22] |
| Figure OA3 | `b2000/figures/slide_who_moved.png` [16] |
| Figure OA4 | `b2000/figures/fig_barometers_amp.png` [16], `b2000/output/amplification_results.csv` [13] |
| Table OA8 | `b2000/output/dc_ess_rounds.csv`, `dc_ess_tests.csv` [37] |
| Table OA9 | `b2000/output/dc_ess_domicil.csv` [37] |
| Table OA10 | `b2000/output/phase_men_dk.csv`, `phase_men_bound.csv` [24] |
| Table OA11 | `b2000/output/phase_men_social.csv` [24] |
| Table OA12 | `b2000/output/movers_newcomers.csv` [23] |
| Table OA13 | `b2000/output/phase_women.csv` [24] |
| Figure OA5 | `b2000/figures/fig_tich_t1.png` [27] |
| Table OA14 | `b2000/output/tich_t1.csv` [27] |
| Table OA15 | `b2000/output/pisa_t1.csv` [28], `pisa12_pretrend.csv` [35] |
| Figure OA6 | `b2000/figures/fig_ess_t3.png`, `b2000/output/ess_t3.csv`, `ess_decision.csv` [29] |
| Figure OA7 | `b2000/figures/fig_eb_t3.png`, `b2000/output/eb_decision.csv` [36]; `b2000/figures/fig_eb_t3_eu27.png`, `b2000/output/eb_decision_eu27.csv` [36b] |
| Figure OA8 | `b2000/figures/fig_lte_es.png`, `b2000/output/lte_decision.csv` [34] |
| Figure OA9 | `b2000/figures/fig_cis_net_gaps.png`, `b2000/output/cis_net_decision.csv` [30] |
| Figure OA10 | `b2000/figures/fig_ban_ri.png`, `b2000/output/ban_decision.csv` [32] |
| Figure OA11 | `b2000/figures/fig_gt_timing_c11.png`, `b2000/output/gt_decision_c11.csv` [33b] |
| Figure OA12 | `b2000/figures/fig_usage_pilot.png`, `b2000/output/usage_pilot.csv` [25] |
| Table OA16 | `b2000/output/platform_gaps.csv` [26] |
| Figure OA13 | `b2000/figures/fig_t5_gaps_2023.png` [31] |
