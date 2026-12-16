# Milestone 9 Report — Unified Surprisingness Interface

## 1. Objective & Scope
Implement `src/surprisingness/surp.metta`, a unified surprisingness dispatcher that exposes `isurp`, `jsd`, `surprisingness-i`, `surprisingness-ii`, `all`, and `none` (`frequency-only`) without silently combining scores across distinct mathematical definitions.

## 2. Files Added
- `src/surprisingness/surp.metta`:
  - Accepts `SURP_METHOD` / `INPUT SURP-MODE`, `SURP_PATTERN`, `INPUT INDEXED-PATTERN`, and optional `CONJ_SURP_AUTO TRUE` (`conj_frequent_pattern`).
  - Routes pattern evaluation strictly to active method(s) and publishes both `(surprisingness-of $method $pattern $score)` and full provenance records `(unified_surp_result (method ...) (pattern ...) (support ...) (expected ...) (actual ...) (score ...) (config ...) (status ...))` at `warmr_surp s920..s926`.
- `tests/m9-surp-interface-test.metta`: 9 assertions verifying `SURP_METHOD all` emits independent provenance-rich results for all four measures (`isurp = 1.9290123456790123e-5`, `jsd = 0.8507324751176143`, `surprisingness-i = 1.0`, `surprisingness-ii = Null` with `no_type2_superpattern`) plus `skipped_single_clause`.
- `tests/m9-surp-isolation-test.metta`: verifies single-method selection (`SURP_METHOD isurp`) suppresses non-selected methods (`jsd`, `surprisingness-ii`).

## 3. Verification Results
- `tests/m9-surp-interface-test.metta`: **9 / 9 PASS** (`389 ms`)
- `tests/m9-surp-isolation-test.metta`: **1 / 1 PASS** (`354 ms`)
- Full suite regression (`MORK_BIN=bin/mork ./scripts/run-tests.sh`): **41 / 41 suites passed, 552 / 552 assertions passed (100%)**.

## 4. Next Milestone
- **M10**: Integrate ranking, metrics, conjunction expansion, support caching, and surprisingness into the end-to-end WARMR pipeline (`src/evaluation/ranking.metta`, `src/evaluation/metrics.metta`, `scripts/run-warmr.sh`), preserving default frequent-only backward compatibility.
