## Model fitting
## -----------------------------------------------------------------

(fit <- fit.spict(inp))


## Convergence checks
## -----------------------------------------------------------------

if (fit$opt$convergence != 0 || !all(is.finite(fit$sd))) {
  warning(
    "SPiCT model did not converge cleanly (optimizer exit code ",
    fit$opt$convergence,
    "; finite SDs: ", all(is.finite(fit$sd)),
    "). Inspect model diagnostics before trusting downstream output."
  )
}


## Residual diagnostics
## -----------------------------------------------------------------

fit <- calc.osa.resid(fit)
fit <- calc.process.resid(fit)


## Sensitivity to initial values
## -----------------------------------------------------------------

fit <- check.ini(fit)


## Retrospective analysis
## -----------------------------------------------------------------

fit <- retro(fit, nretroyear = nretroyears)


## Hindcast analysis
## -----------------------------------------------------------------

fit <- hindcast(fit, npeels = nhindcastyears)


## Save fitted model
## -----------------------------------------------------------------

saveRDS(fit, "model/fit.rds")