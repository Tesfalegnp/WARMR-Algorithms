# WARMR Current Capabilities & Gap Assessment

**Target Repository:** `/home/hope/Projects/warmr-experiment` (`main` @ `2a59963`)

---

## 1. Feature Classification Matrix

Status classifications follow Rule 4:
- **Implemented and verified**: Code exists, executes in pipeline/tests, and passes assertions.
- **Implemented but incompletely tested**: Code exists, but lacks full edge-case or integrated pipeline coverage.
- **Partially implemented**: Works only for restricted subsets/templates or disconnected from CLI.
- **Experimental**: Proof-of-concept / non-integrated.
- **Documented but not implemented**: Described in README/docs, absent in runnable code.
- **Missing**: Neither implemented nor present.

| Capability | Status | Evidence in WARMR Codebase | Gap / Required Action |
|---|---|---|---|
| **Data & Key Representation** | Implemented and verified | `src/data-model.metta`, `benchmarks/*-keys.metta`: `(positive_example <key>)`, `(total_positive_keys N)` | Generalize `warmr.metta` beyond hardcoded `positive_example` head predicate name if arbitrary `modeh` predicate is used |
| **Recursive Datalog Background Knowledge** | Implemented and verified | `benchmarks/recursive-family.metta`, `tests/recursive-datalog-test.metta` | Preserve as pre-mining intensional phase |
| **Declarative Language Bias (WRMODE)** | Implemented and verified (for `+`, `-`, `#`, arities 1–4) | `src/language-bias.metta`, `tests/bias-test.metta` (34/34 assertions) | Extend mode handling to support `±`, repeated-variable bindings, and dynamic candidate generator integration |
| **Candidate Refinement $\rho(Q)$** | **Partially implemented** | `src/candidate-gen.metta` is **not** loaded in `scripts/run-warmr.sh`; `src/warmr.metta` + `src/search-loop.metta` hardcode specific templates (branched constants on `Inheritance`, directed binary chains L1–L8, unary L1–L2, ternary chain L2, 4-ary branch L2) | Replace/augment hardcoded refinement templates with general mode-directed refinement + connected conjunction expansion + variable reuse |
| **Abstraction & Specialization (MM2-style)** | **Missing** | No valuation, variable path extraction, or shallow abstraction in `src/` | Implement/adapt valuation, shallow abstraction, and specialization under optional/compatible mode |
| **Connected Conjunction Expansion** | **Partially implemented** | Only hardcoded L2..L8 shapes in `src/search-loop.metta` | Implement general connected conjunction expansion respecting language bias and variable sharing |
| **Canonicalization & Deduplication** | **Partially implemented** | `src/canonicalize.metta` works standalone (`tests/canonicalize-test.metta` 19/19), but **bypassed** by `warmr.metta` and `search-loop.metta`; duplicate-literal collapse only handles length-2 `($lit $lit)` | Wire `raw_candidate` -> `canonicalize` into active search loop; generalize duplicate-literal collapse to arbitrary conjunction lengths |
| **Distinct-Key Support Evaluation** | **Partially implemented** | `src/support-calc.metta` + `src/search-loop.metta` evaluate only hardcoded templates (`eval_l1_*`..`eval_l8_*`) | Implement dynamic arbitrary-conjunction support evaluation (`indices_to_vars`) + keep complete-match count and distinct-key support explicitly separated |
| **Support Caching** | **Missing** | Every candidate re-evaluates from scratch | Implement canonical support cache with hit/miss counters and cached/uncached modes |
| **Anti-Monotonic Pruning** | Implemented and verified | `src/pruning.metta`, `tests/pruning-test.metta` (23/23), `tests/anti-monotonicity-test.metta` (12/12) | Preserve `gte_i64` pruning; generalize `num_lt` or replace with `lt_i64` for depths > 25 |
| **Search Loop & Termination** | **Partially implemented** | `src/search-loop.metta` hardcodes priority blocks per level 2..8 | Refactor toward unified level-wise loop or cleanly extensible depth handling |
| **Output Formatting & CLI** | Implemented and verified | `src/output.metta`, `scripts/run-warmr.sh`, `scripts/test-cli-e2e.sh` (6/6 E2E pass) | Extend output schema / CLI flags for support mode, surprisingness methods, and ranking/annotations |
| **Independence-Based Surprisingness (ISurp)** | **Missing** | Documented in `docs/cross-adoption-recommendations.md` only | Implement full modular ISurp pipeline |
| **Empirical & Estimated Truth Values** | **Missing** | Absent | Implement Beta-binomial `emp-tv` and `est-tv` |
| **JSD Divergence & Distance** | **Missing** | Absent | Implement both second-order Beta-CDF JSD and document Bernoulli JSD relation |
| **Surprisingness_I and Surprisingness_II** | **Missing** | Absent | Implement both Ke et al. measures independently |
| **Unified Surprisingness & Ranking** | **Missing** | Absent | Implement unified dispatcher (`isurp`, `jsd`, `surprisingness-i`, `surprisingness-ii`) and ranking/annotations |

---

## 2. What Must Be Preserved

1. **Key-projected distinct-entity support semantics** (`positive_example` / key witnesses deduplicated in AtomSpace).
2. **Declarative language bias (`modeh`, `modeb`, `mode_slot`, `determination`, `type_constant`)** and validation (`bias_error`).
3. **Recursive Datalog background knowledge evaluation.**
4. **All 23 existing test suites (369 assertions) and 6 E2E CLI benchmarks** (`run-tests.sh`, `test-cli-e2e.sh`).
5. **Anti-monotonicity guarantees** and clean separation between frequent mining and downstream surprisingness scoring.
