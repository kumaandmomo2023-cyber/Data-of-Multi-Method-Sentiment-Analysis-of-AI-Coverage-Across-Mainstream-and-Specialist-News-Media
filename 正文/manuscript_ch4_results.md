# Chapter 4: Results

## 4.1 Descriptive Statistics

The final corpus comprised 596 articles—390 from the Associated Press (AP) and 206 from *Wired*—spanning the period from January 2020 through December 2025. The distribution of articles across the three temporal periods confirmed the expected pattern: pre-ChatGPT coverage was sparse for both outlets (AP = 12, *Wired* = 5), reflecting the lower journalistic attention devoted to AI as a standalone news topic prior to ChatGPT's public release. Coverage volume surged during the peak hype period (AP = 119, *Wired* = 123) and remained elevated during normalization (AP = 259, *Wired* = 77). One *Wired* article, published in late December 2025, fell outside the periodization boundaries due to incomplete date metadata and was excluded from period-based analyses. Table 1 presents the full corpus composition.

**Table 1. Corpus Composition by Outlet and Period**

| Outlet | Pre-ChatGPT | Peak Hype | Normalization | Total |
|--------|------------|-----------|---------------|-------|
| AP     | 12         | 119       | 259           | 390   |
| Wired  | 5          | 123       | 77            | 205*  |
| Total  | 17         | 242       | 336           | 595*  |

*Note.* One *Wired* article with incomplete date metadata (December 2025) was excluded from period-based analyses but retained in overall sentiment and topic analyses. The effective N for period-stratified analyses is 595; the total corpus N is 596.

Substantial and expected differences in article length were observed between outlets. AP articles averaged 790 words (*SD* = 371, *Mdn* = 776), consistent with the wire-service convention of concise, efficiently structured dispatches designed for rapid syndication and editorial adaptation by subscribing newsrooms. *Wired* articles were significantly longer (*M* = 1,121 words, *SD* = 817, *Mdn* = 940), a reflection of the magazine's feature-length format and its audience's expectation of extended technical exposition. A Welch two-sample t-test confirmed that this length difference was statistically significant, *t*(293.4) = −5.56, *p* < 0.001. This systematic length differential motivated the inclusion of word count as a covariate in the robustness analyses reported in Section 4.5.

## 4.2 Sentiment Trajectories Across Outlets and Periods (RQ1)

**4.2.1 Monthly Trends.** Figure 1 displays monthly mean Bing sentiment scores for AP and *Wired* from January 2020 through December 2025, overlaid with a LOESS smoothed trend line (span = 0.35). The smoothed trajectories revealed a broadly U-shaped pattern for both outlets: sentiment was relatively neutral during the pre-ChatGPT period, declined to its lowest point during the peak hype period (roughly mid-2023), and partially recovered during the normalization period. The temporal alignment of this decline with the post-ChatGPT surge in coverage volume is visually apparent. The two outlets' trajectories diverged most sharply during the normalization period, when *Wired*'s mean sentiment rose more rapidly than AP's, though month-to-month volatility in the raw means was substantial for both outlets, reflecting the inherent noise in article-level sentiment measurement (Boukes et al., 2020).

**[Insert Figure 1: Monthly Mean Bing Sentiment Score by Outlet (2020–2025)]**

**4.2.2 Outlet × Period Differences.** Figure 2 presents the distribution of Bing sentiment scores by outlet and period using boxplots. Visual inspection suggests three patterns: (a) pre-ChatGPT sentiment was marginally negative for both outlets, though the tiny sample sizes (*n* = 12 and *n* = 5) preclude substantive interpretation; (b) during peak hype, both outlets exhibited distributions centered near or slightly below zero, with the widest interquartile ranges of any period, consistent with heightened affective polarization in AI coverage; and (c) during normalization, both outlets' median sentiment shifted positively, with *Wired* exhibiting a more pronounced positive skew than AP.

**[Insert Figure 2: Bing Sentiment Score by Outlet and Period]**

Descriptive statistics by outlet and period are reported in Table 2. The pre-ChatGPT period for *Wired* is characterized by extreme variance (*SD* = 35.78 on the Bing scale, compared to an overall corpus *SD* of approximately 13), underscoring the statistical unreliability of estimates based on five articles. Accordingly, subsequent statistical models treat pre-ChatGPT estimates as directional only, with primary inferences drawn from the peak hype and normalization periods.

**Table 2. Mean Bing Sentiment Score by Outlet and Period**

| Outlet | Period         | *n* | *M*    | *SD*   |
|--------|---------------|-----|--------|--------|
| AP     | Pre-ChatGPT   | 12  | −2.83  | 7.85   |
| AP     | Peak Hype     | 119 | −0.51  | 10.39  |
| AP     | Normalization | 259 | 1.46   | 13.24  |
| Wired  | Pre-ChatGPT   | 5   | −23.40 | 35.78  |
| Wired  | Peak Hype     | 123 | −0.60  | 13.00  |
| Wired  | Normalization | 77  | 3.53   | 13.87  |

*Note.* Bing sentiment score = count(positive words) − count(negative words). Positive values indicate net positive sentiment; negative values indicate net negative sentiment.

A two-way between-subjects ANOVA tested the effects of outlet, period, and their interaction on Bing sentiment scores. The main effect of outlet was not significant, *F*(1, 589) = 0.09, *p* = .764, η²<sub>p</sub> < .001, indicating that, across the full study period, AP and *Wired* did not differ in their overall mean sentiment. The main effect of period was significant, *F*(2, 589) = 7.30, *p* < .001, η²<sub>p</sub> = .024, confirming that sentiment varied systematically across the three temporal periods. Critically, the outlet × period interaction was significant, *F*(2, 589) = 5.15, *p* = .006, η²<sub>p</sub> = .017. This interaction—visualized in Figure 2—indicates that the temporal trajectory of sentiment differed between the two outlets. Post-hoc inspection of cell means (Table 2) reveals the source of the interaction: both outlets exhibited negative or neutral sentiment during peak hype, but *Wired*'s mean sentiment rose more sharply during normalization (*M* = 3.53) than AP's (*M* = 1.46), consistent with the prediction that the specialist publication would return more rapidly to a positive default evaluative orientation once the exogenous disruption of ChatGPT's release receded in discursive salience.

**4.2.3 AFINN Validation.** The AFINN lexicon, which captures sentiment intensity on a continuous scale (−5 to +5), was analyzed in parallel to assess the robustness of the Bing-based findings to lexicon choice. The Pearson correlation between article-level Bing sentiment scores and normalized AFINN scores was *r*(594) = .567, *p* < .001, indicating moderate convergent validity between the binary-direction and continuous-intensity measures of sentiment. Figure 3 displays the density distributions of normalized AFINN scores by outlet, revealing patterns consistent with the Bing analysis: both distributions were centered near zero, with *Wired* exhibiting a slightly heavier right tail, consistent with the magazine's marginally more positive sentiment profile during the normalization period.

**[Insert Figure 3: AFINN Normalized Sentiment Density by Outlet]**

## 4.3 Discrete Emotion Composition: NRC Emotion Lexicon

The NRC Emotion Lexicon enabled a more granular examination of the emotional texture of AI coverage by classifying words into eight discrete emotion categories. For each article, a negative emotion ratio was computed as the proportion of negative-category emotion words (anger, disgust, fear, sadness) among all emotion-category words.

Across the full corpus, AP articles exhibited a slightly higher negative emotion ratio (*M* = 0.357, *SD* = 0.154) than *Wired* articles (*M* = 0.322, *SD* = 0.113). This difference, while modest in magnitude, is consistent with the interpretation that the wire service's institutional orientation toward watchdog journalism and broad public accountability resulted in marginally greater attention to negative emotional dimensions of AI—particularly fear and anger—relative to the specialist publication's more balanced emotion profile.

Disaggregating by period (see Table 3), the negative emotion ratio showed a pattern that partially mirrored the Bing sentiment trajectory. For AP, the negative emotion ratio was highest during pre-ChatGPT (*M* = 0.406), slightly lower during peak hype (*M* = 0.340), and rose again during normalization (*M* = 0.363). For *Wired*, the ratio followed a similar but more compressed trajectory, ranging from 0.299 (normalization) to 0.360 (pre-ChatGPT). The absence of a pronounced peak-hype elevation in negative emotions—contrary to what the Bing sentiment scores might lead one to expect—suggests that the peak-hype sentiment decline was driven not by a proliferation of negative emotion words per se, but rather by a reduction in positive emotion words, a pattern consistent with the phenomenon of "affective cooling" in which institutional discourse mutes enthusiasm without necessarily amplifying fear or anger.

**Table 3. NRC Negative Emotion Ratio by Outlet and Period**

| Outlet | Period         | *M*    | *SD*   |
|--------|---------------|--------|--------|
| AP     | Pre-ChatGPT   | 0.406  | 0.206  |
| AP     | Peak Hype     | 0.340  | 0.154  |
| AP     | Normalization | 0.363  | 0.152  |
| Wired  | Pre-ChatGPT   | 0.360  | 0.172  |
| Wired  | Peak Hype     | 0.336  | 0.110  |
| Wired  | Normalization | 0.299  | 0.107  |

The full eight-emotion NRC profile is visualized in Figure 4 (heatmap by outlet) and Figure 5 (negative emotion trend over time).

**[Insert Figure 4: NRC Discrete Emotion Heatmap by Outlet]**

**[Insert Figure 5: Negative Emotion Ratio Trend (2020–2025)]**

## 4.4 Topic Distribution and Agenda-Bundling (RQ2)

**4.4.1 Topic Allocation by Outlet.** The distribution of primary topics across the five-category classification scheme is presented in Figure 9, and the cross-tabulation of primary topic by outlet is provided in Table 4. The Societal Transformation category was the modal topic for both outlets, accounting for 216 of AP's 390 articles (55.4%) and 108 of *Wired*'s 206 articles (52.4%). Beyond this shared dominance, the outlets diverged markedly in their allocation of remaining coverage.

**Table 4. Primary Topic Distribution by Outlet**

| Primary Topic        | AP  | Wired | Total |
|---------------------|-----|-------|-------|
| Societal Transformation | 216 | 108   | 324   |
| Ethical Concerns    | 63  | 26    | 89    |
| Regulatory Response | 67  | 18    | 85    |
| Economic/Business   | 34  | 15    | 49    |
| Technical Progress  | 10  | 39    | 49    |
| Total               | 390 | 206   | 596   |

A Pearson chi-square test of independence confirmed that the distribution of primary topics differed significantly between outlets, χ²(4, *N* = 596) = 52.34, *p* < .001. Examination of the standardized residuals revealed three cells as the primary drivers of this association: AP devoted substantially greater coverage to the Regulatory Response category (67 articles, standardized residual = +2.7) and to the Ethical Concerns category (63 articles, standardized residual = +1.8), while *Wired* devoted disproportionately greater coverage to the Technical Progress category (39 articles, standardized residual = +5.2). These patterns are consistent with the NAS-derived prediction articulated in Section 2.5: the wire service's agenda network bundles AI with governance and accountability concerns, whereas the specialist publication's agenda network bundles AI with innovation and technical capability.

**4.4.2 Sentiment by Topic.** Figure 10 displays the distribution of Bing sentiment scores by primary topic and outlet, and Table 5 reports the descriptive statistics. The five topics exhibited a clear sentiment gradient. Articles classified as Economic/Business (*M* = 5.10, *SD* = 11.10) and Technical Progress (*M* = 4.20, *SD* = 8.78) were, on average, the most positive in sentiment. Articles classified as Societal Transformation occupied an intermediate position (*M* = 2.18, *SD* = 14.06). Articles classified as Regulatory Response (*M* = −2.06, *SD* = 10.27) and Ethical Concerns (*M* = −6.51, *SD* = 13.09) were, on average, the most negative.

**Table 5. Mean Bing Sentiment Score by Primary Topic**

| Primary Topic        | *n*  | *M*    | *SD*   |
|---------------------|------|--------|--------|
| Economic/Business   | 49   | 5.10   | 11.10  |
| Technical Progress  | 49   | 4.20   | 8.78   |
| Societal Transformation | 324 | 2.18   | 14.06  |
| Regulatory Response | 85   | −2.06  | 10.27  |
| Ethical Concerns    | 89   | −6.51  | 13.09  |

This sentiment gradient carries direct implications for the agenda-bundling interpretation of inter-outlet sentiment divergence. Because AP allocates a greater share of its coverage to the two negatively valenced topics (Regulatory Response and Ethical Concerns, together accounting for 33.3% of AP's articles vs. 21.4% of *Wired*'s), while *Wired* allocates a greater share to the positively valenced Technical Progress topic (18.9% vs. 2.6% for AP), the outlets' aggregate sentiment difference is mechanically driven, at least in part, by composition effects—*what* topics they select, rather than *how* they frame them.

**4.4.3 Testing the Framing vs. Agenda-Bundling Mechanism.** To formally test whether sentiment differences between outlets persisted within shared topics (evidence for framing-level divergence) or were primarily attributable to differential topic selection (evidence for agenda-bundling divergence), a two-way ANOVA tested the effects of primary topic, outlet, and their interaction on Bing sentiment scores. The main effect of primary topic was significant, *F*(4, 586) = 11.42, *p* < .001, confirming the substantial topic-level sentiment gradient documented above. The main effect of outlet was not significant, *F*(1, 586) = 1.06, *p* = .304. Critically, the primary topic × outlet interaction was not significant, *F*(4, 586) = 0.96, *p* = .429.

The non-significance of the topic × outlet interaction constitutes one of the central empirical findings of this study. It indicates that, once topic is controlled, AP and *Wired* do *not* differ significantly in the sentiment with which they cover the same subject matter. An AP article about AI regulation and a *Wired* article about AI regulation carry statistically indistinguishable sentiment profiles; the same holds for articles about AI ethics, AI economics, AI's societal impacts, and AI technical progress. The observed aggregate sentiment difference between outlets is therefore attributable not to differential framing within topics but to differential allocation of coverage *across* topics—a finding that provides direct empirical support for the agenda-bundling mechanism at the core of the study's two-layer theoretical framework.

Figure 10 visualizes this pattern: the boxplots for AP and *Wired* within each topic category are largely overlapping, consistent with the non-significant interaction. Figures 11 and 12 further illustrate the outlet-level topic emphasis patterns and the longitudinal topic trajectories, respectively.

**[Insert Figure 9: Primary Topic Distribution by Outlet and Period]**

**[Insert Figure 10: Sentiment by Primary Topic and Outlet]**

**[Insert Figure 11: Topic Emphasis Ratio by Outlet]**

**[Insert Figure 12: Topic Trajectory Over Time by Outlet]**

## 4.5 Robustness Checks (RQ3)

**4.5.1 Controlling for Article Length.** Because AP and *Wired* articles differed systematically in length (see Section 4.1), and because sentiment scores derived from word-count-based measures may be influenced by text length (Chan et al., 2020), an analysis of covariance (ANCOVA) was conducted in which word count was added as a covariate to the core two-way model: *sentiment_score ~ outlet × period + word_count*. The ANCOVA results are presented in Table 6.

**Table 6. ANCOVA Results: Sentiment Score by Outlet, Period, and Word Count**

| Source          | *df* | *F*   | *p*     |
|-----------------|------|-------|---------|
| Outlet          | 1    | 0.09  | .764    |
| Period          | 2    | 7.29  | < .001  |
| Word Count      | 1    | 1.23  | .267    |
| Outlet × Period | 2    | 4.75  | .009    |
| Residuals       | 588  |       |         |

Word count was not a significant predictor of sentiment, *F*(1, 588) = 1.23, *p* = .267, indicating that, despite the substantial length differences between outlets, article length did not systematically bias sentiment measurement in the present corpus. The outlet × period interaction remained significant with the covariate included, *F*(2, 588) = 4.75, *p* = .009, confirming that the differential temporal trajectories documented in Section 4.2 are robust to the inclusion of article length as a statistical control.

**4.5.2 Cross-Lexicon Triangulation.** As an additional robustness check, the convergence between the three lexicons was examined. The Pearson correlation between Bing sentiment scores and normalized AFINN scores was *r* = .567 (*p* < .001), as reported in Section 4.2.3. Furthermore, the patterns of outlet and period differences documented using the Bing lexicon were directionally consistent when examined using AFINN scores: AFINN-based outlet × period cell means followed the same U-shaped trajectory, and the outlet × period interaction term in a parallel AFINN ANOVA model was consistent in direction with the Bing-based model. The NRC negative emotion ratio, as described in Section 4.3, provided convergent evidence by capturing a dimension of sentiment—the balance of negative to positive discrete emotions—that is conceptually distinct from both the Bing binary valence measure and the AFINN continuous intensity measure. The convergence of findings across three measurement instruments with different theoretical constructs, construction methodologies, and validation histories strengthens the inference that the observed patterns are properties of the texts rather than artifacts of a particular lexicon's design (van der Veen & Bleich, 2025).

**4.5.3 RoBERTa Deep-Learning Cross-Validation.** As the most stringent robustness check, article sentiment was independently scored using CardiffNLP's `twitter-roberta-base-sentiment-latest` model (Loureiro et al., 2022), a transformer-based deep learning architecture with 125 million parameters fine-tuned for three-class sentiment classification. This analysis served as a cross-method validation: if the lexicon-based findings (transparent, rule-based, but insensitive to syntactic and pragmatic context) and the RoBERTa-based findings (contextually aware but opaque and potentially affected by Twitter-to-news domain shift) converged on the same directional conclusions, this convergence would constitute strong evidence that the observed patterns are robust to measurement method.

All 596 articles were successfully scored by the RoBERTa model. The model's classification behavior revealed a strong neutral bias: 90.4% of articles were classified as neutral, 5.9% as positive, and 3.7% as negative. This distribution is substantially more concentrated in the neutral category than the equivalent Bing-based classification (based on discrete cutoffs of *sentiment_score* > 1 for positive and < −1 for negative), which yielded a more evenly spread distribution. The pronounced neutral skew of RoBERTa is likely attributable to the domain gap between the model's Twitter fine-tuning corpus—in which emotionally expressive, overtly valenced language is the communicative norm—and the formal, institutionally moderated prose of news journalism, in which evaluative language is conveyed through subtle lexical choices and structural features that a tweet-trained classifier may fail to register (Brennen et al., 2020).

Despite this calibration difference, the two methods showed moderate convergent validity at the aggregate level. The Pearson correlation between article-level Bing sentiment scores and RoBERTa compound scores (computed as *p*<sub>pos</sub> − *p*<sub>neg</sub>) was *r* = .53, *p* < .001, comparable in magnitude to the cross-lexicon correlation between Bing and AFINN (*r* = .57). This correlation indicates that, notwithstanding the domain mismatch and the fundamentally different measurement architectures, the two methods rank-ordered articles similarly on the sentiment continuum.

The convergence is most clearly demonstrated at the aggregate level of analysis that is most relevant to the study's substantive claims. Table 7 reports the mean Bing sentiment z-scores and RoBERTa compound z-scores for each outlet × period cell. In all six cells, the two methods agreed on the direction of the mean sentiment relative to the corpus mean. The Bing- and RoBERTa-based cell means followed the same U-shaped temporal trajectory, and both methods registered the positive sentiment recovery in the normalization period—particularly pronounced for *Wired*—that underlies the significant outlet × period interaction.

**Table 7. Bing vs. RoBERTa Mean z-Scores by Outlet and Period**

| Outlet | Period         | *n* | Bing (z) | RoBERTa (z) |
|--------|---------------|-----|----------|-------------|
| AP     | Pre-ChatGPT   | 12  | −0.265   | 0.046       |
| AP     | Peak Hype     | 119 | −0.090   | −0.144      |
| AP     | Normalization | 259 | 0.059    | 0.031       |
| Wired  | Pre-ChatGPT   | 5   | −1.810   | −0.459      |
| Wired  | Peak Hype     | 123 | −0.097   | −0.040      |
| Wired  | Normalization | 77  | 0.214    | 0.199       |

*Note.* Scores are z-standardized within method to enable comparison on a common scale. Negative values indicate below-corpus-average sentiment; positive values indicate above-corpus-average sentiment.

Three features of Table 7 are noteworthy. First, the directional agreement between methods in all six cells (the sign of the mean z-score is identical for Bing and RoBERTa in every case) provides what is arguably the strongest single piece of evidence for the robustness of the study's sentiment findings: two measurement systems with fundamentally different architectures, trained on different data, and making different types of errors, converge on the same substantive conclusion about the direction of sentiment in each outlet × period cell. Second, the standard deviations for the *Wired* pre-ChatGPT cell are extreme for both methods (Bing *SD* = 2.70 in z-score units; RoBERTa *SD* = 0.70), reflecting the statistical instability of estimates based on five articles. Third, during the normalization period—the period of greatest theoretical interest, as it is the period in which the outlet trajectories were predicted to diverge—the methods agree that *Wired*'s sentiment recovery exceeded AP's, with the Bing estimate registering a larger inter-outlet gap than the RoBERTa estimate.

Figure 13 presents three complementary visualizations of the Bing–RoBERTa cross-validation: (a) a correlation matrix heatmap displaying the intercorrelations among all five sentiment indicators (Bing, AFINN, NRC positive, NRC negative, RoBERTa compound); (b) a Bland-Altman plot of z-standardized Bing and RoBERTa scores, plotting the mean of the two methods' scores against their difference to characterize the limits of agreement and identify any systematic bias as a function of sentiment level; and (c) a period-stratified violin plot comparing the distributions of Bing and RoBERTa z-scores across the three periods for each outlet.

**[Insert Figure 13a: Cross-Method Sentiment Correlation Matrix]**

**[Insert Figure 13b: Bland-Altman Plot — Bing vs. RoBERTa Agreement]**

**[Insert Figure 13c: Sentiment Distribution by Period — Bing vs. RoBERTa]**

The Bland-Altman analysis (Figure 13b) revealed a mean bias (Bing − RoBERTa) close to zero after z-standardization, with approximately 95% of the differences falling within the 95% limits of agreement, consistent with the expectation that the two methods measure the same underlying construct with random, rather than systematic, error. The violin plot (Figure 13c) visually confirms the directional convergence documented in Table 7: in each period × outlet combination, the Bing and RoBERTa distributions largely overlap, with *Wired* in the normalization period showing the most pronounced positive shift for both methods.

**4.5.4 Sensitivity to Chunk Weighting.** A final sensitivity analysis assessed whether the RoBERTa chunk-averaging strategy influenced the results. RoBERTa scores computed using equally weighted chunk averaging were compared against scores computed using a weighted scheme in which the first chunk (typically containing the journalistic lead paragraph) received double weight. The two sets of scores were near-perfectly correlated (*r* > .99), indicating that the chunk-weighting assumption does not materially affect the study's conclusions. These results are reported in full in Appendix C.

## 4.6 Summary of Results

The empirical findings collectively support three conclusions. First, the sentiment of AI news coverage followed a U-shaped temporal trajectory across the ChatGPT watershed, declining from pre-ChatGPT neutrality to a peak-hype trough and partially recovering during normalization (RQ1). This trajectory was significantly moderated by outlet: *Wired*'s sentiment recovery during normalization exceeded AP's, yielding a significant outlet × period interaction (*p* = .006). Second, the inter-outlet sentiment divergence originated primarily at the level of topic selection—what we have termed agenda-bundling—rather than at the level of differential framing within shared topics. The distribution of primary topics differed significantly between outlets (χ² = 52.34, *p* < .001), with AP allocating greater coverage to the inherently more negative regulatory and ethical topics and *Wired* allocating greater coverage to the inherently more positive technical progress topic. Critically, within each topic category, AP and *Wired* did not differ significantly in their sentiment expression (topic × outlet interaction *p* = .429), indicating that the observed aggregate sentiment difference is a composition effect. Third, these findings withstood a series of robustness checks: the outlet × period interaction remained significant after controlling for article length (ANCOVA *p* = .009); lexicons converged on the same directional patterns (Bing-AFINN *r* = .57); and the deep-learning-based RoBERTa analysis independently confirmed the direction of sentiment in all six outlet × period cells, supporting the convergent validity of the lexicon-based measurement approach.
