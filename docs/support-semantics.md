# Support Semantics Specification

**Purpose:** Formalize all support definitions, denominators, duplicate/null behaviors, cache keys, and anti-monotonicity validity across WARMR and Pattern-miner-mm2.

---

## 1. Formal Definitions

Let $\mathcal{D}$ be a multiset/set of ground facts in the AtomSpace (note: MORK PathMap stores a **set** of atoms, so duplicate identical ground facts collapse to 1 atom), and let $Q(\vec{X})$ be a conjunctive query $L_1 \wedge \dots \wedge L_k$ with key variable(s) $\vec{X}_0 \subseteq \vec{X}$ (in WARMR, $\vec{X}_0 = (\text{var } 0)$ bound by `key(X)`).

### 1.1 Distinct Key-Binding Support (WARMR Primary)
$$\text{supp}_{\text{key}}(Q, \mathcal{D}, \text{key}) = |\{ \theta_0 \in \text{answerset}(?-\text{key}, \mathcal{D}) \mid \exists \theta' \text{ extending } \theta_0 \text{ s.t. } \mathcal{D} \models Q\theta' \}|$$
- **Relative key support:**
  $$\text{rel\_supp}_{\text{key}}(Q, \mathcal{D}, \text{key}) = \frac{\text{supp}_{\text{key}}(Q, \mathcal{D}, \text{key})}{|\text{answerset}(?-\text{key}, \mathcal{D})|} = \frac{\text{supp}_{\text{key}}(Q)}{N_{\text{key}}}$$
- **Zero key domain ($N_{\text{key}} = 0$):** Support is `0`; relative support is undefined / guarded (`0/0` prevented).
- **Multiple witnesses for one key:** Collapsed into 1 via `(key_witness $qid $k)` in PathMap.
- **Null / missing key:** Keys not present in `positive_example` (or declared key predicate) are never counted, even if they satisfy the body literals.

### 1.2 Complete Substitution Count (MM2 `count-fast` / Homomorphic Valuation Count)
$$\text{supp}_{\text{match}}(Q, \mathcal{D}) = |\{ \theta : \text{Vars}(Q) \to \text{Dom}(\mathcal{D}) \mid \forall i \in \{1,\dots,k\},\; L_i\theta \in \mathcal{D} \}|$$
- **Important MORK Behavior:** MORK's `count-fast` (and `count ... $fact` over a query `(, L_1 ... L_k)`) counts **every satisfying variable assignment $\theta$** (every match tuple of all variables in $Q$), NOT distinct key projections!
- **Worked Family Example (`Task.pdf`):**
  Facts: `(Parent Abel Hana)`, `(Parent Hana Sami)`, `(Parent Hana Lidiya)`, `(Parent Bereket Sara)`, `(Parent Sara Noah)`.
  Query: `(Parent $x $y) AND (Parent $y $z)`.
  - `supp_match` = **3** complete substitutions: `(Abel, Hana, Sami)`, `(Abel, Hana, Lidiya)`, `(Bereket, Sara, Noah)`.
  - `supp_key` (with key `Parent(X, Y)` or `positive_example(X)`):
    - Under `positive_example(X)` over all 7 individuals: **2** (`Abel`, `Bereket`), denominator = `7`, relative support = `2/7`.
    - Under `key = Parent(X, Y)` (`Task.pdf` §4): the key bindings are the 5 `Parent(X, Y)` pairs, of which **2** pairs `(Abel, Hana)` and `(Bereket, Sara)` extend to `(Parent X Y) AND (Parent Y Z)`, so `supp_key` = **2**, denominator = `5`, relative support = `2/5`.
    *(Note: Both denominators `N_keys` must be explicit in reports!)*

### 1.3 Probability Denominators in Surprisingness
Three denominators exist in the literature and MM2 codebase:
1. **Ordered Cartesian Universe (`DB-SIZE ^ k`):** Used in `Pattern-miner-mm2/src/surp/isurp/` (`emp-prob-pbs.metta`, `pro-prob-wout-joint.metta`, `emp-tv.metta`):
   $$U_{\text{prod}}(\mathcal{D}, k) = |\mathcal{D}|^k$$
   where $k$ is the number of conjuncts in the pattern/block.
2. **Unordered Combination Universe (`C(DB-SIZE, k)`):** Used in `Pattern-miner-mm2/src/surp/isurp-old.metta`:
   $$U_{\text{comb}}(\mathcal{D}, k) = \binom{|\mathcal{D}|}{k} = \frac{|\mathcal{D}|^{\underline{k}}}{k!}$$
3. **Key-Domain Universe (`N_key`):** For WARMR key-projected probabilities:
   $$P_{\text{key}}(Q) = \frac{\text{supp}_{\text{key}}(Q)}{N_{\text{key}}}$$
   Note that $P_{\text{key}}(Q)$ is the true entity-prevalence probability over the key population, whereas $\text{supp}_{\text{match}}(Q) / |\mathcal{D}|^k$ is the tuple-space probability over all $k$-tuples of facts. **Never mix these two denominators silently.**

---

## 2. Duplicate Facts & Multiple Witnesses

- **MORK AtomSpace (PathMap):** Stores a mathematical set of ground atoms. Loading `(Parent Abel Hana)` twice results in a single atom in AtomSpace.
- **Multiple witnesses per key:** Handled identically by design in `supp_key` (collapsed to 1), whereas `supp_match` increments once per distinct witness tuple.
- **Repeated / symmetric literals:** E.g., `(Parent $x $y) AND (Parent $x $z)` on `(Parent Hana Sami)` and `(Parent Hana Lidiya)` produces 4 complete matches `((Hana, Sami, Sami), (Hana, Sami, Lidiya), (Hana, Lidiya, Sami), (Hana, Lidiya, Lidiya))` under `supp_match`, but **1** key witness (`Hana`) under `supp_key`!

---

## 3. Support Cache Identity

- **Cache Key:** `(support_cache $support_mode $key_scope $canonical_body $count)`
  - Separating `$support_mode` (`key_projected` vs `complete_match`) and `$key_scope` prevents cross-contamination if both modes or different key sets are used in one run.
  - `$canonical_body` is the canonicalized, sorted, alpha-normalized indexed conjunction `(L_1 ... L_k)` using `(var 0), (var 1), ...`.
- **Invariance Guarantee:** Cached and uncached executions MUST return identical support counts for every canonical candidate.

---

## 4. Anti-Monotonicity Validity Analysis

Let $Q' = Q \wedge L$ be a conjunction extension of $Q$.

### Theorem 1 (Valid under `supp_key`):
$$\text{supp}_{\text{key}}(Q \wedge L) \le \text{supp}_{\text{key}}(Q)$$
*Proof:* Any key binding $\theta_0$ satisfying $Q \wedge L$ has an extension $\theta'$ satisfying $Q$ and $L$, hence satisfies $Q$. Therefore $\{k \mid Q'(k)\} \subseteq \{k \mid Q(k)\}$. Valid unconditionally for positive definite Horn clauses. $\blacksquare$

### Theorem 2 (**CONDITIONAL / CAN FAIL** under `supp_match`!):
Consider adding a disconnected or branching literal $L$ sharing a 1-to-many variable:
- Suppose `(Inheritance Allen man)` (1 match) and `(Inheritance Allen tag1)`, `(Inheritance Allen tag2)` (2 facts).
- Let $Q = \text{(Inheritance \$x man)}$: $\text{supp}_{\text{match}}(Q) = 1$.
- Let $Q' = \text{(Inheritance \$x man)} \wedge \text{(Inheritance \$x \$y)}$: $\theta$ can bind `$x=Allen` with `$y \in \{man, tag1, tag2\}$, giving $\text{supp}_{\text{match}}(Q') = 3 > 1$!
- **Critical Conclusion:** Under `supp_match` (homomorphic valuation counting), adding a body literal with a fresh existential variable can **strictly increase** support if an entity has $>1$ matching facts for the new literal!
- **Consequence for Pruning:**
  1. Anti-monotonic pruning on `supp_match` is ONLY guaranteed when specializing a variable to a constant (or equating two existing variables), NOT when adding a new clause with a fresh output variable (unless every entity has $\le 1$ fact for that clause, or support projects onto a fixed key!).
  2. When running WARMR in `complete_match` mode to compare against MM2, we MUST document that MM2's `conjunction-expansion` prunes by `supp_match(Q) >= MIN-SUPPORT` heuristically (not strictly anti-monotonically when degrees $> 1$ exist), OR keep `supp_key` as the pruning guard when key-projected anti-monotonicity is required.
