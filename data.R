## Prepare all data for the SPiCT assessment
## Thin wrapper sourcing the individual data preparation scripts.
##
#### The data preparation scripts are stock-specific and should be
## adapted according to the available data and assessment configuration.
##
## Before: bootstrap/data/GoldenRedfish_landings_for_SPiCT.txt,
##         bootstrap/data/reg-assessment-survey-indices-1991.rds
##
## After:  data/catches.csv, data/index.csv, data/spict_input.rds

library(icesTAF)

mkdir("data")

source("data_obs.R")
source("data_spict_input.R")