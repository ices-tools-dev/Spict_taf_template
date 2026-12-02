## Stage: SPiCT stock assessment and forecast
##
## Before: data/spict_input.rds, data/catches.csv
## After:  model/input.rds, model/fit.rds,
##         model/management.rds
##
## Executes the model configuration, fitting, diagnostics
## and management scenario evaluation.

library(icesTAF)

mkdir("model")

source("model_settings.R")
source("model_fit.R")
source("model_forecast.R")
source("model_advice.R")