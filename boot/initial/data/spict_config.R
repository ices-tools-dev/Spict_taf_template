## SPiCT model configuration
##
## Stock: Northeast Arctic golden redfish
## Stock code: reg.27.1-2
## Benchmark: WKBWNG 2026
##
## Stock-specific model configuration agreed at the benchmark.
## These settings should be retained in subsequent assessments
## unless changes are agreed through the appropriate ICES process.



## ICES stock code
## -----------------------------------------------------------------

stock_code <- "reg.27.1-2"



## Model structure and initial parameter values
## -----------------------------------------------------------------

ini <- list(
  logn = log(2)
)


## Estimation phases
## -----------------------------------------------------------------

phases <- list(
  logn = -1
)


## Prior distributions
## -----------------------------------------------------------------

## Prior specification:
## c(mean on the parameter scale, standard deviation, activation)

priors <- list(
  logbkfrac = c(log(0.9), 0.5, 1),
  logr      = c(log(0.064), 0.5, 1),
  logsdb    = c(log(0.05), 0.2, 1),
  logalpha  = c(0, 0, 0),
  logbeta   = c(0, 0, 0)
)


## Observation uncertainty settings
## -----------------------------------------------------------------

## Catch uncertainty scaling

catch_uncertainty <- list(
  historical_year = 1987,
  recent_year     = 2022,
  historical_sd   = 3,
  recent_sd       = 1
)


## Reference point settings
## -----------------------------------------------------------------
## "s": stochastic reference points (SPiCT default)
## "d": deterministic reference points

msytype <- "s"


## Diagnostic settings
## -----------------------------------------------------------------

nretroyears <- 5
nhindcastyears <- 5