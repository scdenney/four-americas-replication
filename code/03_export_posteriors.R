#!/usr/bin/env Rscript
# 02b — export per-respondent posteriors from the saved invariant temporal model,
# so the partisan decomposition (03) uses the SAME invariant class definitions.
suppressMessages({library(glca); library(dplyr); library(readr)})
HERE <- dirname(sub("--file=", "", grep("--file=", commandArgs(trailingOnly = FALSE), value = TRUE)))
if (length(HERE) == 0 || HERE == "") HERE <- "."
OUT <- file.path(HERE, "..", "outputs")
obj <- readRDS(file.path(OUT, "lca_temporal_model.rds"))
inv <- obj$inv; lab <- obj$labels; d <- obj$data
waves <- dimnames(inv$param$gamma)[[1]]
post <- matrix(NA_real_, nrow(d), 4)
for (g in waves) { idx <- which(d$wave == as.integer(g)); post[idx, ] <- as.matrix(inv$posterior[[g]]) }
colnames(post) <- paste0("post_", lab)          # label columns by class name
out <- bind_cols(d %>% select(wave, party, w), as.data.frame(post))
write_csv(out, file.path(OUT, "temporal_posteriors.csv"))
cat("exported temporal_posteriors.csv:", nrow(out), "rows; classes:", paste(lab, collapse=", "), "\n")
