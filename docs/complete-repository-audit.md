# Complete Repository Audit: WARMR & Pattern-miner-mm2

**Audit Date:** 2026-12-15  
**Target Repository (WARMR):** `/home/hope/Projects/warmr-experiment`  
**Reference Repository (Pattern-miner-mm2):** `/home/hope/Projects/Pattern-miner-mm2`

---

## 1. Environment & Project Locations

| Component | Absolute Path | Branch / Commit | Notes |
|---|---|---|---|
| **WARMR** | `/home/hope/Projects/warmr-experiment` | `main` at `2a599631897c75ff5ec6d9b7a503b2b17feff9f3` (working branch `feat/complete-warmr-adoption` created for implementation) | Remote `origin`: `Tesfalegnp/WARMR-Experimental-.git`; untracked user file `warmr_reports.md` preserved |
| **Pattern-miner-mm2** | `/home/hope/Projects/Pattern-miner-mm2` | `main` at `153afdae240d5235cdd045112f5d04b4bfb397a0` | Remotes: `origin` (`Tesfalegnp/Pattern-miner-mm2.git`), `upstream` (`iCog-Labs-Dev/Pattern-miner-mm2.git`); untracked `pattern-miner-mm2_reports.md` |
| **MORK (Bundled WARMR)** | `/home/hope/Projects/warmr-experiment/bin/mork` | ELF x86-64 binary (Nov 26, 6,525,696 bytes) | Includes `mm2_stdlib` + `helper_ext` (`count-fast`, `partitions`, `vars_to_indices`, `indices_to_vars`, `beta_cdf_f64`, etc.) |
| **MORK (Local Build)** | `/home/hope/Projects/MORK` (`target/release/mork`, symlinked from `~/.local/bin/mork`) | Detached at `5464713539c1c1cb491397f4c7bb1d9cdc8b74a0` + local `helper_ext.rs` / `mm2-stdlib` wiring | Used by Pattern-miner-mm2 (`6,530,992` bytes, Dec 4) |
| **PeTTa** | `/home/hope/Projects/PeTTa` | `main` at `ee5cacb6a6ecdd554a1c773aaf47e9a0f8a5af0f` | PeTTa runtime |
| **hyperon-miner** | `/home/hope/Projects/hyperon-miner` | `master` at `69e47fba2c4522697b9056713faea17d534f73d` | Upstream PeTTa Pattern Miner reference |
| **Benchmark Companion** | `/home/hope/Projects/warmr-pattern-miner-benchmark` | Pre-existing comparison benchmark repo | Contains datasets (`parent`, `ugly-sodaDrinker`, `small`..`very_large`) and benchmark reports |
| **Research Materials** | `/home/hope/Downloads/pattern -material/` & `/home/hope/Projects/warmr-experiment/project-reference-materials/` | — | Note directory name has space: `pattern -material` |

---

## 2. WARMR Repository Architecture & Pipeline Trace

### 2.1 Active CLI Execution Pipeline (`scripts/run-warmr.sh`)

`scripts/run-warmr.sh` invokes `mork run` loading the following files in order:
1. `src/language-bias.metta` (Priority `110..149`)
2. `src/canonicalize.metta` (Priority `180..189`, `230..234`)
3. `src/support-calc.metta` (Priority `305..349`)
4. `src/warmr.metta` (Priority `150`, `215..236`)
5. `src/pruning.metta` (Priority `350..352`, `570`)
6. `src/search-loop.metta` (Priority `144..149`, `365..675`, `710`)
7. `src/output.metta` (Priority `700`)
8. `--aux-path $DATASET`, `--aux-path $KEYS`, `--aux-path $BIAS`, and generated `$TMP_CONFIG` (`INPUT MIN_SUPPORT`, `INPUT MAX_LENGTH`, `INPUT DATASET_ID`).

**Critical observation:** `src/candidate-gen.metta` is **not** loaded by `scripts/run-warmr.sh`; it is only loaded by unit tests (`tests/candidate-test.metta`).

### 2.2 Component-by-Component Trace & Findings

- **Data Representation (`src/data-model.metta`, `benchmarks/*.metta`):**
  - Ground facts stored directly in AtomSpace: `(<pred> <arg1> ...)`.
  - Key individuals marked via `(positive_example <key>)`.
  - Recursive Datalog rules (e.g. `benchmarks/recursive-family.metta`) execute at low priority (`exec (datalog ...)`) to materialize derived facts before mining.
- **Language Bias (`src/language-bias.metta`):**
  - Compiles `(modeh ...)`, `(modeb ...)`, `(mode_slot ...)`, `(determination ...)`, `(type_constant ...)`.
  - Validates slot symbols (`+`, `-`, `#`), catches unmapped determinations and empty constant domains via `(bias_error ...)`.
  - Synthesizes `attr_lt` and `unary_lt` via `sort-atom` (with benchmark fallback tables `default_attr_lt`, `default_unary_lt`).
- **Candidate Generation (`src/warmr.metta`, `src/candidate-gen.metta`, `src/search-loop.metta`):**
  - Root `Q0`: `(candidate root 0 () (((var 0) $ktype)) nil)`.
  - Level 1 (`src/warmr.metta:52-99`): **Hardcodes** `positive_example` as head predicate in `allowed_body_predicate positive_example $pred ...` despite `init_warmr_pipeline` matching arbitrary `$kpred`. Emits `(candidate ...)` and `(candidate_pool ...)` directly, **bypassing** `raw_candidate` and `src/canonicalize.metta` Stages `230..234`.
  - Levels 2–8 (`src/search-loop.metta`): Only covers **specific hardcoded templates**:
    - Branched constant patterns (`attr_lt` ordered `(# attribute)` on `(var 0)`) up to L5, hardcoding `(Inheritance (var 0) (const ...))` in `candidate_pool`.
    - Directed chains (`($p1 (var 0) (var 1))`, `($p2 (var 1) (var 2))`, ...) up to L8.
    - Unary+Unary L2, Ternary+Ternary chain L2, 4-ary+4-ary branch L2.
    - **Does not support** general connected conjunctions (e.g., `(parent $x $y) AND (parent $x $z)`, mixed arities at L3+, repeated variables `p(X, X)`, `p(X, Y) AND p(Y, X)`, or arbitrary variable reuse across slots).
- **Canonicalization (`src/canonicalize.metta`):**
  - Provides `180..189` (`canonicalize_query`) and `230..234` (`raw_candidate` -> `canonical_candidate`) using `sort-atom`, duplicate pair collapse `($lit $lit)`, `indices_to_vars`, and `vars_to_indices`.
  - Duplicate literal collapse only handles `($lit $lit)` of length 2 (`canon_query_dedup_pair`, `dedup_candidate_pair`), not arbitrary-length lists containing duplicates.
  - Not wired into the production BFS loop (`warmr.metta` / `search-loop.metta`).
- **Support Calculation (`src/support-calc.metta`, `src/search-loop.metta`):**
  - Projects onto `(var 0)` via `(key_witness $qid $k)` and counts distinct keys with MORK's `count` sink.
  - **Every supported pattern shape requires a dedicated hardcoded `exec` rule** (`eval_l1_var`, `eval_l2_const_const`, `eval_l4_chain`, ..., `eval_l8_branched_const`). Arbitrary query conjunctions cannot be evaluated dynamically without generating a query exec.
  - **No support caching** exists.
  - Does not track complete substitution count separately from distinct key support.
- **Pruning (`src/pruning.metta`, `src/search-loop.metta`):**
  - Uses `gte_i64` against `MIN_SUPPORT`, emits `(candidate_frequent ...)` or `(candidate_infrequent ...)` + `(prune_branch ...)`.
  - Expansion gates check `(num_lt <len> $max_l)` — `num_lt` table in `pruning.metta` covers `0..25`.
- **Surprisingness / Evaluation / Ranking:**
  - **Missing completely** in WARMR (`isurp`, `jsd`, `truth-values`, `surprisingness-i`, `surprisingness-ii`, ranking).

---

## 3. Pattern-miner-mm2 Repository Architecture & Pipeline Trace

### 3.1 Active Entry Points on `main` (`153afda`)

1. **Unified Miner (`src/miner/pattern-miner.metta`):**
   - Entry: `(run-pattern-miner $root-pattern)`.
   - Materializes raw facts as `(FACT $root-pattern)` at `f000`, runs `frequent-pattern-miner-fn` (`f010..f999`), then `do-surp-fn` (`s000..s930`), then `collect-pattern-miner-result` (`s940`).
   - Supports `INPUT SURP-MODE`: `none`, `isurp-old`, `isurp`, `jsd`.
2. **Frequent Pattern Miner (`src/freq/frequent-pattern-miner.metta`):**
   - Runs `iterative-miner-fn` (`src/freq/components/iterative-miner.metta`) followed by `conjunction-expansion-fn` (`src/freq/components/conjunction-expansion-triplet.metta`) at `f999`.
   - `candidate-patterns.metta`: `get-vars-for-tree`, `get-value-at-position`, `valuation`, `shallow-abstraction`, `pruned-specialization-combinations` (prefix-pruned specialization over AtomSpace expressions), `candidate-pattern` (`count` + `MIN-SUPPORT` + `vars_to_indices` normalization).
   - `conjunction-expansion-triplet.metta`: Takes triplets, builds connected variants (existing + fresh `(var k)`), unions with current conjunct, canonicalizes (`canonicalize-indexed-conjunction`), filters abstract variable-only 3-clause patterns, evaluates support via `support-gate` (`cached` or `uncached`), and publishes `(expanded-conjunct $size $candidate $support)` **only at `MAX-SIZE`**.
3. **Common Utilities (`src/common-utils/utils.metta`):**
   - `count-db`, `count-conjuncts`, `count-indexed-conjunction-support` (`count-fast`), `support-gate` (`cached` / `uncached` using `(support-cache $candidate $support)`), `support-at-least`, `canonicalize-indexed-conjunction`, `conjunction-size`, `total-counts` (`C(n,k)`), `prob`, `dst-from-interval`.
4. **Surprisingness (`src/surp/`):**
   - `src/surp/surp.metta`: Dispatcher (`INPUT SURP-MODE`: `isurp-old`, `isurp`, `jsd`, `none`).
   - `src/surp/isurp-old.metta`: Legacy I-Surprisingness using `C(DB-SIZE, k)` universe denominator and no joint-variable `eq-prob` correction (on `main`, limited to 2- or 3-block partitions; generalized on `upstream/surp`).
   - `src/surp/isurp/`: Modular PeTTa-aligned ISurp (`bootstrap-partitions`, `block-support`, `abstractness-sort`, `eq-prob`, `pro-prob-wout-joint`, `ji-prob-est`, `do-ji-prob`, `emp-prob-pbs`, `isurp`).
   - `src/surp/truth-values/`: Empirical (`emp-tv`, `block-tv`) and estimated (`truth-value-defs`, `beta-distribution`, `average-tv`, `pro-tv-wout-joint`, `ji-tv-est`, `do-ji-tv-est`, `est-tv`).
   - `src/surp/jsd/`: `beta-cdf` (via `beta_cdf_f64`), `average-cdf`, `kld`, `do-jsd`, `jsd-surprisingness`.

### 3.2 Baseline Verification Status

- **WARMR (`scripts/run-tests.sh` + `scripts/test-cli-e2e.sh`):**
  - 23 / 23 unit/integration test suites passed (369 / 369 assertions).
  - 6 / 6 production CLI E2E benchmarks passed.
- **Pattern-miner-mm2 (`scripts/run-tests.sh`):**
  - 46 test files total: 45 passed, 1 failed (`src/freq/tests/components/iterative-miner-test.metta`, known failing test documented in `pattern-miner-mm2_reports.md` due to missing `(iterative-candidate-pattern iter-smoke (Inheritance $a (eval $b $c)) (Inheritance (var 0) (eval (var 1) (var 2))) 2)`).
