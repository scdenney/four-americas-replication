#!/usr/bin/env Rscript
# 06_figures_time_party.R — two figures for the Substack post:
#   overall  all four types over time (overall), 1995-2023
#   by-party the same, split into Democrats and Republicans
# Okabe-Ito palette; no baked-in titles (explanatory notes live in the post caption).
suppressMessages({library(ggplot2); library(dplyr); library(tidyr); library(readr); library(forcats); library(scales)})
HERE <- dirname(sub("--file=", "", grep("--file=", commandArgs(trailingOnly = FALSE), value = TRUE)))
if (length(HERE) == 0 || HERE == "") HERE <- "."
OUT <- file.path(HERE, "..", "outputs"); FIG <- file.path(HERE, "..", "figures")
CLR <- c(Ardent = "#D55E00", Restrictive = "#E69F00", Creedal = "#0072B2", Disengaged = "#999999")
CLS <- c("Ardent", "Restrictive", "Creedal", "Disengaged")
th <- theme_minimal(base_size = 12) +
  theme(panel.grid.minor = element_blank(), plot.tag = element_text(face = "bold"),
        legend.position = "bottom", legend.title = element_blank(),
        strip.text = element_text(face = "bold", size = 12))

# ---- FigD: overall four-type trajectory --------------------------------------
prev <- read_csv(file.path(OUT, "temporal_prevalence.csv"), show_col_types = FALSE) %>%
  mutate(label = factor(label, levels = CLS))
figd <- ggplot(prev, aes(wave, prev_wt, color = label)) +
  geom_line(linewidth = 1.15) + geom_point(size = 2.3) +
  scale_color_manual(values = CLR) + scale_y_continuous(labels = percent, limits = c(0, NA)) +
  scale_x_continuous(breaks = c(1995, 2003, 2013, 2023)) +
  labs(x = NULL, y = "share of Americans") + th
ggsave(file.path(FIG, "US5_overall_time.png"), figd, width = 7.6, height = 4.6, dpi = 300, bg = "white")
cat("wrote US5_overall_time.png\n")

# ---- FigE: four types over time, by party ------------------------------------
pt <- read_csv(file.path(OUT, "partisan_type_by_wave.csv"), show_col_types = FALSE) %>%
  mutate(cls = factor(cls, levels = CLS),
         party = factor(party, levels = c("Democrat", "Republican")))
fige <- ggplot(pt, aes(wave, share, color = cls)) +
  geom_line(linewidth = 1.1) + geom_point(size = 2.1) +
  facet_wrap(~party) +
  scale_color_manual(values = CLR) + scale_y_continuous(labels = percent, limits = c(0, NA)) +
  scale_x_continuous(breaks = c(1995, 2003, 2013, 2023)) +
  labs(x = NULL, y = "share within party") + th
ggsave(file.path(FIG, "US6_party_time.png"), fige, width = 9.8, height = 4.8, dpi = 300, bg = "white")
cat("wrote US6_party_time.png\nDONE partisan figures\n")
