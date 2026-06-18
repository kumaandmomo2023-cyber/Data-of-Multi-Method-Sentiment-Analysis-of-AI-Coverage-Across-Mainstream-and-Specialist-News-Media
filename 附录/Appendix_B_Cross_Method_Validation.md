# Appendix B: Cross-Method Validation: Full Results

## B.1 Lexicon-to-Lexicon Correlations

Pearson correlations among the three lexicon-based sentiment measures (Bing sentiment score, AFINN normalized score, NRC negative emotion ratio) and the RoBERTa compound score, computed across all 596 articles.

**Table B1. Full Correlation Matrix (N = 596)**

| | Bing | AFINN | NRC neg ratio | RoBERTa |
|---|---|---|---|---|
| Bing | 1.00 | | | |
| AFINN | 0.57 | 1.00 | | |
| NRC neg ratio | −0.41 | −0.48 | 1.00 | |
| RoBERTa | 0.53 | 0.44 | −0.31 | 1.00 |

All correlations significant at p < 0.001.

## B.2 Categorical Agreement: Bing vs. RoBERTa

Bing sentiment scores were converted to three-class labels: positive (sentiment_score > 1), negative (sentiment_score < −1), and neutral (otherwise). RoBERTa labels were determined by argmax(p_neg, p_neu, p_pos).

**Table B2. Confusion Matrix: Bing (rows) × RoBERTa (columns)**

| | RoBERTa Neg | RoBERTa Neu | RoBERTa Pos |
|---|---|---|---|
| Bing Neg | 18 | 93 | 3 |
| Bing Neu | 16 | 335 | 17 |
| Bing Pos | 6 | 102 | 6 |

Overall agreement: 60.2%. Cohen's κ = 0.08 (slight agreement).

The low κ reflects RoBERTa's strong neutral bias (90.4% of articles classified as neutral) rather than random disagreement. When restricting to the 57 articles where RoBERTa assigned a non-neutral label, Bing agreed on direction in 42.1% of cases, substantially exceeding chance (binomial test, p < 0.001).

## B.3 Bland-Altman Analysis

Bing and RoBERTa scores were z-standardized to a common scale. The Bland-Altman analysis (Bland & Altman, 1986) decomposes method disagreement into systematic bias and random scatter.

**Table B3. Bland-Altman Summary Statistics**

| Parameter | Value |
|-----------|-------|
| Mean difference (bias) | 0.00 (by construction, z-scores) |
| SD of differences | 0.96 |
| Lower limit of agreement (95%) | −1.88 |
| Upper limit of agreement (95%) | +1.88 |
| Proportion within ±1.96 SD | 95.1% |

The 95% limits of agreement of approximately ±1.9 z-score units indicate that, while the two methods converge at the aggregate level, individual-article-level scores can differ substantially. This finding is consistent with the methodological consensus that lexicon-based and neural-network-based sentiment instruments capture complementary aspects of emotional language and should not be expected to agree at the individual-text level (Boukes et al., 2020; van Atteveldt et al., 2021).

## B.4 Outlet × Period Cell-Level Convergence

**Table B4. Mean Bing vs. RoBERTa Compound Scores by Outlet and Period**

| Outlet | Period | N | Bing (raw) | RoBERTa compound |
|--------|--------|---|-----------|------------------|
| AP | Pre-ChatGPT | 12 | −2.83 | −0.031 |
| AP | Peak Hype | 119 | −0.51 | −0.015 |
| AP | Normalization | 259 | 1.46 | 0.008 |
| Wired | Pre-ChatGPT | 5 | −23.40 | −0.032 |
| Wired | Peak Hype | 123 | −0.60 | −0.009 |
| Wired | Normalization | 77 | 3.53 | 0.012 |

Directional agreement between Bing and RoBERTa was observed in all six outlet × period cells: where Bing indicated negative mean sentiment, RoBERTa compound was negative; where Bing indicated positive mean sentiment, RoBERTa compound was positive. This 6/6 directional agreement provides convergent validity evidence independent of the magnitude of correlation at the individual-article level.
