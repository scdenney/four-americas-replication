#!/usr/bin/env Rscript
# 01_lca_replicate.R — Replicate Bonikowski & DiMaggio's LCA typology of nationalism
# on ISSP 2023 US (16-item core), select K, profile and name the classes.
# Robustness: full-23 battery pooled over 1995/2003/2013 US.
#
# LCA fit is UNWEIGHTED (poLCA has no weight argument); class PREVALENCE is reported
# weighted post hoc via survey weights. Indicators are oriented so higher = more
# nationalist (built in 00_build.py). poLCA treats indicators as nominal.

suppressMessages({library(poLCA); library(dplyr); library(readr); library(tidyr)})
set.seed(1234)

HERE <- dirname(sub("--file=", "", grep("--file=", commandArgs(trailingOnly = FALSE), value = TRUE)))
if (length(HERE) == 0 || HERE == "") HERE <- "."
DATA <- file.path(HERE, "..", "data")
OUT  <- file.path(HERE, "..", "outputs"); dir.create(OUT, showWarnings = FALSE)

CORE <- c("born","religion","citizenship","feel","respect",
          "pr_arts","pr_democracy","pr_economy","pr_history","pr_polinfl","pr_sports",
          "hu_better","hu_rather","hu_worldlike","hu_support","hu_ashamed")

entropy_R2 <- function(post) {          # normalized entropy (1 = perfect separation)
  p <- post; p[p == 0] <- 1e-12
  N <- nrow(p); K <- ncol(p)
  1 - (-sum(p * log(p))) / (N * log(K))
}

fit_lca <- function(df, items, krange = 1:6, nrep = 10) {
  f <- as.formula(paste0("cbind(", paste(items, collapse = ","), ") ~ 1"))
  rows <- list(); models <- list()
  for (k in krange) {
    m <- poLCA(f, data = df, nclass = k, nrep = nrep, maxiter = 5000,
               verbose = FALSE, na.rm = TRUE)
    ent <- if (k == 1) NA_real_ else entropy_R2(m$posterior)
    shares <- as.numeric(prop.table(table(m$predclass)))
    rows[[as.character(k)]] <- data.frame(
      K = k, npar = m$npar, LL = m$llik, AIC = m$aic, BIC = m$bic,
      Gsq = m$Gsq, entropy = ent, min_share = min(shares), Nused = m$Nobs)
    models[[as.character(k)]] <- m
  }
  list(fit = bind_rows(rows), models = models)
}

# ---- ISSP 2023 US ------------------------------------------------------------
d <- read_csv(file.path(DATA, "us_fourwave.csv"), show_col_types = FALSE)
us23 <- d %>% filter(wave == 2023)
cc <- us23 %>% select(all_of(CORE)) %>% mutate(across(everything(), as.integer))
keep <- complete.cases(cc)
us23c <- us23[keep, ]; ccc <- cc[keep, ]
cat(sprintf("ISSP 2023 US: N complete-16 = %d\n", nrow(ccc)))

res <- fit_lca(ccc, CORE, 1:6, nrep = 10)
write_csv(res$fit, file.path(OUT, "lca_2023_modelfit.csv"))
cat("\n== Model fit (2023 US) ==\n"); print(as.data.frame(res$fit), row.names = FALSE)

K <- 4
m4 <- res$models[[as.character(K)]]

# class profiles: expected (mean) category per item by class -> orient/name
probs <- m4$probs                       # list: item -> [class x category]
prof <- lapply(names(probs), function(it) {
  P <- probs[[it]]; cats <- seq_len(ncol(P))
  data.frame(item = it, class = seq_len(nrow(P)),
             expected = as.numeric(P %*% cats),
             p_top = P[, ncol(P)])       # P(most-nationalist category)
}) %>% bind_rows()
# per-class overall "heat" = mean expected across all items (higher = more nationalist)
heat <- prof %>% group_by(class) %>% summarise(heat = mean(expected), .groups = "drop")
# boundary (membership+hubris) vs pride sub-scores to distinguish restrictive vs creedal
dom <- tibble(item = CORE,
              domain = c(rep("boundary",5), rep("pride",6), rep("boundary",5)))
sub <- prof %>% left_join(dom, by = "item") %>%
  group_by(class, domain) %>% summarise(m = mean(expected), .groups = "drop") %>%
  pivot_wider(names_from = domain, values_from = m)
shares_u <- as.numeric(prop.table(table(m4$predclass)))
# weighted prevalence via posterior-weighted survey weights
w <- us23c$w; w[is.na(w)] <- 1
prev_w <- colSums(m4$posterior * w) / sum(w)
classtab <- heat %>% left_join(sub, by = "class") %>%
  mutate(share_unw = shares_u[class], share_wt = prev_w[class]) %>% arrange(desc(heat))
cat("\n== Class profiles (2023 US, K=4) ==\n"); print(as.data.frame(classtab), row.names = FALSE)

# name classes: highest heat = ardent; lowest = disengaged; of the middle two,
# higher boundary+lower pride = restrictive, lower boundary+higher pride = creedal
nm <- rep(NA_character_, K)
ord <- classtab$class
nm[ord[1]] <- "Ardent"; nm[ord[K]] <- "Disengaged"
mid <- ord[2:(K-1)]
midtab <- classtab %>% filter(class %in% mid)
restr <- midtab$class[which.max(midtab$boundary - midtab$pride)]
cred  <- setdiff(mid, restr)
nm[restr] <- "Restrictive"; nm[cred] <- "Creedal"
classtab$label <- nm[classtab$class]
cat("\nClass labels:\n"); print(classtab %>% select(class, label, heat, boundary, pride, share_wt))

write_csv(prof %>% mutate(label = nm[class]), file.path(OUT, "lca_2023_profiles.csv"))
write_csv(classtab, file.path(OUT, "lca_2023_classshares.csv"))
saveRDS(list(model = m4, labels = nm, data = us23c, items = CORE),
        file.path(OUT, "lca_2023_model.rds"))

# ---- Robustness: full-23 battery, pooled 1995/2003/2013 US -------------------
FULL <- c(CORE, "close_country","speak_lang","lived_most",
          "pr_fairtreat","pr_armed","pr_science","pr_socsec")
e <- read_csv(file.path(DATA, "us_full23_early.csv"), show_col_types = FALSE)
ecc <- e %>% select(all_of(FULL)) %>% mutate(across(everything(), as.integer))
ekeep <- complete.cases(ecc)
cat(sprintf("\nFull-23 early waves pooled: N complete-23 = %d\n", sum(ekeep)))
res_e <- fit_lca(ecc[ekeep, ], FULL, 2:6, nrep = 10)
write_csv(res_e$fit, file.path(OUT, "lca_full23_modelfit.csv"))
cat("\n== Model fit (full-23, early waves) ==\n")
print(as.data.frame(res_e$fit), row.names = FALSE)
cat("\nDONE 01\n")
