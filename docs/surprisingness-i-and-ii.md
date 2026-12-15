# Surprisingness_I and Surprisingness_II (Ke et al.)

**Primary Reference:** Shujing Ke, Ben Goertzel, Pieter Spronck, Alex van der Peet, *"Surprisingness – A Novel Objective Interestingness Measure in Hypergraph Pattern Mining for Unsupervised Common Sense Learning"* (Paper A).

**Pattern-miner-mm2 Status:** Not implemented in `Pattern-miner-mm2` (only `isurp`, `isurp-old`, `jsd`, `bernoulli-jsd` exist in MM2). Implemented from primary mathematical definitions in WARMR (Milestone 8).

**Proposed WARMR Location:** `src/surprisingness/surp-i.metta`, `src/surprisingness/surp-ii.metta`.

---

## 1. Surprisingness_I (`Surp_I`)

### 1.1 Mathematical Definition (Paper A, Sec. III.A, Def. 1, pp. 3–4)
For a pattern $S$ consisting of $k \ge 2$ clauses $\{c_1, \dots, c_k\}$, let $\Pi^*(S)$ be the set of all non-trivial partitions $\pi = \{B_1, \dots, B_m\}$ of $S$ ($m \ge 2$, each $B_j \subsetneq S$ non-empty). A partition $\pi$ is **applicable** iff every component block $B_j \in \pi$ exists in the pattern/database (i.e., $P(B_j) > 0$ / exists in the evaluated pattern collection):
$$\text{Surp\_I}(S) = \min_{\substack{\pi = \{B_1, \dots, B_m\} \in \Pi^*(S) \\ \forall B_j \in \pi,\; P(B_j) > 0}} \frac{\left| P(S) - \prod_{j=1}^{m} P(B_j) \right|}{\prod_{j=1}^{m} P(B_j)}$$

### 1.2 Inputs, Interpretation & Assumptions
- **Inputs:** Observed probability $P(S)$ and probabilities $P(B_j)$ of all non-empty proper subpatterns $B_j \subsetneq S$ (connected or disconnected, subject to existence).
- **Interpretation:** Measures the minimum relative deviation between $P(S)$ and any independence-based product estimate $\prod_j P(B_j)$ across valid partitions. Both positively surprising ($P(S) > \prod P(B_j)$) and negatively surprising ($P(S) < \prod P(B_j)$) patterns receive positive scores via $|\cdot|$.
- **Incomplete Subpatterns (Paper A Sec. III.A.3, p. 4):** In hypergraphs/relational patterns (e.g. `A - B - C`), subpatterns like `(A, C)` may be disconnected or absent from the mined database. Any partition $\pi$ containing an absent or zero-probability block $B_j$ is **excluded** from the $\min$, rather than failing or dividing by zero.
- **Note on Probability Definition in WARMR:**
  - Under **key-projected probability**: $P(X) = \text{supp}_{\text{key}}(X) / N_{\text{key}}$. Notice that if $B_1, B_2$ share the key `(var 0)` and are conditionally independent given nothing else, $P_{\text{key}}(B_1) \cdot P_{\text{key}}(B_2)$ is the exact independent key-prevalence expectation!
  - Under **complete-match probability**: $P(X) = \text{supp}_{\text{match}}(X) / |\mathcal{D}|^{|X|}$ (or universe denominator).
  - For 2-clause patterns, only 1 partition $\{\{c_1\}, \{c_2\}\}$ exists. For 3-clause patterns $\{A, B, C\}$, up to 4 partitions exist: $\{AB, C\}$, $\{BC, A\}$, $\{AC, B\}$, $\{A, B, C\}$.

### 1.3 Edge Cases
- **Single-clause pattern ($|S| = 1$):** Undefined / not applicable (`na`, score `0.0` or `none`).
- **Zero-support pattern ($P(S) = 0$) with $\prod P(B_j) > 0$:** $\text{Surp\_I}(S) = |0 - E| / E = 1.0$ ($100\%$ less frequent than expected).
- **No applicable partition** (all partitions contain an absent/zero-probability block): status `undefined` / `no_applicable_partition`.
- **Zero expected probability ($\prod P(B_j) = 0$):** Excluded by the applicability guard $P(B_j) > 0$.

### 1.4 Paper Numerical Validation (Example 1 & Section V.B)
- **Example 1 (Paper A, p. 3):** $P(A)=1, P(B)=0.5, P(C)=0.001, P(AB)=0.5, P(BC)=0.0001, P(AC)=0.001$:
  - $\text{Surp\_I}(AB) = |0.5 - 1\cdot 0.5| / 0.5 = 0$.
  - $\text{Surp\_I}(AC) = |0.001 - 1\cdot 0.001| / 0.001 = 0$.
  - $\text{Surp\_I}(BC) = |0.0001 - 0.5\cdot 0.001| / 0.0005 = 0.0004 / 0.0005 = 0.8$ ($80\%$).
- **Section V.B Corpus (Paper A, p. 8):** $N=10000$, $B$ (female) $=5000$, $D$ (male) $=5000$, $C$ (nurse) $=10$, $BC=9$, $DC=1$, $E$ (singer) $=8$, $DE=4$, $BE=4$:
  - $\text{Surp\_I}(BC) = |0.0009 - 0.0005| / 0.0005 = 0.8$.
  - $\text{Surp\_I}(DC) = |0.0001 - 0.0005| / 0.0005 = 0.8$.
  - $\text{Surp\_I}(DE) = 0$, $\text{Surp\_I}(BE) = 0$.

---

## 2. Surprisingness_II (`Surp_II`)

### 2.1 Mathematical Definition (Paper A, Sec. III.B, Def. 2, pp. 4–5)
Surprisingness_II compares the actual probability $P(S)$ of pattern $S$ against the expected probability $P_{\text{sup}}(S^*_i, S)$ derived from each valid **Type-2 superpattern** $S^*_i$ of $S$:
$$\text{Surp\_II}(S) = \min_{S^*_i \in \text{Super}_2(S)} \frac{\left| P(S) - P_{\text{sup}}(S^*_i, S) \right|}{P_{\text{sup}}(S^*_i, S)}$$
where if a component $B$ of $S$ is abstracted/generalized in $S^*_i$ to a subpattern $W$ (e.g. replacing a constant $c$ in $B$ with a fresh variable $V$ and adding a taxonomy/context constraint $Y(V)$ so $S^*_i = (S \setminus B) \cup W$), then:
$$P_{\text{sup}}(S^*_i, S) = P(S^*_i) \cdot \frac{P(B)}{P(W)}$$
Equivalently for $S = A \wedge B$ and $S^* = A \wedge W$ (where $W$ generalizes $B$):
$$P_{\text{sup}}(S^*, A \wedge B) = P(A \wedge W) \cdot \frac{P(B)}{P(W)}$$

### 2.2 Type-1 vs. Type-2 Superpatterns (Paper A, Fig. 1, p. 4)
- **Type-1 Superpattern (Superset):** Adds a new constraint $C$ to $S$ ($S_1 = S \wedge C$, so $P(S_1) \le P(S)$). Used by Webb's Exclusive Criterion, **NOT** `Surp_II`.
- **Type-2 Superpattern (Abstraction / Generalization):** Weakens a constant node $c$ in a clause of $S$ into a variable $v_2$ constrained by a $(k+1)$-gram / relational predicate on $v_2$ (e.g. `Go = (var1 is dog) & (var1 eats pork)` $\rightarrow$ `G2 = (var1 is dog) & (var1 eats var2) & (var2 is meat)`). Thus $P(G_2) \ge P(G_o)$ when the category holds for $c$.

### 2.3 Edge Cases & Paper Numerical Validation
- **No Type-2 Superpattern exists ($\text{Super}_2(S) = \emptyset$):** Paper A explicitly defines $\text{Surp\_II}(S) = \text{Null}$ (Table III & IV, pp. 6–7), indicating $S$ is already maximally abstract in the database.
- **Zero denominator ($P(W) = 0$ or $P_{\text{sup}} = 0$):** Exclude that superpattern from the $\min$.
- **Validation Note on Paper A Example 2 (pp. 4–5):**
  - Paper values: $P(A)=0.1, P(Z)=0.0002, P(B)=0.00005, P(C)=0.00003, P(D)=0.000018$, $P(AB)=0.000079, P(AC)=0.000046, P(AD)=0.000028, P(M)=0.00031, P(W)=0.0002$.
  - Exact arithmetic from paper formula $P_{\text{sup}}(M, \cdot) = P(M)\cdot P(\cdot)/P(W)$:
    - $P_{\text{sup}}(M, AB) = 0.00031 \cdot 0.00005 / 0.0002 = 0.0000775$ $\Rightarrow$ $\text{Surp\_II}(AB) = |0.000079 - 0.0000775| / 0.0000775 \approx 0.01935$ ($1.94\%$). *(Note: Paper A text line 530 prints `0.0000725` and `5.33%` — a typo in the paper's hand-computation, since $0.31 \times 5 / 2 = 0.775$ and $|79 - 75|/75 = 5.33\%$!)*
    - $P_{\text{sup}}(M, AC) = 0.00031 \cdot 0.00003 / 0.0002 = 0.0000465$ $\Rightarrow$ $\text{Surp\_II}(AC) = |0.000046 - 0.0000465| / 0.0000465 \approx 0.01075$ ($1.08\%$; paper prints `1.7%`).
    - $P_{\text{sup}}(M, AD) = 0.00031 \cdot 0.000018 / 0.0002 = 0.0000279$ $\Rightarrow$ $\text{Surp\_II}(AD) = |0.000028 - 0.0000279| / 0.0000279 \approx 0.00358$ ($0.36\%$, exact match!).
  - We document both the exact formula evaluation and the paper's typographical discrepancy in `Example 2-b` rather than altering the formula.
