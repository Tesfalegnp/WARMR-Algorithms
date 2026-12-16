# Milestone 8 Report — Surprisingness_I and Surprisingness_II (Ke et al.)

## 1. Objective & Scope
Implement the two non-ISurp interestingness measures from Paper A (Ke et al., *"Surprisingness – A Novel Objective Interestingness Measure in Hypergraph Pattern Mining for Unsupervised Common Sense Learning"*), `Surprisingness_I` (`src/surprisingness/surp-i.metta`) and `Surprisingness_II` (`src/surprisingness/surp-ii.metta`), which were absent from `Pattern-miner-mm2`.

## 2. Files Added
- `src/surprisingness/surp-i.metta` (`warmr_surp s340..s358`):
  - Implements `Surp_I(S) = min |P(S) - prod P(B_j)| / prod P(B_j)` across all applicable non-trivial partitions where every component block $B_j$ exists with $P(B_j) > 0$.
  - Handles incomplete pattern databases safely by excluding partitions containing missing or zero-probability subpatterns (`no_applicable_partition` fallback), supports `SURP_PROB` and `conj_frequent_pattern` + `SURP_DENOM` inputs, and guards single-clause patterns (`skipped_single_clause`) and zero-support targets (`1.0`).
- `src/surprisingness/surp-ii.metta` (`warmr_surp s370..s391`):
  - Implements `Surp_II(S) = min |P(S) - P_sup(S*_i, S)| / P_sup(S*_i, S)` with `P_sup(S*_i, S) = P(S*_i) * P(B) / P(W)` over Type-2 abstraction superpatterns (explicit `type2-superpattern` declarations as well as optional `SURP_II_DISCOVER TRUE` taxonomy generalization discovery).
  - Returns explicit `Null` (`no_type2_superpattern`) when no valid Type-2 superpattern exists or when denominators $P(W)$ / $P_{\text{sup}}$ are zero.
- `tests/m8-surprisingness-i-ii-test.metta` (18 assertions covering Paper A Example 1, Section V.B corpus, 3-clause multi-partition & incomplete databases, zero-support, missing-all-partitions, single-clause guard, Paper A Example 2, multi-superpattern min selection, zero denominator, and absent superpattern `Null`).

## 3. Mathematical Verification vs Paper A
- **Paper A Example 1 (`Surp_I`)**:
  - `AB`: `0.0`, `AC`: `0.0`, `BC`: **`0.8`** (exact match).
- **Paper A Section V.B ($N = 10000$, via `conj_frequent_pattern` + `SURP_DENOM`)**:
  - `female & nurse`: `0.7999999999999999` (`0.8`, positive dependence)
  - `male & nurse`: `0.8` (negative dependence)
  - `female & singer` / `male & singer`: `0.0` (independence)
- **Paper A Example 2 (`Surp_II`)**:
  - Using exact formula $P_{\text{sup}}(M, S) = P(M)\cdot P(B)/P(W)$ (`0.00031 / 0.0002 * P(B)`):
    - `AB`: **`0.019354838709677365`** (~`1.94%`, confirming Paper A's printed `0.0000725` / `5.33%` was a typographical slip in `0.31 * 5 / 2 = 0.775`, i.e., `0.0000775`)
    - `AC`: **`0.01075268817204298`** (~`1.08%`)
    - `AD`: **`0.0035842293906809693`** (~`0.36%`)
  - Missing superpattern & $P(W) = 0.0$ both return **`Null`**.

## 4. Verification Results
- `tests/m8-surprisingness-i-ii-test.metta`: **18 / 18 assertions PASS** (`91 ms`)
- Full suite regression (`MORK_BIN=bin/mork ./scripts/run-tests.sh`): **39 / 39 suites passed, 542 / 542 assertions passed (100%)**.

## 5. Next Milestone
- **M9**: Build unified surprisingness dispatcher `src/surprisingness/surp.metta` with separately selectable methods (`isurp`, `jsd`, `surprisingness-i`, `surprisingness-ii`, `none`, `all`) and full structured provenance records.
