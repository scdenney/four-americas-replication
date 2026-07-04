#!/usr/bin/env Rscript
# 04_partisan_type_by_wave.R — party x wave type shares for the party-time figure
# (06_figures_time_party.R). Soft (posterior-weighted) class membership, survey-weighted,
# Democrat/Republican only. Reads the per-respondent posteriors exported by 03.
suppressMessages({library(dplyr); library(readr); library(tidyr)})
HERE <- dirname(sub("--file=", "", grep("--file=", commandArgs(trailingOnly = FALSE), value = TRUE)))
if (length(HERE) == 0 || HERE == "") HERE <- "."
OUT <- file.path(HERE, "..", "outputs")

CLS <- c("Ardent", "Restrictive", "Creedal", "Disengaged")
p <- read_csv(file.path(OUT, "temporal_posteriors.csv"), show_col_types = FALSE) %>%
  filter(party %in% c("Democrat", "Republican"))

out <- p %>%
  group_by(wave, party) %>%
  summarise(n = n(),
            across(paste0("post_", CLS), ~ weighted.mean(.x, w)),
            .groups = "drop") %>%
  pivot_longer(starts_with("post_"), names_to = "cls", names_prefix = "post_", values_to = "share") %>%
  mutate(share = round(share, 4)) %>%
  select(wave, party, cls, share, n)

write_csv(out, file.path(OUT, "partisan_type_by_wave.csv"))
cat("wrote partisan_type_by_wave.csv\n")
