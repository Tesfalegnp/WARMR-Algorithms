# Milestone 11 — Equivalence and Comparative Benchmarks

## 1. Experimental Alignment & Provenance

- **WARMR Repository Commit:** `6ed28b7` (`feat/complete-warmr-adoption`)
- **Pattern-miner-mm2 Commit (Read-Only Reference):** `153afda` (`main`)
- **WARMR Primary MORK Binary:** `bin/mork` (`MORK_BIN=/home/hope/Projects/warmr-experiment/bin/mork`)
- **Pattern-miner-mm2 MORK Binary:** `/home/hope/Projects/MORK/target/release/mork` (required because `Pattern-miner-mm2` depends on `count-fast` and `substitute`; WARMR was also benchmarked under release `mork` in Experiment C to isolate binary vs. algorithmic effects)
- **Benchmark Harness:** [`scripts/run-m11-benchmarks.py`](file:///home/hope/Projects/warmr-experiment/scripts/run-m11-benchmarks.py)
- **Machine-Readable Artifacts:**
  - [`reports/benchmarks/m11-results.json`](file:///home/hope/Projects/warmr-experiment/reports/benchmarks/m11-results.json)
  - [`reports/benchmarks/m11-patterns-comparison.csv`](file:///home/hope/Projects/warmr-experiment/reports/benchmarks/m11-patterns-comparison.csv)
  - [`reports/benchmarks/m11-surprisingness-comparison.csv`](file:///home/hope/Projects/warmr-experiment/reports/benchmarks/m11-surprisingness-comparison.csv)
  - [`reports/benchmarks/m11-performance-benchmark.csv`](file:///home/hope/Projects/warmr-experiment/reports/benchmarks/m11-performance-benchmark.csv)

> [!IMPORTANT]
> **Aligned Fixture Discovery:** `Pattern-miner-mm2/data/ugly-sodaDrinker.metta` contains 59 `Inheritance` facts (omitting `(Inheritance Allen human)`), whereas `warmr-experiment/benchmarks/ugly-sodaDrinker.metta` contains 60 facts. To ensure both systems run on the exact same database facts, Experiments A, B, and C pass `warmr-experiment/benchmarks/ugly-sodaDrinker.metta` (60 facts) identically to both WARMR and `Pattern-miner-mm2`.

---

## 2. Experiment A — Frequent-Pattern Equivalence

### A1. `ugly-sodaDrinker` (60 facts, `MIN_SUPPORT = 5`, `MAX_LENGTH / MAX_SIZE = 3`)

| Configuration | Support Mode | Total Frequent | Grounded Domain `{1,3}` | Support Mismatches |
| :--- | :--- | :---: | :---: | :---: |
| WARMR Core (`mm2-bias.metta`) | `key_projected` | 20 (`L1=5, L2=9, L3=6`) | 11 | 0 |
| WARMR Conjunction (`CONJ_USE_BIAS TRUE`) | `key_projected` | 20 (`L1=5, L2=9, L3=6`) | 11 | 0 |
| WARMR Conjunction (`CONJ_USE_BIAS TRUE`) | `complete_match` | 20 (`L1=5, L2=9, L3=6`) | 11 | 0 |
| `Pattern-miner-mm2` (`root = (Inheritance $x $y)`) | `complete_match` | 28 (`11` grounded, `17` abstract `(var k)`) | 11 | 0 |

- **Exact Matches & Semantic Notes:**
  - WARMR Core and WARMR Conjunction (`key_projected`) match on all 20 frequent patterns and supports (`warmr_core_vs_conj_kp_exact = true`).
  - `Pattern-miner-mm2`'s `conjunction-expansion-triplet.metta` persists level 1 (`iterative-candidate-pattern`) and `MAX-SIZE = 3` (`expanded-conjunct`) while not emitting intermediate size-2 atoms into the same output relation. Within levels `{1, 3}` and the constant-grounded `mm2-bias` domain (`(Inheritance (var 0) <const>)`), canonical pattern sets and supports match **11 / 11 (100%, zero mismatches)** (`Classification A / B`).
  - The 17 extra MM2 patterns contain ungrounded variable arguments such as `((Inheritance (var 0) (var 1)) ...)` excluded by WARMR's mode declaration `(+ person, # class)` (`Classification D` — language-bias restriction).

### A2. `task-family` (5 `Parent` facts, `MIN_SUPPORT = 2`, `MAX_LENGTH = 2`)

Target 2-hop chain `((Parent (var 0) (var 1)) (Parent (var 1) (var 2)))` with aligned uppercase `Parent` bias:
- **WARMR Core (`key_projected`):** `2` (distinct keys: `Abel`, `Bereket`)
- **WARMR Conjunction (`key_projected`):** `2` (distinct keys: `Abel`, `Bereket`)
- **WARMR Conjunction (`complete_match`):** `3` (`(Abel, Hana, Sami)`, `(Abel, Hana, Lidiya)`, `(Bereket, Sara, Noah)`)
- **`Pattern-miner-mm2` (`complete_match`):** `3`

**Finding:** Exact match under aligned support mode (`complete_match`: `3 == 3`, `Classification B`); expected semantic separation between distinct-key support (`2`) and complete substitution count (`3`) (`Classification D`).

### A3. `deep-chain` (`step` DAG, `MIN_SUPPORT = 2`, `MAX_LENGTH / MAX_SIZE = 4`)

- **WARMR Core (strict chain bias):** 4 patterns (`L1..L4` chains).
- **WARMR Conjunction (`complete_match`, variable-only bias):** 134 total frequent patterns (`110` at level 4).
- **`Pattern-miner-mm2` (`complete_match`):** 232 patterns across level 1 & level 4 (`229` at level 4 total; `99` variable-only without constant seeds `n0`/`n2`).
- **Overlapping Level-4 Variable-Only Comparison:**
  - Shared patterns: **99 / 99**, **0 support mismatches** (`level_4_support_mismatches = []`).
  - Missing from WARMR (among MM2 variable-only level-4 patterns): **0**.
  - Extra in WARMR: **11** multi-branch diamond/sink join topologies at depth 4 (e.g., `((step (var 0) (var 1)) (step (var 0) (var 2)) (step (var 3) (var 1)) (step (var 3) (var 2)))` with support 11), which WARMR's variable-sharing conjunction generator explores while MM2 omits them (`Classification D` — expansion candidate coverage difference).

---

## 3. Experiment B — Surprisingness Equivalence

### B1. 4-Fact Sanity (`DB-SIZE = 4`, `((Inheritance (var 0) man) (Inheritance (var 0) ugly))`, support `1`)

| Quantity | WARMR (`bin/mork`) | `Pattern-miner-mm2` (`release mork`) | Abs Diff | Class |
| :--- | :---: | :---: | :---: | :---: |
| `isurp` | `0.0` | `0.0` | `0.0` | A |
| `EMPTV` | `(0.0625, 0.00196078431372549)` | `(0.0625, 0.00196078431372549)` | `0.0` | A |
| `STV` | `(0.12499999999999163, 0.0001249843769528809)` | `(0.12499999999999163, 0.0001249843769528809)` | `0.0` | A |
| `jsd_distance` (`jsd-surp-of` in MM2) | `0.30267186024314063` | `0.30267186024314063` | `0.0` | A |

### B2. `ugly-sodaDrinker` (`DB-SIZE = 60`, Same 60-Fact Corpus)

| Pattern | Norm | Method | WARMR Score | MM2 Score | Abs Diff | Class |
| :--- | :---: | :--- | :---: | :---: | :---: | :---: |
| `man & ugly & sodaDrinker` (`5`) | `FALSE` | `isurp` | `1.9290123456790123e-05` | `1.9290123456790123e-05` | `0.0` | A |
| `man & ugly & sodaDrinker` (`5`) | `FALSE` | `jsd_distance` | `0.8507324751176143` | `0.8507324751176143` | `0.0` | A |
| `man & ugly & sodaDrinker` (`5`) | `TRUE` | `isurp` | `0.8333333333333334` | `0.8333333333333334` | `0.0` | A |
| `woman & human & sodaDrinker` (`5`) | `FALSE` | `isurp` | `1.5432098765432096e-05` | `1.5432098765432096e-05` | `0.0` | A |
| `woman & human & sodaDrinker` (`5`) | `FALSE` | `jsd_distance` | `0.8548398421184729` | `0.8548398421184729` | `0.0` | A |
| `woman & human & sodaDrinker` (`5`) | `TRUE` | `isurp` | `0.6666666666666665` | `0.6666666666666665` | `0.0` | A |
| `man & ugly` (`5`) | `FALSE` | `isurp` | `0.000925925925925926` | `0.000925925925925926` | `0.0` | A |
| `man & ugly` (`5`) | `FALSE` | `jsd_distance` | `0.8213846131395439` | `0.8213846131395439` | `0.0` | A |
| `man & ugly` (`5`) | `TRUE` | `isurp` | `0.6666666666666666` | `0.6666666666666666` | `0.0` | A |
| `man & human` (`10`) | `FALSE` | `isurp` | `0.001851851851851852` | `0.001851851851851852` | `0.0` | A |
| `man & human` (`10`) | `FALSE` | `jsd_distance` | `0.8291601904533846` | `0.8291601904533846` | `0.0` | A |
| `man & human` (`10`) | `TRUE` | `isurp` | `0.6666666666666666` | `0.6666666666666666` | `0.0` | A |

Estimated truth values `STV(strength, confidence)` across all 4 `ugly-sodaDrinker` patterns also matched MM2 bit-for-bit (`0.0` difference). Note also that MM2's `jsd-surp-of` emits Jensen-Shannon **distance** (`sqrt(D_JS)`), matching WARMR's `jsd-distance-of`, while WARMR additionally exposes `jsd-divergence-of` (`D_JS`).

### B3. Paper A (`Surprisingness_I` & `Surprisingness_II`)

WARMR verified exact Paper A calculations (`Surp_I(A,B) = 0.7999999999999998`, `Surp_I(X,Y,Z) = 0.68`, plus Example 2 `Surp_II`). `Pattern-miner-mm2` does not implement Paper A's measures (`Classification E` — not present in reference repository).

---

## 4. Experiment C — Computational Cost ($n = 5$ Repeated Runs)

All timings and Peak Resident Set Size (RSS KB) were measured with `/usr/bin/time -v` across 5 consecutive invocations per configuration:

| Configuration | Binary | Dataset & Thresholds | Mean Runtime ± SD (ms) | Mean RSS (KB) | Max RSS (KB) | Counts (Cand / FreqW / Conj / Surp) | Cache Hits / Misses |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| WARMR Core (uncached) | `bin/mork` | `ugly-sodaDrinker` (`5, 3`) | `38.42 ± 3.08` | `7018.4` | `7152` | `24 / 20 / 0 / 0` | `0 / 0` |
| WARMR Core (cached) | `bin/mork` | `ugly-sodaDrinker` (`5, 3`) | `36.33 ± 2.16` | `7060.0` | `7080` | `24 / 20 / 0 / 0` | `0 / 0` |
| WARMR Conj (uncached) | `bin/mork` | `ugly-sodaDrinker` (`5, 3`) | `126.13 ± 12.47` | `7730.4` | `7844` | `24 / 20 / 20 / 0` | `0 / 0` |
| WARMR Conj (cached) | `bin/mork` | `ugly-sodaDrinker` (`5, 3`) | `142.23 ± 20.90` | `7712.8` | `7812` | `24 / 20 / 20 / 0` | `0 / 25` |
| WARMR Conj (cached) | `release mork` | `ugly-sodaDrinker` (`5, 3`) | `188.03 ± 37.86` | `7727.2` | `7832` | `24 / 20 / 20 / 0` | `0 / 25` |
| `Pattern-miner-mm2` (cached) | `release mork` | `ugly-sodaDrinker` (`5, 3`) | `985.84 ± 334.05` | `9340.8` | `9444` | `MM2 internal` | `—` |
| `Pattern-miner-mm2` (uncached) | `release mork` | `ugly-sodaDrinker` (`5, 3`) | `796.51 ± 116.31` | `9324.0` | `9432` | `MM2 internal` | `—` |
| WARMR Full (`conj+isurp+rank`) | `bin/mork` | `ugly-sodaDrinker` (`5, 3`) | `1047.72 ± 20.65` | `14743.2` | `14820` | `24 / 20 / 20 / 20` | `0 / 25` |
| WARMR Core (cached) | `bin/mork` | `deep-chain` (`2, 4`) | `26.97 ± 1.89` | `7027.2` | `7152` | `5 / 4 / 0 / 0` | `0 / 0` |
| `Pattern-miner-mm2` (cached) | `release mork` | `deep-chain` (`2, 4`) | `1773.75 ± 62.03` | `10274.4` | `10360` | `MM2 internal` | `—` |

### Key Performance Observations

1. **Bias-Gated WARMR vs. Exhaustive MM2 Specialization:** On `ugly-sodaDrinker`, mode-directed WARMR Core completes in `~36–38 ms` (~7 MB RSS), and WARMR Bias-Seeded Conjunction Expansion completes in `~126–142 ms` (`bin/mork`) / `~188 ms` (`release mork`, ~7.7 MB RSS), compared to `Pattern-miner-mm2`'s `~797–986 ms` (~9.3 MB RSS) under the same release MORK binary — roughly **5x faster** when mining grounded bias-directed conjunctions. On `deep-chain`, WARMR Core (`~27 ms`) prunes non-chain topologies via declarative modes whereas MM2's exhaustive structural expansion evaluates `229` depth-4 graphs (`~1774 ms`).
2. **Cache Overhead vs. Benefit on Cold Single-Run Mining:** For cold single runs with 25 distinct conjunction evaluations (`ugly-sodaDrinker`), WARMR Conj caching records `0` cache hits and `25` misses, adding minor AtomSpace write overhead (`142 ms` cached vs `126 ms` uncached). Caching shines when queries repeat across warm-started scopes or partition block-support lookups in surprisingness scoring (`M4` / `M5`).
3. **Full End-to-End Pipeline Overhead:** Evaluating ISurp across all 20 frequent patterns (`M5` + `M9` + `M10` ranking/metrics) accounts for the jump from `142 ms` (`7.7 MB` RSS) to `1048 ms` (`14.7 MB` RSS), dominated by 12-stage partition generation, equality probability estimation, and pairwise competition ranking.
