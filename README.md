# SPiCT assessment template (ICES TAF)

ICES [Transparent Assessment Framework](https://taf.ices.dk) template for a [SPiCT](https://github.com/DTUAqua/spict) surplus-production stock assessment.

The repository contains a worked example of the Northeast Arctic golden redfish (*Sebastes norvegicus*, reg.27.1-2) assessment, using the model configuration agreed at the 2026 benchmark (WKBWNG). The management settings also demonstrate biennial advice and an additional custom harvest control rule (HCR), which are not part of the official golden redfish advice configuration.

To adapt the template to another stock, replace the input data in `bootstrap/initial/data/`, update `bootstrap/DATA.bib`, and review the data processing, model configuration, management settings, advice calculations and reporting metadata described below. The worked example is not a universal model configuration.

## Running

Install the required R packages (see Software), then run from the repository root:

```r
library(icesTAF)
taf.bootstrap()
sourceAll()
```

This prepares the input files in `bootstrap/data/` and runs the four main TAF scripts in sequence. Alternatively, run the stages individually:

```r
source("data.R")
source("model.R")
source("output.R")
source("report.R")
```

Rerun `taf.bootstrap()` after changing the files in `bootstrap/initial/data/`. Individual scripts can be rerun when their required inputs are available.

## Structure

```text
.
├── data.R
├── data_obs.R
├── data_spict_input.R
├── model.R
├── model_settings.R
├── model_fit.R
├── model_forecast.R
├── model_advice.R
├── utilities.R
├── output.R
├── report.R
└── bootstrap/
    ├── DATA.bib
    └── initial/data/
        ├── README.md
        ├── spict_config.R
        ├── GoldenRedfish_landings_for_SPiCT.txt
        └── reg-assessment-survey-indices-1991.rds
```

The bootstrap process and scripts generate `bootstrap/data/`, `data/`, `model/`, `output/` and `report/`.

## Scripts

### data.R

Runs `data_obs.R` and `data_spict_input.R` in sequence and creates the `data/` directory.

### data_obs.R

Reads and processes the catch and abundance index data from `bootstrap/data/`. For the golden redfish example, it reads `GoldenRedfish_landings_for_SPiCT.txt` and `reg-assessment-survey-indices-1991.rds`, checks the catch totals and standardizes the selected abundance index and its uncertainty. Writes `data/catches.csv` and `data/index.csv`.

Adapt the file names, column names, catch aggregation, index standardization and other processing to the stock's data sources and assessment requirements.

### data_spict_input.R

Reads the processed catches and index and assembles the SPiCT observation input list (`obsC`, `timeC`, `obsI`, `timeI`, `stdevfacC` and `stdevfacI`). Catch uncertainty settings are read from `spict_config.R`. Writes `data/spict_input.rds`.

The example uses a single abundance index with observations at mid-year. For multiple indices, provide corresponding lists for `obsI` and `timeI`, and adapt the index uncertainty specification and data processing accordingly. Review observation timing and uncertainty for the stock.

### spict_config.R

Contains the stock-specific configuration in `bootstrap/initial/data/spict_config.R`: stock code, initial parameter values (`ini`), estimation phases (`phases`), priors, catch observation uncertainty settings, reference point type (`msytype`), and the number of retrospective years and hindcast peels.

The reference point type is set using `msytype <- "s"` (stochastic, the SPiCT default) or `msytype <- "d"` (deterministic). The exported reference points follow the type used in the fitted assessment.

Review these settings for each stock. Update `bootstrap/DATA.bib` to document the configuration and input data sources.

### model.R

Creates the `model/` directory and runs `model_settings.R`, `model_fit.R`, `model_forecast.R` and `model_advice.R` in sequence.

### model_settings.R

Reads `data/spict_input.rds` and the bootstrapped `spict_config.R`, applies the initial values, parameter phases, priors and reference point type, and checks the input with `check.inp()`. The observation uncertainty factors are applied in the sequence used by the original golden redfish assessment. Writes `model/input.rds`.

### model_fit.R

Fits SPiCT to `model/input.rds` with `fit.spict()` and runs the diagnostics:

- One-observation-ahead residuals (`calc.osa.resid()`).
- Process residuals (`calc.process.resid()`).
- Sensitivity to initial parameter values (`check.ini()`).
- Retrospective analysis (`retro()`).
- Hindcast analysis (`hindcast()`).

The retrospective and hindcast settings are defined in `spict_config.R` and loaded by `model_settings.R`. The script warns about non-convergence or non-finite parameter standard deviations. The fitted assessment and associated diagnostics are saved in `model/fit.rds`.

The stock assessor should review convergence, diagnostics and model suitability before using the assessment for advice.

### model_forecast.R

Runs the short-term forecast with `manage()` using `model/fit.rds`. The assessment year is the year after the last year of catch data, and the first advice year is the following year. Adjust these definitions if the assessment calendar differs.

The management duration is set at the top of the script:

```r
# 1 = annual advice; 2 = biennial advice
advice_duration <- 2
```

The management interval starts at the beginning of the first advice year and ends at the beginning of the year following the final advice year. The management evaluation time is the end of that interval.

The standard scenarios are `currentF` (status quo F), `Fmsy`, `noF` and `ices` (ICES advice rule). An additional custom HCR is defined using `add.man.scenario()`. It can be enabled or disabled with `custom_hcr`; its catch fractile, biomass threshold, biomass limit and title are defined in the script.

The biennial setting shown above and the additional custom HCR are demonstration settings. The official golden redfish advice is annual.

The management scenarios are saved in `model/management.rds`, separately from the fitted assessment.

### model_advice.R

Reads `model/management.rds` and constructs an annual catch options table for each advice year and management scenario. The advice basis, scenario labels, previous TAC and previous advice are defined at the top of the script. Review the labels when changing the management scenarios or catch fractiles.

The table contains annual catch, F/FMSY, B/BMSY, percentage changes in biomass, TAC and advice, and the probability of biomass below Blim. Relative biomass and fishing mortality are extracted at the end of each advice year. Biomass change follows the SPiCT management-summary convention, using the time step immediately before the start of the advice year and the end of that year.

For annual advice, catch is extracted from the SPiCT management prediction. For biennial advice, annual catches are extracted with `getAnnualCatch()` in `utilities.R`, using the projected biomass and fishing mortality at the model time steps. Each scenario is continued across both years.

Percentage changes in TAC and advice are missing when the corresponding reference value is zero or unavailable. The same previous TAC is used as the reference for both years. For the second advice year, advice change is calculated relative to the first-year catch of the selected advice basis. Review these conventions for the stock.

Writes `model/advice.rds`.

### utilities.R

Contains shared functions sourced by the scripts that use them:

- `spictRisk()`: calculates probabilities of biomass falling below biomass thresholds and fishing mortality exceeding fishing mortality thresholds for management scenarios. Ported unchanged from `src/spict_functions.R` in the AFWG golden redfish assessment repository. The function uses Blim = 0.3 BMSY and rounds probabilities internally to three decimal places. Review the thresholds for the stock.
- `getAnnualCatch()`: aggregates projected catch contributions over calendar years from biomass, fishing mortality and the SPiCT Euler time step. Used for multiannual management periods.

### output.R

Reads the processed catches, fitted assessment, management scenarios and advice table. Writes the following files to `output/`:

- `parameters.csv`: estimated model parameters and uncertainty.
- `reference_points.csv`: stochastic or deterministic reference points, according to the fitted model's `msytype`.
- `state.csv`: stock status estimates.
- `stock_timeseries.csv`: biomass, fishing mortality, B/BMSY and F/FMSY with 95% confidence intervals, retaining the original SPiCT temporal resolution.
- `management_scenarios.csv`: catch and stock status summary for the full management period.
- `risk.csv`: biomass and fishing mortality risk probabilities by scenario and evaluation year, expressed as proportions.
- `advice.csv`: annual catch options and associated indicators, with the Blim risk expressed as a percentage.

Numerical results are exported without additional reporting-stage rounding; the original internal rounding in `spictRisk()` is retained.

The script also prepares two ICES reporting deliverables:

**Stock Assessment Graphs (SAG).** Writes `sag_data.csv` and `SAG.xml` using annual catches, relative biomass and relative fishing mortality with confidence intervals, stock metadata and reference points. The default extracts stock status at the beginning of each calendar year, with biomass reported through the assessment year and fishing mortality through the last catch year. The timing offsets (`B_time_offset`, `F_time_offset`) and final reporting years (`last_B_year`, `last_F_year`) can be adjusted independently. Review the stock category, contact details, purpose, model information, units and reference points before submission.

**Advice and Scenarios Database (ASD).** Writes `asd_data.csv`, an intermediate annual catch options table with stock and assessment identifiers, scenario labels and management indicators. Risk probabilities are not included in this file. The CSV supports preparation of the official ASD submission but is not a submission-ready ASD XML file.

The files are written locally, not uploaded. The stock assessor is responsible for validating the metadata, temporal conventions, file contents and official submission requirements.

### report.R

Writes ICES-rounded assessment and management tables to `report/` using `icesAdvice::icesRound()`, including parameters, reference points, stock status, management scenarios, risk probabilities (percentages), and catch options tables for individual advice years (`advice_<year>.csv`).

Writes PNG figures using SPiCT plotting functions: the full diagnostic panel, observation residuals, process residuals, retrospective analysis, hindcast analysis, biomass, relative biomass, fishing mortality, relative fishing mortality, catch and management scenarios.

The script does not modify the numerical files in `output/` and does not generate a narrative report.

## Workflow

The main TAF stages are `data.R` → `model.R` → `output.R` → `report.R`, following `taf.bootstrap()`.

Changes to management and advice settings alone do not require refitting the assessment. With the existing fitted model and preceding inputs unchanged, run:

```r
source("model_forecast.R")
source("model_advice.R")
source("output.R")
source("report.R")
```

When changing the advice duration, ensure that obsolete generated advice tables from previous runs are not retained. Run the complete workflow in a clean session after changing the assessment configuration and before finalizing an assessment.

The repository includes `.github/workflows/qc.yml`. Review the workflow and its dependencies when adapting the template; local execution does not establish that the GitHub workflow passes.

## Software

- [SPiCT](https://github.com/DTUAqua/spict), for assessment, diagnostics and management forecasting. Pedersen MW, Berg CW (2017). A stochastic surplus production model in continuous time. *Fish and Fisheries*, 18, 226–243. https://doi.org/10.1111/faf.12174
- [icesTAF](https://github.com/ices-tools-prod/icesTAF), for the TAF workflow and file handling.
- [icesAdvice](https://github.com/ices-tools-prod/icesAdvice), for ICES rounding conventions.
- [icesSAG](https://github.com/ices-tools-prod/icesSAG), for SAG file preparation.
- `dplyr`, `readr`, `tibble` and `zoo`, for data processing.

Ensure compatibility between SPiCT and its dependencies, particularly TMB, and document the package versions used for the assessment.

## Contributors

- Wendell Medeiros-Leal (DTU - Aqua)
- Neil Campbell (ICES)
