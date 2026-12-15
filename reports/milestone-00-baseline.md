# Milestone 0 — Baseline and Audit Report

**Date:** 2026-12-15  
**Working Branch:** `feat/complete-warmr-adoption` (branched from `main` @ `2a599631897c75ff5ec6d9b7a503b2b17feff9f3`)

---

## 1. Recorded Versions & Commits

| Repository / Tool | Path | Exact Commit / Version |
|---|---|---|
| **WARMR (`warmr-experiment`)** | `/home/hope/Projects/warmr-experiment` | `main`: `2a599631897c75ff5ec6d9b7a503b2b17feff9f3`; branch `feat/complete-warmr-adoption` |
| **Pattern-miner-mm2** | `/home/hope/Projects/Pattern-miner-mm2` | `main`: `153afdae240d5235cdd045112f5d04b4bfb397a0` |
| **MORK (WARMR bundled)** | `/home/hope/Projects/warmr-experiment/bin/mork` | ELF x86-64 (Nov 26, `6,525,696` bytes), includes `mm2_stdlib` + `helper_ext` (`count-fast`, `partitions`, `vars_to_indices`, `indices_to_vars`, `beta_cdf_f64`) |
| **MORK (Local source/release)** | `/home/hope/Projects/MORK` | `5464713539c1c1cb491397f4c7bb1d9cdc8b74a0` + local `helper_ext.rs` / `mm2-stdlib` wiring (`6,530,992` bytes, Dec 4) |
| **PeTTa** | `/home/hope/Projects/PeTTa` | `ee5cacb6a6ecdd554a1c773aaf47e9a0f8a5af0f` |
| **hyperon-miner** | `/home/hope/Projects/hyperon-miner` | `master`: `69e47fba2c4522697b9056713faea17d534f73d` |

---

## 2. Baseline Test Results

### 2.1 WARMR Unit & Integration Suite
Command: `MORK_BIN=bin/mork ./scripts/run-tests.sh`  
Result: **23 / 23 suites passed, 369 / 369 assertions passed (100%)**:
- `tests/anti-monotonicity-test.metta`: 12/12 PASS [178 ms]
- `tests/bias-test.metta`: 34/34 PASS [129 ms]
- `tests/candidate-test.metta`: 20/20 PASS [59 ms]
- `tests/canonicalize-test.metta`: 19/19 PASS [58 ms]
- `tests/deep-search-test.metta`: 19/19 PASS [107 ms]
- `tests/dynamic-depth-test.metta`: 26/26 PASS [90 ms]
- `tests/empty-domain-test.metta`: 3/3 PASS [66 ms]
- `tests/empty-level-test.metta`: 8/8 PASS [126 ms]
- `tests/family-test.metta`: 12/12 PASS [82 ms]
- `tests/generalized-numeric-test.metta`: 8/8 PASS [65 ms]
- `tests/higher-arity-test.metta`: 14/14 PASS [82 ms]
- `tests/integration-test.metta`: 28/28 PASS [85 ms]
- `tests/lifecycle-counting-test.metta`: 14/14 PASS [61 ms]
- `tests/max-length-test.metta`: 5/5 PASS [70 ms]
- `tests/mm2-benchmark-test.metta`: 29/29 PASS [85 ms]
- `tests/poc-support-test.metta`: 2/2 PASS [96 ms]
- `tests/pruning-test.metta`: 23/23 PASS [74 ms]
- `tests/recursive-datalog-test.metta`: 18/18 PASS [104 ms]
- `tests/search-loop-generic-test.metta`: 13/13 PASS [67 ms]
- `tests/support-test.metta`: 13/13 PASS [58 ms]
- `tests/synthetic-test.metta`: 15/15 PASS [66 ms]
- `tests/ternary-test.metta`: 17/17 PASS [538 ms]
- `tests/unary-test.metta`: 17/17 PASS [68 ms]

### 2.2 WARMR Production CLI E2E Suite
Command: `MORK_BIN=bin/mork ./scripts/test-cli-e2e.sh`  
Result: **6 / 6 benchmarks passed**:
- `ugly-sodaDrinker`: PASS (20 patterns verified)
- `recursive-family`: PASS (2 patterns verified)
- `unary-properties`: PASS (3 patterns verified)
- `ternary-transactions`: PASS (3 patterns verified)
- `events-4ary`: PASS (1 pattern verified)
- `deep-chain-8`: PASS (8 patterns verified)

### 2.3 Pattern-miner-mm2 Baseline Suite (Read-Only Reference)
Command: `MORK_BIN=/home/hope/Projects/MORK/target/release/mork /home/hope/Projects/Pattern-miner-mm2/scripts/run-tests.sh`  
Result: **46 total, 45 passed, 1 failed (pre-existing documented failure)**:
- All `common-utils`, `conjunction-expansion`, `frequent-pattern-miner`, `miner/freq-{none,isurp,isurp-old,jsd}`, `surp/isurp/*`, `surp/jsd/*`, `surp/truth-values/*` tests PASSED.
- Pre-existing failure: `src/freq/tests/components/iterative-miner-test.metta` (missing `(iterative-candidate-pattern iter-smoke (Inheritance $a (eval $b $c)) (Inheritance (var 0) (eval (var 1) (var 2))) 2)` — also recorded in `Pattern-miner-mm2/pattern-miner-mm2_reports.md`).

---

## 3. Audit Deliverables Produced

- Phase Zero: `docs/complete-repository-audit.md`, `docs/branch-and-merge-audit.md`, `docs/pattern-miner-algorithm-audit.md`, `docs/warmr-current-capabilities.md`, `docs/research-material-index.md`
- Phase One: `docs/algorithmic-equivalence-contract.md`, `docs/support-semantics.md`, `docs/pattern-representation.md`, `docs/comparison-boundaries.md`
- Phase Two: `docs/surprisingness-mathematical-foundations.md`, `docs/surprisingness-i-and-ii.md`, `docs/isurp-and-jsd-foundations.md`, `docs/truth-value-and-probability-model.md`
- Phase Three: `docs/adoption-architecture.md`

---

## 4. Next Milestone

Proceed to **M1 — Shared Semantics and Comparison Harness**: implement dynamic complete-match vs. distinct-key dual support calculation, canonical serialization alignment, and the `Task.pdf` family worked-example verification suite (`3` complete matches vs. `2` distinct key bindings).
