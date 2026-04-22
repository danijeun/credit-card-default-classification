---
title: "Predicting Credit Card Default with Logistic Regression, Decision Trees, and Random Forests"
author: "Daniel Jeun"
date: "April 2026"
geometry: "margin=1in"
fontsize: "11pt"
linkcolor: "blue"
numbersections: true
---

# Introduction

Credit card default is a short horizon event with an outsized cost to lenders. The question we address in this report is narrow and operational. Given a customer's billing and repayment behavior across a six month window, can a standard classifier rank accounts by probability of default in the following month, and which behavioral signals carry most of that ranking. The exercise is a classification problem on tabular data, and the value of asking it on this dataset is pedagogical. It lets us compare a transparent parametric model against two tree based alternatives on identical inputs, with identical resampling.

The data come from the UCI Machine Learning Repository, the "Default of Credit Card Clients" panel first published by Yeh and Lien (2009). The file covers 30,000 Taiwanese credit card accounts observed from April through September 2005. The target is a binary flag for default in October 2005. The base rate in the sample is 22.1 percent. That is high for a production portfolio. We treat the prevalence as a property of this sample rather than a through the cycle estimate, and we report classification accuracy only alongside ranking metrics that are less sensitive to the prior.

Three models are fit under a common tidymodels workflow: a logistic regression, a pruned classification tree (rpart), and a random forest (ranger). Hyperparameters are chosen by 5 fold cross validation on a stratified 80 percent development sample, and all performance numbers in the results section come from the remaining 20 percent test sample, touched only once. We report accuracy, ROC AUC, F1, and the Brier score. Selection among the challenger models is based on AUC because the prior is skewed and accuracy alone would flatter any trivial rule.

# Data

The dataset has 30,000 rows and 25 columns. Column `ID` is an account identifier and is dropped. The remaining 23 predictors split into three groups. Demographic fields are `SEX` (1 male, 2 female), `EDUCATION` (1 graduate school, 2 university, 3 high school, 4 other), `MARRIAGE` (1 married, 2 single, 3 other), and `AGE` in years. `LIMIT_BAL` is the granted credit line in New Taiwan dollars. The panel variables are `PAY_0, PAY_2, ..., PAY_6` (repayment status for September, August, through April 2005), `BILL_AMT1, ..., BILL_AMT6` (bill statement amount, same months), and `PAY_AMT1, ..., PAY_AMT6` (amount paid in the prior billing cycle).

Two quirks of the UCI file deserve mention. `EDUCATION` contains values 0, 5, and 6 that are not in the documented codebook; we collapse those into the "other" bucket. `MARRIAGE` contains a value of 0 that is similarly undocumented; it is also collapsed into "other". The repayment status variables use a nonstandard scale. Value minus two means no consumption that month, minus one means the bill was paid in full, zero means revolving credit was used but paid at least the minimum, and positive integers from 1 to 9 encode the number of months the payment is late. We keep the variables integer valued rather than factorizing them, on the view that the delay in months has an approximately monotonic relationship with default risk.

Three features are engineered before modeling. Utilization is `BILL_AMT1 / max(LIMIT_BAL, 1)`. Average delinquency is the row mean of the six PAY columns. Pay ratio is `PAY_AMT1 / max(BILL_AMT1, 1)`, capped at 5 to tame a long right tail. Missingness is not a concern here; the raw file has no explicit NA values after type coercion. Table 1 lists the variables entering the models.

| Group | Variable | Type | Notes |
|---|---|---|---|
| target | default | factor | yes / no, yes = 22.1% |
| demographic | sex, education, marriage | factor | collapsed codes as noted |
| demographic | age | integer | years |
| credit | limit_bal | numeric | NT dollars |
| repayment | pay_0, pay_2 to pay_6 | integer | months delayed; see text |
| billing | bill_amt1 to bill_amt6 | numeric | NT dollars |
| payment | pay_amt1 to pay_amt6 | numeric | NT dollars |
| engineered | utilization, avg_delinquency, pay_ratio | numeric | see text |

Table: Variables used in modeling.

# Exploratory Data Analysis

![Target balance. The positive class accounts for 22.1 percent of rows.](figures/target_balance.png){width=70%}

The target is imbalanced but not severely so. A naive rule that predicts "no" for every row already reaches 77.9 percent accuracy, which sets the floor we should beat on ranking rather than on headline accuracy.

![Default rate by PAY_0, the most recent repayment status.](figures/pay0_vs_default.png){width=70%}

The single strongest signal in the data is the most recent repayment status. For accounts coded minus two, minus one, or zero on `PAY_0`, the default rate sits in the 12 to 22 percent range. Once `PAY_0` reaches 2 the default rate jumps above 60 percent, and at `PAY_0` equal to 3 through 8 it stays between 50 and 80 percent. The jump is sharp and monotone. Any reasonable model should pick this up first.

![Default rate by LIMIT\_BAL decile.](figures/limit_decile_default.png){width=70%}

Credit line shows a softer, almost monotone gradient. The bottom decile defaults at roughly 36 percent; the top decile defaults at roughly 9 percent. The relationship is not strictly linear on the raw scale, which argues for keeping a tree based model in the bake off.

![Pearson correlations across the numeric features.](figures/correlation_heatmap.png){width=75%}

The six `BILL_AMT` variables are very highly correlated with each other, typically above 0.80. The six `PAY_AMT` variables are mildly correlated. The PAY status lags correlate moderately among themselves and only weakly with the bill and pay amount blocks. Logistic regression coefficients on the bill amount columns should be read with this collinearity in mind.

# Methods

## Preprocessing

The ID column is dropped. `SEX`, `EDUCATION`, and `MARRIAGE` are converted to factors with the collapsed "other" levels described above. Utilization, average delinquency, and pay ratio are computed on the full data before the split so the same definitions apply to train and test. The data are then split 80/20 with stratification on the target, seed 478, giving 23,999 training rows and 6,001 test rows. We resample the training set with 5 fold cross validation, again stratified.

Two recipes are defined. The logistic regression recipe applies `step_novel` and `step_unknown` to catch unseen factor levels at prediction time, `step_other` with a 2 percent threshold to pool rare factor levels, `step_dummy` for one hot encoding, `step_zv` to drop any constant column, and `step_normalize` to center and scale numeric predictors. The tree recipe uses the same steps without normalization, because rpart and ranger do not need scaled inputs.

## Models

The baseline is a logistic regression with a logit link, fit by maximum likelihood through `glm`. No regularization is imposed. This is our benchmark specification and the object from which we read odds ratios.

The first challenger is a single classification tree (rpart). We tune three hyperparameters on a size 10 space filling grid: cost complexity for post pruning, tree depth, and minimum node size. The tree is useful more for interpretation than raw performance; a single tree tends to underfit on noisy tabular data.

The second challenger is a random forest fit with ranger, 300 trees, permutation importance, and parallel threads. We tune `mtry` and `min_n` on a size 5 grid. The forest is the model we expect to rank best, at the cost of interpretability.

## Evaluation

The metric set is accuracy, ROC AUC, F1 (positive class is default), and the Brier score. Model selection among the tuned challengers uses ROC AUC, consistent with the imbalanced prior. After cross validation the best hyperparameters for the tree and the forest are plugged back into their workflows and each model is evaluated once on the test set via `last_fit`. All numbers in the next section are from that one shot holdout pass.

# Results

The three fitted models are compared in Table 2.

| Model | Accuracy | ROC AUC | F1 | Brier |
|---|---|---|---|---|
| logistic_regression | 0.8107 | 0.7206 | 0.8885 | 0.1446 |
| decision_tree | 0.8057 | 0.7431 | 0.8819 | 0.1456 |
| random_forest | 0.8095 | 0.7655 | 0.8877 | 0.1394 |

Table: Test set performance for all three models (n = 6,001).

Accuracy is near 0.81 for every model, which is expected. With a 22.1 percent positive rate, a classifier that always predicts "no" would score 0.779 on accuracy without discriminating between accounts at all. The ranking story is different. ROC AUC orders the models cleanly: random forest at 0.766, pruned tree at 0.743, logistic regression at 0.721. The forest also posts the lowest Brier score (0.139), indicating sharper probability calibration at a pointwise level. The tree beats the logistic regression on AUC but not on Brier, which is consistent with a tree that splits well on the dominant variable (`PAY_0`) but outputs probabilities that are piecewise constant and therefore under resolved.

![ROC curves on the test set. The random forest dominates across most of the operating range.](figures/roc_curves.png){width=75%}

Confusion matrices at the default 0.5 cutoff tell the same story from a different angle. For the logistic regression the test matrix is 4527 true negatives, 146 false positives, 990 false negatives, and 338 true positives, giving a recall on defaulters of 338 over 1328, or 25.5 percent. The random forest matrix is nearly identical: 4518 true negatives, 155 false positives, 988 false negatives, 340 true positives, for recall of 25.6 percent. The single tree is the outlier at this cutoff; it calls more positives and reaches 482 true positives against 846 false negatives, for recall of 36.3 percent, at the cost of 320 false positives. At a fixed 0.5 cutoff the tree is more aggressive; any operational use of the forest would want a cutoff chosen from the ROC curve rather than the default.

The logistic regression coefficients give a readable view of what the parametric model picked up. The five variables with the largest log odds in absolute value are worth a closer look. `PAY_0` is the dominant driver by a wide margin, with an odds ratio of 1.92 per one unit standardized increase (p below 1e minus 100). Holding other predictors fixed, a one standard deviation move toward more delinquency on `PAY_0` roughly doubles the odds of default. `PAY_AMT1` and `PAY_AMT2` enter with odds ratios below one (0.79 and 0.80), meaning larger recent payments reduce predicted default odds, which matches intuition. `BILL_AMT1` has an odds ratio of 0.81 at p = 0.024, but this estimate should be read alongside the high correlations across the bill amount block. `LIMIT_BAL` has an odds ratio of 0.83 at p near 2.5e minus 10; higher credit lines are associated with lower default odds after conditioning on utilization. Demographics matter much less. `SEX = female` carries an odds ratio of 0.95 (p = 0.0009) and `AGE` an odds ratio of 1.06 (p = 0.006). These are small effects, and we caution against a causal reading; both coefficients are likely absorbing residual variation in account behavior not captured by the rest of the specification.

![Random forest permutation importance.](figures/rf_permutation_importance.png){width=75%}

The random forest tells a consistent story about which variables do the ranking work. The top five permutation importances are `avg_delinquency`, `pay_0`, `pay_2`, `pay_amt1`, and `pay_3`. The engineered `avg_delinquency` feature slightly edges out `PAY_0` itself, which suggests that collapsing the six month delinquency history into a single mean gives the forest a cleaner signal than any individual lag. Demographic variables sit near the bottom of the importance ranking, with all four of `age`, `marriage_single`, `sex_female`, and the education indicators returning permutation importances below 0.001.

![Finalized decision tree. The first split is on `PAY_0`, at a threshold separating timely repayers from accounts two or more months late.](figures/tree_plot.png){width=80%}

The first split of the pruned tree is on `PAY_0`, which is the behavior we would want from a model on this data. The tree does not find much useful structure below the first two levels on the lower risk side, which explains why a single tree trails the forest by more than two AUC points.

# Discussion

All three models agree on the same headline finding. The most recent repayment status dominates the ranking. Engineered summaries of the repayment history help on top of the raw lags, and demographic variables contribute very little once behavior is conditioned on. The random forest wins on both AUC (0.766 vs 0.721 for logistic regression) and Brier (0.139 vs 0.145), which is the combination we would expect when the true decision surface has interactions that a main effects logistic regression cannot capture. The forest also wins the comparison against the single tree, which is the usual bias variance story.

Several limitations should be stated plainly. The data cover one six month window on one market in 2005; there is no test of stability across economic regimes, and the single period prevalence of 22.1 percent is not a through the cycle rate. The train and test split is random rather than temporal, so the AUC we report is likely optimistic relative to a forward looking deployment on the same portfolio. The repayment status variable is treated as numeric, which imposes a monotonicity assumption on the jump from "revolving" to "one month late" that the tree and forest relax but that the logistic regression does not. We also did not stress test the models under class rebalancing or a cost sensitive cutoff; those choices matter in production and would change the confusion matrix materially.

One governance note is worth making in this report. The specification includes `SEX`, `MARRIAGE`, and `AGE` as predictors. For a course exercise that is fine; for a real lending model in the United States it would not be. The Equal Credit Opportunity Act and parallel fair lending rules would require those variables to be excluded from an adverse action model, or at minimum isolated and tested for disparate impact. The small coefficients we see here are not a defense; in a lending context the disparate impact of a correlated predictor is what matters, not the size of the coefficient on the protected attribute itself. A governance review would likely drop these fields and re estimate.

Future work would focus on two items: temporal validation on a later window of the same portfolio, and calibration assessment using reliability diagrams and Hosmer Lemeshow style tests.

## Conclusion

The random forest is the best ranker on this test set (AUC 0.766, Brier 0.139), followed by the pruned tree and then the logistic regression. The practical meaning is straightforward. If the task is to sort accounts from lowest to highest probability of default in the next month, the forest produces the cleanest ranking. If the task is to explain which behaviors drive that ranking, the logistic regression and the tree agree that recent repayment status does almost all of the work, with credit line and recent payment amount a distant second.

# Appendix: R code excerpts

The full pipeline is in `R/analysis.R` in the project directory. The snippets below show the parts that matter for reproducibility.

Preprocessing recipe used by the logistic regression. The tree recipe is identical except without `step_normalize`:

```r
rec_norm <- recipe(default ~ ., data = train) |>
  step_novel(all_nominal_predictors()) |>
  step_unknown(all_nominal_predictors()) |>
  step_other(all_nominal_predictors(), threshold = 0.02) |>
  step_dummy(all_nominal_predictors()) |>
  step_zv(all_predictors()) |>
  step_normalize(all_numeric_predictors())
```

The three model specifications. Logistic regression has no tuned hyperparameters; the tree and the forest tune three and two respectively:

```r
lr_spec <- logistic_reg() |>
  set_engine("glm") |> set_mode("classification")

dt_spec <- decision_tree(cost_complexity = tune(),
                         tree_depth = tune(),
                         min_n = tune()) |>
  set_engine("rpart") |> set_mode("classification")

rf_spec <- rand_forest(mtry = tune(), min_n = tune(), trees = 300) |>
  set_engine("ranger", importance = "permutation") |>
  set_mode("classification")
```

The tuning call pattern. We fit the logistic regression by plain resampling and tune the two challengers with `tune_grid` on space filling grids of size 10 and 5:

```r
folds <- vfold_cv(train, v = 5, strata = default)
met   <- metric_set(accuracy, roc_auc, f_meas, brier_class)

lr_res <- fit_resamples(wf_lr, folds, metrics = met)
dt_res <- tune_grid(wf_dt, folds, grid = 10, metrics = met)
rf_res <- tune_grid(wf_rf, folds, grid = 5,  metrics = met)
```

Finalization and one shot test evaluation via `last_fit`. Best hyperparameters are selected on ROC AUC:

```r
best_dt <- select_best(dt_res, metric = "roc_auc")
best_rf <- select_best(rf_res, metric = "roc_auc")

lr_last <- last_fit(wf_lr,                             split, metrics = met)
dt_last <- last_fit(finalize_workflow(wf_dt, best_dt), split, metrics = met)
rf_last <- last_fit(finalize_workflow(wf_rf, best_rf), split, metrics = met)
```

Odds ratio extraction from the fitted logistic regression, with Wald intervals on the log odds scale exponentiated to the odds scale:

```r
lr_fit <- extract_fit_engine(lr_last)
co <- summary(lr_fit)$coefficients
z  <- qnorm(0.975)
or_df <- tibble(
  term    = rownames(co),
  or      = exp(co[, 1]),
  ci_low  = exp(co[, 1] - z * co[, 2]),
  ci_high = exp(co[, 1] + z * co[, 2]),
  p_value = co[, 4]
) |> filter(term != "(Intercept)") |>
     arrange(desc(abs(log(or))))
```

# References

1. Yeh, I. C., and Lien, C. H. (2009). The comparisons of data mining techniques for the predictive accuracy of probability of default of credit card clients. Expert Systems with Applications, 36(2), 2473 to 2480.
2. UCI Machine Learning Repository. Default of Credit Card Clients Data Set. Dataset id 350. https://archive.ics.uci.edu/dataset/350/default+of+credit+card+clients
3. Kuhn, M., and Wickham, H. (2020). tidymodels: a collection of packages for modeling and machine learning using tidyverse principles. https://www.tidymodels.org
4. Wright, M. N., and Ziegler, A. (2017). ranger: a fast implementation of random forests for high dimensional data in C++ and R. Journal of Statistical Software, 77(1), 1 to 17.
5. Therneau, T., and Atkinson, B. (2023). rpart: recursive partitioning and regression trees. R package version 4.1.
