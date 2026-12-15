# Surprisingness Mathematical Foundations: Unified Overview

**Primary References:**
- **Paper A:** Shujing Ke, Ben Goertzel, Pieter Spronck, Alex van der Peet, *"Surprisingness – A Novel Objective Interestingness Measure in Hypergraph Pattern Mining for Unsupervised Common Sense Learning"*
- **Paper B:** Nil Geisweiller & Ben Goertzel (2019), *"An Inferential Approach to Mining Surprising Patterns in Hypergraphs"*, DOI `10.1007/978-3-030-27005-6_6`

---

## 1. Taxonomy of Surprisingness Measures

Surprisingness measures how strongly an observed pattern deviates from an expected baseline. Four distinct mathematical formulations appear across the two papers and `Pattern-miner-mm2`:

| Measure | Reference | Baseline / Expected Model | Probability / TV Representation | Distance / Comparison Formula | Output Range |
|---|---|---|---|---|---|
| **Surprisingness_I (`surp-i`)** | Paper A, Sec. III.A (pp. 3–4) | Product of probabilities over all **existing** partitions of subpatterns | First-order frequency/probability $P(\cdot)$ | $\min_{\pi \in \mathcal{P}_{\text{exist}}(S)} \frac{\lvert P(S) - \prod_{B \in \pi} P(B) \rvert}{\prod_{B \in \pi} P(B)}$ | $[0, \infty)$ (ratio) |
| **Surprisingness_II (`surp-ii`)** | Paper A, Sec. III.B (pp. 4–5) | Expected probability derived from Type-2 **superpatterns** $S^*_i$ | First-order frequency/probability $P(\cdot)$ | $\min_{S^*_i} \frac{\lvert P(S) - P_{\text{sup}}(S^*_i, S) \rvert}{P_{\text{sup}}(S^*_i, S)}$ or `Null` if no Type-2 superpattern | $[0, \infty)$ or `Null` |
| **ISurp (`isurp`)** | Paper B, Sec. 4.1 (p. 8) + MM2 `src/surp/isurp/` | Interval $[E_{\min}, E_{\max}]$ across partitions with **joint-variable equality correction** | First-order point probabilities (`DB-SIZE^k` or `key` domain) | $d = \max(E_{\min} - p, p - E_{\max}, 0)$; normalized $\min(1, d / \max(E_{\max}, p))$ | $[0, 1]$ |
| **Second-Order Beta JSD (`jsd`)** | Paper B, Sec. 4–5 (pp. 6–9) + MM2 `src/surp/jsd/` & `truth-values/` | Second-order Beta distribution $\text{est}(P, D)$ derived from partitions + equality correction | Second-order Beta distributions converted from `(STV / EMPTV s c)` | $\sqrt{\frac{1}{2}\big(D_{\text{KL}}(P_{\text{emp}} \| M) + D_{\text{KL}}(P_{\text{est}} \| M)\big)}$ using $\log_2$ over 10-bin Beta CDF | $[0, 1]$ (bits) |
| **Bernoulli JSD (`bernoulli-jsd`)** | MM2 `upstream/isurp-staging:src/surp/isurp-jsd-mm2.metta` | Nearest bound $q \in \{E_{\min}, E_{\max}\}$ of ISurp interval | First-order $\text{Bernoulli}(p)$ vs $\text{Bernoulli}(q)$ | $0$ if $E_{\min} \le p \le E_{\max}$; else $\sqrt{\text{JSD}_2(\text{Bern}(p), \text{Bern}(q))}$ | $[0, 1]$ |

---

## 2. Dynamic Inferential Surprisingness vs. Implemented Independence Estimator

Paper B (Sec. 5, pp. 8–9) frames general surprisingness as:
$$\text{surp}(P, D) = \text{dst}(\text{emp}(P, D), \text{est}(P, D))$$
where $\text{est}(P, D)$ can in principle be derived by an arbitrary inference engine (e.g., PLN/URE chaining `cat -> pet` and `pet & food -> cat & food`).

**Explicit Scope Distinction:**
- **Implemented:** Only the `(IS)` independence-based estimator (partitioning + joint-variable equality correction) is implemented in `Pattern-miner-mm2` and targeted in WARMR M5–M7.
- **Not Implemented (Future Work):** Open-ended background-knowledge inference chains for $\text{est}(P, D)$ (Paper B Sec. 5, paragraph 3).

---

## 3. Non-Conflation Policy

1. Never average, sum, or silently combine `isurp`, `jsd`, `surprisingness-i`, and `surprisingness-ii` into a single score.
2. Each measure is selected explicitly and outputs its own labeled record (`method`, `pattern`, `support`, `expected`, `actual`, `score`, `status`).
3. See the companion documents for full derivations:
   - `docs/surprisingness-i-and-ii.md`
   - `docs/isurp-and-jsd-foundations.md`
   - `docs/truth-value-and-probability-model.md`
