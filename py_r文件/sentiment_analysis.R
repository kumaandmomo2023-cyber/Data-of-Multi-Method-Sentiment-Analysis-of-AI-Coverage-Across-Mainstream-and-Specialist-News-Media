# ============================================================
# 论文8：不同新闻媒体对生成式人工智能情感分析
# 情绪分析可视化框架
# ============================================================

library(tidyverse)
library(tidytext)
library(lubridate)
library(ggrepel)
library(scales)
library(patchwork)

# —— 0. 配置 ——
CORPUS_DIR   <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/cleaned"
META_CSV     <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/metadata.csv"
FIG_DIR      <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/figures"
dir.create(FIG_DIR, showWarnings = FALSE, recursive = TRUE)

META <- read_csv(META_CSV, show_col_types = FALSE) %>%
  mutate(date = ymd(date))

# —— 1. 加载语料 ——
cat("加载语料...\n")
load_corpus <- function(outlet_name) {
  dir_path <- file.path(CORPUS_DIR, tolower(outlet_name))
  files    <- list.files(dir_path, pattern = "\\.txt$", full.names = TRUE)
  map_dfr(files, function(f) {
    txt <- readLines(f, warn = FALSE)
    if (length(txt) < 2) return(NULL)
    headline <- txt[1]
    body     <- paste(txt[-1], collapse = " ")
    text_id  <- str_remove(basename(f), "\\.txt$")
    tibble(text_id = text_id, headline = headline, body = body)
  })
}

ap_corpus    <- load_corpus("AP")
wired_corpus <- load_corpus("Wired")
corpus <- bind_rows(
  ap_corpus %>% mutate(outlet = "AP"),
  wired_corpus %>% mutate(outlet = "Wired")
) %>% left_join(META %>% select(text_id, date, period), by = "text_id")

cat(sprintf("Loaded: AP %d, Wired %d\n", nrow(ap_corpus), nrow(wired_corpus)))

# —— 2. 分句 + 词级情绪（Bing 词典） ——
cat("情绪计算 (Bing)...\n")

sent_bing <- corpus %>%
  unnest_tokens(sentence, body, token = "sentences") %>%
  group_by(text_id, outlet, date, period) %>%
  mutate(sentence_id = row_number()) %>%
  ungroup() %>%
  unnest_tokens(word, sentence, token = "words") %>%
  anti_join(stop_words, by = "word") %>%
  inner_join(get_sentiments("bing"), by = "word", relationship = "many-to-many")

# 文档级情绪分
doc_sent <- sent_bing %>%
  count(text_id, outlet, date, period, sentiment) %>%
  pivot_wider(id_cols = c(text_id, outlet, date, period),
              names_from = sentiment, values_from = n, values_fill = 0) %>%
  mutate(
    sentiment_score = positive - negative,
    sentiment_ratio = (positive + 1) / (negative + 1),
    tone = case_when(
      sentiment_score > 0 ~ "positive",
      sentiment_score < 0 ~ "negative",
      TRUE ~ "neutral"
    )
  )

# —— 3. AFINN 数值情绪 ——
cat("情绪计算 (AFINN)...\n")

sent_afinn <- corpus %>%
  unnest_tokens(word, body, token = "words") %>%
  anti_join(stop_words, by = "word") %>%
  inner_join(get_sentiments("afinn"), by = "word")

doc_afinn <- sent_afinn %>%
  group_by(text_id, outlet, date, period) %>%
  summarise(afinn_score = sum(value), n_words = n(), .groups = "drop") %>%
  mutate(afinn_norm = afinn_score / n_words)

# —— 4. NRC 情绪类别 ——
cat("情绪计算 (NRC)...\n")

sent_nrc <- corpus %>%
  unnest_tokens(word, body, token = "words") %>%
  anti_join(stop_words, by = "word") %>%
  inner_join(get_sentiments("nrc") %>% filter(sentiment %in% c(
    "anger","anticipation","disgust","fear","joy","sadness","surprise","trust",
    "positive","negative"
  )), by = "word", relationship = "many-to-many")

doc_nrc <- sent_nrc %>%
  count(text_id, sentiment) %>%
  pivot_wider(names_from = sentiment, values_from = n, values_fill = 0)

# —— 合并情绪数据 ——
doc_all <- doc_sent %>%
  select(text_id, outlet, date, period, sent_pos = positive, sent_neg = negative,
         sentiment_score, sentiment_ratio, tone) %>%
  left_join(doc_afinn %>% select(text_id, afinn_score, afinn_norm), by = "text_id") %>%
  left_join(doc_nrc, by = "text_id") %>%
  left_join(META %>% select(text_id, word_count), by = "text_id") %>%
  mutate(
    date  = ymd(date),   # ensure Date type after pivoting
    year  = year(date),
    month = floor_date(date, "month")
  )

cat(sprintf("合并情绪数据: %d 篇文档\n", nrow(doc_all)))

# ============================================================
# 图 1: 月度情绪趋势 (Bing score)
# ============================================================
cat("绘制 Fig1: 月度情绪趋势...\n")

p1 <- doc_all %>%
  group_by(outlet, month) %>%
  summarise(
    mean_score = mean(sentiment_score, na.rm = TRUE),
    se         = sd(sentiment_score, na.rm = TRUE) / sqrt(n()),
    n          = n(),
    .groups = "drop"
  ) %>%
  filter(n >= 3) %>%
  ggplot(aes(month, mean_score, color = outlet, fill = outlet)) +
  geom_ribbon(aes(ymin = mean_score - se, ymax = mean_score + se),
              alpha = 0.12, color = NA) +
  geom_line(linewidth = 0.9) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey50") +
  geom_vline(xintercept = ymd("2022-11-30"), linetype = "dotted", color = "darkred", linewidth = 0.6) +
  annotate("text", x = ymd("2022-11-30"), y = Inf, label = "ChatGPT\nrelease",
           vjust = 1.5, size = 3, color = "darkred") +
  scale_color_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  scale_fill_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  labs(title = "Fig 1: Monthly Sentiment Score (Bing Lexicon)",
       subtitle = "AP News vs Wired | 2020–2025 | Higher = more positive",
       x = NULL, y = "Mean sentiment score (positive - negative)") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", legend.title = element_blank())

ggsave(file.path(FIG_DIR, "fig1_monthly_sentiment.pdf"), p1, width = 10, height = 5)

# ============================================================
# 图 2: 时期 × 媒体 箱线图 (Bing score)
# ============================================================
cat("绘制 Fig2: 时期箱线图...\n")

p2 <- doc_all %>%
  filter(!is.na(period)) %>%
  mutate(period_label = factor(period,
    levels = c("pre_chatgpt", "peak_hype", "normalization"),
    labels = c("Pre-ChatGPT\n(< Nov 2022)", "Peak Hype\n(Nov 2022–Dec 2023)", "Normalization\n(2024–2025)")
  )) %>%
  ggplot(aes(period_label, sentiment_score, fill = outlet)) +
  geom_boxplot(outlier.alpha = 0.4, outlier.size = 1.2, width = 0.6) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey50") +
  scale_fill_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  facet_wrap(~ outlet, ncol = 1) +
  labs(title = "Fig 2: Bing Lexicon Sentiment Distribution by Period and Outlet",
       subtitle = "Higher = more positive tone in AI coverage",
       x = NULL, y = "Sentiment score") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none")

ggsave(file.path(FIG_DIR, "fig2_period_boxplot.pdf"), p2, width = 8, height = 7)

# ============================================================
# 图 3: AFINN 密度分布 — AP vs Wired
# ============================================================
cat("绘制 Fig3: AFINN 密度...\n")

p3 <- doc_all %>%
  filter(!is.na(afinn_norm), !is.na(period)) %>%
  mutate(period_label = factor(period,
    levels = c("pre_chatgpt", "peak_hype", "normalization"),
    labels = c("Pre-ChatGPT\n(< Nov 2022)", "Peak Hype\n(Nov 2022–Dec 2023)", "Normalization\n(2024–2025)")
  )) %>%
  ggplot(aes(period_label, afinn_norm, fill = outlet)) +
  geom_boxplot(outlier.alpha = 0.4, outlier.size = 1.2, width = 0.6) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey50") +
  scale_fill_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  facet_wrap(~ outlet, ncol = 1) +
  labs(title = "Fig 3: AFINN Lexicon Sentiment Distribution by Period and Outlet",
       subtitle = "Score normalized by word count | Higher = more positive tone",
       x = NULL, y = "AFINN sentiment per word") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none")

ggsave(file.path(FIG_DIR, "fig3_afinn_period_boxplot.pdf"), p3, width = 8, height = 7)

# ============================================================
# 图 4: 情绪构成 (NRC 八种情绪) 分媒体
# ============================================================
cat("绘制 Fig4: NRC 情绪构成...\n")

p4 <- doc_all %>%
  select(outlet, period, word_count, anger, anticipation, disgust, fear,
         joy, sadness, surprise, trust) %>%
  pivot_longer(-c(outlet, period, word_count), names_to = "emotion", values_to = "count") %>%
  mutate(count_per_100w = (count / word_count) * 100) %>%
  group_by(outlet, emotion) %>%
  summarise(mean_per_100w = mean(count_per_100w, na.rm = TRUE), .groups = "drop") %>%
  mutate(emotion = str_to_title(emotion)) %>%
  ggplot(aes(reorder(emotion, mean_per_100w), mean_per_100w, fill = outlet)) +
  geom_col(position = position_dodge(width = 0.7), width = 0.6) +
  coord_flip() +
  scale_fill_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  labs(title = "Fig 4: NRC Emotion Words per 100 Words by Outlet",
       subtitle = "AP News vs Wired | 8 NRC emotion categories",
       x = NULL, y = "Mean emotion words per 100 words") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", legend.title = element_blank())

ggsave(file.path(FIG_DIR, "fig4_nrc_emotions.pdf"), p4, width = 9, height = 5)

# ============================================================
# 图 5: 负面情绪占比随时间变化 (恐惧 + 愤怒 + 厌恶 + 悲伤)
# ============================================================
cat("绘制 Fig5: 负面情绪趋势...\n")

p5 <- doc_all %>%
  filter(!is.na(period)) %>%
  mutate(
    neg_sum   = fear + anger + disgust + sadness,
    pos_sum   = joy + trust + anticipation + surprise,
    total_nrc = neg_sum + pos_sum,
    neg_ratio = neg_sum / total_nrc
  ) %>%
  group_by(outlet, year) %>%
  summarise(
    neg_pct = mean(neg_ratio, na.rm = TRUE) * 100,
    se      = sd(neg_ratio, na.rm = TRUE) / sqrt(n()) * 100,
    n       = n(),
    .groups = "drop"
  ) %>%
  filter(!is.na(neg_pct)) %>%
  ggplot(aes(year, neg_pct, color = outlet, fill = outlet)) +
  geom_ribbon(aes(ymin = neg_pct - se, ymax = neg_pct + se),
              alpha = 0.12, color = NA) +
  geom_line(linewidth = 1) + geom_point(size = 2.5) +
  geom_vline(xintercept = 2022.9, linetype = "dotted", color = "darkred", linewidth = 0.6) +
  annotate("text", x = 2022.9, y = Inf, label = "ChatGPT",
           vjust = 1.5, size = 3, color = "darkred") +
  scale_color_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  scale_fill_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  scale_x_continuous(breaks = 2020:2025) +
  labs(title = "Fig 5: Negative Emotion Ratio Over Time",
       subtitle = "(fear + anger + disgust + sadness) / total NRC words",
       x = NULL, y = "% negative emotion words") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", legend.title = element_blank())

ggsave(file.path(FIG_DIR, "fig5_negative_trend.pdf"), p5, width = 8, height = 5)

# ============================================================
# 图 6: Top 情绪词 词云数据 (分媒体)
# ============================================================
cat("绘制 Fig6: Top 情绪词...\n")

top_words <- sent_bing %>%
  count(outlet, word, sentiment, sort = TRUE) %>%
  group_by(outlet, sentiment) %>%
  slice_max(n, n = 15) %>%
  ungroup()

p6 <- top_words %>%
  mutate(word = reorder_within(word, n, paste(outlet, sentiment))) %>%
  ggplot(aes(word, n, fill = sentiment)) +
  geom_col(show.legend = FALSE) +
  facet_wrap(sentiment ~ outlet, scales = "free", ncol = 2) +
  scale_x_reordered() +
  coord_flip() +
  scale_fill_manual(values = c("positive" = "#4CAF50", "negative" = "#F44336")) +
  labs(title = "Fig 6: Top Sentiment Words by Outlet",
       subtitle = "Bing lexicon | Positive vs Negative",
       x = NULL, y = "Frequency") +
  theme_minimal(base_size = 11)

ggsave(file.path(FIG_DIR, "fig6_top_words.pdf"), p6, width = 14, height = 10)

# ============================================================
# 图 7: 年 × 媒体 × 情绪 热力图
# ============================================================
cat("绘制 Fig7: 热力图...\n")

p7 <- doc_all %>%
  group_by(outlet, year) %>%
  summarise(
    pos_mean = mean(sent_pos, na.rm = TRUE),
    neg_mean = mean(sent_neg, na.rm = TRUE),
    ratio    = mean(sentiment_ratio, na.rm = TRUE),
    n        = n(),
    .groups = "drop"
  ) %>%
  filter(n >= 2) %>%
  ggplot(aes(factor(year), outlet, fill = ratio)) +
  geom_tile(color = "white", linewidth = 0.5) +
  geom_text(aes(label = sprintf("%.1f", ratio)), size = 4.5, color = "grey20") +
  scale_fill_gradient2(low = "#F44336", mid = "white", high = "#4CAF50", midpoint = 1) +
  labs(title = "Fig 7: Sentiment Ratio Heatmap (pos/neg)",
       subtitle = ">1 = more positive words | <1 = more negative words",
       x = NULL, y = NULL, fill = "Ratio") +
  theme_minimal(base_size = 12) +
  theme(panel.grid = element_blank())

ggsave(file.path(FIG_DIR, "fig7_heatmap.pdf"), p7, width = 8, height = 3.5)

# ============================================================
# 图 8: 各时期情绪词变化 (增长/下降最多的词)
# ============================================================
cat("绘制 Fig8: 时期词频变化...\n")

word_period <- sent_bing %>%
  filter(!is.na(period)) %>%
  count(outlet, period, word, sentiment) %>%
  group_by(outlet, word, sentiment) %>%
  summarise(
    pre   = sum(n[period == "pre_chatgpt"]),
    peak  = sum(n[period == "peak_hype"]),
    norm  = sum(n[period == "normalization"]),
    total = sum(n),
    .groups = "drop"
  ) %>%
  filter(total >= 10) %>%
  mutate(change_peak_pre = peak - pre,
         change_norm_peak = norm - peak)

# 增长最快的积极词
top_rise_pos <- word_period %>%
  filter(sentiment == "positive") %>%
  slice_max(change_norm_peak, n = 12)

# 增长最快的消极词
top_rise_neg <- word_period %>%
  filter(sentiment == "negative") %>%
  slice_max(change_norm_peak, n = 12)

p8 <- bind_rows(
  top_rise_pos %>% mutate(type = "Positive ↑ from peak to normalization"),
  top_rise_neg %>% mutate(type = "Negative ↑ from peak to normalization")
) %>%
  ggplot(aes(reorder(word, change_norm_peak), change_norm_peak, fill = sentiment)) +
  geom_col() +
  coord_flip() +
  facet_wrap(~ type, scales = "free") +
  scale_fill_manual(values = c("positive" = "#4CAF50", "negative" = "#F44336"), guide = "none") +
  labs(title = "Fig 8: Words that Increased Most (Peak → Normalization)",
       subtitle = "Top 12 rising positive and negative words",
       x = NULL, y = "Change in frequency") +
  theme_minimal(base_size = 12)

ggsave(file.path(FIG_DIR, "fig8_word_change.pdf"), p8, width = 12, height = 6)

# ============================================================
# 统计检验
# ============================================================

sink(file.path(FIG_DIR, "stats_output.txt"), split = TRUE)

cat("\n========== 统计检验 ==========\n")

# Welch t-test: AP vs Wired sentiment score
tt <- t.test(
  doc_all$sentiment_score[doc_all$outlet == "AP"],
  doc_all$sentiment_score[doc_all$outlet == "Wired"]
)
cat(sprintf("\nAP vs Wired sentiment (t-test): t=%.2f, p=%.4f\n", tt$statistic, tt$p.value))

# ANOVA: period × outlet
aov_fit <- aov(sentiment_score ~ outlet * period, data = doc_all %>% filter(!is.na(period)))
cat("\nANOVA (sentiment ~ outlet × period):\n")
print(summary(aov_fit))

# ANCOVA: 控制文章长度（鲁棒性检验）
cat("\n--- Robustness: ANCOVA controlling for word_count ---\n")
ancova_fit <- aov(sentiment_score ~ outlet * period + word_count,
                  data = doc_all %>% filter(!is.na(period)))
print(summary(ancova_fit))
cat("Interpretation: if outlet:period interaction remains significant,\n")
cat("  the effect is robust to article length differences.\n")

# 描述统计
cat("\n========== 描述统计 ==========\n")
doc_all %>%
  filter(!is.na(period)) %>%
  group_by(outlet, period) %>%
  summarise(
    n        = n(),
    mean_sent = mean(sentiment_score, na.rm = TRUE),
    sd_sent   = sd(sentiment_score, na.rm = TRUE),
    mean_afinn = mean(afinn_norm, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  print(n = 20)

cat(sprintf("\nAll figures saved to: %s\n", FIG_DIR))


# ============================================================
# 扩展：话题分类（5 类框架）
# ============================================================
# 文献依据: Chuan et al. (2019); Ouchchy et al. (2020)
# 五类: technical / economic / ethical / regulatory / societal
# 每篇文章可同时属于多个类别（multi-label）

cat("\n========== 话题分类 ==========\n")

TOPIC_DICT <- list(
  technical = c(
    "algorithm", "neural network", "deep learning", "training data",
    "benchmark", "parameter", "fine.tun", "transformer", "attention mechanism",
    "supervised learning", "unsupervised learning", "reinforcement learning",
    "computer vision", "natural language processing", "speech recognition",
    "GPU", "semiconductor", "chip", "compute power", "computational",
    "breakthrough", "state.of.the.art", "accuracy", "performance",
    "open.source", "openAI", "deepmind", "GPT.4", "GPT.5",
    "large language model", "generative model", "diffusion model",
    "coding", "programming", "software engineer",
    "reasoning", "cognition", "cognitive"
  ),
  economic = c(
    "startup", "venture capital", "funding round", "investment", "investor",
    "billion dollar", "market cap", "market share", "industry", "revenue",
    "profit", "shareholder", "stock price", "IPO", "Nasdaq",
    "enterprise", "deploy", "product launch", "commercialize",
    "productivity gain", "workforce", "white.collar", "job displace",
    "layoff", "hiring", "reskill", "upskill",
    "factory", "manufacturing", "supply chain", "logistics",
    "Silicon Valley", "big tech", "Google", "Microsoft", "Amazon", "Meta"
  ),
  ethical = c(
    "bias", "discriminat", "fairness", "fair",
    "transparency", "black box", "explainable", "explainability",
    "accountability", "accountable", "responsible",
    "safety", "safe", "harmful", "harm",
    "deepfake", "misinformation", "disinformation", "manipulate",
    "surveillance", "privacy", "data protection",
    "lethal autonomous weapon", "autonomous weapon",
    "existential risk", "extinction", "catastrophic",
    "alignment", "unaligned", "guardrail",
    "hallucinat", "toxic", "jailbreak",
    "facial recognition", "social credit"
  ),
  regulatory = c(
    "regulation", "regulatory", "legislation", "legislative",
    "law", "legal", "policy", "policy.maker",
    "governance", "framework", "standard",
    "executive order", "White House", "Congress", "Senate",
    "European Commission", "European Union", "EU AI Act",
    "Beijing", "ministry", "Cyberspace Administration",
    "FTC", "Federal Trade Commission",
    "compliance", "mandate", "require",
    "ban", "prohibit", "restrict", "oversight", "supervision",
    "lobby", "hearing", "testimony", "summit"
  ),
  societal = c(
    "education", "student", "teacher", "classroom", "homework", "cheat",
    "healthcare", "doctor", "diagnosis", "medical", "hospital", "patient",
    "art", "artist", "creative", "music", "composer", "painting",
    "journalism", "newsroom", "reporter", "publisher",
    "democracy", "election", "vote", "disinformation campaign",
    "inequality", "digital divide", "access divide",
    "public trust", "public opinion", "poll",
    "employment", "labor market", "gig economy",
    "climate change", "sustainability", "energy consumption",
    "human interaction", "companion", "loneliness",
    "transformation", "disrupt", "impact society"
  )
)

# Normalize: lowercase + collapse multi-word phrases
classify_article <- function(text, dict = TOPIC_DICT) {
  txt_lc <- tolower(text)
  scores <- sapply(dict, function(terms) {
    sum(sapply(terms, function(t) {
      str_count(txt_lc, fixed(t))
    }))
  })
  scores
}

# Classify each article
topic_matrix <- t(sapply(corpus$body, classify_article))
colnames(topic_matrix) <- names(TOPIC_DICT)

# Primary topic (highest keyword count)
corpus_topics <- corpus %>%
  bind_cols(as_tibble(topic_matrix)) %>%
  mutate(
    primary_topic = names(TOPIC_DICT)[max.col(topic_matrix, ties.method = "first")],
    primary_topic = ifelse(rowSums(topic_matrix) == 0, "unclassified", primary_topic)
  )

cat("Topic distribution:\n")
table(corpus_topics$primary_topic, useNA = "ifany") %>% print()

# Merge back with sentiment data
doc_topic <- corpus_topics %>%
  select(text_id, primary_topic, technical, economic, ethical, regulatory, societal)

doc_all <- doc_all %>%
  left_join(doc_topic, by = "text_id")

# ============================================================
# 图 9: 话题分布 × 媒体 × 时期
# ============================================================
cat("绘制 Fig9: 话题分布...\n")

p9 <- doc_all %>%
  filter(!is.na(primary_topic), !is.na(period)) %>%
  count(outlet, period, primary_topic) %>%
  group_by(outlet, period) %>%
  mutate(pct = n / sum(n) * 100) %>%
  ungroup() %>%
  ggplot(aes(period, pct, fill = primary_topic)) +
  geom_col(position = "fill", width = 0.7) +
  facet_wrap(~ outlet, nrow = 1) +
  scale_fill_brewer(palette = "Set2", name = "Topic") +
  scale_y_continuous(labels = percent_format()) +
  labs(title = "Fig 9: Topic Distribution by Outlet and Period",
       subtitle = "5-frame typology (Chuan et al. 2019; Ouchchy et al. 2020)",
       x = NULL, y = "Proportion") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom")

ggsave(file.path(FIG_DIR, "fig9_topic_distribution.pdf"), p9, width = 10, height = 5.5)

# ============================================================
# 图 10: 话题 × 情绪 交互热力图
# ============================================================
cat("绘制 Fig10: 话题×情绪交互...\n")

p10 <- doc_all %>%
  filter(!is.na(primary_topic), !is.na(period), primary_topic != "unclassified") %>%
  group_by(outlet, primary_topic) %>%
  summarise(
    mean_score = mean(sentiment_score, na.rm = TRUE),
    n          = n(),
    .groups = "drop"
  ) %>%
  filter(n >= 3) %>%
  ggplot(aes(primary_topic, outlet, fill = mean_score)) +
  geom_tile(color = "white", linewidth = 0.8) +
  geom_text(aes(label = sprintf("%.1f\n(n=%d)", mean_score, n)), size = 3.5) +
  scale_fill_gradient2(low = "#F44336", mid = "white", high = "#4CAF50", midpoint = 0) +
  labs(title = "Fig 10: Sentiment Score by Topic and Outlet",
       subtitle = "Bing lexicon | Green = positive, Red = negative",
       x = NULL, y = NULL, fill = "Sentiment") +
  theme_minimal(base_size = 12) +
  theme(panel.grid = element_blank())

ggsave(file.path(FIG_DIR, "fig10_topic_sentiment_heatmap.pdf"), p10, width = 10, height = 3.5)

# ============================================================
# 图 11: AP vs Wired 话题侧重差异 (百分比差)
# ============================================================
cat("绘制 Fig11: AP vs Wired 话题侧重...\n")

p11 <- doc_all %>%
  filter(!is.na(primary_topic)) %>%
  count(outlet, primary_topic) %>%
  group_by(outlet) %>%
  mutate(pct = n / sum(n) * 100) %>%
  ungroup() %>%
  select(outlet, primary_topic, pct) %>%
  pivot_wider(names_from = outlet, values_from = pct, values_fill = 0) %>%
  mutate(
    diff    = Wired - AP,
    topic_label = case_when(
      primary_topic == "technical"   ~ "Technical\nProgress",
      primary_topic == "economic"    ~ "Economic /\nBusiness",
      primary_topic == "ethical"     ~ "Ethical\nConcerns",
      primary_topic == "regulatory"  ~ "Regulatory\nResponse",
      primary_topic == "societal"    ~ "Societal\nTransformation",
      TRUE ~ primary_topic
    )
  ) %>%
  ggplot(aes(diff, reorder(topic_label, diff), fill = diff > 0)) +
  geom_col(width = 0.6) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  scale_fill_manual(values = c("TRUE" = "#FF5722", "FALSE" = "#2196F3"), guide = "none") +
  labs(title = "Fig 11: Topic Emphasis — Wired vs AP",
       subtitle = "Positive = Wired emphasizes more | Negative = AP emphasizes more",
       x = "Percentage point difference (Wired − AP)", y = NULL) +
  theme_minimal(base_size = 12)

ggsave(file.path(FIG_DIR, "fig11_topic_emphasis.pdf"), p11, width = 8, height = 4)

# ============================================================
# 图 12: 话题 × 时期 情绪趋势 (facet = topic)
# ============================================================
cat("绘制 Fig12: 话题×时期情绪变化...\n")

p12 <- doc_all %>%
  filter(!is.na(primary_topic), !is.na(period), primary_topic != "unclassified") %>%
  group_by(outlet, period, primary_topic) %>%
  summarise(
    mean_score = mean(sentiment_score, na.rm = TRUE),
    se  = sd(sentiment_score, na.rm = TRUE) / sqrt(n()),
    n   = n(),
    .groups = "drop"
  ) %>%
  filter(n >= 3) %>%
  mutate(period_num = case_when(
    period == "pre_chatgpt"    ~ 1,
    period == "peak_hype"      ~ 2,
    period == "normalization"  ~ 3
  )) %>%
  ggplot(aes(period_num, mean_score, color = outlet, fill = outlet)) +
  geom_ribbon(aes(ymin = mean_score - se, ymax = mean_score + se),
              alpha = 0.12, color = NA) +
  geom_line(linewidth = 0.8) + geom_point(size = 2) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey50", linewidth = 0.4) +
  facet_wrap(~ primary_topic, nrow = 2) +
  scale_x_continuous(breaks = 1:3, labels = c("Pre", "Peak", "Norm")) +
  scale_color_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  scale_fill_manual(values = c("AP" = "#2196F3", "Wired" = "#FF5722")) +
  labs(title = "Fig 12: Sentiment Trajectory by Topic and Period",
       subtitle = "5-frame breakdown | Bing sentiment score",
       x = NULL, y = "Mean sentiment score") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", legend.title = element_blank())

ggsave(file.path(FIG_DIR, "fig12_topic_trajectory.pdf"), p12, width = 10, height = 6)

# ============================================================
# 补充统计：话题 × 情绪 双因素 ANOVA
# ============================================================
cat("\n========== 话题分类统计 ==========\n")

cat("\nAP 话题分布 (%):\n")
doc_all %>%
  filter(outlet == "AP", !is.na(primary_topic)) %>%
  count(primary_topic) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  print()

cat("\nWired 话题分布 (%):\n")
doc_all %>%
  filter(outlet == "Wired", !is.na(primary_topic)) %>%
  count(primary_topic) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  print()

# Chi-square test: are topic distributions different between AP and Wired?
topic_table <- doc_all %>%
  filter(!is.na(primary_topic)) %>%
  select(outlet, primary_topic) %>%
  table()
cat(sprintf("\nChi-square test (outlet × topic):\n"))
print(chisq.test(topic_table))

# ANOVA: sentiment ~ topic × outlet
aov_topic <- aov(sentiment_score ~ primary_topic * outlet,
                 data = doc_all %>% filter(!is.na(primary_topic), primary_topic != "unclassified"))
cat("\nANOVA (sentiment ~ topic × outlet):\n")
print(summary(aov_topic))

# ============================================================
# 输出格式表格
# ============================================================

cat("\n========== 生成表格 ==========\n")

# Table 1: Descriptive statistics
tbl_desc <- doc_all %>%
  filter(!is.na(period)) %>%
  group_by(outlet, period) %>%
  summarise(
    n        = n(),
    M_sent   = round(mean(sentiment_score, na.rm = TRUE), 2),
    SD_sent  = round(sd(sentiment_score, na.rm = TRUE), 2),
    M_afinn  = round(mean(afinn_norm, na.rm = TRUE), 3),
    .groups = "drop"
  ) %>%
  mutate(
    period = factor(period,
      levels = c("pre_chatgpt", "peak_hype", "normalization"),
      labels = c("Pre-ChatGPT", "Peak Hype", "Normalization")
    ),
    outlet = factor(outlet, levels = c("AP", "Wired"))
  ) %>%
  arrange(outlet, period)

write_csv(tbl_desc, file.path(FIG_DIR, "table1_descriptive.csv"))
cat("  Table 1: table1_descriptive.csv\n")

# Table 2: Two-way ANOVA
tbl_anova <- as_tibble(summary(aov_fit)[[1]], rownames = "Source") %>%
  select(Source, Df, `Sum Sq`, `Mean Sq`, `F value`, `Pr(>F)`) %>%
  mutate(across(c(`Sum Sq`, `Mean Sq`), ~ round(.x, 1)),
         across(`F value`, ~ round(.x, 2)),
         across(`Pr(>F)`, ~ round(.x, 4)))

write_csv(tbl_anova, file.path(FIG_DIR, "table2_anova.csv"))
cat("  Table 2: table2_anova.csv\n")

# Table 3: ANCOVA robustness
tbl_ancova <- as_tibble(summary(ancova_fit)[[1]], rownames = "Source") %>%
  select(Source, Df, `Sum Sq`, `Mean Sq`, `F value`, `Pr(>F)`) %>%
  mutate(across(c(`Sum Sq`, `Mean Sq`), ~ round(.x, 1)),
         across(`F value`, ~ round(.x, 2)),
         across(`Pr(>F)`, ~ round(.x, 4)))

write_csv(tbl_ancova, file.path(FIG_DIR, "table3_ancova_robustness.csv"))
cat("  Table 3: table3_ancova_robustness.csv\n")

# Table 4: Topic distribution by outlet (%)
tbl_topic_dist <- doc_all %>%
  filter(!is.na(primary_topic)) %>%
  count(outlet, primary_topic) %>%
  group_by(outlet) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  ungroup() %>%
  tidyr::pivot_wider(
    id_cols = primary_topic,
    names_from = outlet,
    values_from = c(n, pct),
    values_fill = 0
  ) %>%
  mutate(
    primary_topic = str_to_title(primary_topic),
    primary_topic = factor(primary_topic,
      levels = c("Technical", "Economic", "Ethical", "Regulatory", "Societal"))
  ) %>%
  arrange(primary_topic)

write_csv(tbl_topic_dist, file.path(FIG_DIR, "table4_topic_distribution.csv"))
cat("  Table 4: table4_topic_distribution.csv\n")

# Table 5: Chi-square + Topic×Outlet ANOVA summary
tbl_chi <- tibble(
  Statistic = c("Chi-square", paste0("  - df"), paste0("  - N")),
  Value = c(
    sprintf("X²=%.2f, p<%.4f", chisq.test(topic_table)$statistic,
            chisq.test(topic_table)$p.value),
    as.character(chisq.test(topic_table)$parameter),
    as.character(sum(topic_table))
  )
)
write_csv(tbl_chi, file.path(FIG_DIR, "table5_chisquare.csv"))
cat("  Table 5: table5_chisquare.csv\n")

cat("\nAll tables saved to:", FIG_DIR, "\n")

sink()
