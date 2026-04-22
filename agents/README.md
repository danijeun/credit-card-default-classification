# Agent Pipeline

This project was produced by a coordinated pipeline of seven specialized agents rather than a single monolithic generation call. Each agent has a narrow role, a single output contract, and a hard gate that the next stage checks before proceeding. The orchestration runs on Claude Code with a shared filesystem as the coordination medium.

## Why a pipeline

One large prompt that says "write my course project" fails for three reasons. It mixes research, code, writing, and verification into one attention budget. It produces prose with visible machine tells because no separate pass enforces style. And it cannot be audited, because intermediate artifacts do not exist.

Splitting the work into small agents solves all three. Every agent writes to disk. Every agent has a downstream consumer that reads only those files. Failures are local. Retries are cheap.

## Architecture

```
                 ┌────────────────────────────┐
                 │ A1 Style Forensics         │  style_guide/ai_tells.md
                 │ research AI detection tells│
                 └──────────────┬─────────────┘
                                │
                 ┌────────────────────────────┐
                 │ A2 Domain Voice            │  style_guide/domain_voice.md
                 │ research credit risk prose │
                 └──────────────┬─────────────┘
                                │
                 ┌────────────────────────────┐
                 │ A3 Data and Analysis       │  R/analysis.R
                 │ download, fit, tune, save  │  results/, figures/
                 └──────────────┬─────────────┘
                                │
                  (A1, A2, A3 run in parallel)
                                │
                                ▼
                 ┌────────────────────────────┐
                 │ A4 Drafter                 │  report.md
                 │ write under style + facts  │
                 └──────────────┬─────────────┘
                                ▼
                 ┌────────────────────────────┐
                 │ A5 Fact Checker            │  workflow/fact_check_report.md
                 │ numeric, figure, rubric    │
                 └──────────────┬─────────────┘
                                ▼
                 ┌────────────────────────────┐
                 │ A6 Style Auditor           │  workflow/style_audit_report.md
                 │ grep + rewrite loop        │  (3 consecutive clean passes)
                 └──────────────┬─────────────┘
                                ▼
                 ┌────────────────────────────┐
                 │ A7 Build                   │  report.pdf
                 │ pandoc, xelatex, pages 8 12│
                 └────────────────────────────┘
```

## Agents

| # | Agent | Role | Output |
|---|---|---|---|
| A1 | Style Forensics | Mines current literature on AI text detection tells. Produces a banned vocabulary list, banned syntax patterns, rhythm rules, and hard punctuation rules. | [`style_guide/ai_tells.md`](../style_guide/ai_tells.md) |
| A2 | Domain Voice | Extracts tone and phrasing conventions from credit risk validation literature, scorecard whitepapers, Kaggle writeups, and bank annual reports. | [`style_guide/domain_voice.md`](../style_guide/domain_voice.md) |
| A3 | Data and Analysis | Downloads the UCI dataset, builds the preprocessing recipe, fits logistic regression, decision tree, and random forest with 5 fold cross validation, produces all figures, metrics, odds ratios, and variable importances. | [`R/analysis.R`](../R/analysis.R), [`results/`](../results/), [`figures/`](../figures/) |
| A4 | Drafter | Writes the full report against the artifact set from A3 while obeying the constraints from A1 and A2. Writes nothing that is not grounded in a results file. | [`report.md`](../report.md) |
| A5 | Fact Checker | Greps every decimal in the draft against `results/metrics.json`, `odds_ratios.md`, `vip.csv`. Verifies every figure reference resolves on disk. Verifies the required rubric sections are present. Corrects in place or flags. | [`workflow/fact_check_report.md`](../workflow/fact_check_report.md) |
| A6 | Style Auditor | Regex scan for hyphens in prose, em and en dashes, curly quotes, emojis, banned vocabulary, banned syntactic patterns, and rhythm flatness. Rewrite loop until three consecutive clean passes. | [`workflow/style_audit_report.md`](../workflow/style_audit_report.md) |
| A7 | Build and Verify | Runs `pandoc report.md -o report.pdf --pdf-engine=xelatex --number-sections --toc`. Verifies page count is inside the 8 to 12 range required by the rubric. Bounces back to A4 on overrun. | `report.pdf` |

## Design principles

1. **Single responsibility per agent.** No agent both writes and checks. No agent both researches and decides.
2. **Filesystem as bus.** All coordination is through files in the project directory. No in memory hand off, no message passing, no prompt chaining through tool results.
3. **Gated progression.** A downstream agent only runs after its upstream dependency has written a sentinel line to [`workflow/status.log`](../workflow/status.log). That file is the single source of truth for pipeline state.
4. **Idempotent artifacts.** Every output file can be regenerated by rerunning its owner. Running A3 twice produces the same figures and the same metrics because `set.seed(478)` is fixed and the recipe fits only on training folds.
5. **Three pass rule for style.** The style audit runs until the regex scan returns zero violations three times in a row, which prevents a single lucky pass from closing the loop too early.
6. **No tool chain lock in.** Pandoc plus XeLaTeX is used for the build. The style constraints are grepable plain text. The R code is readable without tidymodels specific training. Nothing requires a specific editor or notebook.

## Orchestration strategy

A1, A2, and A3 are launched in parallel at the start of the run because they have no dependencies on each other. A3 is by far the longest stage because random forest tuning dominates the wall clock. A1 and A2 finish in under ten minutes while A3 runs for roughly twenty five to forty minutes depending on the grid size.

A4 begins as soon as all three upstream agents have written their completion sentinels. A5, A6, and A7 run strictly sequentially because each one operates on the output of the previous stage.

Total wall clock time from cold start to signed off `report.pdf` is roughly one hour on a laptop.

## Prompts

The exact prompts used to spawn each agent are kept in this directory for reproducibility and auditability. See [`a1_style_forensics.md`](a1_style_forensics.md) through [`a7_build.md`](a7_build.md).

## Limits and honest caveats

Running the full pipeline requires access to the Claude Code harness with background agent support. The orchestration itself is not portable to a plain R script. The agent prompts are portable, however, and they document what each stage is responsible for, so the architecture can be reimplemented on any other agent framework with a shared filesystem.

A7 includes a rollback path to A4 if the PDF overruns the 8 to 12 page budget. In the actual run that path was not triggered: the first build produced an 11 page report.
