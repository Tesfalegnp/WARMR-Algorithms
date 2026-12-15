# Milestone 4 Report — Support Cache and Run-Scoped Memoization

## 1. Objective & Scope
Implement deterministic, run-scoped, mode-aware support caching across both WARMR's candidate support evaluator (`src/support-calc.metta`) and the connected conjunction expansion support engine (`src/conjunction/conjunction-support.metta`, `src/conjunction/conjunction-expansion.metta`), without altering semantic outputs between cached (`SUPPORT_CACHE TRUE`) and uncached (`SUPPORT_CACHE FALSE`) runs.

## 2. Files Added / Modified
- `src/support-calc.metta`:
  - Added run-scoped cache key `(support_cache $scope key_projected (var 0) $canon $cnt)` via `(SUPPORT_CACHE TRUE|FALSE)`, `(CACHE_RUN_ID $id)` (default `default`), and `(SUPPORT_CACHE_INVALIDATE $scope)` (stages `warmr 303..304`, `307..309`, `325`, `332..334`, `341..343`).
  - Cache hits temporarily isolate `(candidate ...)` into `(candidate_cached_hold ...)` before witness emission (`310..319`) and restore it at `325` prior to relative support (`335`), preventing redundant witness scans while preserving identical outputs and zero orphan atoms.
  - Emits exact per-run counters `(support_cache_hits $scope $nh)` and `(support_cache_misses $scope $nm)` with zero-fallback at `334`.
- `src/conjunction/conjunction-support.metta` & `src/conjunction/conjunction-expansion.metta`:
  - Added cycle-integrated cache gate (`c106 conj_cache_hit`, `c107 conj_cache_miss`, `c127 conj_cache_store`), run-scope initialization and invalidation (`c003..c007`), standalone request coalescing & lookup `(conj_cached_eval_req $req_id $size $conjunct $key_var)` -> `(conj_cached_result $req_id $cnt)` (`c102..c104`, `c128`), and run-end hit/miss counters (`c950..c958`).
  - Cache key `(support_cache $scope $mode $key_var $conjunct $cnt)` includes support mode (`complete_match` vs `key_projected`) and projected key variable index so mode semantics never collide.
- `tests/m4-support-cache-test.metta`: 10 assertions covering `support-calc.metta` cache hits, misses, cache storage, cross-run scope isolation, `SUPPORT_CACHE_INVALIDATE`, candidate record restoration, and exact `support_cache_hits` / `support_cache_misses`.
- `tests/m4-support-cache-conj-test.metta`: 8 assertions covering conjunction expansion under `SUPPORT_CACHE TRUE`, mode isolation (`complete_match` = 3 vs `key_projected` = 2), invalidation, and standalone `conj_cached_eval_req` duplicate hit/miss resolution.

## 3. Verification Results
- `tests/m4-support-cache-test.metta`: **10 / 10 assertions PASS** (`57 ms`)
- `tests/m4-support-cache-conj-test.metta`: **8 / 8 assertions PASS** (`439 ms`)
- Cached vs uncached parity check (`SUPPORT_CACHE TRUE` vs `SUPPORT_CACHE FALSE` on `benchmarks/ugly-sodaDrinker.metta` with `CONJ_USE_BIAS TRUE`): identical sorted set of **20 `conj_frequent_pattern` results** (`TRUE`: `0` hits / `25` misses / `25` stored entries; `FALSE`: `0` hits / `0` misses / `0` stored entries).
- Full test suite (`MORK_BIN=bin/mork ./scripts/run-tests.sh`): **30 / 30 suites passed, 473 / 473 assertions passed (100%)**.

## 4. Known Limitations & Next Milestone
- Within a single level of conjunction expansion, duplicate identical `conj_pending` entries are already deduplicated by `AtomSpace`; cache hits occur across separate batches, stages (such as M5 block support evaluation), and repeated `(conj_cached_eval_req ...)` lookups.
- **Next Milestone (M5)**: Implement 12-stage independence-based surprisingness (`ISurp`) under `src/surprisingness/isurp/`.
