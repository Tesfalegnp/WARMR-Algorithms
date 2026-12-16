# Milestone 7 Report — Jensen-Shannon Divergence and Distance

## 1. Objective & Scope
Implement Beta-CDF discretization, symmetric Kullback-Leibler divergence (base-2 bits), Jensen-Shannon divergence (`jsd-divergence-of`), and Jensen-Shannon distance (`jsd-distance-of = sqrt(JSD)`), matching Pattern-miner-mm2's validated `upstream/surp` JSD suite while explicitly distinguishing divergence from distance across APIs and outputs.

## 2. Files Added
- `src/surprisingness/jsd/distributions.metta`:
  - `beta_cdf_f64` CDF discretization across `bins` intervals ($x_k = k / \text{bins}$), plus `average-cdf` midpoint distribution `M = 0.5 * (P + Q)` with explicit length-mismatch detection (`jsd-average-cdf-size-mismatch`) (`warmr_surp s296..s314`).
- `src/surprisingness/jsd/divergence.metta`:
  - Base-2 discrete KLD computation from CDF bin differences (`log2_f64`, `1e-32` zero-mass guards, `jsd-kld-size-mismatch` guard) and symmetric Jensen-Shannon divergence `D_JS(P || Q) = 0.5 * (KLD(P || M) + KLD(Q || M))` clamped `>= 0.0` (`warmr_surp s315..s325`).
- `src/surprisingness/jsd/distance.metta`:
  - Computes Jensen-Shannon distance `sqrt(D_JS)` in `[0, 1]`, emitting `jsd-distance-of`, MM2-compatible `do-jsd-of`, `jsd-surp-of`, `jsd-divergence-pattern-of`, and `surp_result jsd` (`warmr_surp s326..s330`).
- `tests/m7-jsd-test.metta` (14 assertions) & `tests/m7-jsd-e2e-test.metta` (5 assertions).

## 3. Key Verification Numbers
- **MM2 Component Parity (`tests/m7-jsd-test.metta`)**:
  - `beta-cdf` `(STV 0.5 0.1)`, `bins=2`: `(0.5000000000000238 1.0)` (exact match).
  - `average-cdf` `(0.2 0.6 1.0)` vs `(0.4 0.7 1.0)`: `(0.30000000000000004 0.6499999999999999 1.0)` + length mismatch guard.
  - `do-jsd` identical `(STV 0.5 0.1)`: divergence `0.0`, distance `0.0`.
  - `do-jsd` `(STV 0.3 0.1)` vs `(STV 0.7 0.1)` (`bins=4`): distance = **`0.9994540468031129`** (exact match with MM2) and symmetric under argument swap `(STV 0.7 0.1)` vs `(STV 0.3 0.1)`.
- **Uncertainty Sensitivity (`(EMPTV 0.6 c)` vs `(STV 0.4 c)`, `bins=10`)**:
  - Low confidence (`c = 0.01`): divergence = `0.17593876126387129`, distance = `0.41945054686324024`.
  - High confidence (`c = 0.9`): divergence = `1.0`, distance = `1.0`.
- **Full End-to-End Pipeline (`benchmarks/ugly-sodaDrinker.metta`, `DB-SIZE 60`)**:
  - `ugly & man & sodaDrinker`: divergence = `0.7237457442197422`, distance = **`0.8507324751176143`**.

## 4. Verification Results
- `tests/m7-jsd-test.metta`: **14 / 14 PASS** (`246 ms`)
- `tests/m7-jsd-e2e-test.metta`: **5 / 5 PASS** (`274 ms`)
- Full suite regression (`MORK_BIN=bin/mork ./scripts/run-tests.sh`): **38 / 38 suites passed, 524 / 524 assertions passed (100%)**.

## 5. Next Milestone
- **M8**: Implement `Surprisingness_I` and `Surprisingness_II` from Paper A (Ke et al.) under `src/surprisingness/surp-i.metta` and `src/surprisingness/surp-ii.metta`, validated against the numerical examples and missing-sub/superpattern edge cases in Paper A.
