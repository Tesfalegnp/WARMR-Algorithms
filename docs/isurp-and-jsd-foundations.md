# ISurp and Jensen-Shannon Distance Foundations

**Primary Reference:** Paper B (Geisweiller & Goertzel 2019), Sec. 4–5 (pp. 6–9).  
**Reference Code:** `Pattern-miner-mm2/src/surp/isurp/`, `src/surp/jsd/`, `src/surp/isurp-old.metta`, and `upstream/isurp-staging:src/surp/isurp-jsd-mm2.metta`.

---

## 1. Independence-Based Surprisingness (`ISurp`)

### 1.1 Mathematical Model (Paper B, Sec. 4.1, p. 8)
Given a $k$-clause pattern $P = C_1 \wedge \dots \wedge C_k$ ($k \ge 2$):
1. **Partitions ($\Pi^*(P)$):** Enumerate all set partitions $\pi = \{B_1, \dots, B_m\}$ of $\{C_1, \dots, C_k\}$ with $m \ge 2$ non-empty blocks (excluding the trivial 1-block partition $\{P\}$).
   - *MM2 Source:* `src/surp/isurp/components/bootstrap-partitions.metta` (pure `partitions` helper).
   - *WARMR Location:* `src/surprisingness/isurp/partitions.metta`.
2. **Block Empirical Probability (`pro_prob_wout_joint`):**
   Assuming blocks $B_1, \dots, B_m$ are independent (ignoring shared variables):
   $$P_{\text{ind}}(\pi) = \prod_{j=1}^{m} P_{\text{emp}}(B_j)$$
   where in MM2: $P_{\text{emp}}(B_j) = \frac{\text{supp}(B_j)}{|\text{DB}|^{|B_j|}}$.
   - *MM2 Source:* `block-support.metta`, `pro-prob-wout-joint.metta`.
   - *WARMR Location:* `src/surprisingness/isurp/block-support.metta`, `independence-estimation.metta`.
3. **Joint-Variable Equality Correction (`eq_prob`):**
   In Paper B (Sec. 4.1, p. 8), a connected pattern such as $R(X, Y) \wedge R(Y, Z)$ is equivalent to $R(X, Y_1) \wedge R(Y_2, Z) \wedge (Y_1 = Y_2)$.
   Let $\text{Joint}(\pi)$ be the set of variables appearing in $\ge 2$ distinct blocks of $\pi$, and let $c(v, \pi) \ge 2$ be the number of distinct blocks of $\pi$ containing $v$.
   - **PeTTa/MM2 Validated Formula (`src/surp/isurp/components/eq-prob.metta`):**
     $$\text{eq\_prob}(\pi) = \prod_{v \in \text{Joint}(\pi)} |\text{DB}|^{-(c(v, \pi) - 1)} = |\text{DB}|^{-\sum_{v \in \text{Joint}(\pi)} (c(v, \pi) - 1)}$$
     If $\text{Joint}(\pi) = \emptyset$, $\text{eq\_prob}(\pi) = 1.0$.
   - *Note on `abstractness-sort.metta`:* PeTTa's original `eq-prob` conceptually orders connected blocks by abstractness and counts distinct variable values (`value-count`); MM2 materializes `abstractness-sort.metta` for inspection but uses the PeTTa-aligned DB-size fallback above because MORK panics on dynamic variable-projection `count` sinks (`docs/isurp-module-validation.md` lines 389–397).
   - *WARMR Location:* `src/surprisingness/isurp/abstractness.metta`, `equality-probability.metta`.
4. **Joint-Independent Estimate (`ji_prob_est`):**
   $$P_{\text{est}}(\pi) = P_{\text{ind}}(\pi) \cdot \text{eq\_prob}(\pi)$$
   - *MM2 Source:* `ji-prob-est.metta`, `do-ji-prob.metta`.
5. **Expected Probability Interval (`ji_prob_est_interval`):**
   $$E_{\min} = \min_{\pi \in \Pi^*(P)} P_{\text{est}}(\pi), \qquad E_{\max} = \max_{\pi \in \Pi^*(P)} P_{\text{est}}(\pi)$$
   - *MM2 Source:* `isurp.metta` (`s120..s121`).
   - *WARMR Location:* `src/surprisingness/isurp/interval.metta`.
6. **Empirical Probability (`emp_prob_pbs`):**
   $$p = P_{\text{emp}}(P) = \frac{\text{supp}(P)}{|\text{DB}|^{|P|}}$$
   - *MM2 Source:* `emp-prob-pbs.metta`.
   - *WARMR Location:* `src/surprisingness/isurp/empirical-probability.metta`.
7. **Interval Distance & Normalization (`isurp`):**
   $$d = \max(E_{\min} - p,\; p - E_{\max},\; 0.0)$$
   - If `NORMALIZATION = FALSE`: $\text{ISurp}(P) = \min(d, 1.0)$.
   - If `NORMALIZATION = TRUE`:
     $$\text{ISurp}(P) = \min\!\left(\frac{d}{\max(E_{\max}, p)},\; 1.0\right)$$
   - *Edge Case:* If $\max(E_{\max}, p) = 0$, score is `0.0` (guarded against `0/0`).

### 1.2 Sanity Reference Case (`docs/isurp-module-validation.md` lines 287–381)
Dataset (`DB-SIZE = 4`): `(Inheritance Allen man)`, `(Inheritance Bob man)`, `(Inheritance Allen ugly)`, `(Inheritance Lily ugly)`.
Pattern: `(Inheritance $x man) AND (Inheritance $x ugly)` (`support = 1`):
- Partition: `(((Inheritance (var 0) man)) ((Inheritance (var 0) ugly)))`
- Block supports: `2` and `2`
- $P_{\text{ind}} = (2/4) \cdot (2/4) = 0.25$
- $\text{eq\_prob} = 1 / 4^{2-1} = 0.25$
- $P_{\text{est}} = 0.25 \cdot 0.25 = 0.0625$, interval $[0.0625, 0.0625]$
- $p = 1 / 4^2 = 0.0625$
- $\text{ISurp} = 0.0$.

---

## 2. Jensen-Shannon Divergence and Distance (`JSD`)

### 2.1 Divergence vs. Distance Convention
- **Kullback-Leibler Divergence (base-2, in bits):**
  $$D_{\text{KL}}(P \| Q) = \sum_{i: p_i > \epsilon,\, q_i > \epsilon} p_i \log_2 \frac{p_i}{q_i}$$
  where MM2 uses $\epsilon = 10^{-32}$ (`src/surp/jsd/kld.metta`).
- **Jensen-Shannon Divergence ($\text{JSD}$):**
  $$\text{JSD}(P, Q) = \frac{1}{2}\big(D_{\text{KL}}(P \| M) + D_{\text{KL}}(Q \| M)\big), \qquad M = \frac{1}{2}(P + Q)$$
  With $\log_2$, $\text{JSD}(P, Q) \in [0, 1]$, symmetric ($\text{JSD}(P, Q) = \text{JSD}(Q, P)$), and $\text{JSD}(P, P) = 0$.
- **Jensen-Shannon Distance ($\text{dst}_{\text{JS}}$):**
  $$\text{dst}_{\text{JS}}(P, Q) = \sqrt{\text{JSD}(P, Q)} \in [0, 1]$$
  Endres & Schindelin (2003, cited in Paper B Ref. [3]) proved $\sqrt{\text{JSD}}$ is a true metric satisfying the triangle inequality.
  **Both `Pattern-miner-mm2/src/surp/jsd/do-jsd.metta` and `isurp-jsd-mm2.metta` return the metric distance $\sqrt{\text{JSD}}$!**
  In WARMR, we expose both `jsd_divergence` and `jsd_distance` (`sqrt(jsd_divergence)`), using `jsd_distance` as the primary score to match Paper B and MM2.

### 2.2 Discretized Second-Order Beta-CDF JSD (`src/surp/jsd/`)
Given two Beta distributions (represented via `(EMPTV/STV s c)` $\rightarrow$ `Beta(alpha, beta)`):
1. Sample CDF at $B = 10$ uniform grid points $x_i = (i+1)/B$ ($i = 0, \dots, B-1$):
   $$F_P(x_i) = I_{x_i}(\alpha_P, \beta_P), \qquad F_Q(x_i) = I_{x_i}(\alpha_Q, \beta_Q)$$
   using `beta_cdf_f64`. Note $F(1.0) = 1.0$, and $F(0.0) = 0.0$ implicitly.
2. Compute midpoint CDF: $F_M(x_i) = \frac{1}{2}(F_P(x_i) + F_Q(x_i))$.
3. Recover bin probability masses via successive CDF differences ($F(x_{-1}) = 0$):
   $$p_i = F_P(x_i) - F_P(x_{i-1}), \quad q_i = F_Q(x_i) - F_Q(x_{i-1}), \quad m_i = F_M(x_i) - F_M(x_{i-1})$$
   Notice $\sum_{i=0}^{B-1} p_i = F_P(1.0) = 1.0$, so the binned distributions are exact normalized PMFs!
4. Compute $D_{\text{KL}}(P \| M)$ and $D_{\text{KL}}(Q \| M)$ in `log2_f64` (skipping bins where $p_i \le 10^{-32}$ or $m_i \le 10^{-32}$), then $\text{dst}_{\text{JS}} = \sqrt{\frac{1}{2}(D_{\text{KL}}(P\|M) + D_{\text{KL}}(Q\|M))}$.

*Bugfix Note from `upstream/surp`:* Check that left and right CDF lists have equal length (`kld.metta` / `average-cdf.metta`) before element-wise iteration.

### 2.3 First-Order Bernoulli JSD (`upstream/isurp-staging:isurp-jsd-mm2.metta`)
Separate from second-order Beta JSD: compares first-order $\text{Bernoulli}(p)$ with $\text{Bernoulli}(q)$ where $q$ is the nearest bound of $[E_{\min}, E_{\max}]$ ($0$ if $E_{\min} \le p \le E_{\max}$). We keep this cleanly separated from second-order Beta JSD if documented or offered as `bernoulli-jsd`.
