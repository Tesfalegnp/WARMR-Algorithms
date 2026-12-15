# Truth-Value and Second-Order Probability Model

**Primary Reference:** Paper B (Geisweiller & Goertzel 2019), Sec. 4–5 (pp. 7–9); Goertzel et al. (2009), *Probabilistic Logic Networks* Ch. 4.  
**Reference Code:** `Pattern-miner-mm2/src/surp/truth-values/` (`emp/`, `est/`) and `src/surp/jsd/beta-cdf.metta`.  
**Proposed WARMR Location:** `src/surprisingness/truth-values/empirical-truth.metta`, `estimated-truth.metta`.

---

## 1. PLN Simple Truth Values and Beta-Binomial Mapping

A PLN Simple Truth Value `(STV s c)` or `(EMPTV s c)` encodes:
- **Strength ($s \in [0, 1]$):** Mean / point probability estimate.
- **Confidence ($c \in [0, 1)$):** Sample-size certainty controlled by lookahead personality parameter $k_{\text{tv}} = 800.0$:
  $$c(N) = \frac{N}{N + k_{\text{tv}}}, \qquad N(c) = \frac{k_{\text{tv}} \cdot \min(c, c_{\max})}{1 - \min(c, c_{\max})}$$
  where $k_{\text{tv}} = 800.0$ (`tv-default-k`) and $c_{\max} = 0.9999998$ (`tv-confidence-max`) prevent division by zero at $c = 1.0$.

### 1.1 Conversion to Second-Order Beta Distribution
With uniform Bayesian prior $(\alpha_0, \beta_0) = (1.0, 1.0)$:
$$\alpha = \alpha_0 + s \cdot N(c), \qquad \beta = \beta_0 + (1 - s) \cdot N(c)$$
- **Small sample ($N$ small, $c \to 0$):** $\alpha \approx 1, \beta \approx 1$ $\Rightarrow$ flat `Beta(1, 1)` uniform prior (high uncertainty; reduces JSD between small-sample distributions, matching Paper B p. 7).
- **Large sample ($N$ large, $c \to 1$):** Narrow peaked Beta distribution around $s$ (even small differences in $s$ produce large JSD).
- **Beta Mean & Variance (`beta-distribution.metta`):**
  $$\mu = \frac{\alpha}{\alpha + \beta}, \qquad \sigma^2 = \frac{\alpha \beta}{(\alpha + \beta)^2 (\alpha + \beta + 1)}$$

### 1.2 Conversion from `(mean, variance)` back to `STV` (`mk-stv`)
$$\alpha + \beta = \frac{\mu(1 - \mu)}{\sigma^2} - 1, \qquad \alpha = \mu (\alpha + \beta), \qquad \beta = (1 - \mu)(\alpha + \beta)$$
$$N_{\text{rec}} = \max(\alpha + \beta - (\alpha_0 + \beta_0),\; 0.1), \qquad c = \frac{N_{\text{rec}}}{N_{\text{rec}} + k_{\text{tv}}}$$
Mode strength:
- If $\alpha > 1$ and $\beta > 1$: $s = \frac{\alpha - 1}{\alpha + \beta - 2}$.
- Edge branches (`beta-distribution.metta` lines 394–410):
  - $\alpha \le 1, \beta > 1 \Rightarrow s = 0$
  - $\alpha > 1, \beta \le 1 \Rightarrow s = 1$
  - $\alpha \le 1, \beta \le 1 \Rightarrow s = \mu$.

---

## 2. Empirical Truth Value (`emp-tv`)

From `src/surp/truth-values/emp/emp-tv.metta`:
Given pattern $P$ with $|P|$ clauses, support $\text{supp}(P)$, and database size $|\text{DB}|$:
$$U = |\text{DB}|^{|P|}, \qquad s_{\text{emp}} = \frac{\text{supp}(P)}{U}, \qquad c_{\text{emp}} = 0.1 \cdot \frac{U}{U + 800.0}$$
Result: `(EMPTV s_emp c_emp)`.
*(Note: The `0.1` discount factor matches PeTTa/C++ OpenCog Pattern Miner convention without sampling.)*

### WARMR Key-Projected Variant
When running under WARMR key-projected probability (distinct keys $N_{\text{key}} > 0$):
- $s_{\text{emp,key}} = \text{supp}_{\text{key}}(P) / N_{\text{key}}$
- $c_{\text{emp,key}} = \frac{N_{\text{key}}}{N_{\text{key}} + 800.0}$ (or $0.1 \cdot \frac{N_{\text{key}}}{N_{\text{key}} + 800.0}$ when aligned with MM2's confidence discount; both must be explicitly configurable and documented).

---

## 3. Estimated Truth Value (`est-tv`)

From `src/surp/truth-values/est/`:
1. **Block Empirical TV (`block-tv.metta`):** For each block $B$ in partition $\pi$:
   $$U_B = |\text{DB}|^{|B|}, \qquad s_B = \frac{\text{supp}(B)}{U_B}, \qquad c_B = 0.1 \cdot \frac{U_B}{U_B + 800.0}$$
2. **Partition Combination without Joint Correction (`pro-tv-wout-joint.metta` + `average-tv.metta`):**
   - **Critical Observation from MM2 Audit:** `pro-tv-wout-joint` in PeTTa/MM2 computes `avrg_tv` over the block `EMPTV`s of partition $\pi$:
     $$\mu_{\text{avg}} = \frac{1}{m}\sum_{j=1}^m \mu_j, \qquad \sigma^2_{\text{avg}} = \frac{1}{m}\sum_{j=1}^m \big(\sigma_j^2 + (\mu_j - \mu_{\text{avg}})^2\big)$$
     and converts $(\mu_{\text{avg}}, \sigma^2_{\text{avg}})$ to `(STV s_pro c_pro)` via `mk-stv`.
   - **Notice:** This averages block truth values (mixture of Betas) rather than multiplying block probabilities! (This is verified in `src/surp/tests/truth-values/est/pro-tv-wout-joint-test.metta` and `est-tv-woman-human-soda-test.metta`).
3. **Joint-Variable Equality Scaling (`ji-tv-est.metta`):**
   $$s_{\text{ji}}(\pi) = s_{\text{pro}}(\pi) \cdot \text{eq\_prob}(\pi), \qquad c_{\text{ji}}(\pi) = c_{\text{pro}}(\pi) \cdot 0.1$$
4. **Across-Partition Aggregation (`do-ji-tv-est.metta`):**
   Applies `avrg_tv` across all partitions $\pi \in \Pi^*(P)$ to produce `(est-tv-of $pattern (STV s_est c_est))`.

### Independent-Product Second-Order Alternative
Notice that in pure Paper B Sec. 4.1, multiplying independent probabilities $P_{\text{ind}} = \prod_j P(B_j)$ differs from PeTTa/MM2's `avrg_tv` mixture in `pro-tv-wout-joint`. To guarantee both mathematical fidelity and exact MM2 reproducibility:
- In **MM2-aligned `jsd` mode** (Milestone 6 & 7), we faithfully reproduce MM2's `avrg_tv` + `mk-stv` + `beta_cdf_f64` pipeline so WARMR matches MM2 outputs identically!
- We also explicitly document the difference between `pro-tv-wout-joint` (`avrg_tv`) and multiplicative `pro-prob-wout-joint` ($\prod P(B_j)$) in our reports.
