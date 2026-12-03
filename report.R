## Stage: SPiCT assessment report
## Before: output/*.csv, model/fit.rds, model/management.rds
## After: report/*.csv, report/*.png
## Presentation only: do not modify numerical assessment outputs.

library(icesTAF)
taf.library(spict)
library(icesAdvice)
library(dplyr)

mkdir("report")
fit <- readRDS("model/fit.rds")
management <- readRDS("model/management.rds")

## 1. Assessment tables
## =================================================================

round_numeric <- function(x) {
  for (nm in names(x)) {
    if (is.numeric(x[[nm]]) && !tolower(nm) %in% c("year", "assessment_year", "advice_year")) {
      x[[nm]] <- icesRound(x[[nm]])
    }
  }
  x
}

for (tbl in c("parameters", "reference_points", "state", "management_scenarios")) {
  x <- round_numeric(read.taf(file.path("output", paste0(tbl, ".csv"))))
  assign(tbl, x)
  write.taf(tbl, dir = "report")
}

## Risk probabilities: convert proportions to percentages once.
risk <- read.taf("output/risk.csv")
risk_cols <- intersect(c("BbelowBmsy", "BbelowBlim", "BbelowX", "FaboveFmsy", "FaboveFlim"), names(risk))
for (nm in risk_cols) {
  risk[[nm]] <- icesRound(100 * risk[[nm]], percent = TRUE, sign = FALSE)
}
names(risk)[match(risk_cols, names(risk))] <- paste0(risk_cols, "_pct")
write.taf(risk, dir = "report")


## 2. Assessment figures
## =================================================================

## Diagnostic plots -----------------------------------------------------------
## Full SPiCT diagnostic panel (catch, biomass, F, B/Bmsy, F/Fmsy, residuals)
taf.png("report/diagnostics")
plot(fit)
dev.off()

taf.png("report/observation_residuals")
plotspict.diagnostic(fit)
dev.off()

taf.png("report/process_residuals")
plotspict.diagnostic.process(fit)
dev.off()

taf.png("report/retro")
plotspict.retro(fit)
dev.off()

taf.png("report/hindcast")
plotspict.hindcast(fit)
dev.off()

## Summary plots ---------------------------------------------------------------
taf.png("report/biomass")
plotspict.biomass(fit)
dev.off()

taf.png("report/bbmsy")
plotspict.bbmsy(fit)
dev.off()

taf.png("report/fishing_mortality")
plotspict.f(fit)
dev.off()

taf.png("report/ffmsy")
plotspict.ffmsy(fit)
dev.off()

taf.png("report/catch")
plotspict.catch(fit)
dev.off()


## 3. Management figures
## =================================================================
taf.png("report/management_scenarios")
plotspict.hcr(management)
dev.off()


## 4. Annual catch advice tables
## =================================================================
## Percentages in advice.csv are already expressed on the 0-100 scale.
## Biomass and fishing mortality refer to the end of each advice year.

advice <- read.taf("output/advice.csv") |>
  arrange(year, desc(advice_basis)) |>
  mutate(
    catch = icesRound(catch),
    FFmsy = icesRound(FFmsy),
    BBmsy = icesRound(BBmsy),
    across(c(biomass_change, tac_change, advice_change),
           ~ icesRound(.x, percent = TRUE)),
    risk_Blim = icesRound(risk_Blim, percent = TRUE, sign = FALSE)
  )

write.taf(advice, dir = "report")

for (yr in sort(unique(advice$year))) {
  advice_table <- advice |>
    filter(year == yr) |>
    select(advice_basis, scenario_label, catch, FFmsy, BBmsy,
           biomass_change, tac_change, advice_change, risk_Blim)

  ## Omit TAC change if no reference TAC is available.
  if (all(is.na(advice_table$tac_change) |
          advice_table$tac_change %in% c("NA", ""))) {
    advice_table$tac_change <- NULL
  }

  ## Keep missing advice changes as NA (undefined relative to zero).
  tbl <- paste0("advice_", yr)
  assign(tbl, advice_table)
  write.taf(tbl, dir = "report")
}
