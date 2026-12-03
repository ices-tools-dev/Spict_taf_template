## Stage: Direct submission to SAG
## Before: output/
## Optional script for testing SAG integration.
## Not part of the automated TAF workflow.
## Authentication and permissions are subject to ICES requirements.

library(icesSAG)

## 1. Settings
## =================================================================

sag_file <- "output/SAG.xml"

## FALSE: validation only
## TRUE: validation and submission
upload <- FALSE

## 2. Read and inspect SAG outputs
## =================================================================

if (!file.exists(sag_file)) {
  stop("SAG.xml not found. Run output.R first.")
}

sag <- readSAGxml(sag_file)

## Inspect metadata
print(sag$info)

## Inspect annual time series
head(sag$fishdata)
tail(sag$fishdata)

## 3. Authentication
## =================================================================

## To be configured according to ICES TAF team guidance.
## icesConnect::set_username("assessor@example.org")

sag_use_token(TRUE)

## 4. Validation and submission
## =================================================================

sag_result <- uploadStock(
  file = sag_file,
  upload = upload,
  verbose = TRUE
)