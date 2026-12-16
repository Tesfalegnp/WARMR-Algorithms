# Milestone 5 Report — Independence-Based Surprisingness (ISurp)

## 1. Objective & Scope
Implement the complete 12-stage modular Independence-Based Surprisingness (`ISurp`) engine under `src/surprisingness/isurp/`, aligned mathematically with Paper B (Geisweiller & Goertzel) and Pattern-miner-mm2's validated `isurp` pipeline, compatible with bundled `bin/mork` (`count` rather than `count-fast`), integrated with M4's run-scoped `support_cache`, and accepting both MM2 `(INPUT PATTERN ...)` and WARMR canonical `(ISURP_PATTERN ...)` inputs.

## 2. Files Added
- `src/surprisingness/isurp/partitions.metta`: trivial 1-clause guard (`skipped_single_clause`), MORK `(partitions ...)` enumeration, partition and block expansion (`warmr_surp s030..s037`).
- `src/surprisingness/isurp/block-support.metta`: deduplicated block support via standard MORK `count`, optional `SUPPORT_CACHE TRUE` / `CACHE_RUN_ID` sharing with `complete_match` cache entries, and optional `AUTO` empirical support computation (`warmr_surp s040..s049`).
- `src/surprisingness/isurp/abstractness.metta`: syntactic abstractness ranking per joint variable (open-clause count weighted `1e15`, smaller block size priority `5e12 - size * 1e12`, larger empirical support tie-breaker) (`warmr_surp s060..s079`).
- `src/surprisingness/isurp/equality-probability.metta`: recursive compound-term scanning (`is_exp` + `DEF` child walker) for joint variable discovery across partition blocks, connected block counts, `eq-var-factor`, and `eq-prob-of = 1 / DB-SIZE^sum(b(v)-1)` (or `1.0` with no joint variables) (`warmr_surp s050..s059, s086..s089`).
- `src/surprisingness/isurp/independence-estimation.metta`: block probabilities `supp(B) / DB-SIZE^|B|`, partition product `pro-prob-wout-joint-of`, joint-independence estimate `ji-prob-est-of`, and ordered partition list collection `do-ji-prob-of` (`warmr_surp s080..s085, s090, s100..s103`).
- `src/surprisingness/isurp/empirical-probability.metta`: empirical pattern probability `supp(P) / DB-SIZE^|P|` (`warmr_surp s110..s112`).
- `src/surprisingness/isurp/interval.metta`: `[min, max]` expectation interval `ji-prob-est-interval-of` (`warmr_surp s115..s119`).
- `src/surprisingness/isurp/isurp.metta`: MM2 & WARMR input normalization (`vars_to_indices` prior to `,` stripping so De Bruijn indices never shift), interval distance, raw vs normalized (`max(emax, emp)` with zero guard), `(isurp-of $pat $score)`, and `(surp_result isurp ...)` (`warmr_surp s005..s015, s108, s120..s130`).
- Tests:
  - `tests/m5-isurp-test.metta` (7 assertions)
  - `tests/m5-isurp-norm-coupled-test.metta` (11 assertions)
  - `tests/m5-isurp-normalization-test.metta` (3 assertions)

## 3. Key Verification Numbers
- **4-fact sanity check (`DB-SIZE 4`, `man & ugly`, `supp=1`)**:
  - Block supports: `2`, `2`
  - `pro-prob-wout-joint-of`: `0.25`
  - `eq-prob-of`: `0.25`
  - `ji-prob-est-interval-of`: `[0.0625, 0.0625]`
  - `emp-prob-pbs-of`: `0.0625`
  - `isurp-of`: **`0.0`** (exact match with MM2)
- **`benchmarks/ugly-sodaDrinker.metta` (`DB-SIZE 60`)**:
  - 2-clause `man & ugly` (`AUTO` support = `5`): `isurp-of` = **`0.000925925925925926`** (exact match with MM2)
  - 3-clause `man & ugly & sodaDrinker` (`supp=5`, `NORMALIZATION FALSE`): `emp-prob-pbs-of` = `2.3148148148148147e-5`, interval `[1.2860082304526748e-6, 3.858024691358025e-6]`, `isurp-of` = **`1.9290123456790123e-5`** (exact match with MM2)
  - 3-clause (`NORMALIZATION TRUE`): `isurp-of` = **`0.8333333333333334`** (`5/6`, exact match with MM2)
  - Abstractness tie-breaking: `most-abstract-block` selects `((Inheritance (var 0) sodaDrinker))` (`support = 10`) over 2-clause block (`support = 5`).
- **Disjoint & Nested Compound Patterns**:
  - `TagA(X) ^ TagB(Y)` (no joint vars): `eq-prob-of = 1.0`, `isurp-of = 0.0`.
  - Deeply nested `(Inheritance (And (And (Person $x) man) (Or human sodaDrinker)) ...)`: recursive `is_exp` walker detects `(var 0)`, yielding `eq-prob-of = 0.25`, `isurp-of = 0.03125`.

## 4. Verification Results
- `tests/m5-isurp-test.metta`: **7 / 7 PASS** (`134 ms`)
- `tests/m5-isurp-norm-coupled-test.metta`: **11 / 11 PASS** (`126 ms`)
- `tests/m5-isurp-normalization-test.metta`: **3 / 3 PASS** (`135 ms`)
- Full suite regression (`MORK_BIN=bin/mork ./scripts/run-tests.sh`): **33 / 33 suites passed, 494 / 494 assertions passed (100%)**.

## 5. Known Limitations & Next Milestone
- Consistent with Paper B / MM2's `eq-prob` port, `eq-prob` uses `DB-SIZE ^ (b(v) - 1)` when combining connected blocks; `abstractness.metta` also materializes `most-abstract-block-support` for downstream inspection or value-count extensions.
- **Next Milestone (M6)**: Implement empirical and estimated Beta-binomial truth-value representations under `src/surprisingness/truth-values/`.
