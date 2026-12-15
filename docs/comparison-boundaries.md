# Comparison Boundaries: WARMR vs. Pattern-miner-mm2

**Purpose:** Explicitly document what falls inside the common comparable space vs. what is outside comparison scope, so no invalid equivalence claims are made.

---

## 1. Common Supported Comparison Space

1. **Flat Triplet / Binary Knowledge Graphs** (e.g., `ugly-sodaDrinker`, `family`, `synthetic-genes`, `small..very_large` benchmarks):
   - Facts of shape `(<pred> <arg1> <arg2>)`.
   - Connected conjunctions up to depth $d$.
   - Variables, constants, shared variables, repeated variables.
2. **Multi-Arity Flat Relations (Arities 1–4)** when compared against WARMR and MM2 general `surp` / `candidate-patterns`:
   - Note: `Pattern-miner-mm2/src/freq/components/conjunction-expansion-triplet.metta` is restricted to **triplets** (`($pred $left $right)`). Multi-arity conjunction expansion (unary + binary + ternary + 4-ary) is a WARMR capability not present in MM2's `conjunction-expansion-triplet.metta`.
3. **Surprisingness Scoring over Identical Pattern + Support + DB-SIZE Inputs:**
   - Modular `isurp` (`src/surp/isurp/`).
   - Legacy `isurp-old` (`src/surp/isurp-old.metta`, using `upstream/surp` generalized product).
   - Second-order Beta-CDF `jsd` (`src/surp/jsd/` + `src/surp/truth-values/`).
   - Bernoulli `sqrt(JSD)` (`upstream/isurp-staging:src/surp/isurp-jsd-mm2.metta`).

---

## 2. Explicit Non-Equivalences & Boundaries

1. **Key-Projected Support vs. Valuation Match Count:**
   - On 1-to-many graphs (e.g. `Parent` where `Hana` has 2 children, or `Inheritance` with multiple properties), `supp_key` $\ne$ `supp_match`. Equivalence requires matching support modes (`complete_match` vs `complete_match`, or `key_projected` vs `key_projected`).
2. **WRMODE Bias Restriction vs. Unconstrained MM2 Discovery:**
   - When WRMODE restricts predicates, types, or slot modes (e.g. disallowing `(Inheritance $x $y)` with both slots free, or disallowing constants in slot 1), WARMR intentionally explores a strict subset of MM2's hypothesis space.
   - To reproduce MM2's full triplet space, WRMODE must declare the corresponding `modeb` signatures (including `(+ t) (- t)`, `(- t) (+ t)`, `(+ t) (# c)`, `(# c) (+ t)`, `(+ t) (+ t)`).
3. **Nested Hypergraph Expressions:**
   - MM2's `iterative-miner` discovers nested patterns like `(Inheritance $a (eval $b $c))`. Flat Datalog WARMR does not natively mine nested sub-trees without reification or an explicit shallow-abstraction adapter.
4. **Output Depth Semantics:**
   - WARMR emits all frequent levels $1 \dots \text{MAX\_LENGTH}$.
   - MM2 `conjunction-expansion-triplet` emits only `size == MAX-SIZE`.
   - Comparisons must filter or collect per level $k$.
5. **Surprisingness_I and Surprisingness_II (Ke et al.):**
   - Implemented in WARMR from Paper A; **absent** in `Pattern-miner-mm2`. Therefore evaluated against Paper A's mathematical definitions and numerical examples rather than MM2 code.
6. **Dynamic Inferential Surprisingness (Geisweiller & Goertzel Sec. 5):**
   - Neither MM2 nor WARMR implements open-ended PLN/URE inference-chain surprisingness; only the independence-based estimator `(IS)` + Beta-binomial / JSD pipeline is implemented.
