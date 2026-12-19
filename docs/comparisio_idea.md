# Pattern Miner MM2 vs. WARMR: 10-Dimension Algorithmic Ideas & Feature Matrix

This document summarizes the **10 core algorithmic ideas and comparison dimensions** across **Pattern Miner MM2** (`/home/hope/Projects/Pattern-miner-mm2`), **Native WARMR**, and **WARMR MM2 Compatibility Mode** (`--compat mm2` in `/home/hope/Projects/warmr-experiment`).

---

## Summary Matrix

| # | Dimension | Pattern Miner MM2 | Native WARMR | WARMR `--compat mm2` |
|---:|---|---|---|---|
| **1** | **Pattern Representation & Canonicalization** | Indexed variables `(var 0)`, `(var 1)`, ...; `sort-atom`, `indices_to_vars`, `vars_to_indices` | Indexed variables `(var 0)` + `(const c)`; `sort-atom`, pair dedup, `indices_to_vars`, `vars_to_indices` | `sort-atom` -> `unique-atom` -> `indices_to_vars` -> `vars_to_indices` (`src/conjunction/utils.metta`) |
| **2** | **Candidate Generation & Search Strategy** | Valuation -> shallow abstraction -> pruned prefix specialization -> iterative nested mining -> connected conjunction expansion | Mode-directed refinement $\rho(Q)$ (`modeh`, `modeb`, `determination`, `+`, `-`, `#`) in level-wise BFS | Full MM2-compatible pipeline (`src/conjunction/candidate-abstraction.metta`, `src/conjunction/conjunction-expansion.metta`) |
| **3** | **Support Semantics & Output Depth** | Complete-match homomorphic valuations (`count-fast`); emits at exact `MAX-SIZE` | Key-projected distinct `(var 0)` (`positive_example $k`); emits cumulative levels `1..MAX_LENGTH` | Complete-match via MORK `count` over `$query`; emits at exact `MAX-SIZE` |
| **4** | **Surprisingness & Scoring** | `isurp-old`, modular `isurp`, `EMPTV`/`STV` (`avrg-tv`, `ji-tv-est`), Beta-CDF `jsd` (distance) | Frequency & rational `relative_support` only | `isurp-old`, `isurp`, `EMPTV`/`STV`, Beta-CDF `jsd` (distance + `jsd-divergence-of`) |
| **5** | **System-Specific Capabilities** | `count-fast` MORK sink; `not_subsumed` in `iterative-miner` | Declarative `modeh`/`modeb`/`determination` bias, key-projected support, recursive Datalog | Preserves all native WARMR features untouched; `--compat mm2` is opt-in |
| **6** | **Constant Discovery & Join Topology** | Data-driven constants from `(FACT ...)`; arbitrary connected joins (reverse, star, self-joins) | Closed-world `(type_constant ...)` pool; ordered constant branches & directed linear chains | Data-driven constants; arbitrary connected triplet & unary joins |
| **7** | **Arity & Nesting Trade-offs** | Arbitrary-depth nested expressions in `iterative-miner`; flat triplets in `conjunction-expansion-triplet` | Flat multi-arity predicates (1–4) via templated `modeb`/`eval_l*`; no nested terms | Arbitrary-arity `get-vars-for-tree` & `get-value-at-position` (0–15) + triplet/unary expansion |
| **8** | **Structural Pruning & Abstractness** | `abstractness-sort` for joint vars; size-3 redundant abstract-clause pruning (`ce-drop-abstract-*`) | `prune_tautological_l2` (`Q ∧ L ∧ L`) + anti-monotonic `prune_branch` | Size-3 redundant abstract-clause pruning + `unique-atom` + `MIN-SUPPORT` prefix pruning |
| **9** | **AtomSpace Scheduling & Cache Isolation** | Phase-prefixed `exec` (`f000..f999`, `s000..s999`), `DEF` splitting; global `support-cache` | Staged `warmr` priorities (`100..710`); `CACHE_RUN_ID` scoped cache + `SUPPORT_CACHE_INVALIDATE` | `f000..f999` / `s000..s999` `exec` ordering; `cached` / `uncached` `support-gate` |
| **10** | **Output Schema & Numerical Edge Cases** | `(frequent-pattern ...)` / `(frequent-with-surprisingness ...)`; `isurp` raw capped at `1.0`, `avrg-tv` Beta edge branches, conf clamped at `0.9999998` | `(warmr_pattern ...)` with `absolute_support` & `relative_support` (`0 0` on empty domain) | Exact MM2 output facts & numerical edge-case semantics (`atol = 1e-12`) |

---

## Detailed Breakdown of the 10 Dimensions

### 1. Pattern Representation & Canonicalization
- **Conjunction & Variable Indexing:** Patterns are represented as lists of clauses using indexed variables `(var 0)`, `(var 1)`, .... Both systems normalize via `sort-atom`, `indices_to_vars`, and `vars_to_indices` ([utils.metta](file:///home/hope/Projects/warmr-experiment/src/conjunction/utils.metta), [canonicalize.metta](file:///home/hope/Projects/warmr-experiment/src/canonicalize.metta)).
- **Alpha-Equivalence & Deduplication:** Variable renaming and literal reordering collapse to the same canonical identity; `unique-atom` eliminates duplicate literals in `--compat mm2`.

### 2. Candidate Generation & Search Strategy
- **Valuation & Shallow Abstraction (MM2):** Extracts variable positions from a seed pattern, matches `(FACT ...)` rows, and abstracts compound sub-expressions one level deep into fresh split variables `(var (src slot))` ([candidate-abstraction.metta](file:///home/hope/Projects/warmr-experiment/src/conjunction/candidate-abstraction.metta)).
- **Pruned Prefix Specialization (MM2):** Specializes variable occurrences left-to-right and prunes prefixes below `MIN-SUPPORT` mid-specialization.
- **Iterative Nested-Expression Mining (MM2):** Detects candidates that introduce nested expressions at parent variable slots (`has-nested-expression-with-respect-to`) and recursively mines deeper generations.
- **Connected Conjunction Expansion (MM2):** Expands frequent bases into connected conjunctions up to `MAX-SIZE`, supporting ungrounded and repeated-variable bases ([conjunction-expansion.metta](file:///home/hope/Projects/warmr-experiment/src/conjunction/conjunction-expansion.metta)).
- **Mode-Directed Refinement $\rho(Q)$ (Native WARMR):** Uses declarative language bias (`modeh`, `modeb`, `determination`, `+`, `-`, `#`) in a level-wise BFS with anti-monotonic pruning ([candidate-gen.metta](file:///home/hope/Projects/warmr-experiment/src/candidate-gen.metta), [search-loop.metta](file:///home/hope/Projects/warmr-experiment/src/search-loop.metta)).

### 3. Support Semantics & Output Depth
- **Complete-Match Support (MM2 / `--compat mm2`):** Counts every homomorphic valuation (all variable-binding tuples satisfying the conjunction).
- **Key-Projected Support (Native WARMR):** Projects matches onto `(var 0)` (`positive_example $k`), deduplicating multiple proofs for the same key entity ([support-calc.metta](file:///home/hope/Projects/warmr-experiment/src/support-calc.metta)).
- **Output Depth Semantics:** MM2 emits patterns at exact `MAX-SIZE`; native WARMR emits cumulative levels `1..MAX_LENGTH`.

### 4. Surprisingness & Scoring
- **Legacy ISurp (`isurp-old`):** Uses $\binom{\text{DB-SIZE}}{k}$ (`falling_factorial / k!`), computes independent partition-product interval $[e_{\min}, e_{\max}]$, and measures distance from $[e_{\min}, e_{\max}]$, optionally normalized by $\max(e_{\max}, p_{\text{emp}})$ and capped at `1.0` ([isurp-old.metta](file:///home/hope/Projects/warmr-experiment/src/surprisingness/isurp-old.metta)).
- **Modular ISurp (`isurp`):** Uses $\text{DB-SIZE}^k$ (`emp-prob-pbs`), joint-variable equality correction $\text{DB-SIZE}^{-\sum (\text{connected\_blocks}(v) - 1)}$ (`eq-prob`) multiplied with independent block probability product (`pro-prob-wout-joint`), and normalized $\min(\text{dst} / \max(e_{\max}, p_{\text{emp}}), 1.0)$ or raw $\min(\text{dst}, 1.0)$ ([isurp.metta](file:///home/hope/Projects/warmr-experiment/src/surprisingness/isurp.metta)).
- **Truth Values (`EMPTV` & `STV`):** `EMPTV` has strength $\text{support} / \text{DB-SIZE}^k$ and confidence $0.1 \cdot U / (U + 800)$. `STV` (`avrg-tv`, `ji-tv-est`, `do-ji-tv-est`) converts block TVs to `Beta(mean, variance)`, averages moments, applies `eq-prob` and `0.1` confidence scaling, and converts back to `(STV mode confidence)` ([truth-values.metta](file:///home/hope/Projects/warmr-experiment/src/surprisingness/truth-values.metta)).
- **Jensen-Shannon Divergence / Distance (`jsd`):** Samples Beta CDFs (`beta_cdf_f64`, 10 bins, $800 \cdot \min(c, 0.9999998) / (1 - \min(c, 0.9999998))$) for `EMPTV` and `STV`, computes midpoint CDF, $\log_2$ KLD (`eps = 1e-32`), JSD divergence $(\text{KLD}_L + \text{KLD}_R)/2$, and JSD distance $\sqrt{(\text{KLD}_L + \text{KLD}_R)/2}$ ([jsd.metta](file:///home/hope/Projects/warmr-experiment/src/surprisingness/jsd.metta)).

### 5. System-Specific Capabilities (Outside Shared Intersection)
- **Native WARMR only:** Declarative `modeh`/`modeb`/`determination` bias, key-projected distinct-entity support, and recursive Datalog rules (e.g., transitive closure).
- **Pattern Miner MM2 only:** `count-fast` MORK sink and `not_subsumed` pruning in `iterative-miner` (requiring a newer MORK build than `bin/mork`).

### 6. Constant Discovery & Join Topology
- **Data-Driven Constants (MM2) vs. Closed-World Bias Pool (Native WARMR):** MM2 discovers constants directly from `(FACT ...)` valuations; native WARMR requires explicit `(type_constant <type> <val>)` declarations and flags `empty_constant_domain` if missing.
- **Arbitrary Connected Joins (MM2) vs. Directed Chains / Ordered Branches (Native WARMR):** Native WARMR explores ordered constant branches on `(var 0)` and directed chains `(var 0)->(var 1)->...->(var k)`. MM2 explores any connected join (reverse joins, stars, cycles, self-joins) sharing at least one variable.

### 7. Arity & Nesting Trade-offs
- **Flat Multi-Arity (Native WARMR) vs. Nested-Expression Recursion + Triplet Expansion (MM2):** Native WARMR supports flat arities 1–4 via templated `modeb`/`eval_l*` rules without nested terms. MM2 supports arbitrary-depth nested expressions in single-clause mining (`iterative-miner`) while specializing conjunction expansion to triplets (and unary bases in `--compat mm2`).

### 8. Structural Pruning & Abstractness
- **Abstractness Sorting & Size-3 Redundant-Clause Pruning (MM2):** `abstractness-sort` ranks partition blocks by syntactic abstractness per joint variable; `ce-drop-abstract-*` rejects 3-clause candidates where a variable-only clause `($p $x $y)` is covered by `($p $x ...)` and `($p ... $y)` with `$x != $y`.
- **Tautology & Anti-Monotonic Pruning (Native WARMR):** Uses `prune_tautological_l2` and support-based `prune_branch` without syntactic abstractness ranking.

### 9. AtomSpace Execution, Cleanup, and Cache Isolation
- **MORK Priority Namespacing:** MM2 uses phase-prefixed `exec` priorities (`f000..f999` before `s000..s999`) and splits `DEF` rules under MORK's 64-variable limit; native WARMR uses staged integer priorities (`100..710`).
- **Cache Scoping & Invalidation:** Native WARMR provides `CACHE_RUN_ID` run-scoped caching and `SUPPORT_CACHE_INVALIDATE`; MM2's `support-gate` uses global `(support-cache $candidate $support)` facts (`cached` or `uncached`).

### 10. Output Schema & Numerical Edge-Case Handling
- **Relative Support & Empty-Domain Safety:** Native WARMR emits both `absolute_support` and rational `relative_support <count> <total_keys>` (`0 0` on empty domains); MM2 emits integer support.
- **Scoring Edge Cases:** Unnormalized `isurp` caps at `min(dst, 1.0)` whereas `isurp-old` returns raw `dst`; `avrg-tv` handles degenerate Beta distributions ($\alpha \le 1$ or $\beta \le 1$) with explicit boundary branches (`0`, `1`, or `mean`) and clamps confidence at `0.9999998` before `beta_cdf_f64`.
