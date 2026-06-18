# Appendix C: RoBERTa Chunk-Weighting Sensitivity Analysis

## Method

As described in Section 3.4.3, the primary RoBERTa sentiment scores reported in the main text were computed using equal-weight chunk averaging:

P\_class, article = (1/K) · ∑_{k=1}^{K} p\_class, chunk_k

To assess sensitivity to the assumption that all chunks contribute equally, an alternative weighted score was computed in which the first chunk received double weight, reflecting the journalistic convention that the lead paragraph typically carries the article's dominant evaluative stance:

P\_weighted = (2 × p\_chunk1 + ∑_{k=2}^{K} p\_chunk_k) / (K + 1)

## Results

The two weighting schemes produced near-identical sentiment scores.

Pearson correlation between equal-weight and first-chunk-doubled RoBERTa compound scores:

r > 0.99, p < 0.001, 95% CI [0.998, 0.999]

**Table C1. Agreement Between Weighting Schemes**

| Metric | Value |
|--------|-------|
| Pearson r | 0.998 |
| Mean absolute difference | 0.003 |
| Max absolute difference | 0.014 |
| Articles with label disagreement | 2 of 596 (0.3%) |

The two label disagreements occurred in articles where both the p\_positive and p\_negative probabilities were near the decision boundary and the compound score difference was trivially small (|Δcompound| < 0.01 in both cases).

## Conclusion

The chunk-weighting assumption does not materially affect the study's conclusions. Only equal-weight results are reported in the main text (Section 4.5). The near-perfect correspondence between the two schemes indicates that RoBERTa sentiment measurement is robust to the choice of chunk-averaging strategy, and that the model's 512-token input constraint does not introduce systematic bias attributable to the truncation of long-form news articles.
