# =====================================================================
# MATH 478 Project - Credit Default Classification
# Agent A3 (Data-and-Analysis) - Reproducible R pipeline
#
# Data provenance:
#   Source:   UCI Machine Learning Repository, dataset id 350
#             "Default of Credit Card Clients" (Yeh, I.C. 2016)
#   URL:      https://archive.ics.uci.edu/ml/machine-learning-databases/
#             00350/default%20of%20credit%20card%20clients.xls
#   Download: curl -sSL -> data/default.xls, then readxl::read_excel(skip=1)
#             converted to data/credit_default.csv
#   Shape:    30000 x 25 (including ID and target)
#   Target:   "default payment next month" -> renamed `default`
#   Features: demographic (SEX, EDUCATION, MARRIAGE, AGE),
#             LIMIT_BAL, PAY_0..PAY_6 (repayment status lag 1..6 months),
#             BILL_AMT1..6 (bill amounts), PAY_AMT1..6 (prior payments).
# =====================================================================

.libPaths(c("~/R_libs", .libPaths()))

suppressPackageStartupMessages({
  library(tidyverse)
  library(tidymodels)
  library(janitor)
  library(readxl)
  library(glue)
  library(scales)
  library(ranger)
  library(rpart)
  library(rpart.plot)
  library(vip)
  library(themis)
  library(jsonlite)
})

set.seed(478)
theme_set(theme_minimal(base_size = 11))

dir.create("results", showWarnings = FALSE, recursive = TRUE)
dir.create("figures", showWarnings = FALSE, recursive = TRUE)
dir.create("build",   showWarnings = FALSE, recursive = TRUE)

# --------------------------------------------------------------------
# 1. Load + clean
# --------------------------------------------------------------------
raw <- read_csv("data/credit_default.csv", show_col_types = FALSE) |>
  clean_names()

# target col is "default_payment_next_month" after clean_names
stopifnot("default_payment_next_month" %in% names(raw))

df <- raw |>
  rename(default = default_payment_next_month) |>
  select(-id) |>
  mutate(
    sex       = factor(sex, levels = c(1, 2), labels = c("male", "female")),
    # EDUCATION: 1=grad, 2=univ, 3=HS, 4=other; codes 0/5/6 collapsed to "other"
    education = case_when(
      education == 1 ~ "graduate_school",
      education == 2 ~ "university",
      education == 3 ~ "high_school",
      TRUE           ~ "other"
    ) |> factor(),
    # MARRIAGE: 1=married, 2=single, 3=other; code 0 collapsed to "other"
    marriage = case_when(
      marriage == 1 ~ "married",
      marriage == 2 ~ "single",
      TRUE          ~ "other"
    ) |> factor(),
    # pay_0 .. pay_6 remain integers.
    # semantics: -2 = no consumption, -1 = paid duly, 0 = revolving credit used,
    #            1..9 = payment delay in months
    # engineered features
    utilization     = bill_amt1 / pmax(limit_bal, 1),
    avg_delinquency = rowMeans(across(c(pay_0, pay_2, pay_3, pay_4, pay_5, pay_6))),
    pay_ratio       = pmin(pay_amt1 / pmax(bill_amt1, 1), 5),
    default = factor(if_else(default == 1, "yes", "no"), levels = c("no", "yes"))
  )

cat("Data shape:", nrow(df), "x", ncol(df), "\n")
cat("Default rate:", mean(df$default == "yes"), "\n")

# --------------------------------------------------------------------
# 2. EDA figures
# --------------------------------------------------------------------
p_bal <- df |>
  count(default) |>
  mutate(rate = n / sum(n)) |>
  ggplot(aes(default, rate, fill = default)) +
  geom_col(width = 0.6) +
  geom_text(aes(label = percent(rate, 0.1)), vjust = -0.3) +
  scale_y_continuous(labels = percent_format(), limits = c(0, 1)) +
  labs(title = "Target balance (default next month)", x = NULL, y = "Proportion") +
  theme(legend.position = "none")
ggsave("figures/target_balance.png", p_bal, width = 6, height = 4, dpi = 180)

p_pay0 <- df |>
  mutate(pay_0_cat = factor(pmin(pmax(pay_0, -2), 8))) |>
  group_by(pay_0_cat) |>
  summarise(rate = mean(default == "yes"), n = n(), .groups = "drop") |>
  ggplot(aes(pay_0_cat, rate)) +
  geom_col(fill = "#2c7fb8") +
  geom_text(aes(label = percent(rate, 1)), vjust = -0.3, size = 3) +
  scale_y_continuous(labels = percent_format(), expand = expansion(mult = c(0, 0.1))) +
  labs(title = "Default rate by PAY_0 (most recent repayment status)",
       x = "PAY_0", y = "Default rate")
ggsave("figures/pay0_vs_default.png", p_pay0, width = 6, height = 4, dpi = 180)

p_limit <- df |>
  mutate(limit_decile = ntile(limit_bal, 10)) |>
  group_by(limit_decile) |>
  summarise(rate = mean(default == "yes"),
            med_limit = median(limit_bal), .groups = "drop") |>
  ggplot(aes(factor(limit_decile), rate)) +
  geom_col(fill = "#d95f02") +
  scale_y_continuous(labels = percent_format()) +
  labs(title = "Default rate by LIMIT_BAL decile",
       x = "LIMIT_BAL decile (1 = lowest limit)", y = "Default rate")
ggsave("figures/limit_decile_default.png", p_limit, width = 6, height = 4, dpi = 180)

num_df <- df |> select(where(is.numeric))
cor_mat <- cor(num_df, use = "pairwise.complete.obs")
cor_long <- as.data.frame(as.table(cor_mat))
names(cor_long) <- c("var1", "var2", "corr")
p_corr <- ggplot(cor_long, aes(var1, var2, fill = corr)) +
  geom_tile() +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, limits = c(-1, 1)) +
  theme(axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5, size = 7),
        axis.text.y = element_text(size = 7)) +
  labs(title = "Correlation heatmap (numeric features)", x = NULL, y = NULL, fill = "r")
ggsave("figures/correlation_heatmap.png", p_corr, width = 6, height = 5, dpi = 180)

# --------------------------------------------------------------------
# 3. Split + recipes + resamples
# --------------------------------------------------------------------
split <- initial_split(df, prop = 0.8, strata = default)
train <- training(split)
test  <- testing(split)
cat("Train:", nrow(train), "Test:", nrow(test), "\n")

folds <- vfold_cv(train, v = 5, strata = default)

rec_norm <- recipe(default ~ ., data = train) |>
  step_novel(all_nominal_predictors()) |>
  step_unknown(all_nominal_predictors()) |>
  step_other(all_nominal_predictors(), threshold = 0.02) |>
  step_dummy(all_nominal_predictors()) |>
  step_zv(all_predictors()) |>
  step_normalize(all_numeric_predictors())

rec_tree <- recipe(default ~ ., data = train) |>
  step_novel(all_nominal_predictors()) |>
  step_unknown(all_nominal_predictors()) |>
  step_other(all_nominal_predictors(), threshold = 0.02) |>
  step_dummy(all_nominal_predictors()) |>
  step_zv(all_predictors())

met <- metric_set(accuracy, roc_auc, f_meas, brier_class)

# --------------------------------------------------------------------
# 4. Models
# --------------------------------------------------------------------
lr_spec <- logistic_reg() |> set_engine("glm") |> set_mode("classification")
dt_spec <- decision_tree(cost_complexity = tune(), tree_depth = tune(),
                         min_n = tune()) |>
  set_engine("rpart") |> set_mode("classification")
rf_spec <- rand_forest(mtry = tune(), min_n = tune(), trees = 300) |>
  set_engine("ranger", importance = "permutation", num.threads = parallel::detectCores()) |> set_mode("classification")

wf_lr <- workflow() |> add_recipe(rec_norm) |> add_model(lr_spec)
wf_dt <- workflow() |> add_recipe(rec_tree) |> add_model(dt_spec)
wf_rf <- workflow() |> add_recipe(rec_tree) |> add_model(rf_spec)

ctrl <- control_grid(save_pred = TRUE, verbose = FALSE)

cat("Fitting logistic regression (CV)...\n")
lr_res <- fit_resamples(wf_lr, folds, metrics = met, control = control_resamples(save_pred = TRUE))

cat("Tuning decision tree...\n")
dt_res <- tune_grid(wf_dt, folds, grid = 10, metrics = met, control = ctrl)

cat("Tuning random forest...\n")
rf_res <- tune_grid(wf_rf, folds, grid = 5, metrics = met, control = ctrl)

# --------------------------------------------------------------------
# 5. Finalize + last_fit
# --------------------------------------------------------------------
best_dt <- select_best(dt_res, metric = "roc_auc")
best_rf <- select_best(rf_res, metric = "roc_auc")

wf_lr_final <- wf_lr
wf_dt_final <- finalize_workflow(wf_dt, best_dt)
wf_rf_final <- finalize_workflow(wf_rf, best_rf)

lr_last <- last_fit(wf_lr_final, split, metrics = met)
dt_last <- last_fit(wf_dt_final, split, metrics = met)
rf_last <- last_fit(wf_rf_final, split, metrics = met)

extract_metrics <- function(last_fit_obj, name) {
  m <- collect_metrics(last_fit_obj) |>
    select(.metric, .estimate) |>
    pivot_wider(names_from = .metric, values_from = .estimate)
  m$model <- name
  m
}

metrics_all <- bind_rows(
  extract_metrics(lr_last, "logistic_regression"),
  extract_metrics(dt_last, "decision_tree"),
  extract_metrics(rf_last, "random_forest")
) |> relocate(model)

print(metrics_all)

# --------------------------------------------------------------------
# 6. Outputs
# --------------------------------------------------------------------
metrics_json <- list(
  models = lapply(seq_len(nrow(metrics_all)), function(i) {
    r <- metrics_all[i, ]
    list(
      model       = r$model,
      accuracy    = unname(r$accuracy),
      roc_auc     = unname(r$roc_auc),
      f_meas      = unname(r$f_meas),
      brier_class = unname(r$brier_class)
    )
  }),
  default_prevalence = mean(df$default == "yes"),
  train_size         = nrow(train),
  test_size          = nrow(test),
  seed               = 478,
  auc_expected_ranges = list(
    logistic_regression = "Expected test AUC 0.68 - 0.80 for this dataset",
    random_forest       = "Expected test AUC 0.70 - 0.82 for this dataset",
    decision_tree       = "Typically 0.63 - 0.74 (weaker single tree)"
  )
)
write_json(metrics_json, "results/metrics.json",
           pretty = TRUE, auto_unbox = TRUE, digits = 6)

# Confusion matrices
cm_md <- function(last_fit_obj, name) {
  preds <- collect_predictions(last_fit_obj)
  cm <- conf_mat(preds, truth = default, estimate = .pred_class)$table
  lines <- c(
    glue("### {name}"),
    "",
    "| truth \\ pred | no | yes |",
    "|---|---|---|",
    glue("| no  | {cm['no','no']} | {cm['yes','no']} |"),
    glue("| yes | {cm['no','yes']} | {cm['yes','yes']} |"),
    ""
  )
  paste(lines, collapse = "\n")
}
cm_text <- paste(
  "# Confusion matrices (test set)",
  "",
  cm_md(lr_last, "Logistic Regression"),
  cm_md(dt_last, "Decision Tree"),
  cm_md(rf_last, "Random Forest"),
  sep = "\n"
)
writeLines(cm_text, "results/confusion_matrices.md")

# Odds ratios
lr_fit <- extract_fit_engine(lr_last)
co <- summary(lr_fit)$coefficients
z <- qnorm(0.975)
ci_low_vec  <- co[, 1] - z * co[, 2]
ci_high_vec <- co[, 1] + z * co[, 2]
or_df <- tibble(
  term     = rownames(co),
  estimate = co[, 1],
  std_err  = co[, 2],
  p_value  = co[, 4],
  or       = exp(co[, 1]),
  ci_low   = exp(ci_low_vec),
  ci_high  = exp(ci_high_vec)
) |>
  filter(term != "(Intercept)") |>
  arrange(desc(abs(estimate)))

or_lines <- c(
  "# Logistic Regression Odds Ratios (sorted by |log-odds|)",
  "",
  "| term | OR | 95% CI low | 95% CI high | p-value |",
  "|---|---|---|---|---|"
)
for (i in seq_len(nrow(or_df))) {
  r <- or_df[i, ]
  or_lines <- c(or_lines, sprintf("| %s | %.3f | %.3f | %.3f | %.4g |",
                                  r$term, r$or, r$ci_low, r$ci_high, r$p_value))
}
writeLines(or_lines, "results/odds_ratios.md")

# VIP for RF
rf_fit <- extract_fit_parsnip(rf_last)
vi <- vip::vi(rf_fit)
write_csv(vi, "results/vip.csv")

p_vip <- vi |>
  slice_max(Importance, n = 15) |>
  ggplot(aes(reorder(Variable, Importance), Importance)) +
  geom_col(fill = "#1b9e77") +
  coord_flip() +
  labs(title = "Random Forest - permutation importance (top 15)",
       x = NULL, y = "Importance")
ggsave("figures/rf_permutation_importance.png", p_vip, width = 6, height = 4, dpi = 180)

# Comparison table
comp_lines <- c(
  "# Model Comparison (test set)",
  "",
  "| Model | Accuracy | ROC AUC | F1 | Brier |",
  "|---|---|---|---|---|"
)
for (i in seq_len(nrow(metrics_all))) {
  r <- metrics_all[i, ]
  comp_lines <- c(comp_lines,
    sprintf("| %s | %.4f | %.4f | %.4f | %.4f |",
            r$model, r$accuracy, r$roc_auc, r$f_meas, r$brier_class))
}
writeLines(comp_lines, "results/comparison_table.md")

# ROC overlay
roc_df <- bind_rows(
  collect_predictions(lr_last) |> mutate(model = "logistic_regression"),
  collect_predictions(dt_last) |> mutate(model = "decision_tree"),
  collect_predictions(rf_last) |> mutate(model = "random_forest")
) |>
  group_by(model) |>
  roc_curve(truth = default, .pred_yes, event_level = "second")

p_roc <- autoplot(roc_df) +
  labs(title = "ROC curves (test set)")
ggsave("figures/roc_curves.png", p_roc, width = 6, height = 4, dpi = 180)

# Decision tree plot
dt_fit <- extract_fit_engine(dt_last)
png("figures/tree_plot.png", width = 800, height = 600)
rpart.plot(dt_fit, type = 2, extra = 104, fallen.leaves = TRUE,
           main = "Decision Tree (finalized cp)")
dev.off()

# sessionInfo
writeLines(capture.output(sessionInfo()), "results/sessionInfo.txt")

cat("\nA3 analysis complete.\n")
