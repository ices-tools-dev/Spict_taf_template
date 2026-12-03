## Stage: SPiCT assessment outputs and deliverables
## Before: data/, model/
## After: output/
## Validation and submission are the responsibility of the stock assessor.
## No automatic submission is performed.

library(icesTAF)
taf.library(spict)
library(dplyr)
library(tibble)

## Load stock configuration
source(file.path(boot.dir(), "data", "spict_config.R"))

mkdir("output")
source("utilities.R")

## Read data and model outputs
## =================================================================
catches <- read.taf("data/catches.csv")
fit <- readRDS("model/fit.rds")
management <- readRDS("model/management.rds")
advice <- readRDS("model/advice.rds")

## Shared stock and assessment information
last_data_year <- max(catches$year)
assessment_year <- last_data_year + 1
advice_year <- min(advice$year)

## 1. Assessment outputs
## =================================================================

## 1.1 Model parameters
parameters <- sumspict.parest(fit) |>
  as.data.frame() |>
  rownames_to_column("parameter")
write.taf(parameters, dir = "output")

## 1.2 Reference points
reference_points <- switch(
  fit$inp$msytype,
  "s" = sumspict.srefpoints(fit),
  "d" = sumspict.drefpoints(fit),
  stop("Unknown MSY type.")
) |>
  as.data.frame() |>
  rownames_to_column("reference_point")

write.taf(reference_points, dir = "output")

## 1.3 Stock status
state <- sumspict.states(fit) |>
  as.data.frame() |>
  rownames_to_column("quantity")
write.taf(state, dir = "output")

## 1.4 Stock time series
## Retain the original temporal resolution and 95% confidence intervals.
extract_timeseries <- function(parameter, label) {
  x <- get.par(parameter, fit, exp = TRUE, CI = 0.95)
  out <- data.frame(time = as.numeric(rownames(x)),
                    estimate = x[, 2], lower = x[, 1], upper = x[, 3])
  names(out) <- c("time", label, paste0(label, "_lo"), paste0(label, "_hi"))
  stopifnot(!anyNA(out$time), !anyDuplicated(out$time))
  out
}

stock_timeseries <- Reduce(
  function(x, y) full_join(x, y, by = "time"),
  list(extract_timeseries("logB", "B"),
       extract_timeseries("logF", "F"),
       extract_timeseries("logBBmsy", "BBmsy"),
       extract_timeseries("logFFmsy", "FFmsy"))
) |>
  arrange(time)
write.taf(stock_timeseries, dir = "output")

## 1.5 Management scenarios
manOutput <- sumspict.manage(management, include.unc = TRUE)
management_scenarios <- manOutput$est |>
  as.data.frame() |>
  rownames_to_column("scenario")
write.taf(management_scenarios, dir = "output")

## 1.6 Risk probabilities (retain original utility)
risk <- spictRisk(management, bmsyfrac = 0.5,
                  years = seq(assessment_year, max(advice$year) + 1))
write.taf(risk, dir = "output")

## 1.7 Annual catch advice scenarios
write.taf(advice, dir = "output")

## 2. Stock Assessment Graphs (SAG)
## =================================================================

## 2.1 Settings: review all metadata before official submission.
stock_category <- 2
contact_person <- "assessor@example.org" # Replace with assessor email
sag_purpose <- "Unofficial"
model_type <- "B" # Confirm against SAG model type codes
model_name <- "SPiCT"

## 0 = beginning, 0.5 = middle, 1 = end of reporting year.
B_time_offset <- 0
F_time_offset <- 0
last_B_year <- assessment_year
last_F_year <- last_data_year
sag_FMSY <- 1
sag_Blim <- 0.3
sag_MSYBtrigger <- 0.5

## 2.2 Annual series (no management scenario projections substituted).
sag_years <- seq(min(catches$year), max(last_data_year, last_B_year, last_F_year))
sag_catches <- catches |>
  transmute(Year = year, Catches = total)
sag_biomass <- stock_timeseries |>
  mutate(Year = time - B_time_offset) |>
  filter(Year %in% sag_years, Year <= last_B_year) |>
  transmute(Year, StockSize = BBmsy, Low_StockSize = BBmsy_lo,
            High_StockSize = BBmsy_hi)
sag_fishing <- stock_timeseries |>
  mutate(Year = time - F_time_offset) |>
  filter(Year %in% sag_years, Year <= last_F_year) |>
  transmute(Year, FishingPressure = FFmsy, Low_FishingPressure = FFmsy_lo,
            High_FishingPressure = FFmsy_hi)
sag_data <- data.frame(Year = sag_years) |>
  left_join(sag_catches, by = "Year") |>
  left_join(sag_biomass, by = "Year") |>
  left_join(sag_fishing, by = "Year")
stopifnot(!anyDuplicated(sag_data$Year))
if (!any(sag_data$Year == last_B_year & !is.na(sag_data$StockSize))) {
  warning("Biomass estimate unavailable for the last requested SAG year.")
}
if (!any(sag_data$Year == last_F_year & !is.na(sag_data$FishingPressure))) {
  warning("Fishing mortality unavailable for the last requested SAG year.")
}
write.taf(sag_data, dir = "output")

## 2.3 Metadata and local XML generation
## Isolate XML generation so a SAG error does not prevent ASD export.
sag_xml_ok <- tryCatch({
  sag_info <- icesSAG::stockInfo(
    StockCode = stock_code, AssessmentYear = assessment_year,
    ContactPerson = contact_person, StockCategory = stock_category,
    Purpose = sag_purpose, ModelType = model_type, ModelName = model_name,
    StockSizeDescription = "B/Bmsy", FishingPressureDescription = "F/Fmsy",
    CatchesLandingsUnits = "tonnes", FMSY = sag_FMSY,
    Blim = sag_Blim, MSYBtrigger = sag_MSYBtrigger)
  sag_fishdata <- do.call(icesSAG::stockFishdata, as.list(sag_data))
  icesSAG::writeSAGxml(info = sag_info, fishdata = sag_fishdata,
                       file = "output/SAG.xml")
  TRUE
}, error = function(e) {
  warning("SAG XML generation failed: ", conditionMessage(e))
  FALSE
})

## 3. Advice and Scenarios Database (ASD)
## =================================================================
## Intermediate CSV for manual preparation of the official submission.
## Keep risk probabilities in advice.csv only.
asd_data <- advice |>
  mutate(stock_code = .env$stock_code,
         assessment_year = .env$assessment_year) |>
  select(stock_code, assessment_year, year, scenario, scenario_label,
         advice_basis, catch, FFmsy, BBmsy, biomass_change, tac_change,
         advice_change) |>
  arrange(year, desc(advice_basis))
write.taf(asd_data, dir = "output")

## Report XML failure after exporting independent outputs.
if (!sag_xml_ok) {
  stop("SAG XML was not generated in this run. Review the warning above.")
}
