# Milestone 6 Report — Empirical and Estimated Truth Values

## 1. Objective & Scope
Implement second-order Beta-binomial empirical and estimated truth-value representations under `src/surprisingness/truth-values/` following Paper B (Geisweiller & Goertzel) and Pattern-miner-mm2's truth-value semantics (`DEFAULT_K = 800.0`, `CONF_MAX = 0.9999998`, prior Beta(1,1)), supporting standalone `EMPTV` / Beta / `mk_stv` / `avrg_tv` calls as well as full integration with M5's partition pipeline.

## 2. Files Added
- `src/surprisingness/truth-values/empirical-truth.metta`:
  - Computes `EMPTV(strength, confidence)` for patterns (`emp-tv-of`) and partition blocks (`block-tv-of`) with `universe_count(X) = DB-SIZE^|X|`, `strength(X) = supp(X)/universe_count(X)`, and `confidence(X) = 0.1 * uc / (uc + 800.0)` (`warmr_surp s140..s157`), plus zero-universe guard.
- `src/surprisingness/truth-values/estimated-truth.metta`:
  - Implements count <-> confidence conversions (`confidence_to_count`), Beta(alpha, beta) mean/variance moments, moment-matching mixture averaging (`avrg_tv`) using reused `DEF` walkers across Pass 1 (`pro-tv-wout-joint-of`) and Pass 2 (`do-ji-tv-est-of`), `mk_stv` mode reconstruction (normal + all 3 degenerate edge branches + zero-variance fallback), and joint-independence scaling (`ji-tv-est-of`, `est-tv-of`) (`warmr_surp s125, s160..s240`).
- `tests/m6-truth-values-test.metta` (7 assertions), `tests/m6-truth-values-small-woman-test.metta` (1 assertion), `tests/m6-emp-small-db-test.metta` (3 assertions).

## 3. Key Verification Numbers
- **Empirical Truth Values (`emp-tv-of`)**:
  - Small dataset (`DB-SIZE 4`, `man & ugly`, `supp=1`): `(EMPTV 0.0625 0.00196078431372549)` (exact match with MM2).
  - `ugly-sodaDrinker` (`DB-SIZE 60`): 3-clause (`supp=5`) -> `(EMPTV 2.3148148148148147e-5 0.09963099630996311)`; 2-clause (`supp=5`) -> `(EMPTV 0.001388888888888889 0.08181818181818183)`; zero-support -> `(EMPTV 0.0 0.08181818181818183)`.
- **Estimated Truth Values (`est-tv-of`) on `benchmarks/ugly-sodaDrinker.metta` (`DB-SIZE 60`)**:
  - `ugly & man & sodaDrinker`: **`(STV 0 0.00027229280235977334)`** (exact 16-digit match with MM2 `est-tv-pipeline-test`).
  - `woman & human & sodaDrinker`: **`(STV 0 0.0002141712796459233)`** (exact 16-digit match with MM2 `est-tv-woman-human-soda-test`).
- **Beta / `mk_stv` Edge Cases**:
  - Normal case `(0.5, 0.01)` -> `(STV 0.5 0.0267639902676399)`
  - Zero-variance guard `(0.5, 0.0)` -> `(STV 0.5 0.9999998)`
  - Degenerate `alpha > 1, beta <= 1` (`0.95, 0.005`) -> `(STV 1 0.00805951642901427)`
  - Degenerate `alpha <= 1, beta <= 1` (`0.1, 0.08`) -> `(STV 0.1 0.0001249843769528809)`

## 4. Verification Results
- `tests/m6-truth-values-test.metta`: **7 / 7 PASS** (`171 ms`)
- `tests/m6-truth-values-small-woman-test.metta`: **1 / 1 PASS** (`184 ms`)
- `tests/m6-emp-small-db-test.metta`: **3 / 3 PASS** (`67 ms`)
- Full suite regression (`MORK_BIN=bin/mork ./scripts/run-tests.sh`): **36 / 36 suites passed, 505 / 505 assertions passed (100%)**.

## 5. Known Limitations & Next Milestone
- Deterministic `EMPTV` scaling follows MM2's non-bootstrapped exact count formulas (`0.1 * count_to_confidence(uc)`).
- **Next Milestone (M7)**: Implement Jensen-Shannon divergence (`jsd_divergence`) and distance (`jsd_distance = sqrt(JSD)`) under `src/surprisingness/jsd/` and verify exact parity against MM2's `upstream/surp` JSD tests.
