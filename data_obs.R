## Prepare observed data for the SPiCT assessment
##
## This script contains stock-specific data preparation procedures.
## Adapt these procedures according to the available data and the
## assessment configuration.
##
## Before: bootstrap/data/GoldenRedfish_landings_for_SPiCT.txt,
##         bootstrap/data/reg-assessment-survey-indices-1991.rds
##
## After:  data/catches.csv, data/index.csv

library(icesTAF)
library(dplyr)
library(readr)

## Catch data
## -----------------------------------------------------------------

catches <- read_tsv(
  file.path(boot.dir(), "data", "GoldenRedfish_landings_for_SPiCT.txt"),
  col_names = TRUE,
  show_col_types = FALSE
) |>
  rename_with(tolower) |>
  rename(nor = norway, rus = russia, other = othernations) |>
  select(-data_note)

## Sanity check: where all three national components are reported, they
## should sum to the reported total.
catch_totals_match <- catches |>
  filter(!is.na(nor)) |>
  rowwise() |>
  mutate(total2 = sum(c_across(c(nor, rus, other)), na.rm = TRUE)) |>
  ungroup() |>
  mutate(equal = total2 == total) |>
  pull(equal) |>
  all()

if (!catch_totals_match) {
  stop(
    "Catch totals do not match the sum of the national components (nor + ",
    "rus + other). Check bootstrap/initial/data/GoldenRedfish_landings_for_SPiCT.txt."
  )
}

write.taf(catches, dir = "data")


## Abundance indices
## -----------------------------------------------------------------

## The raw file (reg-assessment-survey-indices-1991.rds) contains four biomass indices.
##
## (total, >30 cm, >55 cm, <15 cm). Element 2 (>30 cm) is used, matching the
## choice made at the 2026 benchmark (WKBWNG).


index_list <- readRDS(
  file.path(
    boot.dir(), "data",
    "reg-assessment-survey-indices-1991.rds"
  )
)

index <- index_list[[2]] |>
  mutate(
    index     = est / mean(est, na.rm = TRUE),
    index_lwr = lwr / mean(est, na.rm = TRUE),
    index_upr = upr / mean(est, na.rm = TRUE),
    stdevI    = se / mean(se, na.rm = TRUE)
  )

write.taf(index, dir = "data")