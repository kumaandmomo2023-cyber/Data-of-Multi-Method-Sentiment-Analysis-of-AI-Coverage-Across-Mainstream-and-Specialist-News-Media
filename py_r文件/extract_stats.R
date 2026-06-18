# ============================================================
# 提取 Results 章节所需的全部统计数据
# 前置: 先 source sentiment_analysis.R 加载 doc_all
# 输出: stats_for_paper.csv
# ============================================================
library(tidyverse)
library(lubridate)

OUT <- "e:/储存Claude code文件/论文8：不同新闻媒体对生成式人工智能情感分析/stats_for_paper.csv"
sink(OUT)
cat("Statistic,Value\n")

# ---- 1. Corpus ----
cat(sprintf("N_articles_total,%d\n", nrow(doc_all)))
cat(sprintf("N_AP,%d\n", sum(doc_all$outlet == "AP")))
cat(sprintf("N_Wired,%d\n", sum(doc_all$outlet == "Wired")))
cat(sprintf("N_periods,%d\n", n_distinct(doc_all$period)))

for (o in c("AP","Wired")) {
  for (p in c("pre_chatgpt","peak_hype","normalization")) {
    n <- doc_all %>% filter(outlet == o, period == p) %>% nrow()
    cat(sprintf("N_%s_%s,%d\n", o, p, n))
  }
}

# Word count stats
doc_all %>%
  group_by(outlet) %>%
  summarise(
    mean_wc = mean(word_count, na.rm=TRUE),
    sd_wc   = sd(word_count, na.rm=TRUE),
    median_wc = median(word_count, na.rm=TRUE)
  ) %>% {
    for (i in 1:nrow(.)) {
      cat(sprintf("wordcount_mean_%s,%.0f\n", .$outlet[i], .$mean_wc[i]))
      cat(sprintf("wordcount_sd_%s,%.0f\n",   .$outlet[i], .$sd_wc[i]))
      cat(sprintf("wordcount_median_%s,%.0f\n", .$outlet[i], .$median_wc[i]))
    }
  }

# ---- 2. Sentiment descriptive stats ----
cat("\n")
doc_all %>%
  group_by(outlet, period) %>%
  summarise(
    n           = n(),
    bing_mean   = round(mean(sentiment_score), 2),
    bing_sd     = round(sd(sentiment_score), 2),
    afinn_mean  = round(mean(afinn_norm, na.rm=TRUE), 3),
    afinn_sd    = round(sd(afinn_norm, na.rm=TRUE), 3),
    .groups = "drop"
  ) %>% {
    for (i in 1:nrow(.)) {
      cat(sprintf("sentiment_%s_%s_bing_mean,%.2f\n", .$outlet[i], .$period[i], .$bing_mean[i]))
      cat(sprintf("sentiment_%s_%s_bing_sd,%.2f\n",   .$outlet[i], .$period[i], .$bing_sd[i]))
      cat(sprintf("sentiment_%s_%s_afinn_mean,%.3f\n", .$outlet[i], .$period[i], .$afinn_mean[i]))
      cat(sprintf("sentiment_%s_%s_afinn_sd,%.3f\n",   .$outlet[i], .$period[i], .$afinn_sd[i]))
    }
  }

# ---- 3. ANOVA: sentiment ~ outlet × period ----
cat("\n")
m1 <- aov(sentiment_score ~ outlet * period, data = doc_all)
s1 <- summary(m1)[[1]]
for (rn in rownames(s1)) {
  fval <- s1[rn, "F value"]
  pval <- s1[rn, "Pr(>F)"]
  cat(sprintf("ANOVA_outlet_period_%s_F,%.3f\n", gsub(" ", "_", rn), fval))
  cat(sprintf("ANOVA_outlet_period_%s_p,%.4f\n", gsub(" ", "_", rn), pval))
}

# Partial eta-squared
ss_res <- s1["Residuals", "Sum Sq"]
for (rn in setdiff(rownames(s1), "Residuals")) {
  ss_eff <- s1[rn, "Sum Sq"]
  eta2 <- ss_eff / (ss_eff + ss_res)
  cat(sprintf("ANOVA_outlet_period_%s_eta2,%.4f\n", gsub(" ", "_", rn), eta2))
}

# Welch t-test outlet
tt <- t.test(sentiment_score ~ outlet, data = doc_all)
cat(sprintf("ttest_outlet_t,%.3f\n", tt$statistic))
cat(sprintf("ttest_outlet_df,%.1f\n", tt$parameter))
cat(sprintf("ttest_outlet_p,%.4f\n", tt$p.value))

# ---- 4. Topic distribution ----
cat("\n")
if ("primary_topic" %in% names(doc_all)) {
  topic_tab <- table(doc_all$outlet, doc_all$primary_topic)
  for (rn in rownames(topic_tab)) {
    for (cn in colnames(topic_tab)) {
      cat(sprintf("topic_n_%s_%s,%d\n", rn, cn, topic_tab[rn, cn]))
    }
  }
  # Chi-square
  chi <- chisq.test(topic_tab)
  cat(sprintf("chisq_topic_outlet_X2,%.2f\n", chi$statistic))
  cat(sprintf("chisq_topic_outlet_df,%d\n", chi$parameter))
  cat(sprintf("chisq_topic_outlet_p,%.6f\n", chi$p.value))

  # Topic × outlet ANOVA on sentiment
  m2 <- aov(sentiment_score ~ primary_topic * outlet, data = doc_all)
  s2 <- summary(m2)[[1]]
  for (rn in rownames(s2)) {
    fval <- s2[rn, "F value"]
    pval <- s2[rn, "Pr(>F)"]
    cat(sprintf("ANOVA_topic_outlet_%s_F,%.3f\n", gsub(" ", "_", rn), fval))
    cat(sprintf("ANOVA_topic_outlet_%s_p,%.4f\n", gsub(" ", "_", rn), pval))
  }

  # Sentiment by primary_topic (descriptive)
  doc_all %>%
    group_by(primary_topic) %>%
    summarise(
      n = n(),
      bing_mean = mean(sentiment_score),
      bing_sd   = sd(sentiment_score),
      .groups = "drop"
    ) %>% {
      for (i in 1:nrow(.)) {
        cat(sprintf("sentiment_by_topic_%s_mean,%.2f\n", .$primary_topic[i], .$bing_mean[i]))
        cat(sprintf("sentiment_by_topic_%s_sd,%.2f\n",   .$primary_topic[i], .$bing_sd[i]))
        cat(sprintf("sentiment_by_topic_%s_n,%d\n",      .$primary_topic[i], .$n[i]))
      }
    }
}

# ---- 5. ANCOVA: sentiment ~ outlet × period + word_count ----
cat("\n")
m3 <- aov(sentiment_score ~ outlet * period + word_count, data = doc_all)
s3 <- summary(m3)[[1]]
for (rn in rownames(s3)) {
  fval <- s3[rn, "F value"]
  pval <- s3[rn, "Pr(>F)"]
  cat(sprintf("ANCOVA_%s_F,%.3f\n", gsub(" ", "_", rn), fval))
  cat(sprintf("ANCOVA_%s_p,%.4f\n", gsub(" ", "_", rn), pval))
}

# ---- 6. Cross-lexicon correlations ----
cat("\n")
lex_cor <- doc_all %>%
  select(Bing = sentiment_score, AFINN = afinn_norm) %>%
  cor(use = "complete.obs")
cat(sprintf("cor_Bing_AFINN,%.3f\n", lex_cor["Bing", "AFINN"]))

# ---- 7. RoBERTa (if loaded) ----
if ("roberta_compound" %in% names(doc_all)) {
  rob <- doc_all %>% filter(!is.na(roberta_compound))
  cat(sprintf("N_roberta_matched,%d\n", nrow(rob)))

  cor_bing_rob <- cor.test(rob$sentiment_score, rob$roberta_compound)
  cat(sprintf("cor_Bing_RoBERTa_r,%.3f\n", cor_bing_rob$estimate))
  cat(sprintf("cor_Bing_RoBERTa_p,%.4f\n", cor_bing_rob$p.value))
  cat(sprintf("cor_Bing_RoBERTa_CI95,%.3f-%.3f\n",
              cor_bing_rob$conf.int[1], cor_bing_rob$conf.int[2]))

  cor_afinn_rob <- cor.test(rob$afinn_norm, rob$roberta_compound)
  cat(sprintf("cor_AFINN_RoBERTa_r,%.3f\n", cor_afinn_rob$estimate))

  # Label distribution
  if ("roberta_label" %in% names(rob)) {
    for (lbl in c("pos","neu","neg")) {
      n_lbl <- sum(rob$roberta_label == lbl)
      cat(sprintf("roberta_label_%s_n,%d\n", lbl, n_lbl))
      cat(sprintf("roberta_label_%s_pct,%.1f\n", lbl, n_lbl/nrow(rob)*100))
    }
  }

  # Agreement
  if ("bing_label" %in% names(rob) && "roberta_label" %in% names(rob)) {
    agree_n <- sum(rob$bing_label == rob$roberta_label)
    cat(sprintf("agreement_n,%d\n", agree_n))
    cat(sprintf("agreement_pct,%.1f\n", agree_n/nrow(rob)*100))
  }

  # RoBERTa by period
  rob %>%
    group_by(outlet, period) %>%
    summarise(
      n = n(),
      rob_mean = mean(roberta_compound),
      rob_sd   = sd(roberta_compound),
      .groups = "drop"
    ) %>% {
      for (i in 1:nrow(.)) {
        cat(sprintf("roberta_%s_%s_mean,%.3f\n", .$outlet[i], .$period[i], .$rob_mean[i]))
        cat(sprintf("roberta_%s_%s_sd,%.3f\n",   .$outlet[i], .$period[i], .$rob_sd[i]))
      }
    }

  # Bland-Altman stats
  ba_data <- rob %>%
    mutate(
      bing_z = scale(sentiment_score)[,1],
      rob_z  = scale(roberta_compound)[,1],
      diff   = bing_z - rob_z
    )
  cat(sprintf("BA_bias,%.4f\n", mean(ba_data$diff)))
  cat(sprintf("BA_upper_LOA,%.4f\n", mean(ba_data$diff) + 1.96*sd(ba_data$diff)))
  cat(sprintf("BA_lower_LOA,%.4f\n", mean(ba_data$diff) - 1.96*sd(ba_data$diff)))
  cat(sprintf("BA_pct_outside_LOA,%.1f\n",
              sum(abs(ba_data$diff) > 1.96*sd(ba_data$diff))/nrow(ba_data)*100))
}

# ---- 8. NRC emotions ----
cat("\n")
nrc_cols <- c("anger","anticipation","disgust","fear","joy","sadness","surprise","trust")
if (all(nrc_cols %in% names(doc_all))) {
  doc_all <- doc_all %>%
    mutate(
      nrc_neg_sum = anger + disgust + fear + sadness,
      nrc_all_sum = anger + anticipation + disgust + fear + joy + sadness + surprise + trust,
      nrc_neg_ratio = if_else(nrc_all_sum > 0, nrc_neg_sum / nrc_all_sum, NA_real_)
    )

  doc_all %>%
    group_by(outlet) %>%
    summarise(
      neg_ratio_mean = mean(nrc_neg_ratio, na.rm=TRUE),
      neg_ratio_sd   = sd(nrc_neg_ratio, na.rm=TRUE),
      .groups = "drop"
    ) %>% {
      for (i in 1:nrow(.)) {
        cat(sprintf("NRC_neg_ratio_%s_mean,%.4f\n", .$outlet[i], .$neg_ratio_mean[i]))
        cat(sprintf("NRC_neg_ratio_%s_sd,%.4f\n",   .$outlet[i], .$neg_ratio_sd[i]))
      }
    }

  # By outlet and period
  doc_all %>%
    group_by(outlet, period) %>%
    summarise(
      neg_ratio_mean = mean(nrc_neg_ratio, na.rm=TRUE),
      .groups = "drop"
    ) %>% {
      for (i in 1:nrow(.)) {
        cat(sprintf("NRC_neg_ratio_%s_%s_mean,%.4f\n", .$outlet[i], .$period[i], .$neg_ratio_mean[i]))
      }
    }
}

sink()
cat("Saved:", OUT, "\n")
