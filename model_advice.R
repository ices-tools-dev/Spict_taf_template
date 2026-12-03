## Stage: SPiCT catch advice calculations
##
## Before: model/management.rds
## After:  model/advice.rds
##
## Reporting conventions follow the SPiCT management output
## for annual advice and are extended to biennial advice.
##
## Stock assessors should review and, where necessary, adapt
## these conventions to their stock-specific assessment and
## advice requirements.

library(icesTAF)
taf.library(spict)
library(dplyr)

source("utilities.R")


## Advice settings
## -----------------------------------------------------------------

## Management scenario used as the basis for advice
advice_basis <- "ices"

## Scenario labels for advice reporting
## Adapt these labels to the stock-specific management scenarios.

scenario_labels <- c(
  ices = "35th percentile of predicted catch distribution under F = FMSY",
  ICES_lower_Fractile = "15th percentile of predicted catch distribution under F = FMSY",
  Fmsy = "F = FMSY",
  currentF = "F = Fsq",
  noF = "F = 0"
)

## Previous TAC and catch advice (tonnes).
## Update these values for each assessment cycle.
## Use NA when unavailable or not applicable.

previous_tac <- NA_real_
previous_advice <- 0


## Read management scenarios
## -----------------------------------------------------------------

management <- readRDS("model/management.rds")

scenario_names <- names(management$man)

if (!advice_basis %in% scenario_names) {
  stop("The selected advice basis is not available.")
}


## Advice period
## -----------------------------------------------------------------

maninterval <- management$man[[1]]$inp$maninterval

advice_years <- seq(
  from = maninterval[1],
  to   = maninterval[2] - 1
)

advice_duration <- length(advice_years)


## Annual scenario calculations
## -----------------------------------------------------------------

advice_list <- lapply(scenario_names, function(scenario) {

  rp <- management$man[[scenario]]

  ## Extract predicted stock dynamics

  B <- get.par("logB", rp, exp = TRUE)

  BBmsy <- get.par("logBBmsy", rp, exp = TRUE)

  FFmsy <- get.par("logFFmsy", rp, exp = TRUE)

  time <- rp$inp$time


  ## Catch predictions
  ##
  ## Annual advice: use SPiCT predicted catch (logCpred).
  ## Multiannual advice: integrate B * F over each year.

  if (advice_duration == 1) {

    indC <- which(
      rp$inp$timeCpred == rp$inp$maninterval[1]
    )

    annual_catch <- data.frame(
      year = advice_years,
      catch = get.par(
        "logCpred", rp, exp = TRUE
      )[indC, 2]
    )

  } else {

    annual_catch <- getAnnualCatch(rp) |>
      transmute(
        year = anntime,
        catch = annvec
      ) |>
      filter(year %in% advice_years)

  }


  ## Annual stock status and biomass change
  ##
  ## Following sumspict.manage(), stock status is evaluated
  ## at the end of the advice year and biomass change is
  ## calculated relative to the time step immediately
  ## preceding the start of the advice year.

  bind_rows(lapply(advice_years, function(year) {

    ind_start <- which(time == year) - 1

    ind_end <- which(time == year + 1)

    catch <- annual_catch$catch[
      annual_catch$year == year
    ]

    ffmsy <- FFmsy[ind_end, 2]

    bbmsy <- BBmsy[ind_end, 2]

    biomass_change <- 100 * (
      B[ind_end, 2] / B[ind_start, 2] - 1
    )

    data.frame(
      year = year,
      scenario = scenario,
      advice_basis = scenario == advice_basis,
      catch = catch,
      FFmsy = ffmsy,
      BBmsy = bbmsy,
      biomass_change = biomass_change
    )

  }))

})

advice <- bind_rows(advice_list)


## Risk of biomass falling below Blim
## -----------------------------------------------------------------
##
## Risk is evaluated at the end of each advice year.
## The existing spictRisk() function uses Blim = 0.3 BMSY.

risk <- spictRisk(
  management,
  bmsyfrac = 0.5,
  years = advice_years + 1
)

risk_advice <- risk |>
  transmute(
    scenario = Scenario,
    year = as.numeric(Year) - 1,
    risk_Blim = 100 * BbelowBlim
  )

advice <- advice |>
  left_join(
    risk_advice,
    by = c("scenario", "year")
  )


## Percentage TAC and advice change
## -----------------------------------------------------------------
##
## TAC change is calculated relative to the previous TAC.
##
## Advice change:
## - First year: relative to the previous advice.
## - Subsequent years: relative to the advice basis in the
##   preceding year.
##
## Percentage changes are undefined when the reference
## value is zero or unavailable.

advice <- advice |>
  mutate(
    tac_change = if (
      is.na(previous_tac) || previous_tac == 0
    ) {
      NA_real_
    } else {
      100 * (catch / previous_tac - 1)
    },
    advice_change = NA_real_
  )

for (year in advice_years) {

  if (year == min(advice_years)) {

    reference_advice <- previous_advice

  } else {

    reference_advice <- advice$catch[
      advice$year == year - 1 &
        advice$advice_basis
    ]

  }

  ind <- advice$year == year

  if (!is.na(reference_advice) &&
      reference_advice > 0) {

    advice$advice_change[ind] <- 100 * (
      advice$catch[ind] / reference_advice - 1
    )

  }

}


## Arrange catch advice scenarios
## -----------------------------------------------------------------

advice <- advice |>
  mutate(
    scenario_label = coalesce(
      unname(scenario_labels[scenario]),
      scenario
    )
  ) |>
  select(
    year,
    scenario,
    scenario_label,
    advice_basis,
    catch,
    FFmsy,
    BBmsy,
    biomass_change,
    tac_change,
    advice_change,
    risk_Blim
  ) |>
  arrange(
    year,
    desc(advice_basis),
    match(scenario, names(scenario_labels))
  )

## Save advice results
## -----------------------------------------------------------------

saveRDS(advice, "model/advice.rds")
