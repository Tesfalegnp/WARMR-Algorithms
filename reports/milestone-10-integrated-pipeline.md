# Milestone 10 — Integrated WARMR Pipeline

## Summary

Milestone 10 wires the completed frequent-pattern miner, optional run-scoped support cache, optional bias-directed connected conjunction expansion engine, unified surprisingness dispatcher (`src/surprisingness/surp.metta`), post-search evaluation metrics, and competition ranking into a single deterministic MORK pipeline and CLI (`scripts/run-warmr.sh`).

## Architecture & Namespace Execution Order

Because MORK's PathMap schedules `(exec ($ns $step $name) ...)` by symbol byte length first and lexicographic order second, all pipeline stages execute sequentially across disjoint namespaces in one MORK invocation:

1. **`warmr` (5 bytes)** — Core WARMR execution (`language-bias.metta`, `canonicalize.metta`, `support-calc.metta`, `warmr.metta`, `pruning.metta`, `search-loop.metta`, `output.metta`) emitting `warmr_pattern` and `candidate_frequent`.
2. **`warmr_b` (7 bytes)** — Optional WARMR-to-Surprisingness bridge (`src/evaluation/ranking.metta` under `(WARMR_SURP_BRIDGE TRUE)`) that unwraps `(const <val>)` markers from `candidate_frequent` bodies into `(SURP_PATTERN ...)` for direct surprisingness evaluation without running conjunction expansion.
3. **`warmr_conj` (10 bytes, `'c'`)** — Optional connected conjunction expansion (`src/conjunction/{connectedness,conjunction-support,conjunction-expansion}.metta`) emitting `(conj_frequent_pattern $sz $pat $sup)`.
4. **`warmr_surp` (10 bytes, `'s'`)** — Unified surprisingness dispatcher (`src/surprisingness/surp.metta`) supporting `isurp`, `jsd`, `surprisingness-i`, `surprisingness-ii`, `all`, and `none`.
5. **`warmr_z_eval` (12 bytes)** — Post-search metrics aggregation (`src/evaluation/metrics.metta`) and deterministic descending competition ranking (`src/evaluation/ranking.metta` under `(RANK_BY <criterion>)`).

## Modules Added / Updated

- [`src/evaluation/metrics.metta`](file:///home/hope/Projects/warmr-experiment/src/evaluation/metrics.metta): Counts `total_candidates`, `pruned_candidates`, `frequent_warmr_count`, `frequent_conj_count`, and `surp_eval_count` (handling 1-, 2-, and 3-element `(config ...)` tuples in `unified_surp_result`).
- [`src/evaluation/ranking.metta`](file:///home/hope/Projects/warmr-experiment/src/evaluation/ranking.metta): Implements `WARMR_SURP_BRIDGE TRUE` (`warmr_b` namespace) and competition ranking `RANK_BY <support|score|isurp|jsd|surprisingness-i|surprisingness-ii>`.
- [`scripts/run-warmr.sh`](file:///home/hope/Projects/warmr-experiment/scripts/run-warmr.sh): Preserves legacy default execution unchanged while adding optional flags: `--conj-expand`, `--support-mode`, `--key-pred`, `--cache`, `--no-cache`, `--cache-run-id`, `--surp-mode`, `--db-size`, `--denom`, `--norm`, `--rank-by`, `--json <path>`, and `--csv <path>`.
- [`tests/m10-bridge-pipeline-test.metta`](file:///home/hope/Projects/warmr-experiment/tests/m10-bridge-pipeline-test.metta): Verifies core WARMR -> `WARMR_SURP_BRIDGE` -> `isurp` -> competition ranking + metrics.
- [`tests/m10-integrated-pipeline-test.metta`](file:///home/hope/Projects/warmr-experiment/tests/m10-integrated-pipeline-test.metta): Verifies full integrated pipeline with `CONJ_USE_BIAS TRUE`, `SUPPORT_CACHE TRUE`, `CONJ_SURP_AUTO TRUE`, `SURP_METHOD all`, and simultaneous `RANK_BY isurp` + `RANK_BY support`.

## Verification Results (`MORK_BIN=bin/mork`)

### Regression & Unit Test Runner
- Command: `MORK_BIN=bin/mork ./scripts/run-tests.sh`
- Result: **43 / 43 suites passed (570 / 570 assertions, 100%)**
  - `tests/m10-bridge-pipeline-test.metta`: **8 / 8 assertions**
  - `tests/m10-integrated-pipeline-test.metta`: **10 / 10 assertions**
  - All 41 prior baseline and M1–M9 suites remain green.

### Production CLI End-to-End Regression Suite
- Command: `MORK_BIN=bin/mork ./scripts/test-cli-e2e.sh`
- Result: **6 / 6 benchmarks passed (100%)** (`ugly-sodaDrinker`: 20, `recursive-family`: 2, `unary-properties`: 3, `ternary-transactions`: 3, `events-4ary`: 1, `deep-chain-8`: 8).

### Extended CLI Integration Smoke Runs (`ugly-sodaDrinker`, `MIN_SUPPORT=5`, `MAX_LENGTH=3`)
- With `--conj-expand --cache --surp-mode isurp --rank-by isurp --json --csv`:
  - `frequent_warmr_count = 20`, `frequent_conj_count = 20`, `surp_eval_count = 20`, `total_candidates = 24`, `pruned_candidates = 0`.
  - Top rank (`1`): `((Inheritance (var 0) man) (Inheritance (var 0) human))` (`0.001851851851851852`, tie group of 4 pairs at support 10); Rank `10`: `((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker))` (`1.9290123456790123e-5`).
- With `--surp-mode isurp --rank-by isurp` (bridge mode, no `--conj-expand`):
  - `frequent_warmr_count = 20`, `frequent_conj_count = 0`, `surp_eval_count = 20`, identical `isurp` scores and 15 ranked multi-clause patterns.

## Known Limitations

- `WARMR_SURP_BRIDGE` unwraps literal `(const <val>)` terms for standard WARMR clauses cleanly; higher-order `And/Or` nested expressions remain outside WARMR's Datalog/bias grammar as documented in [`docs/comparison-boundaries.md`](file:///home/hope/Projects/warmr-experiment/docs/comparison-boundaries.md).
- Surp_II returns `Null` (`status no_type2_superpattern`) when the frequent database contains no Type-2 superpattern for the evaluated clause set.

## Next Milestone

Milestone 11 (`reports/milestone-11-equivalence-and-benchmark.md` & `reports/FINAL-IMPLEMENTATION-REPORT.md`): Execute reproducible comparative experiments (Frequent-pattern equivalence, Surprisingness numerical equivalence, and repeated cached/uncached Runtime & Memory benchmarks) against read-only `Pattern-miner-mm2`.
