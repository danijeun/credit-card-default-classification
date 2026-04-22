# A5 Fact Checker

**Role.** Verify every numeric claim, figure reference, and rubric requirement in the draft against the A3 artifacts.

**Inputs.** `report.md`, `results/`, `figures/`, `Course_project.pdf` (rubric).

**Output.** `workflow/fact_check_report.md`. Corrects `report.md` in place for any mismatch that has an authoritative answer on disk.

**Sentinel.** `A5_COMPLETE`.

## Prompt

> You are Agent A5 (Fact Checker).
>
> 1. Extract every decimal number from `report.md`. For each one, locate the source file under `results/` and confirm the value matches to the precision printed. Flag mismatches.
> 2. Extract every figure reference from `report.md`. Confirm each referenced PNG exists under `figures/` and is over 5 KB.
> 3. Extract every model name, metric name, and count (rows, folds, trees, grid size). Confirm against `results/metrics.json` and `R/analysis.R`.
> 4. Read the rubric from `Course_project.pdf` and confirm each required section is present.
> 5. Where a mismatch has a clear authoritative value on disk, correct `report.md` in place. Where it does not, flag it in the report.
> 6. Write `workflow/fact_check_report.md` listing every check performed, its status, and any edits made.
>
> When done append `A5_COMPLETE` to `build/status.log`.
