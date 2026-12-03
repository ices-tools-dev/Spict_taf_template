## Stage: SPiCT model settings
##
## Before: bootstrap/data/spict_config.R, data/spict_input.rds
## After:  model/input.rds

library(icesTAF)
taf.library(spict)


## Load model configuration and observation data
## -----------------------------------------------------------------

source(file.path(boot.dir(), "data", "spict_config.R"))

inp <- readRDS("data/spict_input.rds")


## Preserve observation uncertainty settings
## -----------------------------------------------------------------
## Temporarily remove uncertainty factors to preserve the input
## initialization sequence used in the original assessment.

stdevfacC <- inp$stdevfacC
stdevfacI <- inp$stdevfacI

inp$stdevfacC <- NULL
inp$stdevfacI <- NULL


## Estimation phases
## -----------------------------------------------------------------

for (nm in names(phases)) {
  inp$phases[[nm]] <- phases[[nm]]
}


## Model structure and initial values
## -----------------------------------------------------------------

for (nm in names(ini)) {
  inp$ini[[nm]] <- ini[[nm]]
}


## Reference point settings
## -----------------------------------------------------------------

inp$msytype <- msytype


## Input initialization and validation
## -----------------------------------------------------------------

inp <- check.inp(inp, verbose = TRUE)


## Prior distributions
## -----------------------------------------------------------------

for (nm in names(priors)) {
  inp$priors[[nm]] <- priors[[nm]]
}


## Restore observation uncertainty settings
## -----------------------------------------------------------------

inp$stdevfacC <- stdevfacC
inp$stdevfacI <- stdevfacI


## Save configured SPiCT input
## -----------------------------------------------------------------

saveRDS(inp, "model/input.rds")