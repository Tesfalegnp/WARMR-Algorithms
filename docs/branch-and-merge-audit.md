# Git Branch and Merge Audit

**Audit Date:** 2026-12-15  
**Target Repository (WARMR):** `/home/hope/Projects/warmr-experiment` (`main` @ `2a59963`)  
**Reference Repository (Pattern-miner-mm2):** `/home/hope/Projects/Pattern-miner-mm2` (`main` @ `153afda`)

---

## 1. WARMR Repository Branch Status

- Branches: Only `main` (`2a59963`, tracking `origin/main`) existed at audit start.
- Working branch `feat/complete-warmr-adoption` created from `2a59963` so `main` remains clean.
- Untracked user file `warmr_reports.md` preserved.
- No unmerged feature branches exist in WARMR.

---

## 2. Pattern-miner-mm2 Branch Inventory & Classification

### 2.1 Branches Already Merged into `main` (`153afda`)

| Branch | Head Commit | Primary Contribution | Status in `main` |
|---|---|---|---|
| `origin/main`, `upstream/main`, `refactor/performance` | `153afda` | Current `main` (PR #48 benchmark report, PR #47 prefix-pruning specialization optimization) | Merged |
| `upstream/optimization` | `44bb3aa` | Prefix-pruning specialization, path normalization, iterative miner updates | Merged (PR #47) |
| `upstream/surp` (prior to PR #52) | `5691b8c` | Modular `src/surp/isurp/`, `src/surp/jsd/`, `src/surp/truth-values/`, `src/surp/surp.metta` | Partially merged (see unmerged tip `85e0098`) |
| `upstream/Iterative-miner` | `6cea01d` | `iterative-miner.metta` recursive nested expression mining | Merged (PR #38) |
| `upstream/HNE` | `48e910a` | `has-nested-expression-with-respect-to` checker | Merged (PR #37) |
| `upstream/integration` | `f685e05` | `pattern-miner.metta` & `frequent-pattern-miner.metta` integration | Merged (PR #34) |
| `upstream/conjunction-expansion` | `93075cf` | Early conjunction expansion | Merged (superseded by `conjunction-expansion-triplet.metta`) |
| `upstream/feat/jsd`, `feat/tv-*`, `feat/00..02` | `1f267c5` et al. | Modular JSD, beta-distribution, average-tv, emp-tv, est-tv, ISurp bootstrap | Merged |
| `upstream/isup-update` | `d90bc55` | `eq-prob` DB-size fallback alignment & `isurp` validation | Merged (PR #42) |

### 2.2 Branches NOT Merged into `main` (Contribution Matrix)

| Branch | Head Commit | Divergence / Files Changed | Feature / Contribution | Relevance to WARMR Adoption |
|---|---|---|---|---|
| `upstream/surp` | `85e0098` | PR #52 + PR #43 (`c23ef15`, `d4a4f3b`) | **1)** `utils.metta`: `count-db` uses `count-fast`; **2)** `isurp-old.metta`: generic partition-product walker (`isurp-old-product-step`) + `support-gate` integration (fixes >3 block limit); **3)** `jsd/average-cdf.metta` & `jsd/kld.metta`: list length checker (+44 lines); **4)** `est-tv-woman-human-soda-test.metta`, `isurp-old-n-tuple-test.metta`, `isurp-old-nested-test.metta` | **HIGH** — Fixes `isurp-old` multi-block limitation and adds JSD length safety checks missing on `main` |
| `upstream/update-isurp-old` | `d4a4f3b` | Ancestor of `upstream/surp` (`85e0098`) | Same as above (merged into `upstream/surp` via PR #52) | Covered by `upstream/surp` |
| `upstream/refine-est-test` | `c23ef15` | Ancestor of `upstream/surp` (`85e0098`) | JSD `average-cdf`/`kld` length checker + `est-tv-woman-human-soda-test.metta` | Covered by `upstream/surp` |
| `upstream/isurp-staging` | `4dc6c39` | PR #56 (`3d97dc4`), PR #51 (`6368b6b`), PR #50 (`f6ccf12`), PR #32 (`a3073e6`), PR #22 (`c01389a`) | **1)** `src/surp/isurp-jsd-mm2.metta`: **Bernoulli `sqrt(JSD)`** over `[E_min, E_max]` interval; **2)** `surprisingness-comparison/isurp-jsd-vs-old-comparison.md` & ranking benchmark; **3)** `src/surp/isurp-old-mm2.metta` & optimized `isurp-old.metta` (`2fc34b1`); **4)** Standalone `src/common-utils/beta-cdf.metta` (pure-MM2 series) & `src/emperical-truth-value.metta` | **HIGH** — Contains the Bernoulli JSD-vs-interval variant and comparison analysis, plus pure-MM2 Beta CDF reference |
| `isurp-staging`, `pr/isurp-optimization` | `6368b6b` | Behind `upstream/isurp-staging` by PR #56 | Same as `upstream/isurp-staging` minus PR #56 | Covered by `upstream/isurp-staging` |
| `origin/refactor/isurp-optimization-clean` | `3d97dc4` | PR #56 branch (`2fc34b1`, `3d97dc4`) | Optimized `isurp-old.metta` (366 lines) + two-conjunct ISURP tests | Covered by `upstream/isurp-staging` |
| `origin/refactor/isurp-optimization` | `4b8e913` | `0e577b8`, `3a042c5`, `4b8e913` | Earlier translation of ISURP-Old from PeTTa to MM2 | Superseded by `3d97dc4` |
| `upstream/dev-int-review` | `86f010e` | PR #57 (`29604fe`) | `src/common-utils/substitute.metta` (293 lines): recursive pattern substitution engine `(SUBSTITUTE $id $ptrn $values)` | **MEDIUM** — Useful reference for pattern instantiation/substitution in MM2 |
| `upstream/root-family` | `667e5ce` | `cecfa24`, `667e5ce` | `utils.metta` switched to `count-factorized` (not in local MORK binary) + `data/ugly-sodaDrinker-10k.metta` (10k dataset) | **MEDIUM** — Benchmark scaling dataset; `count-factorized` requires external MORK feature |
| `upstream/test-data` | `a8f4997` | `a8f4997` | `data/tflink/edges_gene_regulates_gene_{10k,100k,1m}.metta` | **LOW/BENCHMARK** — Large graph benchmark fixtures |
| `upstream/iisurp` | `ff261dd` | PR #17 (`610a592`) | Legacy `src/iisurp.metta` & `src/common-utils/surp-components.metta` | **LOW** — Superseded by `src/surp/isurp/` |
| `upstream/09-isurp-new` | `1a6e656` | `src/isurp_modules/00..09*.metta` | Early modular ISurp prototype | **LOW** — Merged/refactored into `src/surp/isurp/` on `main` |
| `upstream/surp-int` | `507ab6a` | `src/jsd_modules/{emp-tv,est-tv,init}.metta`, `docs/truth-values-validation.md` | Early JSD/TV prototype + `dataset_for_n_arry_format.metta` | **LOW/MEDIUM** — Code superseded by `src/surp/{jsd,truth-values}/` on `main`; N-ary test dataset useful for tests |
| `upstream/est-module` | `b4ddaa9` | Early `src/truth-values/` | Early truth-value module work | Superseded by `main` |
| `upstream/isurp` | `798fcbd` | Empty/stale branch off `main` | No unique code | Ignore |

---

## 3. Key Audit Conclusions from Branch History

1. **Do not rely on `main` alone in Pattern-miner-mm2:** `upstream/surp` (`85e0098`) contains critical bugfixes to `isurp-old.metta` and `jsd/kld.metta` + `jsd/average-cdf.metta` that were never merged back to `main`.
2. **`upstream/isurp-staging` (`4dc6c39`)** contains two distinct JSD ideas compared to `main`:
   - `main`'s `src/surp/jsd/` implements Geisweiller & Goertzel's **second-order Beta-distribution JSD** (`do-jsd` over `Beta(alpha, beta)` CDFs of `emp-tv` and `est-tv`).
   - `upstream/isurp-staging`'s `src/surp/isurp-jsd-mm2.metta` implements a **first-order Bernoulli `sqrt(JSD)`** comparing empirical probability `p` against the nearest bound `q` of `[E_min, E_max]`.
   - Both should be clearly distinguished in our mathematical foundations and implementation.
3. **`isurp-old` vs modular `isurp`:**
   - `isurp-old` divides by `C(DB-SIZE, k)` and omits `eq-prob` joint-variable correction.
   - Modular `isurp` divides by `DB-SIZE ^ k` and applies `eq-prob = 1 / DB-SIZE ^ sum(conn_blocks(v) - 1)`, matching PeTTa `isurp.metta`.
