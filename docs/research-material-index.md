# Research Material Index

**Locations Audited:**
- `/home/hope/Projects/warmr-experiment/project-reference-materials/`
- `/home/hope/Downloads/pattern -material/`

---

## 1. Core Primary Papers & Task Specifications

| Filename | Location | Research Topic | Relevant Sections / Pages | Key Mathematical Definitions | Related Implementation Files | Open Verification Questions |
|---|---|---|---|---|---|---|
| `Task.pdf` | `project-reference-materials/` & `pattern -material/` | Original WARMR vs Hyperon Pattern Miner investigation task | Sec 1–6 (pp. 1–3) | Family dataset `(Parent Abel Hana)` etc.; `(Parent $x $y) AND (Parent $y $z)` worked example (3 substitutions vs 2 key bindings) | `benchmarks/recursive-family.metta`, `data.metta` | Verify M1 harness reproduces 3 complete matches and 2 distinct key bindings |
| `dmkd99.pdf` (also `warmr.pdf`) | `project-reference-materials/` & `pattern -material/` | Dehaspe & Toivonen (1999), *Discovery of Frequent Datalog Patterns*, DMKD 3:7–36 | Sec 2.2 (pp. 10–11), Sec 2.3 WRMODE (pp. 11–14), Sec 3.2 Warmr algorithm (pp. 15–19), Sec 3.3 Query Extensions (pp. 19–20) | $\text{frq}(Q, r, \text{key}) = \frac{|\{\theta_k \in \text{ans}(?-\text{key}, r) \mid Q\theta_k \text{ succeeds}\}|}{|\{\theta_k \in \text{ans}(?-\text{key}, r)\}|}$; $\theta$-subsumption; Warmr-Gen / Warmr-Eval; confidence $\text{supp}(Q_2)/\text{supp}(Q_1)$ | `src/language-bias.metta`, `src/candidate-gen.metta`, `src/pruning.metta`, `src/search-loop.metta` | How to bridge WRMODE bias with general connected conjunction expansion |
| `Mining Association Rules in Multiple Relations.pdf` (also `orginal_warmr.pdf`) | `project-reference-materials/` & `pattern -material/` | Dehaspe & De Raedt (1997), *Mining Association Rules in Multiple Relations*, ILP LNCS 1297 | Sec 1–4 | Original Warmr multi-relational association rules | `src/warmr.metta` | — |
| `Surprisingness_A_Novel_Objective_Interestingness_Measure_in_Hypergraph (2).pdf` | `pattern -material/` | **Paper A:** Ke, Goertzel, Spronck, van der Peet, *Surprisingness – A Novel Objective Interestingness Measure in Hypergraph Pattern Mining for Unsupervised Common Sense Learning* | Sec III.A `Surp_I` (pp. 3–4, Ex. 1), Sec III.B `Surp_II` (pp. 4–5, Fig. 1–2, Ex. 2), Sec IV–V (pp. 5–8) | $\text{Surp\_I}(S) = \min_{\text{existing partitions}} \frac{|P(S) - \prod_i P(s_i)|}{\prod_i P(s_i)}$; $\text{Surp\_II}(S) = \min_{S^*_i} \frac{|P(S) - P_{\text{sup}}(S^*_i, S)|}{P_{\text{sup}}(S^*_i, S)}$ with $P_{\text{sup}}(M, AB) = P(M)\frac{P(B)}{P(W)}$ | Missing in both WARMR and MM2 (`main`); to be implemented in M8 | Paper Ex. 2-a/2-b contain arithmetic typos in text (`0.0000725` vs `0.0000775`, `0.000003` vs `0.000018`); verify exact formula vs text |
| `MineSurprisingPatterns (2).pdf` | `pattern -material/` | **Paper B:** Geisweiller & Goertzel (2019), *An Inferential Approach to Mining Surprising Patterns in Hypergraphs*, AGI 2019 | Sec 2.4 Miner algo (pp. 4–5), Sec 3 Reasoning rules (pp. 5–6), Sec 4 Surprisingness & JSD (pp. 6–8), Sec 4.1 I-Surprisingness (p. 8), Sec 5 Reasoning tree & dynamic surp (pp. 8–9) | $\text{surp}(P, D) = \text{dst}(\text{emp}(P, D), \text{est}(P, D))$; $\text{est}(P)$ via independent clause product $\times$ joint-variable equality probability; second-order Beta-binomial truth values; JSD distance | `Pattern-miner-mm2/src/surp/isurp/`, `src/surp/truth-values/`, `src/surp/jsd/` | MM2 `pro-tv-wout-joint` averages block TVs instead of multiplying strengths; document this PeTTa/MM2 convention vs pure probability product |

---

## 2. Secondary Tutorials, Reports & Related Materials in `pattern -material/`

| Filename | Research Topic | Relevance | Notes |
|---|---|---|---|
| `PatternMiner-Tutorial-Draft (2).pdf` | Hyperon Pattern Miner tutorial (May 15, 2025) | Sec 3–5 explain `get-links`, `specialize`, `combine-with`, `iSurprisingness` in classic MeTTa | Documents legacy `iSurprisingness` using `/ P_obs` normalization (distinct from `isurp-old` `max(Emax, Pobs)`) |
| `Hyperon Paper (2).pdf` | OpenCog Hyperon (arXiv:2310.18318v1, Sep 2023) | Background on AtomSpace, MeTTa, PLN | Conceptual context |
| `STLM_mining_v4.pdf`, `STLM_Paper_summary.pdf`, `STLM_Paper_Summarized_Simply.pdf`, `Pattern_Mining_terms.pdf` | Goertzel (Jan 2026), *Pattern Mining via Budgeted Inference, Dependency Towers, and Support Tensor Logic Machines* | Newer budgeted-inference / STLM framework | Out of scope for M1–M11 MM2 adoption unless referenced as future work |
| `metta-port-highlevel-guide (2).pdf` | Geisweiller (Mar 2025), AS-MOSES port to MeTTa | Cognitive synergy context | Background only |
| `WARMR_vs_Hyperon_Pattern_Miner.pdf`, `WARMR_vs_Hyperon_Pattern_Miner_Report.pdf`, `WARMR_vs_Hyperon_Pattern_Miner_Report_v2.docx`, `WARMR_and_Hyperon_Pattern_Miner_Research_Report_v3.docx` | Prior WARMR vs Pattern Miner comparison reports | Earlier comparison drafts by user | Useful context; verify any claims against actual code |
| `Architectures_of_Relational_Mining__WARMR_vs_hyperon.mp4`, `AGI_2027...mp4`, `.jpeg` | Video/media assets | Non-text overview media | Not primary mathematical references |
