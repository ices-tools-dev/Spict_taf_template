## Stage: SPiCT model fitting and diagnostics
##
## Before: model/input.rds
## After:  model/fit.rds
##
## Fits the SPiCT model and performs convergence checks,
## residual diagnostics, sensitivity to initial values,
## retrospective and hindcast analyses.
##
## Model and diagnostic settings are defined in model_settings.R.

library(icesTAF)
taf.library(spict)


## Read configured SPiCT input
## -----------------------------------------------------------------

inp <- readRDS("model/input.rds")


## Model fitting
## -----------------------------------------------------------------

(fit <- fit.spict(inp))


## Residual diagnostics
## -----------------------------------------------------------------

fit <- calc.osa.resid(fit)
fit <- calc.process.resid(fit)


## Sensitivity to initial values
## -----------------------------------------------------------------

fit <- check.ini(fit)


## Convergence checks
## -----------------------------------------------------------------

if (fit$opt$convergence != 0 || !all(is.finite(fit$sd))) {
  warning(
    "SPiCT model did not converge cleanly (optimizer exit code ",
    fit$opt$convergence,
    "; finite SDs: ", all(is.finite(fit$sd)),
    "). Inspect model/fit.rds before trusting downstream output."
  )
}


## Retrospective analysis
## -----------------------------------------------------------------

fit <- retro(fit, nretroyear = nretroyears)


## Hindcast analysis
## -----------------------------------------------------------------

fit <- hindcast(fit, npeels = nhindcastyears)


## Save fitted model
## -----------------------------------------------------------------

saveRDS(fit, "model/fit.rds")