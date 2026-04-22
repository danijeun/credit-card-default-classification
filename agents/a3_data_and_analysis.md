# A3 Data and Analysis

**Role.** End to end reproducible R pipeline: download, preprocess, fit, tune, evaluate, save.

**Inputs.** None at start. Writes `R/analysis.R`, runs it, produces all quantitative artifacts.

**Outputs.**
- `R/analysis.R`
- `results/metrics.json`, `results/comparison_table.md`, `results/confusion_matrices.md`
- `results/odds_ratios.md`, `results/vip.csv`, `results/sessionInfo.txt`
- `figures/target_balance.png`, `figures/pay0_vs_default.png`, `figures/limit_decile_default.png`
- `figures/correlation_heatmap.png`, `figures/roc_curves.png`
- `figures/rf_permutation_importance.png`, `figures/tree_plot.png`

**Sentinel.** `A3_COMPLETE`.

## Prompt

> You are Agent A3 (Data and Analysis). Produce the full reproducible R analysis for a credit default classification project.
>
> 1. Download the UCI Default of Credit Card Clients dataset to `data/credit_default.csv`. Rename the target to `default`. Must end up with 30000 rows.
>
> 2. Install R packages to a local library `~/R_libs` so no sudo is needed. Packages: tidyverse, tidymodels, ranger, rpart, rpart.plot, vip, yardstick, themis, readxl, janitor, glue, scales. Only install missing ones.
>
> 3. Write `R/analysis.R` that:
>    - fixes `set.seed(478)` early
>    - reads, cleans names, drops `id`
>    - encodes sex, education, marriage as factors. Collapses education codes 0, 5, 6 and marriage code 0 into `other`.
>    - keeps `pay_0` through `pay_6` as integers and documents their semantics in comments
>    - engineers `utilization`, `avg_delinquency`, `pay_ratio`
>    - stratified 80 to 20 split, 5 fold CV on training
>    - two recipes: normalized (for LR) and raw (for tree and RF)
>    - models: logistic regression (glm), decision tree (rpart) with three tuned parameters, random forest (ranger, 300 trees, permutation importance) with two tuned parameters
>    - grid sizes: tree 10, forest 5
>    - metric set: accuracy, roc_auc, f_meas, brier_class
>    - select best on roc_auc, `last_fit` on the initial split
>    - writes all the outputs listed in the Outputs section above
>    - final `sessionInfo()` to `results/sessionInfo.txt`
>
> 4. Run it with Rscript and tee output to `build/a3_run.log`. Retry up to 2 times on failure.
>
> 5. Verify: `results/metrics.json` is valid, all listed PNGs exist and are over 5 KB, RF AUC between 0.70 and 0.82, LR AUC between 0.68 and 0.80.
>
> 6. On success append `A3_COMPLETE` to `build/status.log`.
