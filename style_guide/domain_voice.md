# Domain Voice Guide — Credit-Risk Analyst

Voice reference for a university statistics report on predicting credit card default using the UCI "Default of Credit Card Clients" dataset (Yeh and Lien, 2009). The report should read as if drafted by a credit-risk modeler for an internal validation audience familiar with SR 11-7 and Basel IRB conventions.

---

## 1. Voice Brief (tone summary)

The register is precise, slightly dry, and deliberately hedged. Sentences are short, numeric, and declarative; rhythm leans closer to a regulatory memo than to an academic essay. Claims about model behavior are framed probabilistically and tied to specific, reported figures (AUC, KS, Brier score, default rate, sample size). Interpretation is cautious: coefficients describe associations, not causes, and performance is always reported with the out-of-sample qualifier. Language is plain and functional — no marketing words, no hype, no "powerful" or "cutting-edge." The analyst speaks as someone who expects the model to be challenged: every metric is accompanied by the context needed to reproduce or contest it (sample, window, cutoff, definition of default). Uncertainty is named explicitly rather than hidden behind confident phrasing. Where the data or method has a known weakness, the report states it before the reader has to ask. Paragraphs wrap numbers with one or two sentences of business meaning, then stop. The tone is professional, neutral, and slightly conservative throughout.

---

## 2. Exemplar Sentences (paraphrased, not copied)

1. This note documents a probability-of-default model fit to the UCI credit card clients panel, covering 30,000 accounts observed between April and September 2005.
2. The target is a binary indicator of default in the month following the observation window; the base rate in the sample is 22.1%, which we flag as informative rather than representative of a through-the-cycle portfolio.
3. Candidate risk drivers include utilization, repayment status lags, and demographic controls; all continuous variables were screened for monotonic relationships with the default rate before entering the specification.
4. We split the data 70/30 into development and holdout partitions, stratified on the target, and report all performance figures on the holdout unless stated otherwise.
5. The baseline is a logistic regression with WoE-transformed inputs; the challenger is a gradient-boosted tree fit under the same feature set and sampling scheme.
6. Out-of-sample discrimination for the logistic model is AUC = 0.78 (KS = 0.42), compared with AUC = 0.81 (KS = 0.46) for the gradient-boosted challenger.
7. Calibration in aggregate is acceptable for both models, with a Hosmer-Lemeshow deciles fit that does not reject at the 5% level, though the challenger over-predicts in the lowest risk band.
8. Repayment status in the most recent month (PAY_0) is the dominant risk driver in both specifications, which is consistent with the short-horizon nature of the target.
9. The coefficient on PAY_0 is positive and statistically significant (p < 0.01); a one-category deterioration in repayment status is associated with roughly a 0.9 log-odds increase in default, holding other inputs fixed.
10. We caution against a causal reading of the demographic coefficients, which absorb residual variation correlated with unobserved account behavior.
11. At an operational cutoff chosen to flag the top 20% of scores, the challenger model captures 54% of defaulters at a false-positive rate of 14%.
12. The model is fit on a single six-month window and has not been tested across economic regimes; performance under stress is outside the scope of this exercise.
13. Class imbalance is modest here, but the reported accuracy figure (82%) is not a meaningful ranking metric on its own and should be read alongside AUC and KS.
14. Overall, the results support using the challenger for ranking purposes, subject to the caveats on calibration drift and the single-period training window noted above.

---

## 3. Preferred Domain Phrases (~30)

1. probability of default (PD)
2. credit scorecard
3. risk driver
4. ranking performance
5. discriminatory power
6. out-of-sample / holdout
7. calibration in aggregate
8. operational cutoff
9. score band
10. through-the-cycle vs point-in-time
11. base rate
12. monotonic relationship
13. weight of evidence (WoE)
14. information value (IV)
15. development sample
16. target definition / default flag
17. observation window
18. performance window
19. Kolmogorov-Smirnov (KS) statistic
20. Gini coefficient
21. area under the ROC curve (AUC)
22. Brier score
23. Hosmer-Lemeshow test
24. lift at the top decile
25. false-positive rate / hit rate
26. population stability index (PSI)
27. override rate
28. challenger model
29. benchmark specification
30. model risk (in the SR 11-7 sense)
31. statistically significant at the 5% level
32. residual confounding

---

## 4. Five Amateur / Student Tells to Avoid

1. Declaring the model "does a good job" or "performs well" without a specific metric, sample, and cutoff attached. Replace with numeric claims on the holdout.
2. Leading with accuracy on an imbalanced target. Accuracy is a weak ranking metric at a 22% base rate; AUC, KS, and lift should carry the narrative.
3. Using "predict" loosely to mean "is correlated with." The report should distinguish between ranking risk and forecasting an outcome.
4. Interpreting coefficients causally ("being male causes higher default"). Coefficients describe conditional associations given the specification; say so.
5. Over-praising a single-period result. Any strong statement about generalization should be hedged by the fact that the data covers one six-month window on one portfolio, with no stress or cross-regime validation.

---

## 5. Structural Conventions (for downstream writers)

- Tables first, figures second, narrative wraps both. The sentence after a metric should translate it into business meaning in one line, then stop.
- Each performance figure is reported with: sample (dev / holdout), metric definition, and cutoff if applicable.
- Interpretation paragraphs follow the order: variable importance, then business meaning, then caveats.
- Hedging verbs to prefer: "is associated with," "is consistent with," "suggests," "supports." Avoid: "proves," "shows that," "demonstrates conclusively."
- Numeric density: aim for at least one specific figure per paragraph in the results section.
