## Stage: SPiCT forecast and management scenarios
##
## Before: model/fit.rds, data/catches.csv
## After:  model/management.rds
##
## Defines the assessment and advice calendar, management
## period, management scenarios and harvest control rules.
##
## Management scenarios are evaluated using the fitted model.


library(icesTAF)
taf.library(spict)


## Read fitted model and catch data
## -----------------------------------------------------------------

fit <- readRDS("model/fit.rds")
catches <- read.taf("data/catches.csv")


## Assessment and advice years
## -----------------------------------------------------------------

last_data_year <- max(catches$year)

assessment_year <- last_data_year + 1
advice_year <- assessment_year + 1


## Advice duration
## -----------------------------------------------------------------

## Number of years covered by the catch advice:
## 1 = annual advice
## 2 = biennial advice

advice_duration <- 2


## Management interval and evaluation time
## -----------------------------------------------------------------

maninterval <- c(
  advice_year,
  advice_year + advice_duration
)

maneval <- max(maninterval)


## Predefined management scenarios
## -----------------------------------------------------------------

## Management scenarios selected for golden redfish.

scenarios <- c(
  "currentF",
  "Fmsy",
  "noF",
  "ices"
)


## Custom harvest control rules
## -----------------------------------------------------------------

## Additional management scenario illustrating how a custom
## harvest control rule can be implemented in SPiCT.
##
## This scenario is included for demonstration purposes following the ICES guidelines
## for stocks assessed as categories 2 and 3 (ICES, 2025) and
## is not part of the benchmark-agreed golden redfish assessment.
##
## Set custom_hcr to FALSE to exclude this scenario.

custom_hcr <- TRUE

hcr_title <- "ICES_lower_Fractile"

hcr_fractiles <- list(
  catch = 0.15
)

hcr_breakpointB <- 0.5
hcr_limitB <- 0.3


## Management scenario evaluation
## -----------------------------------------------------------------

management <- manage(
  fit,
  scenarios = scenarios,
  maninterval = maninterval,
  maneval = maneval,
  verbose = FALSE
)


## Evaluate custom harvest control rule
## -----------------------------------------------------------------

if (custom_hcr) {

  management <- add.man.scenario(
    management,
    scenarioTitle = hcr_title,
    maninterval = maninterval,
    maneval = maneval,
    fractiles = hcr_fractiles,
    breakpointB = hcr_breakpointB,
    limitB = hcr_limitB
  )

}


## Save management results
## -----------------------------------------------------------------

saveRDS(management, "model/management.rds")
