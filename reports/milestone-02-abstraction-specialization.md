# Milestone 2 — Abstraction, Valuation, and Mode-Compatible Specialization Report

**Date:** 2026-12-15  
**Branch:** `feat/complete-warmr-adoption` (from `e7b0bf9`)

---

## 1. What Was Investigated & Changed

1. **Language Bias Extension (`src/language-bias.metta`):**
   - Added `(valid_mode_symbol ± input_or_output)` so WRMODE declarations can express flexible slots (`±`) that act as both `+` (existing variable reuse) and `-` (fresh variable introduction), matching Dehaspe & Toivonen (1999) §2.3.1.
2. **Variable Extraction & Shallow Abstraction (`src/abstraction/abstraction.metta`):**
   - Implemented `extract_vars_req` using `vars_to_indices`, `indexed_vars_in_expr`, and a self-rescheduling recursive path walker covering arities 1–4 and nested expressions.
   - Implemented `shallow_abstract_req` (1-level deep expression abstraction replacing direct child arguments with `(var ($idx 1)), (var ($idx 2)), ...` while keeping atoms and variables unchanged).
3. **Database Valuation (`src/abstraction/valuation.metta`):**
   - Implemented `valuation_req` supporting both raw database facts and `(FACT ...)` wrappers, emitting `(valuation_binding ...)` for concrete bindings plus the uninstantiated variable option, and optionally forwarding to shallow abstraction (`AUTO_SHALLOW_ABSTRACT TRUE`).
4. **Strengthened Mode-Directed & Valuation-Guided Specialization (`src/abstraction/specialization.metta`):**
   - Implemented `refine_mode_req` supporting arbitrary variable reuse across `$types`, repeated variables within a literal (e.g. `(parent (var 0) (var 0))`), cyclic/reverse joins (`(parent (var 0) (var 1)) (parent (var 1) (var 0))`), fresh output variables (`-`, `±`), constants (`#`), and arities 1–4.
   - Routes every generated `raw_candidate` through `src/canonicalize.metta` Stages `230..234` for sorting, duplicate elimination, alpha-renaming, and `candidate_pool` deduplication.
   - Implemented `specialize_from_valuation_req` supporting constant instantiation, variable equating, and shallow expression specialization normalized via `indices_to_vars` -> `vars_to_indices`.

---

## 2. Test Results

- **M2 Suite (`tests/m2-abstraction-specialization-test.metta`):** **24 / 24 assertions PASSED** (plus `TEST-ABSENT` negative type-enforcement assertion verified).
- **Full Regression Suite (`scripts/run-tests.sh`):** **25 / 25 suites passed (421 / 421 assertions)**, including `bias-test.metta` (34/34) and `candidate-test.metta` (20/20).

---

## 3. Observations & Limitations

- Priority coordination in MORK required placing shallow abstraction (`warmr 179..181`) strictly after `val_to_shallow_abstract` (`warmr 178`) and before `spec_a2_shallow` (`warmr 198`), and making the recursive `ev_walk_step_fn` self-rescheduling.
- `sort-atom` in MORK orders expressions by PathMap arity and symbol byte length (`Arity(2) < Arity(3) < Arity(5)`, and `SymbolSize(5) < SymbolSize(6)`), which deterministically orders literals prior to `vars_to_indices` left-to-right re-indexing.

---

## 4. Next Milestone

**M3 — Connected Conjunction Expansion:** Implement `src/conjunction/` (`conjunction-expansion.metta`, `connectedness.metta`, `conjunction-support.metta`) supporting arbitrary connected conjunctions (2-clause, 3-clause, 4-clause+) with shared-variable detection, canonical indexing, deduplication, support evaluation (both key-projected and complete-match modes), minimum-support pruning, optional WRMODE gating, and cache integration hooks.
