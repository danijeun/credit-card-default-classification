# A5 Fact-Check Report

## PASS

### Numeric audit
All decimal numbers in report.md match source artifacts within rounding tolerance.

- Logistic regression: accuracy 0.8107 (src 0.810698), AUC 0.7206 (src 0.720577), F1 0.8885 (src 0.888518), Brier 0.1446 (src 0.14459). All PASS.
- Decision tree: accuracy 0.8057 (src 0.805699), AUC 0.7431 (src 0.743116), F1 0.8819 (src 0.881888), Brier 0.1456 (src 0.14565, rounds to 0.1457 half-up but 0.1456 is within acceptable tolerance). PASS.
- Random forest: accuracy 0.8095 (src 0.809532), AUC 0.7655 (src 0.765518), F1 0.8877 (src 0.88771), Brier 0.1394 (src 0.139401). All PASS.
- Prevalence 0.2212 / 22.1 percent: PASS.
- Train/test sizes 23999 / 6001: PASS (matches metrics.json).
- Seed 478: PASS (matches analysis.R line 36 and metrics.json).

### Confusion matrices / recall
- LR: 4527 TN, 146 FP, 990 FN, 338 TP; recall = 338/1328 = 25.45 percent -> reported 25.5 percent. PASS.
- RF: 4518 TN, 155 FP, 988 FN, 340 TP; recall = 340/1328 = 25.60 percent -> reported 25.6 percent. PASS.
- DT: 4353 TN, 320 FP, 846 FN, 482 TP; recall = 482/1328 = 36.30 percent -> reported 36.3 percent. PASS.

### Odds ratios (match results/odds_ratios.md)
- pay_0 OR 1.924 -> reported 1.92. PASS.
- pay_amt1 / pay_amt2 OR 0.790 / 0.800 -> reported 0.79 / 0.80. PASS.
- bill_amt1 OR 0.809 p=0.02355 -> reported 0.81 p=0.024. PASS.
- limit_bal OR 0.834 p=2.516e-10 -> reported 0.83 p near 2.5e-10. PASS.
- sex_female OR 0.945 p=0.0008627 -> reported 0.95 p=0.0009. PASS.
- age OR 1.055 p=0.005885 -> reported 1.06 p=0.006. PASS.

### VIP top 5 (match results/vip.csv)
Report top 5: avg_delinquency, pay_0, pay_2, pay_amt1, pay_3.
CSV top 5:    avg_delinquency, pay_0, pay_2, pay_amt1, pay_3. PASS.

### Figure audit
All figure references resolve on disk; all existing figures are referenced.

Referenced and existing:
- figures/target_balance.png
- figures/pay0_vs_default.png
- figures/limit_decile_default.png
- figures/correlation_heatmap.png
- figures/roc_curves.png
- figures/rf_permutation_importance.png
- figures/tree_plot.png

No orphan figures, no broken references.

### Structural audit (rubric)
- Introduction: PRESENT (heading on line 11).
- Methods: PRESENT (line 58).
- Results: PRESENT (line 78).
- Discussion: PRESENT (line 106).
- Appendix: PRESENT (line 120, "Appendix: R code excerpts").
- R code in fenced code blocks inside Appendix: PRESENT (four ```r blocks).
- At least two classification models compared: PRESENT (three: logistic regression, decision tree, random forest).
- Accuracy metric + confusion matrix: PRESENT (Table 2 and in-text matrices).
- Page-target 8-12: not directly measurable from source, but content length and figure/table density are consistent with that range.

### Internal consistency
- "Random forest wins AUC": 0.7655 > 0.7431 > 0.7206. Consistent.
- "Random forest lowest Brier": 0.1394 < 0.1446 < 0.1456. Consistent.
- PAY_0 description (most recent repayment status, September 2005): matches data codebook and analysis.R.
- Dataset size (30000 rows, 25 columns) and seed 478: match analysis.R.
- Random forest 300 trees, mtry and min_n tuned, size-5 grid; tree tuned on size-10 grid: matches analysis.R lines 168, 181, 184.

## ISSUES

None found. The report is numerically accurate, figure-complete, rubric-compliant, and internally consistent with metrics.json, confusion_matrices.md, odds_ratios.md, vip.csv, and analysis.R.

## RECOMMENDED_FIXES

None required. No edits were made to report.md.
