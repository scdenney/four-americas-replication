#!/usr/bin/env Rscript
# 02_lca_temporal.R — Multi-group LCA across the four ISSP waves (US, 16-item core),
# with formal MEASUREMENT-INVARIANCE testing (the methods contribution). Where the
# item->class structure is invariant across waves, class prevalence is comparable,
# so gamma[wave, class] traces how the mix of nationalism types shifted 1995->2023.

suppressMessages({library(glca); library(dplyr); library(readr); library(tidyr)})
set.seed(1234)

HERE <- dirname(sub("--file=", "", grep("--file=", commandArgs(trailingOnly = FALSE), value = TRUE)))
if (length(HERE) == 0 || HERE == "") HERE <- "."
DATA <- file.path(HERE, "..", "data"); OUT <- file.path(HERE, "..", "outputs")
dir.create(OUT, showWarnings = FALSE)

CORE <- c("born","religion","citizenship","feel","respect",
          "pr_arts","pr_democracy","pr_economy","pr_history","pr_polinfl","pr_sports",
          "hu_better","hu_rather","hu_worldlike","hu_support","hu_ashamed")
BOUND <- c("born","religion","citizenship","feel","respect",
           "hu_better","hu_rather","hu_worldlike","hu_support","hu_ashamed")

d <- read_csv(file.path(DATA, "us_fourwave.csv"), show_col_types = FALSE) %>%
  select(wave, w, party, all_of(CORE)) %>% mutate(across(all_of(CORE), as.integer))
d <- d[complete.cases(d %>% select(all_of(CORE))), ]
cat("N by wave (complete-16):\n"); print(table(d$wave))

f <- as.formula(paste0("item(", paste(CORE, collapse = ","), ") ~ 1"))
het <- glca(f, group = wave, data = d, nclass = 4, measure.inv = FALSE, n.init = 20, verbose = FALSE)
inv <- glca(f, group = wave, data = d, nclass = 4, measure.inv = TRUE,  n.init = 20, verbose = FALSE)

fit <- data.frame(
  model = c("heterogeneous (configural: item-probs free per wave)",
            "measurement-invariant (item-probs equal across waves)"),
  loglik = c(het$gof$loglik, inv$gof$loglik),
  AIC = c(het$gof$AIC, inv$gof$AIC), BIC = c(het$gof$BIC, inv$gof$BIC),
  entropy = c(het$gof$entropy, inv$gof$entropy), df = c(het$gof$df, inv$gof$df))
cat("\n== Invariance ladder (temporal) ==\n"); print(fit, row.names = FALSE)
cat(sprintf("\nDelta BIC (invariant - heterogeneous) = %+.1f  (negative => invariance preferred)\n",
            inv$gof$BIC - het$gof$BIC))
write_csv(fit, file.path(OUT, "temporal_invariance_fit.csv"))

# bootstrap likelihood-ratio test of the invariance constraint
cat("\n== gofglca bootstrap LRT (invariant vs heterogeneous) ==\n")
gof <- tryCatch(gofglca(inv, het, test = "boot", nboot = 99), error = function(e) {cat("boot failed:", conditionMessage(e), "\n"); NULL})
if (!is.null(gof)) print(gof)

# ---- label the invariant classes from pooled modal profiles ------------------
waves <- dimnames(inv$param$gamma)[[1]]
d$predclass <- NA_integer_
for (g in waves) {
  idx <- which(d$wave == as.integer(g))
  d$predclass[idx] <- max.col(inv$posterior[[g]])
}
prof <- d %>% group_by(predclass) %>%
  summarise(heat = mean(as.matrix(across(all_of(CORE)))),
            boundary = mean(as.matrix(across(all_of(BOUND)))),
            pride = mean(as.matrix(across(starts_with("pr_")))), .groups = "drop")
ord <- prof$predclass[order(-prof$heat)]
lab <- rep(NA_character_, 4)
lab[ord[1]] <- "Ardent"; lab[ord[4]] <- "Disengaged"
mid <- ord[2:3]; midp <- prof %>% filter(predclass %in% mid)
restr <- midp$predclass[which.max(midp$boundary - midp$pride)]
lab[restr] <- "Restrictive"; lab[setdiff(mid, restr)] <- "Creedal"
cat("\nClass labels (invariant solution):\n"); print(cbind(prof, label = lab[prof$predclass]))

# ---- prevalence over time: model gamma (unweighted) + survey-weighted --------
gamma <- inv$param$gamma                      # [wave x class] prior prevalence
prev_unw <- as.data.frame(gamma) %>% mutate(wave = as.integer(rownames(gamma))) %>%
  pivot_longer(-wave, names_to = "cls", values_to = "prev_unw") %>%
  mutate(class = as.integer(gsub("Class ", "", cls)), label = lab[class]) %>% select(-cls)
# weighted prevalence via posterior x survey weight, per wave
prev_w <- lapply(waves, function(g) {
  idx <- which(d$wave == as.integer(g)); w <- d$w[idx]; w[is.na(w)] <- 1
  pw <- colSums(inv$posterior[[g]] * w) / sum(w)
  data.frame(wave = as.integer(g), class = seq_len(4), prev_wt = pw)
}) %>% bind_rows()
prev <- prev_unw %>% left_join(prev_w, by = c("wave", "class")) %>%
  arrange(wave, class)
write_csv(prev, file.path(OUT, "temporal_prevalence.csv"))
cat("\n== Class prevalence by wave (weighted) ==\n")
print(prev %>% select(wave, label, prev_wt) %>%
      pivot_wider(names_from = label, values_from = prev_wt) %>% as.data.frame(), row.names = FALSE)

# ---- class x party per wave (descriptive overlay; 03 does the corrected 3-step)
cbp <- d %>% filter(party %in% c("Democrat","Republican")) %>%
  mutate(label = lab[predclass]) %>%
  group_by(wave, party, label) %>% summarise(n = sum(w, na.rm = TRUE), .groups = "drop") %>%
  group_by(wave, party) %>% mutate(share = n / sum(n)) %>% ungroup()
write_csv(cbp, file.path(OUT, "temporal_class_by_party.csv"))
saveRDS(list(inv = inv, labels = lab, data = d), file.path(OUT, "lca_temporal_model.rds"))
cat("\nDONE 02\n")
