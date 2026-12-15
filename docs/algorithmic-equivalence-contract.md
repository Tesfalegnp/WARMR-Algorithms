# Algorithmic Equivalence Contract

**Purpose:** Define the exact mathematical and operational conditions under which WARMR and Pattern-miner-mm2 can be meaningfully compared, and classify where their outputs must match vs. where their semantics intentionally differ.

---

## 1. Two Distinct Mining Paradigms

| Aspect | WARMR (Dehaspe & Toivonen 1999) | Pattern-miner-mm2 (Hyperon / Geisweiller & Goertzel 2019) |
|---|---|---|
| **Query Unit** | Relational Datalog conjunction rooted at obligatory key atom `key(X)` | Arbitrary hypergraph conjunction of clauses `(, c_1 ... c_k)` |
| **Refinement $\rho(Q)$** | Mode-directed specialization (`modeh`, `modeb`, `+`/`-`/`#`, types, determinations) | Data-driven valuation + shallow abstraction + specialization + connected conjunction expansion |
| **Support Unit** | Distinct key bindings (`supp_key`) | Complete homomorphic substitutions / valuations (`supp_match`) |
| **Pruning Theorem** | Anti-monotonic under key projection for positive definite queries | Anti-monotonic under complete substitution count **when adding constraints** (caveat: shallow specialization of a variable to a constant is monotonic, while unrooted conjunctions can multiply valuations; wait — adding a clause to a conjunction can *increase* homomorphic match count in 1-to-many graphs! See `support-semantics.md` §4!) |
| **Output Selection** | Cumulative frequent patterns at levels $1 \le \ell \le \text{MAX\_LENGTH}$ | `iterative-miner` emits all frequent 1-clause specializations; `conjunction-expansion-triplet` emits only `size == MAX-SIZE` |

---

## 2. Equivalence Conditions for Aligned Comparison

For any experiment claiming observable equivalence between WARMR and Pattern-miner-mm2 over a common pattern space $\mathcal{L}_{\text{common}}$:

1. **Database Alignment:**
   - Identical ground facts loaded in both systems (no extra facts, identical entity/predicate symbols, identical `DB-SIZE` / `|DB|` count).
   - No background Datalog inference rules unless materialized identically into both databases beforehand.
2. **Pattern Language Alignment ($\mathcal{L}_{\text{common}}$):**
   - Flat relational atoms (e.g., `(Inheritance $x $y)`, `(Parent $x $y)`, ternary/unary when compared against arity-compatible MM2 modes).
   - Shared WRMODE bias configured to permit all connected patterns present in the MM2 search space (or conversely, MM2 evaluated on the subset admitted by the WRMODE bias).
   - Nested MeTTa expression patterns are **excluded** from strict equivalence unless explicitly enabled via shallow abstraction / nested-pattern adapter.
3. **Support Mode Alignment:**
   - When comparing **WARMR key-projected support**, MM2 counts are NOT directly equal unless every key has at most 1 witness tuple (`1-to-1`).
   - When comparing **complete match counts**, WARMR must run in `complete-match` support mode (counting distinct full variable tuples / homomorphisms, equivalent to MM2's `count-fast`).
   - Both `distinct_key_support` and `complete_match_count` must be reported as separate fields, never conflated.
4. **Canonicalization Alignment:**
   - Commutative conjunction ordering (`sort-atom`) and left-to-right alpha-renaming (`(var 0), (var 1), ...`).
   - Identical handling of duplicate literals (idempotence) and tautological/redundant abstract clauses when enabled.
5. **Depth & Output Alignment:**
   - Compare level-by-level ($k = 1, 2, \dots, d$) rather than comparing WARMR's cumulative output (`1..d`) against MM2 `conjunction-expansion`'s `size == d` output.
6. **Surprisingness Alignment:**
   - Same probability denominator convention (`DB-SIZE^k` for modular ISurp/JSD/EmpTV vs. `C(DB-SIZE, k)` for `isurp-old` vs. key-domain `|K|` if key-based surprisingness is explicitly requested).
   - Same support input to the surprisingness formula (`complete_match_count` to match MM2's `count-fast` universe semantics, or explicitly tagged `key_projected` mode).
   - Same formula variant (`isurp`, `isurp-old`, `jsd`, `bernoulli-jsd`, `surprisingness-i`, `surprisingness-ii`).

---

## 3. Classification Policy for Experimental Findings

Every comparative result in Milestone 11 must be labeled with one of:
- **A. Exact semantic equivalence:** Identical definitions, identical canonical patterns, identical integer/rational values.
- **B. Equivalent outputs after configuration or representation adaptation:** Same observable results once bias, output level filtering, or support mode is aligned.
- **C. Numerically equivalent within justified tolerance:** Floating-point scores agree within $|\Delta| \le 10^{-12}$ (or documented `f64` tolerance).
- **D. Different results caused by different algorithmic semantics:** E.g. distinct-key count vs. complete substitution count on 1-to-many relations, or cumulative vs. exact-depth emission.
- **E. Not comparable under current representation:** E.g. deeply nested higher-order expressions vs. flat Datalog bias, or 4-ary predicates vs. triplet-only `conjunction-expansion-triplet`.
- **F. Unresolved:** Disagreement without confirmed root cause.
