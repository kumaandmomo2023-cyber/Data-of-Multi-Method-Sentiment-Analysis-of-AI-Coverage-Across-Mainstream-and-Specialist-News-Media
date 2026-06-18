# ============================================================
# Fig 13 备选方案 — 三种风格，挑最好看的
# 前置: 先跑过 sentiment_analysis.R
# ============================================================

library(tidyverse)
library(lubridate)

FIG_DIR <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/figures"

roberta <- read.csv("e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/RoBERTa sentiment/roberta_scores.csv")
roberta <- roberta %>% mutate(roberta_compound = pos - neg)

# Z-standardize for Bland-Altman
ba_data <- doc_all %>%
  left_join(roberta %>% select(text_id, roberta_compound), by = "text_id") %>%
  filter(!is.na(roberta_compound)) %>%
  mutate(
    bing_z    = scale(sentiment_score)[, 1],
    roberta_z = scale(roberta_compound)[, 1],
    mean_val  = (bing_z + roberta_z) / 2,
    diff_val  = bing_z - roberta_z
  )

bias_val    <- mean(ba_data$diff_val)
sd_val      <- sd(ba_data$diff_val)
upper_limit <- bias_val + 1.96 * sd_val
lower_limit <- bias_val - 1.96 * sd_val

# ============================================================
# A) 四方法相关矩阵热力图
# ============================================================
cat("Fig 13-A: Correlation matrix heatmap\n")

# Build correlation matrix: Bing, AFINN, NRC_positive, NRC_negative, RoBERTa
cor_data <- doc_all %>%
  left_join(roberta %>% select(text_id, roberta_compound), by = "text_id") %>%
  filter(!is.na(roberta_compound)) %>%
  select(
    `Bing score`    = sentiment_score,
    `AFINN (norm)`  = afinn_norm,
    `NRC positive`  = positive,
    `NRC negative`  = negative,
    `RoBERTa compound` = roberta_compound
  )

cor_mat <- cor(cor_data, use = "complete.obs")

# Melt for ggplot2, keep only lower triangle
cor_melt <- cor_mat %>%
  as.data.frame() %>%
  rownames_to_column("var1") %>%
  pivot_longer(-var1, names_to = "var2", values_to = "r") %>%
  mutate(
    var1 = factor(var1, levels = colnames(cor_mat)),
    var2 = factor(var2, levels = colnames(cor_mat)),
    r_lab = sprintf("%.2f", r),
    # mask upper triangle & diagonal
    mask = ifelse(as.integer(var1) >= as.integer(var2), r, NA)
  )

p_a <- ggplot(cor_melt, aes(var1, var2, fill = mask)) +
  geom_tile(color = "white", linewidth = 0.6) +
  geom_text(aes(label = r_lab), size = 4.2, color = "grey20") +
  scale_fill_gradient2(
    low = "#F44336", mid = "white", high = "#4CAF50",
    midpoint = 0, limits = c(-1, 1), na.value = NA
  ) +
  labs(
    title = "Fig 13: Cross-Method Sentiment Correlation Matrix",
    fill = "r"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    panel.grid = element_blank(),
    axis.title = element_blank(),
    axis.text.x = element_text(angle = 35, hjust = 1),
    legend.position = "right"
  )

ggsave(file.path(FIG_DIR, "fig13a_correlation_matrix.pdf"), p_a, width = 8, height = 6)

cat("  r(Bing, RoBERTa) = ", round(cor_mat["Bing score", "RoBERTa compound"], 3), "\n")
cat("  r(AFINN, RoBERTa) = ", round(cor_mat["AFINN (norm)", "RoBERTa compound"], 3), "\n")


# ============================================================
# B) Bland-Altman (z-standardized)
# ============================================================
cat("\nFig 13-B: Bland-Altman plot\n")

p_b <- ggplot(ba_data, aes(mean_val, diff_val, color = outlet)) +
  geom_point(alpha = 0.55, size = 2.2, shape = 16) +
  geom_hline(yintercept = bias_val, linewidth = 1.1, color = "grey20") +
  geom_hline(yintercept = c(upper_limit, lower_limit),
             linewidth = 0.8, linetype = "dashed", color = "grey50") +
  annotate("rect", ymin = lower_limit, ymax = upper_limit,
           xmin = -Inf, xmax = Inf, fill = "grey90", alpha = 0.25) +
  annotate("text", x = max(ba_data$mean_val) * 0.85, y = bias_val + 0.18,
           label = sprintf("Bias = %.3f", bias_val), size = 4.5) +
  annotate("text", x = max(ba_data$mean_val) * 0.85, y = upper_limit + 0.22,
           label = sprintf("+1.96 SD = %.3f", upper_limit), size = 3.5, color = "grey50") +
  annotate("text", x = max(ba_data$mean_val) * 0.85, y = lower_limit - 0.22,
           label = sprintf("-1.96 SD = %.3f", lower_limit), size = 3.5, color = "grey50") +
  scale_color_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  labs(
    title = "Fig 13: Bland-Altman Plot — Bing vs RoBERTa Agreement",
    subtitle = "Z-standardized scores | Grey band = 95% limits of agreement",
    x = "Mean sentiment (Bing + RoBERTa z-scores) / 2",
    y = "Difference (Bing z − RoBERTa z)"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "bottom",
    legend.title = element_blank(),
    panel.grid.minor = element_blank()
  )

ggsave(file.path(FIG_DIR, "fig13b_bland_altman.pdf"), p_b, width = 9, height = 6.5)

cat(sprintf("  Bias = %.3f, Lower LOA = %.3f, Upper LOA = %.3f\n",
            bias_val, lower_limit, upper_limit))
cat(sprintf("  %.1f%% of points outside limits\n",
            sum(abs(ba_data$diff_val) > 1.96 * sd_val) / nrow(ba_data) * 100))


# ============================================================
# C) 分时期并排小提琴 — Bing vs RoBERTa
# ============================================================
cat("\nFig 13-C: Period-split violin comparison\n")

p_c <- ba_data %>%
  filter(!is.na(period)) %>%
  select(text_id, outlet, period, `Bing Lexicon` = bing_z, `RoBERTa` = roberta_z) %>%
  pivot_longer(c(`Bing Lexicon`, `RoBERTa`), names_to = "method", values_to = "score") %>%
  mutate(period = factor(period,
    levels = c("pre_chatgpt", "peak_hype", "normalization"),
    labels = c("Pre-ChatGPT\n(n=17)", "Peak Hype\n(n=242)", "Normalization\n(n=331)")
  )) %>%
  ggplot(aes(period, score, fill = method)) +
  geom_violin(alpha = 0.35, draw_quantiles = 0.5, linewidth = 0.8,
              position = position_dodge(width = 0.7), width = 0.8) +
  geom_boxplot(width = 0.15, outlier.alpha = 0.3,
               position = position_dodge(width = 0.7), fill = "white", alpha = 0.7) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey50", linewidth = 0.5) +
  scale_fill_manual(values = c("Bing Lexicon" = "#2196F3", "RoBERTa" = "#9C27B0")) +
  facet_wrap(~ outlet, nrow = 1) +
  labs(
    title = "Fig 13: Sentiment Distribution by Period — Bing vs RoBERTa",
    subtitle = "Z-standardized scores | White box = IQR, black line = median",
    x = NULL, y = "z-score"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "bottom",
    legend.title = element_blank(),
    strip.text = element_text(face = "bold"),
    panel.grid.minor = element_blank()
  )

ggsave(file.path(FIG_DIR, "fig13c_violin_period.pdf"), p_c, width = 12, height = 5.5)

# Summary stats for violin
cat("\nBing vs RoBERTa z-scores by period:\n")
sum_tab <- ba_data %>%
  filter(!is.na(period)) %>%
  group_by(outlet, period) %>%
  summarise(
    n           = n(),
    bing_mean   = round(mean(bing_z), 3),
    roberta_mean = round(mean(roberta_z), 3),
    bing_sd     = round(sd(bing_z), 3),
    roberta_sd  = round(sd(roberta_z), 3),
    .groups = "drop"
  )

# Save CSV for paper appendix
dir.create("e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/tables",
           showWarnings = FALSE, recursive = TRUE)
write_csv(sum_tab, "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/tables/table_bing_roberta_by_period.csv")
print(sum_tab, n = 10)

cat(sprintf("\nAll 3 candidates saved to %s/\n", FIG_DIR))
