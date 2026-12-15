# Milestone 3 Report — Connected Conjunction Expansion

## 1. Objective & Scope
Implement connected conjunction expansion in WARMR (`src/conjunction/`) modeled on Pattern-miner-mm2's iterative level-wise expansion (`conjunction-expansion-triplet.metta`, `candidate-patterns.metta`, `iterative-miner.metta`), extended for:
1. Multi-arity connected clause joining (arities 1..4) with shared/repeated variable detection and fresh variable allocation.
2. Canonical sorting, duplicate-clause removal, and indexed variable normalization (`sort-atom`, `unique-atom`, `indices_to_vars`, `vars_to_indices`).
3. Key-variable position tracking across canonical reordering (`($canon_body $new_key_var)`).
4. Dual-mode support evaluation (`complete_match` vs `key_projected`) compatible with bundled `bin/mork` (using standard `count`, not `count-fast`).
5. Optional declarative `WRMODE` language-bias gating (`CONJ_USE_BIAS TRUE`), `CE_DROP_ABSTRACT TRUE` 3-clause variable triangle pruning, minimum-support pruning, and `MAX_LENGTH` termination.

## 2. Files Added / Modified
- `src/conjunction/connectedness.metta`:
  - `conn_prepare_vars_fn`, `conn_compute_fresh_fn`, `conn_unroll_existing_fn` (`indexed_vars_in_expr` + `car-atom`/`cdr-atom` unrolling into `conn_var_choice`).
  - `conn_schedule_variants_fn`, `conn_classify_shapes_fn` (`is_var` + `eq_i32` same-var checks), `conn_emit_a12_fn`, `conn_emit_a34_fn`, `conn_cleanup_fn`.
- `src/conjunction/conjunction-support.metta`:
  - `conj_abstract_check_fn`: optional 3-clause variable-only redundancy filter gated by `(CE_DROP_ABSTRACT TRUE)` using `ne_i32`.
  - `conj_eval_complete_fn`: MM2-aligned `complete_match` valuation count via `count`.
  - `conj_eval_key_fn` + `conj_tag_*` (`c110..c129`): builds variable-free `(kv i)` safe tags so `indices_to_vars` binds only the projected `$key_var` without grounding `$conjunct`, then counts distinct witness keys via `count` with zero-fallback and complete temporary witness cleanup.
- `src/conjunction/conjunction-expansion.metta`:
  - Optional `WRMODE` bias seed generators (`CONJ_USE_BIAS TRUE`) under `(warmr_conj c005 ...)`, running strictly after `src/language-bias.metta` (`warmr 110..149`).
  - Recursive level-wise search loop `conj_cycle_fn` -> `conj_eval_dispatch_fn` -> `conj_filter_fn` (`ge_i64`) -> `conj_depth_gate_fn` (`lt_i64`, emitting `(conj_expanded_final ...)` at `MAX_LENGTH`) -> `conj_expand_step_fn` -> canonicalization (`c310..c335`) -> growth check (`gt_i64` & `le_i64`) -> `conj_queue_next_fn`.
- `tests/m3-conjunction-expansion-test.metta`: 2/3/4-clause connected chain (`step` DAG up to length 4 + `conj_expanded_final`), `Task.pdf` `Parent` chain (`3`) and branch (`7`), `Inheritance` conjunctions and pruned combinations.
- `tests/m3-conjunction-key-bias-test.metta`: `CONJ_USE_BIAS TRUE` + `key_projected` mode on `benchmarks/ugly-sodaDrinker.metta` (`MIN_SUPPORT 5`, `MAX_LENGTH 3`), verifying L1=5, L2=9, L3=6 frequent patterns and absent unsupported combinations.
- `tests/m3-conjunction-key-remap-test.metta`: verifies `key_var` remapping when `Child` sorts before `Parent` (`k-l2-child-parent-kv` -> key support 2 vs 3 column-0 bindings), `Task.pdf` `key_projected` counts (`2` vs `4`), and `CE_DROP_ABSTRACT TRUE` pruning of 3-clause `rel` triangles.

## 3. Key Implementation & MORK Findings
1. **Priority string length ordering**: PathMap orders symbols by `Arity`, then `SymbolSize`, then bytes. All conjunction expansion priorities were standardized to 4-char `cDDD` tags under `warmr_conj` (`"warmr" < "warmr_conj"`), ensuring bias compilation (`warmr 110..149`) finishes first and internal step priorities (`c110..c129`) never sort after `c115..c119`.
2. **Quoting compound terms in `append` vs `cons`**: Inside MORK `pure`, `(cons (kv $vi) (' $aa))` fails because `pure` attempts to evaluate `(kv $vi)` as a pure function; `(append (' (((kv $vi)) $aa)))` avoids evaluation and works uniformly for both compounds and symbols.
3. **Final emission before state retraction**: `conj_depth_gate_fn` passes `$sup` through `conj_can_expand` into `conj_gate_branch_fn` so `conj_stop_expand` emits `(conj_expanded_final $s $c $sp)` when reaching `MAX_LENGTH`.

## 4. Verification Results
Command: `MORK_BIN=bin/mork ./scripts/run-tests.sh`
- `tests/m3-conjunction-expansion-test.metta`: **8 / 8 assertions PASS** (`2365 ms`)
- `tests/m3-conjunction-key-bias-test.metta`: **21 / 21 assertions PASS** (`448 ms`)
- `tests/m3-conjunction-key-remap-test.metta`: **5 / 5 assertions PASS** (`17880 ms`)
- Full suite regression: **28 / 28 suites passed, 455 / 455 assertions passed (100%)**.

## 5. Known Limitations & Next Milestone
- Without support caching, repeated structural candidates evaluated across symmetric parent expansions re-run MORK `count` queries (~17.9s on multi-binary predicate L3 `key_projected` graph).
- **Next Milestone (M4)**: Implement deterministic support caching (`support-cache` with hit/miss counters, cached vs uncached modes, run-scoped invalidation) in `src/support-calc.metta` and `src/conjunction/conjunction-support.metta`.
