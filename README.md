# Credit Card Default Classification

Predicting consumer credit card default with logistic regression, decision trees, and random forests on the UCI Taiwan 2005 dataset. Written in R with the tidymodels stack.

![R](https://img.shields.io/badge/R-4.4.3-276DC3?logo=r&logoColor=white)
![tidymodels](https://img.shields.io/badge/tidymodels-1.x-1A162D)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)
![Reproducible](https://img.shields.io/badge/reproducible-yes-brightgreen)

## TL;DR

| Model | Accuracy | ROC AUC | F1 | Brier |
|---|---|---|---|---|
| Logistic regression | 0.811 | 0.721 | 0.889 | 0.145 |
| Decision tree | 0.806 | 0.743 | 0.882 | 0.146 |
| **Random forest** | 0.810 | **0.766** | 0.888 | **0.139** |

Random forest wins on ranking quality (AUC) and probability quality (Brier). Accuracy alone is uninformative here because the positive class is only 22 percent of the sample, so the majority baseline already reaches about 0.78.

## Contents

1. [Project overview](#project-overview)
2. [Automation pipeline](#automation-pipeline)
3. [Dataset](#dataset)
4. [Methodology](#methodology)
5. [Results](#results)
6. [Repository structure](#repository-structure)
7. [Reproducing the analysis](#reproducing-the-analysis)
8. [Style guide](#style-guide)
9. [Limitations](#limitations)
10. [References](#references)
11. [License](#license)

## Project overview

This repository contains the full pipeline for a course project in NJIT Math 478, Statistical Learning in Practice. The research question is simple. Given six months of billing and repayment behavior on a credit card account, can we predict whether the cardholder will default in the following month, and which behavioral signals carry the most weight. The pipeline covers data ingestion, preprocessing, exploratory analysis, model fitting with 5 fold cross validation, held out evaluation, and a written report.

Three classifiers are compared on the same split and the same cross validation folds. Logistic regression serves as an interpretable baseline. A single decision tree provides a visual benchmark. A random forest gives a stronger nonlinear competitor while still exposing variable importance.

The deliverable is `report.pdf`, an 11 page report built from `report.md` with Pandoc and XeLaTeX.

This is not only a machine learning analysis. The report itself was produced by a coordinated pipeline of seven specialized agents, each with a single responsibility and a file based hand off. See the next section.

## Automation pipeline

The project was orchestrated through Claude Code as seven agents that communicate only through files in this repository. No agent both writes and checks. Every hand off is gated by a sentinel line in `workflow/status.log`.

```
 A1 Style Forensics ─┐
 A2 Domain Voice    ─┼─► A4 Drafter ─► A5 Fact Checker ─► A6 Style Auditor ─► A7 Build
 A3 Data & Analysis ─┘           (report.md)      (numeric + figure checks)    (3 clean passes)        (report.pdf)
```

| # | Agent | Responsibility | Output |
|---|---|---|---|
| A1 | Style Forensics | Mine current AI detection literature, produce a concrete style constraint file. | [`style_guide/ai_tells.md`](style_guide/ai_tells.md) |
| A2 | Domain Voice | Extract credit risk analyst voice from Basel, SR 11 7, FICO, and bank disclosures. | [`style_guide/domain_voice.md`](style_guide/domain_voice.md) |
| A3 | Data and Analysis | Fit logistic regression, decision tree, and random forest with 5 fold CV. Write all metrics, figures, and importances. | [`R/analysis.R`](R/analysis.R), [`results/`](results/), [`figures/`](figures/) |
| A4 | Drafter | Write `report.md` against A3 artifacts under the A1 and A2 constraints. | [`report.md`](report.md) |
| A5 | Fact Checker | Grep every decimal in the draft against `results/`. Verify every figure reference. Confirm rubric sections. | [`workflow/fact_check_report.md`](workflow/fact_check_report.md) |
| A6 | Style Auditor | Regex scan for banned vocabulary, punctuation, and rhythm flatness. Rewrite loop until three consecutive clean passes. | [`workflow/style_audit_report.md`](workflow/style_audit_report.md) |
| A7 | Build | Render with Pandoc and XeLaTeX. Verify the page count is inside the 8 to 12 rubric range. | `report.pdf` |

Design principles used throughout:

* Single responsibility per agent. No agent both writes and checks.
* Filesystem as bus. All coordination runs through files in this repo.
* Sentinel gated progression. Downstream agents block until the upstream sentinel lands in `workflow/status.log`.
* Idempotent artifacts. Every file regenerates from its owner under a fixed seed.
* Three pass rule for style. A single lucky scan does not close the loop.

A1, A2, and A3 ran in parallel since they share no inputs. A3 dominates wall clock time because of random forest tuning. A4 through A7 ran sequentially. Total wall clock from cold start to signed off PDF was roughly one hour.

The full architecture writeup, per agent prompts, and preserved quality gate reports live under [`agents/`](agents/README.md) and [`workflow/`](workflow/).

## Dataset

* **Source.** UCI Machine Learning Repository, dataset 350, *Default of Credit Card Clients*.
* **Reference.** Yeh, I. C., and Lien, C. H. (2009). The comparisons of data mining techniques for the predictive accuracy of probability of default of credit card clients. *Expert Systems with Applications*, 36(2), 2473 to 2480.
* **Observations.** 30,000 anonymized cardholders, Taiwan, April to September 2005.
* **Target.** Binary indicator of default in October 2005. Positive class prevalence: 22.12 percent.
* **Predictors.** 23 variables covering credit limit, demographics (sex, education, marital status, age), six months of repayment status, six months of bill amounts, and six months of payment amounts.

The dataset is not redistributed in this repository. The analysis script downloads it on first run.

## Methodology

Preprocessing is implemented as a `recipes` pipeline so every transformation is fit on the training folds only and leakage is avoided by construction.

* Drop the row identifier.
* Cast sex, education, and marriage as nominal factors. Collapse undocumented education codes 0, 5, and 6 and marriage code 0 into an `other` bucket.
* Preserve the `PAY_0` through `PAY_6` repayment status variables with their documented semantics (-2 no consumption, -1 paid duly, 0 revolving, 1 through 9 months delayed).
* Engineer utilization, average delinquency, and a capped payment ratio.
* Stratified 80 to 20 split. Five fold cross validation on the training set, stratified by the target.

Models and tuning:

| Model | Engine | Tuned parameters | Grid size |
|---|---|---|---|
| Logistic regression | `glm` | none (resampling only) | resamples only |
| Decision tree | `rpart` | `cost_complexity`, `tree_depth`, `min_n` | 10 |
| Random forest | `ranger` (300 trees, permutation importance) | `mtry`, `min_n` | 5 |

Selection metric: `roc_auc`. Reported metrics: `accuracy`, `roc_auc`, `f_meas`, `brier_class`. The final evaluation uses `last_fit` on the held out test split.

## Results

### Comparison table

| Model | Accuracy | ROC AUC | F1 | Brier |
|---|---|---|---|---|
| logistic_regression | 0.8107 | 0.7206 | 0.8885 | 0.1446 |
| decision_tree | 0.8057 | 0.7431 | 0.8819 | 0.1456 |
| random_forest | 0.8095 | 0.7655 | 0.8877 | 0.1394 |

### Selected figures

| | |
|---|---|
| ![Target balance](figures/target_balance.png) | ![Default rate by PAY_0](figures/pay0_vs_default.png) |
| ![ROC curves](figures/roc_curves.png) | ![RF permutation importance](figures/rf_permutation_importance.png) |

All seven figures are in `figures/`. The full narrative, odds ratios, and confusion matrices are in `report.pdf`.

### What the models agree on

The most recent repayment status `PAY_0` is the dominant signal in every specification. In the logistic model a one unit increase in `PAY_0` multiplies the odds of default by roughly 1.92. In the random forest, the engineered average delinquency variable edges `PAY_0` out by a small margin, since it smooths the signal across the six month window. Credit limit, the first month bill amount, and the first month payment amount round out the top predictors in both models.

## Repository structure

```
.
├── R/
│   └── analysis.R            # end to end reproducible pipeline
├── figures/                  # all plots (PNG)
├── results/                  # metrics.json, comparison_table.md,
│                             # confusion_matrices.md, odds_ratios.md,
│                             # vip.csv, sessionInfo.txt
├── style_guide/              # writing constraints used during drafting
│   ├── ai_tells.md
│   └── domain_voice.md
├── agents/                   # per agent roles and prompts (A1 through A7)
├── workflow/                 # preserved quality gate reports and status log
├── report.md                 # Pandoc source
├── report.pdf                # final 11 page report
├── README.md
├── LICENSE
└── .gitignore
```

## Reproducing the analysis

Requirements: R 4.4 or newer, Pandoc 3.x, and a TeX distribution that provides XeLaTeX. On Fedora:

```bash
sudo dnf install -y R pandoc texlive-xetex texlive-collection-fontsrecommended texlive-collection-latexextra
```

Clone the repository, then run the pipeline. R package installation is handled inside the script using a local library so no system R packages are touched.

```bash
git clone https://github.com/<you>/credit-card-default-classification.git
cd credit-card-default-classification
Rscript R/analysis.R
pandoc report.md -o report.pdf --pdf-engine=xelatex --number-sections --toc
```

The script is deterministic under `set.seed(478)`. Expect a runtime of roughly 15 to 25 minutes on a laptop, dominated by random forest tuning.

All figures, tables, and the metrics JSON are regenerated in place, so the report rebuilds faithfully from the artifacts on disk.

## Style guide

The report is intentionally written in the voice of a credit risk analyst: precise, hedged, numeric, and plain. Two documents under `style_guide/` capture the constraints used during drafting.

* `ai_tells.md` lists banned vocabulary, banned punctuation, and banned syntactic patterns that tend to flag text as machine generated. No em dashes, no curly quotes, no tricolons, no participial sentence openers, no marketing adjectives.
* `domain_voice.md` captures the tone conventions of professional model validation writing (Basel IRB, SR 11 7, FICO whitepapers, academic credit scoring literature).

These files are shipped because they are part of the reproducibility story. Anyone who wants to extend or rewrite the report has the same guardrails available.

## Limitations

* **Temporal scope.** The data are from Taiwan, April to September 2005. Default rates and behavioral patterns may differ in other markets and time periods. The 22 percent prevalence reported here is a property of this sample, not a through the cycle estimate.
* **Validation scheme.** The split is random rather than temporal. For deployment decisions, a time ordered split would be the stronger protocol.
* **Governance.** Sex, marital status, and age are included as predictors following the original dataset convention. In regulated lending contexts under frameworks such as ECOA in the United States, these variables would typically be excluded from a production scorecard. This project evaluates predictive performance rather than policy fitness.
* **Probability calibration.** Brier scores are reported. A full calibration curve is left as future work.

## References

1. Yeh, I. C., and Lien, C. H. (2009). The comparisons of data mining techniques for the predictive accuracy of probability of default of credit card clients. *Expert Systems with Applications*, 36(2), 2473 to 2480.
2. UCI Machine Learning Repository, dataset 350: Default of Credit Card Clients. https://archive.ics.uci.edu/dataset/350/default+of+credit+card+clients
3. Kuhn, M., and Silge, J. (2022). *Tidy Modeling with R*. O'Reilly. https://www.tmwr.org
4. Wright, M. N., and Ziegler, A. (2017). ranger: A fast implementation of random forests for high dimensional data in C++ and R. *Journal of Statistical Software*, 77(1).
5. Therneau, T., and Atkinson, B. rpart: Recursive partitioning and regression trees. R package.
6. Federal Reserve System (2011). Supervisory Guidance on Model Risk Management, SR 11 7.

## License

Code and prose in this repository are released under the MIT License. See [LICENSE](LICENSE). The UCI dataset is provided under its original terms by the UCI Machine Learning Repository and is not redistributed here.
