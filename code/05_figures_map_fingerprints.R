#!/usr/bin/env Rscript
# 05_figures_map_fingerprints.R — the quadrant map and type-fingerprint figures.
# ALL type definitions and shares come from the POOLED 4-wave measurement-invariant
# model (lca_temporal_model.rds) so the "four types" and the 30-year trajectory use
# ONE consistent yardstick. Profiles use the TOP-2 box (% important/proud), not the
# top box alone, so inclusive types read correctly.
suppressMessages({library(glca); library(ggplot2); library(dplyr); library(tidyr); library(readr)
                  library(forcats); library(ggrepel); library(scales)})
HERE <- dirname(sub("--file=", "", grep("--file=", commandArgs(trailingOnly = FALSE), value = TRUE)))
if (length(HERE) == 0 || HERE == "") HERE <- "."
OUT <- file.path(HERE, "..", "outputs"); FIG <- file.path(HERE, "..", "figures")

CLR <- c(Ardent = "#D55E00", Restrictive = "#E69F00", Creedal = "#0072B2", Disengaged = "#999999")
DOMCLR <- c("who counts (ascriptive)" = "#CC79A7", "who counts (civic)" = "#0072B2",
            "pride in the country" = "#009E73", "we're superior" = "#E69F00")
CLS_ORD <- c("Ardent", "Restrictive", "Creedal", "Disengaged")
th <- theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank(), plot.tag = element_text(face = "bold"),
        legend.position = "bottom", legend.title = element_blank())

# ---- pooled invariant model: per-class expected + top-2 box from shared rho ----
o <- readRDS(file.path(OUT, "lca_temporal_model.rds")); inv <- o$inv; lab <- o$labels
r <- inv$param$rho[["2023"]]; CORE <- names(r)          # rho identical across waves under invariance
ev <- t(sapply(seq_along(lab), function(k) sapply(CORE, function(it){P<-r[[it]]; sum(P[k,]*seq_len(ncol(P)))})))
t2 <- t(sapply(seq_along(lab), function(k) sapply(CORE, function(it){P<-r[[it]]; sum(P[k,(ncol(P)-1):ncol(P)])})))
rownames(ev) <- lab; rownames(t2) <- lab

DOM <- c(born="who counts (ascriptive)", religion="who counts (ascriptive)",
         citizenship="who counts (civic)", respect="who counts (civic)", feel="who counts (civic)",
         pr_arts="pride in the country", pr_democracy="pride in the country", pr_economy="pride in the country",
         pr_history="pride in the country", pr_polinfl="pride in the country", pr_sports="pride in the country",
         hu_better="we're superior", hu_rather="we're superior", hu_worldlike="we're superior",
         hu_support="we're superior", hu_ashamed="we're superior")
LABI <- c(born="born here", religion="be Christian", citizenship="have citizenship",
          respect="respect institutions", feel="feel American", pr_arts="proud: arts",
          pr_democracy="proud: democracy", pr_economy="proud: economy", pr_history="proud: history",
          pr_polinfl="proud: world influence", pr_sports="proud: sports", hu_better="we're a better country",
          hu_rather="rather be a citizen here", hu_worldlike="world better if all like us",
          hu_support="back the country when it's wrong", hu_ashamed="never ashamed of it")

# ---- US1: the 2x2 "two questions -> four Americas" map ------------------------
axis <- data.frame(type = lab,
  excl = rowMeans(ev[, c("born","religion")]),
  hot  = rowMeans(ev[, c("pr_arts","pr_democracy","pr_economy","pr_history","pr_polinfl","pr_sports")]))
defn <- c(Ardent="hot on everything:\nproud and exclusive",
          Restrictive="exclusive: strict on who counts\nand sure the country is superior",
          Creedal="proud and inclusive:\nbelonging by citizenship, not birth",
          Disengaged="detached: cool on all of it")
axis$defn <- defn[axis$type]; axis$type <- factor(axis$type, levels = CLS_ORD)
us1 <- ggplot(axis, aes(excl, hot, color = type)) +
  geom_hline(yintercept = mean(axis$hot), color = "grey85") +
  geom_vline(xintercept = mean(axis$excl), color = "grey85") +
  geom_point(size = 5) +
  geom_text_repel(aes(label = paste0(type, "\n", defn)), size = 3.1, lineheight = 0.9,
                  box.padding = 1.3, point.padding = 0.6, seed = 4, show.legend = FALSE) +
  scale_color_manual(values = CLR, guide = "none") +
  scale_x_continuous(breaks = range(axis$excl), labels = c("inclusive", "exclusive"), expand = expansion(0.3)) +
  scale_y_continuous(breaks = range(axis$hot), labels = c("cool", "proud"), expand = expansion(0.3)) +
  labs(x = "who counts as truly American  →", y = "pride in the country  →") + th
ggsave(file.path(FIG, "US1_map.png"), us1, width = 7.6, height = 6.2, dpi = 300, bg = "white")
cat("wrote US1_map.png\n")

# ---- US2: type fingerprints (top-2 box % endorsing), small multiples ----------
prof <- as.data.frame(t2) %>% mutate(type = rownames(t2)) %>%
  pivot_longer(-type, names_to = "item", values_to = "endorse") %>%
  mutate(type = factor(type, levels = CLS_ORD), domain = factor(DOM[item], levels = names(DOMCLR)),
         item = factor(item, levels = rev(names(LABI))))
us2 <- ggplot(prof, aes(endorse, item, fill = domain)) +
  geom_col(width = 0.72) + facet_wrap(~type, nrow = 1) +
  scale_fill_manual(values = DOMCLR) +
  scale_x_continuous(labels = percent, breaks = c(0, .5, 1), expand = c(0, 0)) +
  scale_y_discrete(labels = LABI) +
  labs(x = "% who say it is important / are proud", y = NULL) + th +
  theme(axis.text.y = element_text(size = 8), panel.spacing.x = unit(0.9, "lines"),
        strip.text = element_text(face = "bold"))
ggsave(file.path(FIG, "US2_fingerprints.png"), us2, width = 11.2, height = 5.6, dpi = 300, bg = "white")
cat("wrote US2_fingerprints.png\n")

# ---- US4: 2023 composition (pooled model, weighted) --------------------------
prev <- read_csv(file.path(OUT, "temporal_prevalence.csv"), show_col_types = FALSE) %>%
  filter(wave == 2023) %>% mutate(label = factor(label, levels = CLS_ORD))
us4 <- ggplot(prev, aes(prev_wt, fct_rev(label), fill = label)) +
  geom_col(width = 0.7) +
  geom_text(aes(label = percent(prev_wt, accuracy = 1)), hjust = -0.15, size = 3.6) +
  scale_fill_manual(values = CLR, guide = "none") +
  scale_x_continuous(labels = percent, expand = expansion(c(0, 0.12))) +
  labs(x = "share of Americans (2023)", y = NULL) + th
ggsave(file.path(FIG, "US4_today.png"), us4, width = 6.6, height = 3.2, dpi = 300, bg = "white")
cat("wrote US4_today.png\nDONE US figures\n")
