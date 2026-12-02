## Stage: SPiCT observation input assembly
##
## Before: data/catches.csv, data/index.csv,
##         bootstrap/data/spict_config.R
## After:  data/spict_input.rds
##
## Builds the observation input list for SPiCT, including catch
## and abundance index time series, observation timing, and
## uncertainty scaling.
##
## Stock-specific configuration is provided in spict_config.R.

library(icesTAF)
library(dplyr)


## Read stock-specific configuration
## -----------------------------------------------------------------

source(file.path(boot.dir(), "data", "spict_config.R"))


## Read observed data
## -----------------------------------------------------------------

catches <- read.taf("data/catches.csv")
index   <- read.taf("data/index.csv")


## Construct SPiCT observation input
## -----------------------------------------------------------------

inp <- list(
  timeC = catches$year,
  obsC  = catches$total,
  timeI = index$year + 6 / 12, # survey timing: June
  obsI  = index$index
)


## Catch and index uncertainty scaling
## -----------------------------------------------------------------

## Stock-specific uncertainty parameters are defined in
## spict_config.R.
##
## Catch uncertainty is interpolated between the historical
## and recent periods and rescaled to average 1.

stdevfacC <- data.frame(
  year = min(catches$year):max(catches$year)
) |>
  mutate(
    uncertainty = case_when(
      year < catch_uncertainty$historical_year ~
        catch_uncertainty$historical_sd,
      year > catch_uncertainty$recent_year ~
        catch_uncertainty$recent_sd,
      .default = NA_real_
    ),
    uncertainty = zoo::na.approx(uncertainty),
    stdevfacC = uncertainty / mean(uncertainty, na.rm = TRUE)
  ) |>
  pull(stdevfacC)

inp$stdevfacC <- stdevfacC
inp$stdevfacI <- index$stdevI


## Save SPiCT observation input
## -----------------------------------------------------------------

saveRDS(inp, "data/spict_input.rds")
