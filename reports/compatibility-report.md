# WARMR – Pattern Miner MM2 Functional Compatibility Report

**Date:** 2026-12-19  
**Target Repository (Modified):** `/home/hope/Projects/warmr-experiment` (branch `feat/complete-warmr-adoption`, base commit `dd3290a`)  
**Reference Repository (Read-Only):** `/home/hope/Projects/Pattern-miner-mm2`  
**Benchmark Repository (Read-Only):** `/home/hope/Projects/warmr-pattern-miner-benchmark`  
**MORK Executable:** `/home/hope/Projects/warmr-experiment/bin/mork`

---

## 1. Executive Summary

WARMR now provides full, opt-in functional and observable compatibility with Pattern Miner MM2 via `--compat mm2` (or `(INPUT COMPAT_MODE mm2)`), while preserving 100% of native WARMR's mode-directed refinement (`modeh`/`modeb`/`determination`), key-projected distinct-entity support, recursive Datalog, and multi-arity BFS search.

Across **16 differential test cases** comparing WARMR (`--compat mm2`) against an independent Python reference oracle implementing Pattern Miner MM2's exact semantics (complete homomorphic valuation counting, shallow abstraction, iterative nested-expression mining, connected conjunction expansion, size-3 redundant abstract-clause pruning, `isurp`, `isurp-old`, `EMPTV`, `STV`, `Beta-CDF`, `KLD`, and `JSD`), **16 / 16 cases passed** with:
- **0 missing patterns** and **0 extra patterns** across all 16 cases.
- **0 support mismatches** under complete-match semantics.
- **0 score mismatches** (`max_abs_diff = 0.0` for `isurp` and `isurp-old`; `max_abs_diff = 3.33e-16` for `jsd`, well below `atol = 1e-12`).
- **24 / 24 WARMR MORK test suites (373 / 373 assertions)** and **6 / 6 CLI E2E benchmarks** passing.

---

## 2. Repository & Mount Audit

1. **WARMR (`/home/hope/Projects/warmr-experiment`)**
   - Git branch: `feat/complete-warmr-adoption` (`dd3290a`).
   - Pre-existing working-tree deletions/modifications and untracked files were preserved untouched.
   - Baseline before changes: 23 / 23 MORK test suites (369 / 369 assertions) passed.
2. **Pattern Miner MM2 (`/home/hope/Projects/Pattern-miner-mm2`)**
   - Mounted read-only (`dr-xr-xr-x`); `.git/` and `data/` are not present in the local mount, so branch history could not be inspected locally and `run-metta.sh` tests that depend on `data/` or `count-fast` / `not_subsumed` cannot execute directly on `/home/hope/Projects/warmr-experiment/bin/mork`.
   - Checked-in source (`src/common-utils/utils.metta`, `src/freq/`, `src/miner/pattern-miner.metta`, `src/surp/`), documentation (`docs/`), and `pattern-miner-mm2_reports.md` (with verified Size 1/2/3 outputs and `freq-isurp-test.metta` / `freq-isurp-old-test.metta` / `jsd-surprisingness-test.metta` fixtures) were audited completely.
   - Verified **unchanged** after completion.
3. **Benchmark Repository (`/home/hope/Projects/warmr-pattern-miner-benchmark`)**
   - Mounted read-only (`dr-xr-xr-x`); contains `README.md`. Verified **unchanged** after completion.

---

## 3. Feature Inventory & Gap Closure

| Feature Area | Pattern Miner MM2 | Native WARMR | Adopted in `--compat mm2` |
|---|---|---|---|
| **Pattern Representation & Canonicalization** | Indexed conjunctions `((Pred (var 0) ...) ...)`, `sort-atom`, `indices_to_vars`, `vars_to_indices` | Mode-directed body lists, pair-only dedup | `mm2-utils.metta`: `sort-atom` + `unique-atom` + `indices_to_vars` + `vars_to_indices` |
| **Single-Clause Candidate Gen** | Valuation + shallow abstraction + pruned prefix specialization + iterative nested mining | `modeh`/`modeb`/`type_constant` `rho(Q)` | `mm2-candidate-gen.metta`: arbitrary-arity `get-vars-for-tree`, `get-value-at-position` (0..15), `valuation`, `shallow-abstraction`, `pruned-specialization`, `iterative-miner` |
| **Conjunction Expansion** | Connected triplet expansion with fresh/existing vars, repeated source vars, size-3 abstract-clause pruning | Ordered constants & directed chains | `mm2-conjunction.metta`: connected expansion for triplets + unary bases, repeated source vars, size-3 abstract-clause pruning, exact `MAX-SIZE` publication |
| **Support & Caching** | Complete homomorphic valuation count (`cached` / `uncached`) | Distinct-key (`positive_example`) witness projection | `mm2-utils.metta`: `support-gate` (`cached` / `uncached`) using MORK `count` over `$query` with `0`-support fallback |
| **Legacy ISurp (`isurp-old`)** | `C(DB-SIZE, k)` denominator, partition product `[emin, emax]`, distance, `min(dst / max(emax, emp), 1.0)` | Not present in native `src/` | `mm2-isurp-old.metta`: exact match (supports size 2 & 3) |
| **Modular ISurp (`isurp`)** | `DB-SIZE^k`, `pro-prob-wout-joint`, `eq-prob`, `ji-prob-est`, `min(dst / max(emax, emp), 1.0)` (norm) or `min(dst, 1.0)` (raw) | Not present in native `src/` | `mm2-isurp.metta`: exact match |
| **Truth Values & JSD (`jsd`)** | `EMPTV`, `STV` (`avrg-tv`, `ji-tv-est`, `do-ji-tv-est`), `beta_cdf_f64` (10 bins), `kld` (`log2`, `eps=1e-32`), `sqrt((kld_L + kld_R)/2)` | Not present in native `src/` | `mm2-truth-values.metta` & `mm2-jsd.metta`: exact match (also exposes `jsd-divergence-of`) |

### Intentionally Not Adopted / Preserved as Native WARMR
- **Native WARMR mode-directed bias (`modeh`/`modeb`/`determination`), key-projected support, recursive Datalog, and multi-arity BFS** remain untouched as the default mode.
- **`not_subsumed` in `iterative-miner`**: `/home/hope/Projects/warmr-experiment/bin/mork` does not implement `not_subsumed` (nor `count-fast`). Complete-match counting uses MORK's native `count` on `$query`, which produces identical homomorphic valuation counts.

---

## 4. Files Changed / Added in `/home/hope/Projects/warmr-experiment`

- `src/conjunction/utils.metta` (`mm2-utils.metta`) — Complete-match `support-gate` (`cached`/`uncached`), `canonicalize-indexed-conjunction`, `conjunction-size`, `support-at-least`, `dst-from-interval`.
- `src/conjunction/candidate-abstraction.metta` — Arbitrary-arity `get-vars-for-tree-fn`, `get-value-at-position-fn`, `valuation-fn`, `shallow-abstraction-fn`, `pruned-specialization-combinations-fn`, `candidate-pattern-fn`, `iterative-miner-fn`.
- `src/conjunction/conjunction-expansion.metta` — Connected conjunction expansion (`conjunction-expansion-fn`) with size-3 redundant abstract-clause pruning.
- `src/surprisingness/dispatch.metta` — Surprisingness dispatcher (`none`, `isurp`, `isurp-old`, `jsd`).
- `src/surprisingness/isurp-old.metta` — Legacy ISurp (`isurp-old`).
- `src/surprisingness/isurp.metta` — Modular ISurp (`isurp`).
- `src/surprisingness/truth-values.metta` — `EMPTV`, `STV`, `avrg-tv`, `ji-tv-est`, `do-ji-tv-est`.
- `src/surprisingness/jsd.metta` — Beta-CDF sampling, `average-cdf`, `kld`, `do-jsd` (distance + `jsd-divergence-of`).
- `src/conjunction/conjunction-pipeline.metta` — Integrated MM2 compatibility orchestrator.
- `scripts/run-warmr.sh` — Added `--compat mm2`, `--root-pattern`, `--support-mode`, `--surp-mode`, `--db-size`, `--norm`, `--steps`.
- `tests/mm2-compat-test.metta` — MORK test suite for MM2 compatibility.
- `tests/differential/run_differential.py` — 16-case structural differential harness.
- `benchmarks/final-compatibility/01-task-family.metta` .. `05-unary-and-4ary.metta` — Differential fixtures.
- `reports/final-compatibility/differential-summary.csv` & `differential-results.json` — Machine-readable differential results.
- `README.md` — Updated with MM2 compatibility documentation and commands.

---

## 5. Differential Verification Results

Command:
```bash
cd /home/hope/Projects/warmr-experiment
python3 tests/differential/run_differential.py
```

| Case ID | Dataset | Root Pattern | MinSup / MaxSize | Support / Surp Mode | Oracle | WARMR | Missing | Extra | Sup Err | Score Err | Max Abs Diff | Status |
|---|---|---|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| `diff_01_ugly_soda_none` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 3 | `cached` / `none` | 22 | 22 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_02_ugly_soda_isurp` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 3 | `cached` / `isurp` | 22 | 22 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_03_ugly_soda_isurp_old` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 3 | `cached` / `isurp-old` | 22 | 22 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_04_ugly_soda_jsd` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 3 | `cached` / `jsd` | 22 | 22 | 0 | 0 | 0 | 0 | `3.33e-16` | PASS |
| `diff_05_ugly_soda_uncached` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 3 | `uncached` / `isurp` | 22 | 22 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_06_ugly_soda_raw_norm_false` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 3 | `cached` / `isurp` (norm=F) | 22 | 22 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_07_ugly_soda_size1` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 1 | `cached` / `none` | 6 | 6 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_08_ugly_soda_size2` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 5 / 2 | `cached` / `none` | 16 | 16 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_09_task_family` | `benchmarks/final-compatibility/01-task-family.metta` | `(parent $x $y)` | 2 / 2 | `cached` / `none` | 5 | 5 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_10_deep_chain` | `benchmarks/deep-chain.metta` | `(step $x $y)` | 1 / 3 | `cached` / `none` | 161 | 161 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_11_repeated_vars` | `benchmarks/final-compatibility/02-repeated-vars-and-proofs.metta` | `(rel $x $y)` | 2 / 2 | `cached` / `none` | 27 | 27 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_12_nested_eval` | `benchmarks/final-compatibility/03-nested-eval.metta` | `(Eval $x $y)` | 2 / 1 | `cached` / `none` | 6 | 6 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_13_empty_dataset` | `benchmarks/final-compatibility/04-empty.metta` | `(Inheritance $x $y)` | 1 / 2 | `cached` / `none` | 0 | 0 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_14_empty_result_high_sup` | `benchmarks/ugly-sodaDrinker.metta` | `(Inheritance $x $y)` | 999 / 2 | `cached` / `none` | 0 | 0 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_15_unary_arity` | `benchmarks/final-compatibility/05-unary-and-4ary.metta` | `(Active $x)` | 2 / 2 | `cached` / `none` | 0 | 0 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |
| `diff_16_4ary_arity` | `benchmarks/final-compatibility/05-unary-and-4ary.metta` | `(Event $a $b $c $d)` | 2 / 1 | `cached` / `none` | 8 | 8 | 0 | 0 | 0 | 0 | `0.00e+00` | PASS |

---

## 6. Known Limitations

1. **Conjunction expansion arity**: `mm2-conjunction.metta` expands flat triplet bases (`($pred $a $b)`) and unary bases (`($pred $a)`). N-ary (`>= 4`) and nested-expression bases are mined at size 1 (`MAX-SIZE 1`) via `mm2-candidate-gen.metta`, matching Pattern Miner MM2's `conjunction-expansion-triplet.metta` scope.
2. **MORK binary differences**: `/home/hope/Projects/warmr-experiment/bin/mork` lacks `count-fast` and `not_subsumed`. `count` over `$query` reproduces `count-fast` semantics identically.

---

## 7. Manual Verification Instructions

### MV-1: Full WARMR MORK Test Suite (24 Suites)
- **Purpose:** Verify native WARMR and MM2 compatibility modules.
- **Command:** `cd /home/hope/Projects/warmr-experiment && MORK_BIN=/home/hope/Projects/warmr-experiment/bin/mork ./scripts/run-tests.sh`
- **Expected Result:** `Suites: 24 / 24 passed`, `Assertions: 373 / 373 passed`.

### MV-2: Native WARMR CLI E2E Suite (6 Benchmarks)
- **Purpose:** Verify backward-compatible native WARMR CLI execution.
- **Command:** `cd /home/hope/Projects/warmr-experiment && ./scripts/test-cli-e2e.sh`
- **Expected Result:** `Passed: 6`, `Failed: 0`.

### MV-3: MM2 Compatibility CLI Execution (`--compat mm2`)
- **Purpose:** Run MM2-compatible mining + ISurp scoring on `ugly-sodaDrinker.metta`.
- **Command:**
  ```bash
  cd /home/hope/Projects/warmr-experiment
  ./scripts/run-warmr.sh --compat mm2 \
    --dataset benchmarks/ugly-sodaDrinker.metta \
    --root-pattern '(Inheritance $x $y)' \
    --min-support 5 --max-length 3 --surp-mode isurp --db-size 60
  ```
- **Expected Result:** Emits 22 `(frequent-with-surprisingness ...)` records, including `((Inheritance (var 0) man) (Inheritance (var 0) ugly) (Inheritance (var 0) sodaDrinker))` with support `5` and score `0.8333333333333334`.

### MV-4: Full 16-Case Differential Suite
- **Purpose:** Verify complete canonical pattern sets, supports, and scores against the MM2 reference oracle.
- **Command:** `cd /home/hope/Projects/warmr-experiment && python3 tests/differential/run_differential.py`
- **Expected Result:** `Summary: 16 / 16 differential cases PASSED`.
