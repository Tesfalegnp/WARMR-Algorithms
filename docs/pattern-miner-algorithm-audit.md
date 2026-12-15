# Pattern-miner-mm2 Algorithm Audit

**Reference Commit:** `153afdae240d5235cdd045112f5d04b4bfb397a0` (`main`), supplemented by `upstream/surp` (`85e0098`) and `upstream/isurp-staging` (`4dc6c39`).

---

## 1. Frequent Pattern Mining Pipeline (`src/freq/`)

### 1.1 Entry & Control Flow
- `src/miner/pattern-miner.metta` (`pattern-miner-fn`): Converts raw facts matching `$root-pattern` into `(FACT ...)` at `f000`, invokes `frequent-pattern-miner-fn` (`f010..f999`), then `do-surp-fn` (`s000..s930`), then `collect-pattern-miner-result` (`s940`).
- `src/freq/frequent-pattern-miner.metta`: Runs `iterative-miner-fn` (`f010..f970`) first, then `conjunction-expansion-fn` (`f999`).

### 1.2 Abstraction, Valuation & Specialization (`src/freq/components/candidate-patterns.metta`)
1. **`get-vars-for-tree` (`f010..f039`):** Normalizes variables with `vars_to_indices`, walks binary/triplet expressions recursively, records `(get-vars-for-tree-result $id $path $var-node)`.
   - *Constraint:* Walk rules `gv-split-pair` and `gv-split-triplet` only split arity-2 and arity-3 tuples.
2. **`get-value-at-position` (`f100..f190`):** Recursive index walker using `gap-arg-index` (`arg/0`, `arg/1`, `arg/2` — limited to indices 0..2).
3. **`valuation` (`f200..f240`):** Matches `(FACT $pattern)`, extracts variable bindings at every variable path, emits `(valuation-binding $id $path $var $value)` AND `(valuation-binding $id $path $var $var)` (keeping the variable uninstantiated as an option).
4. **`shallow-abstraction` (`f350..f399`):** For each `valuation-binding`, atoms/vars stay as-is; nested pair/triplet expressions have their direct arguments replaced by split variables `(var (0 1))`, `(var (0 2))`, creating `(shallow-abstraction-binding ...)`.
5. **`pruned-specialization-combinations` (`f500..f522`):** Iterates positions left-to-right, maintains variable consistency (if a variable repeats across positions, reuses the same marker or forces equality), and **prunes prefix combinations** whose `(FACT ...)` count is `< MIN-SUPPORT` before completing later slots.
6. **`candidate-pattern` (`f610..f691`):** Counts matches of `(FACT $match-pattern)` via MORK `count` (total matching expression count, NOT distinct key entities), filters by `MIN-SUPPORT`, normalizes via `indices_to_vars` -> `vars_to_indices`, emits `(candidate-pattern $id $normalized $support)`.

### 1.3 Iterative Mining (`src/freq/components/iterative-miner.metta`)
- Checks if a candidate introduces nested expression depth relative to its parent (`has-nested-expression-with-respect-to`), checks `not_subsumed`, and recursively launches `run-iterative-miner` on nested candidates.
- *Known test status:* `src/freq/tests/components/iterative-miner-test.metta` currently fails 1 assertion (`(iterative-candidate-pattern iter-smoke (Inheritance $a (eval $b $c)) (Inheritance (var 0) (eval (var 1) (var 2))) 2)` missing).

### 1.4 Connected Conjunction Expansion (`src/freq/components/conjunction-expansion-triplet.metta`)
1. **Intake:** Accepts either `(pattern 0 $p)` seeds or `(iterative-candidate-pattern ...)` from `iterative-miner`. Registers every 1-clause base as `(ce-base $candidate)` and queues size-1 `(ce-support 1 ($candidate) $support)`.
2. **Support Gate (`f105..f112`):** Uses `src/common-utils/utils.metta` `support-gate` (`cached` or `uncached`) with MORK `count-fast`.
   - **Important:** `count-fast` counts **all homomorphic variable valuations** satisfying the comma-conjunction `(, clause1 clause2 ...)` in the AtomSpace (complete substitutions, NOT distinct keys).
3. **Filtering (`f130..f145`):** Compares `$support >= MIN-SUPPORT` (`support-at-least`). Publishes `(expanded-conjunct $size $candidate $support)` **only when `$size == MAX-SIZE`**.
4. **Expansion (`f200..f431`):** If `size < MAX-SIZE`, pairs `$conjunct` with each `$base` (triplet `($pred $left $right)`):
   - Scans `$conjunct` to collect existing `(var i)` indices; computes fresh `(var max+1)`.
   - Connected mapping rules:
     - Repeated source variable `($p (var i) (var i))`: maps both slots to one existing `(var k)`.
     - Distinct source variables `($p (var i) (var j))`: `(existing, existing/fresh)` or `(fresh, existing)`.
     - Constant + variable: variable slot must map to an existing variable.
     - Two constants: no connected mapping emitted.
   - Forms union `union-atom (' (($base) $conjunct))`.
5. **Canonicalization & Filtering (`f501..f531`):**
   - Calls `canonicalize-indexed-conjunction` (`sort-atom` -> `indices_to_vars` -> `vars_to_indices`).
   - Checks `size <= MAX-SIZE` and `new_size > old_size` (rejects if union did not grow because `$base` was already in `$conjunct`).
   - Rejects 3-clause patterns containing a redundant variable-only clause `($p (var x) (var y))` covered by `($p (var x) $a)` and `($p $b (var y))` (`ce-drop-abstract-*`).

---

## 2. Support Cache (`src/common-utils/utils.metta`)

- `(support-cache $canonical-candidate $support)`: Global AtomSpace cache keyed by canonical indexed conjunction.
- `support-gate`: Supports `cached` and `uncached` modes via `(INPUT SUPPORT-MODE $mode)`.
- `support-cache-work` deduplicates concurrent identical requests; seeds `0` before `count-fast` (because `count-fast` only writes when matches > 0) and retracts `0` on match.

---

## 3. Surprisingness Pipelines (`src/surp/`)

### 3.1 Dispatcher (`src/surp/surp.metta`)
- Dispatches `(do-surp)` based on `(INPUT SURP-MODE $mode)`:
  - `none`: no scoring.
  - `isurp-old`: `src/surp/isurp-old.metta`.
  - `isurp`: `src/surp/isurp/isurp.metta` (+ components).
  - `jsd`: `src/surp/jsd/jsd-surprisingness.metta` (+ `truth-values/` + `isurp` components up to `block-support` and `eq-prob`).

### 3.2 Modular ISurp (`src/surp/isurp/`)
1. `bootstrap-partitions.metta`: Calls pure `partitions` helper on `$indexed-pattern`, producing all set partitions of clauses **excluding** the trivial 1-block partition `{pattern}`.
2. `block-support.metta`: Counts each block via `support-gate` (`count-fast`).
3. `pro-prob-wout-joint.metta`: For each block $B_j$ in partition $\pi$, computes $P(B_j) = \text{supp}(B_j) / |\text{DB}|^{|B_j|}$ and multiplies $\prod_j P(B_j)$.
4. `eq-prob.metta` & `abstractness-sort.metta`: Finds joint variables appearing in $\ge 2$ blocks of $\pi$. Uses the PeTTa-aligned DB-size fallback:
   $$\text{eq\_prob}(\pi) = |\text{DB}|^{-\sum_{v \in \text{Joint}(\pi)} (\text{conn\_blocks}(v, \pi) - 1)}$$
   *(Note: `abstractness-sort.metta` computes the most abstract connected block for debugging/future exact value-count, while `eq-prob.metta` uses the DB-size fallback because counting unique values of a generated variable panics in MORK's `count` sink.)*
5. `ji-prob-est.metta` & `do-ji-prob.metta`: $\text{est}(\pi) = \text{pro\_prob}(\pi) \cdot \text{eq\_prob}(\pi)$; collects list over all partitions.
6. `emp-prob-pbs.metta`: $\text{emp}(P) = \text{supp}(P) / |\text{DB}|^{|P|}$.
7. `isurp.metta`: $[E_{\min}, E_{\max}] = [\min_\pi \text{est}(\pi), \max_\pi \text{est}(\pi)]$; $d = \max(E_{\min} - \text{emp}, \text{emp} - E_{\max}, 0)$; if `NORMALIZATION = TRUE`, $\min(1, d / \max(E_{\max}, \text{emp}))$, else $\min(1, d)$.

### 3.3 Second-Order Truth Values & Beta-CDF JSD (`src/surp/truth-values/` + `src/surp/jsd/`)
- **Empirical TV (`emp-tv.metta`):** $s_{\text{emp}} = \text{supp}(P) / |\text{DB}|^{|P|}$, $c_{\text{emp}} = 0.1 \cdot \frac{|\text{DB}|^{|P|}}{|\text{DB}|^{|P|} + 800}$.
- **Estimated TV (`est-tv.metta` chain):**
  - Block TV: $s_B = \text{supp}(B)/|\text{DB}|^{|B|}$, $c_B = 0.1 \cdot \frac{|\text{DB}|^{|B|}}{|\text{DB}|^{|B|} + 800}$.
  - `pro-tv-wout-joint`: Averages block TVs of a partition using `avrg_tv` (Beta mean/variance averaging in `average-tv.metta` — **note: averages strengths rather than multiplying them**).
  - `ji-tv-est`: Scales strength by `eq_prob` and confidence by `0.1`: $\text{STV}(s \cdot \text{eq\_prob},\; c \cdot 0.1)$.
  - `do-ji-tv-est`: Averages `ji-tv-est` across all partitions via `avrg_tv`.
- **JSD (`beta-cdf.metta`, `average-cdf.metta`, `kld.metta`, `do-jsd.metta`):**
  - Converts `(STV/EMPTV s c)` to $n = 800 \cdot \min(c, 0.9999998) / (1 - \min(c, 0.9999998))$, $\alpha = 1 + s n$, $\beta = 1 + (1-s) n$.
  - Samples `beta_cdf_f64(alpha, beta, (i+1)/10)` for $i=0..9$.
  - `kld.metta` takes bin masses $p_i = F(x_i) - F(x_{i-1})$ and sums $p_i \log_2(p_i / q_i)$ (skipping bins $\le 10^{-32}$).
  - `do-jsd.metta` computes $\sqrt{\frac{1}{2}(D_{\text{KL}}(P\|M) + D_{\text{KL}}(Q\|M))}$ (Jensen-Shannon Distance in bits).

### 3.4 Legacy & Experimental Variants
- **`isurp-old.metta`:** Uses $C(\text{DB-SIZE}, k)$ universe count, no `eq-prob` joint-variable correction, `block-prob = block_supp / C(DB-SIZE, k_full)` (on `upstream/surp` generalized to arbitrary partition sizes).
- **`isurp-jsd-mm2.metta` (on `upstream/isurp-staging`):** First-order Bernoulli $\sqrt{\text{JSD}}$ between `Bernoulli(emp)` and `Bernoulli(q)` where $q$ is the nearest bound of $[E_{\min}, E_{\max}]$ ($0$ if inside).
