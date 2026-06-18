# ============================================================
# 调用 Python RoBERTa → 读取 CSV → 合并到 sentiment_analysis
# ============================================================
# 前置: pip install transformers torch
#
# 跑完这个后再 source sentiment_analysis.R 就能用 RoBERTa 数据

library(tidyverse)
library(lubridate)

SCRIPT_DIR <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/RoBERTa sentiment"
SCORE_CSV  <- file.path(SCRIPT_DIR, "roberta_scores.csv")
FIG_DIR    <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/figures"

# —— Step 1: 跑 Python ——
cat("Running RoBERTa scoring...\n")
py_cmd <- sprintf('python "%s"', file.path(SCRIPT_DIR, "roberta_score.py"))
system(py_cmd)

# —— Step 2: 读入 RoBERTa 分数 ——
roberta <- read_csv(SCORE_CSV, show_col_types = FALSE)
cat(sprintf("Loaded %d RoBERTa scores\n", nrow(roberta)))

# —— Step 3: 读入现有 metadata + sentiment ——
meta <- read_csv(
  "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/metadata.csv",
  show_col_types = FALSE
) %>% mutate(date = ymd(date))

# Read existing sentiment from Bing/AFINN/NRC (re-run corpus loading)
source("e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/sentiment_analysis.R",
       echo = FALSE, max.deparse.length = 10000)

# —— Step 4: 合并 RoBERTa ——
doc_all_merge <- doc_all %>%
  left_join(roberta %>% select(text_id, pos, neu, neg, roberta_label), by = "text_id")

cat("\n=== RoBERTa vs Bing 对比 ===\n")

# RoBERTa label distribution
doc_all_merge %>%
  filter(!is.na(roberta_label)) %>%
  count(outlet, period, roberta_label) %>%
  group_by(outlet, period) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  ungroup() %>%
  print(n = 30)

# Correlation: Bing sentiment_score vs RoBERTa compound (pos - neg)
doc_all_merge <- doc_all_merge %>%
  mutate(roberta_compound = pos - neg)

cor_bing <- cor.test(
  doc_all_merge$sentiment_score,
  doc_all_merge$roberta_compound,
  use = "complete.obs"
)
cat(sprintf("\nBing vs RoBERTa correlation: r=%.3f, p=%.4f\n",
            cor_bing$estimate, cor_bing$p.value))

# Agreement rate on positive/neutral/negative
doc_all_merge <- doc_all_merge %>%
  mutate(
    bing_label = case_when(
      sentiment_score > 1 ~ "positive",
      sentiment_score < -1 ~ "negative",
      TRUE ~ "neutral"
    )
  )

agree <- doc_all_merge %>%
  filter(!is.na(roberta_label), !is.na(bing_label)) %>%
  summarise(
    total   = n(),
    agree   = sum(roberta_label == bing_label),
    pct     = round(agree / total * 100, 1)
  )
cat(sprintf("Bing-RoBERTa agreement: %d/%d (%.1f%%)\n",
            agree$agree, agree$total, agree$pct))

# —— Fig 13: RoBERTa sentiment density vs Bing ——
p13 <- doc_all_merge %>%
  filter(!is.na(roberta_compound)) %>%
  select(text_id, outlet, bing = sentiment_score, roberta = roberta_compound) %>%
  pivot_longer(c(bing, roberta), names_to = "method", values_to = "score") %>%
  ggplot(aes(score, fill = method, color = method)) +
  geom_density(alpha = 0.25, linewidth = 0.9) +
  geom_vline(xintercept = 0, linetype = "dashed", color = "grey50") +
  scale_fill_manual(values = c(bing = "#2196F3", roberta = "#9C27B0"),
                    labels = c("Bing Lexicon", "RoBERTa")) +
  scale_color_manual(values = c(bing = "#2196F3", roberta = "#9C27B0"),
                     labels = c("Bing Lexicon", "RoBERTa")) +
  facet_wrap(~ outlet) +
  labs(title = "Fig 13: Bing vs RoBERTa Sentiment Density",
       subtitle = sprintf("r = %.2f, agreement = %.1f%%", cor_bing$estimate, agree$pct),
       x = "Sentiment score", y = "Density") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", legend.title = element_blank())

ggsave(file.path(FIG_DIR, "fig13_roberta_density.pdf"), p13, width = 9, height = 5)

cat(sprintf("\nSaved: %s\n", file.path(FIG_DIR, "fig13_roberta_density.pdf")))
