# Adoption Architecture & Feature Migration Map

**Target Repository:** `/home/hope/Projects/warmr-experiment` (`feat/complete-warmr-adoption`)  
**Reference Repository:** `/home/hope/Projects/Pattern-miner-mm2` (`main` @ `153afda`, plus `upstream/surp` @ `85e0098` & `upstream/isurp-staging` @ `4dc6c39`)

---

## 1. Feature-to-Feature Migration Map

| 1. Feature | 2. Pattern-miner-mm2 Source Files | 3. Relevant Branches & Commits | 4. Current WARMR Source Files | 5. WARMR Status | 6. Required Changes | 7. Mathematical Dependency | 8. Test Requirements | 9. Priority | 10. Expected Output |
|---|---|---|---|---|---|---|---|---|---|
| **Shared Semantics & Dual Support Counting (`supp_key` + `supp_match`)** | `src/common-utils/utils.metta` (`count-fast`) | `main` (`153afda`), `upstream/root-family` (`667e5ce`) | `src/support-calc.metta`, `src/data-model.metta`, `src/output.metta` | Partially implemented (`supp_key` hardcoded templates only; no `supp_match`) | **Adapt & Extend:** Add dynamic conjunction support evaluator (`indices_to_vars`) + separate `complete_match_count` and `distinct_key_support` + `key_var` preservation across canonicalization | Distinct key projection vs. homomorphic valuation count (`docs/support-semantics.md`) | Family example (`Parent`: 3 matches vs 2 keys), relative support, empty domain, duplicates | **P0 (M1)** | `(warmr_pattern ...)` + `(complete_match_count ...)` + `(distinct_key_support ...)` |
| **Abstraction, Valuation & Specialization** | `src/freq/components/candidate-patterns.metta` (`get-vars-for-tree`, `valuation`, `shallow-abstraction`, `pruned-specialization-combinations`) | `main` (`153afda`), `upstream/optimization` (`44bb3aa`) | `src/candidate-gen.metta`, `src/warmr.metta` | Missing (WARMR only uses hardcoded L1–L8 templates; `candidate-gen.metta` disconnected) | **Adapt to WARMR:** Implement `abstraction/` (`valuation`, `shallow-abstraction`, `specialization`) supporting variable reuse, shared vars, constants, repeated vars, and WRMODE integration | WRMODE refinement $\rho(Q)$ + shallow specialization tree | Unary/binary/ternary/4-ary, repeated vars `p(X,X)`, constants, mode rejection | **P1 (M2)** | Canonical `(candidate ...)` respecting WRMODE + optional shallow specialization |
| **Connected Conjunction Expansion** | `src/freq/components/conjunction-expansion-triplet.metta`, `iterative-miner.metta`, `frequent-pattern-miner.metta` | `main` (`153afda`) | `src/search-loop.metta` | Partially implemented (hardcoded chains/branches only) | **Adapt to WARMR:** Implement `conjunction/` (`conjunction-expansion`, `connectedness`, `conjunction-support`) for arbitrary arity 1–4 connected joins + `raw_candidate` -> `canonicalize` wiring + optional WRMODE guard | Connectedness, left-to-right alpha-normalization, anti-monotonic pruning | 2-clause, 3-clause, 4-clause patterns; `ugly-sodaDrinker`, `family`, cycles `p(X,Y)^p(Y,X)` | **P1 (M3)** | Complete level-wise connected frequent patterns up to `MAX_LENGTH` |
| **Support Cache & Gate** | `src/common-utils/utils.metta` (`support-gate`, `support-cache`) | `main` (`153afda`) | None | Missing | **Port & Scope:** Implement `(support_cache $mode $key_scope $canon_body $cnt)` with hit/miss counters and `cached`/`uncached` modes | Semantic invariance: cached == uncached | Identical outputs cached vs uncached, hit/miss counter assertions, run-scoping | **P1 (M4)** | Cache hit/miss stats + identical frequent patterns |
| **Independence-Based Surprisingness (ISurp)** | `src/surp/isurp/isurp.metta`, `components/*.metta`, `src/surp/isurp-old.metta` | `main` (`153afda`), `upstream/surp` (`85e0098`), `upstream/isurp-staging` (`4dc6c39`) | None | Missing | **Port & Adapt:** Implement `surprisingness/isurp/` (12-stage modular ISurp) supporting MM2 `DB-SIZE^k` alignment and optional `isurp-old` / key-projected mode | Partitions $\Pi^*(P)$, $\prod P(B_j)$, $\text{eq\_prob}$, $[E_{\min}, E_{\max}]$, interval distance & normalization | 4-fact sanity case (`0.0`), `ugly_man_sodaDrinker` (`1.929e-5` & `0.8333`), coupled & nested cases | **P2 (M5)** | `(isurp_of $pattern $score)` + intermediate interval/eq-prob facts |
| **Empirical & Estimated Truth Values** | `src/surp/truth-values/emp/*.metta`, `src/surp/truth-values/est/*.metta` | `main` (`153afda`), `upstream/refine-est-test` (`c23ef15`) | None | Missing | **Port:** Implement `surprisingness/truth-values/` (`empirical-truth.metta`, `estimated-truth.metta`) with Beta mean/variance & `avrg_tv` | PLN STV/EMPTV $\leftrightarrow$ `Beta(alpha, beta)` (`k=800`) | Small vs large dataset confidence, `emp-tv`, `est-tv`, `woman+human+sodaDrinker` test | **P2 (M6)** | `(emp_tv_of ...)` & `(est_tv_of ...)` |
| **Jensen-Shannon Divergence & Distance** | `src/surp/jsd/*.metta`, `upstream/isurp-staging:src/surp/isurp-jsd-mm2.metta` | `main` (`153afda`), `upstream/surp` (`85e0098` length check), `upstream/isurp-staging` (`4dc6c39`) | None | Missing | **Port & Separate:** Implement `surprisingness/jsd/` (`distributions`, `divergence`, `distance`) using `beta_cdf_f64` + length-checked KLD ($\log_2$, $\sqrt{\text{JSD}}$); keep Bernoulli JSD distinct if exposed | $\text{JSD}_2(P, Q)$, $\sqrt{\text{JSD}_2(P, Q)} \in [0, 1]$, CDF bin differences | Symmetry, identical=0, boundary 0/1, small vs large N, exact match vs MM2 | **P2 (M7)** | `(jsd_divergence_of ...)`, `(jsd_distance_of ...)`, `(jsd_surp_of ...)` |
| **Surprisingness_I & Surprisingness_II (Ke et al.)** | None (not in MM2) | — (Paper A only) | None | Missing | **Implement from Paper A:** `surp-i.metta` (applicable partitions over existing subpatterns) & `surp-ii.metta` (Type-2 abstracted superpatterns + `Null` handling) | Paper A Def. 1 & Def. 2 (`docs/surprisingness-i-and-ii.md`) | Paper A Ex. 1 (`0.8`), Sec V.B (`0.8`, `0.0`), Ex. 2, missing sub/superpatterns, zero-support | **P2 (M8)** | `(surp_i_of ...)`, `(surp_ii_of ...)` |
| **Unified Surprisingness Interface** | `src/surp/surp.metta` | `main` (`153afda`) | None | Missing | **Design & Implement:** `surprisingness/surp.metta` dispatching `isurp`, `jsd`, `surprisingness-i`, `surprisingness-ii` independently | Method-specific schemas; no silent score mixing | All 4 methods selectable via CLI/config with full provenance fields | **P3 (M9)** | `(surprisingness_result (method ...) ...)` |
| **Integrated Pipeline, Ranking & Comparison** | `src/miner/pattern-miner.metta` | `main` (`153afda`) | `src/warmr.metta`, `src/output.metta`, `scripts/run-warmr.sh` | Frequent-only CLI | **Integrate:** Wire `evaluation/` (`comparison`, `ranking`, `metrics`) + CLI flags (`--support-mode`, `--cache`, `--surp-mode`, `--rank-by`) while keeping frequent miner usable standalone | End-to-end equivalence contract | E2E regression + cross-miner comparison (Exp A, B, C) | **P3 (M10–M11)** | Complete integrated pipeline + CSV/JSON benchmark comparisons |

---

## 2. Target Module Layout in `warmr-experiment`

Preserving existing `src/*.metta` entry points and all 23 test suites:

```text
src/
  data-model.metta             # Core facts, priorities, key & match witness primitives
  language-bias.metta          # WRMODE compiler (+, -, #, ±) & generic orderings
  candidate-gen.metta          # Mode-directed refinement & validation
  canonicalize.metta           # Arbitrary-length sort, dedup, alpha-normalization, key tracking
  support-calc.metta           # Dynamic evaluator + dual support + support cache gate
  pruning.metta                # 64-bit anti-monotonic pruning & dynamic depth bounds
  search-loop.metta            # Level-wise BFS search driver
  warmr.metta                  # Top-level pipeline coordinator
  output.metta                 # Standardized pattern + annotation formatter

  abstraction/
    abstraction.metta          # Variable extraction & shallow abstraction
    valuation.metta            # Database valuation bindings
    specialization.metta       # Mode-compatible & shallow specialization

  conjunction/
    conjunction-expansion.metta # Connected conjunction builder (arities 1..4)
    connectedness.metta        # Shared/joint variable & key connectivity checks
    conjunction-support.metta  # Expansion support & abstract-clause redundancy check

  surprisingness/
    surp.metta                 # Unified surprisingness dispatcher
    isurp/
      partitions.metta
      block-support.metta
      abstractness.metta
      equality-probability.metta
      independence-estimation.metta
      empirical-probability.metta
      interval.metta
    jsd/
      distributions.metta
      divergence.metta
      distance.metta
    truth-values/
      empirical-truth.metta
      estimated-truth.metta
    surp-i.metta
    surp-ii.metta

  evaluation/
    comparison.metta
    ranking.metta
    metrics.metta

tests/
  ... (existing 23 suites preserved + new milestone unit & integration suites)
```
