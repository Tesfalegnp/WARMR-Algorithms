# Presentation Demo Commands (Local Temporary Cheatsheet)

> **Note:** Each command includes `MORK_BIN=bin/mork` so you can copy and paste any block directly into a terminal from `/home/hope/Projects/warmr-experiment` without extra setup.  
> Delete this file (`rm termpary.md`) after your presentation — it is local only and not pushed to git.

---

## 1. Shared MM2 Benchmark (`ugly-sodaDrinker` — Binary Relations, Depths 1–3)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/ugly-sodaDrinker.metta \
  --keys benchmarks/ugly-sodaDrinker-keys.metta \
  --bias config/mm2-bias.metta \
  --min-support 2 \
  --max-length 3
```

*(Stricter threshold `min-support 5` as used in E2E regression:)*

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/ugly-sodaDrinker.metta \
  --keys benchmarks/ugly-sodaDrinker-keys.metta \
  --bias config/mm2-bias.metta \
  --min-support 5 \
  --max-length 3
```

---

## 2. Family Dataset (`data.metta` — Classic Grandparent Chain)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset data.metta \
  --keys benchmarks/family-keys.metta \
  --bias config/family-bias.metta \
  --min-support 2 \
  --max-length 2
```

---

## 3. Recursive Family Datalog (`recursive-family.metta` — Intensional Rules + Chaining)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/recursive-family.metta \
  --keys benchmarks/family-keys.metta \
  --bias config/family-bias.metta \
  --min-support 2 \
  --max-length 2
```

---

## 4. Unary Properties (`unary-properties.metta` — Arity 1 Attributes)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/unary-properties.metta \
  --keys benchmarks/unary-properties-keys.metta \
  --bias config/unary-bias.metta \
  --min-support 5 \
  --max-length 2
```

---

## 5. Ternary Transactions (`ternary-transactions.metta` — Arity 3 Banking Transfers)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/ternary-transactions.metta \
  --keys benchmarks/ternary-transactions-keys.metta \
  --bias config/ternary-bias.metta \
  --min-support 2 \
  --max-length 2
```

---

## 6. 4-Ary Security Events (`events-4ary.metta` — Arity 4 Audit Logs)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/events-4ary.metta \
  --keys benchmarks/events-4ary-keys.metta \
  --bias config/events-4ary-bias.metta \
  --min-support 2 \
  --max-length 2
```

---

## 7. Deep Relational Chain — 5 Hops (`deep-chain.metta` — Multi-Proof + Pruning at Depth 5)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/deep-chain.metta \
  --keys benchmarks/deep-chain-keys.metta \
  --bias config/deep-chain-bias.metta \
  --min-support 2 \
  --max-length 5
```

---

## 8. Deep Relational Chain — 8 Hops (`deep-chain-8.metta` — Max Verified Depth 8)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/deep-chain-8.metta \
  --keys benchmarks/deep-chain-keys.metta \
  --bias config/deep-chain-bias.metta \
  --min-support 1 \
  --max-depth 8
```

---

## 9. Synthetic Gene Pathways (`synthetic-genes.metta` — Constants & Regulation)

```bash
MORK_BIN=bin/mork ./scripts/run-warmr.sh \
  --dataset benchmarks/synthetic-genes.metta \
  --keys benchmarks/synthetic-genes-keys.metta \
  --bias config/synthetic-bias.metta \
  --min-support 2 \
  --max-length 2
```

---

## 10. Automated Test Suites (Optional Demo Verification)

```bash
# Run all MORK unit & integration test suites
MORK_BIN=bin/mork ./scripts/run-tests.sh
```

```bash
# Run end-to-end CLI regression across the 6 production benchmarks
MORK_BIN=bin/mork ./scripts/test-cli-e2e.sh
```
