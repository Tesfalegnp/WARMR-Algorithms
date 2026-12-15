# Milestone 1 — Shared Semantics and Comparison Harness Report

**Date:** 2026-12-15  
**Branch:** `feat/complete-warmr-adoption` (from `af30b43`)

---

## 1. What Was Investigated & Changed

1. **Generalized Duplicate Literal Elimination (`src/canonicalize.metta`):**
   - Replaced hardcoded length-2 duplicate pair rules (`($lit $lit)`) with `unique-atom` + `size-atom` at Stages `182` and `231–233`, enabling arbitrary-length duplicate literal collapse while preserving all existing `canonicalize-test.metta` contracts.
2. **Shared Semantics & Dual-Support Comparison Harness (`src/evaluation/comparison.metta`):**
   - Implemented arbitrary key-domain counting (`define_key_spec`, `key_domain_size`) supporting both unary keys (`(positive_example (var 0))`) and binary/compound keys (`(Parent (var 0) (var 1))`).
   - Implemented shared pattern normalization (`normalize_shared_pattern`) accepting both comma-conjunction `(, c1 c2 ...)` and list `((...) (...))` forms.
   - Implemented dynamic dual-support evaluation (`eval_pattern_dual`) via whole-`exec` `indices_to_vars` translation:
     - `complete_match_count`: counts all complete variable substitutions $\theta$ (equivalent to MM2 `count-fast`).
     - `distinct_key_support`: projects onto the declared key tuple, deduplicates witnesses via PathMap, and counts distinct key bindings.
     - `relative_support_ratio` & guarded `relative_key_support` (`0.0` when `key_domain_size == 0`).
     - Optional `(TRACK_WITNESSES TRUE)` mode to inspect exact substitution tuples and key bindings.
3. **Shared Family Test Fixture & Suite (`benchmarks/task-family.metta`, `tests/m1-semantics-test.metta`):**
   - Encoded the 5 `Parent` facts from `Task.pdf` plus 7 `positive_example` individuals.

---

## 2. Test Results

- **M1 Suite (`tests/m1-semantics-test.metta`):** **28 / 28 assertions PASSED** [62 ms]:
  - Verified `3` complete substitutions: `(tuple Abel Hana Sami)`, `(tuple Abel Hana Lidiya)`, `(tuple Bereket Sara Noah)` (`complete_match_count = 3`).
  - Verified `2` distinct key bindings for `Parent(X, Y)`: `(pair Abel Hana)`, `(pair Bereket Sara)` with `key_domain_size = 5`, `relative_key_support = 0.4`.
  - Verified `2` distinct key bindings for `positive_example(X)`: `Abel`, `Bereket` with `key_domain_size = 7` (`relative_support_ratio 2 7`).
  - Verified normalization of comma-conjunctions, list bodies, and 3-literal duplicates, plus zero-support and empty-key-domain edge cases.
- **Full Regression Suite (`scripts/run-tests.sh`):** **24 / 24 suites passed (397 / 397 assertions)**.
- **CLI E2E Suite (`scripts/test-cli-e2e.sh`):** **6 / 6 benchmarks passed**.

---

## 3. Observations & Limitations

- **Syntactic Canonicalization Note:** When a conjunction contains multiple literals with the *same* predicate (e.g., `Parent($y, $z) AND Parent($x, $y)`), `vars_to_indices` followed by `sort-atom` depends on the input order of variables (`$y -> (var 0)` gives `((Parent (var 0) (var 1)) (Parent (var 2) (var 0)))`, whereas `$x -> (var 0)` gives `((Parent (var 0) (var 1)) (Parent (var 1) (var 2)))`). Full graph-isomorphism canonical labeling across same-predicate variable permutations is documented as a known syntactic-vs-canonical boundary.
- **MORK Compatibility:** Standard `count` sink was used instead of `count-fast` so the harness runs identically on both bundled `bin/mork` and local `MORK/target/release/mork`.

---

## 4. Next Milestone

**M2 — Audit and Strengthen Abstraction and Specialization:** Implement `src/abstraction/` (`abstraction.metta`, `valuation.metta`, `specialization.metta`) and strengthen WARMR's candidate refinement to support variable reuse, shared variables, constants, repeated variables, and WRMODE constraints.
