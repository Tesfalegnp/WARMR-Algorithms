# Shared Pattern Representation Specification

**Purpose:** Define the canonical internal pattern representation shared across WARMR's refinement, canonicalization, conjunction expansion, support calculation, and surprisingness modules.

---

## 1. Canonical Indexed Pattern Format

Every relational pattern in WARMR is represented by its canonical body list:
```metta
((<pred_1> <arg_11> ... <arg_1a1>) (<pred_2> <arg_21> ... <arg_2a2>) ...)
```

### 1.1 Term Representation
- **Variables:** Indexed markers `(var 0)`, `(var 1)`, `(var 2)`, ...
  - In WARMR key-rooted queries, `(var 0)` is bound to the key entity `(positive_example <key>)` (or general `modeh` key variables).
  - Variable indices are assigned sequentially (`0, 1, 2, ...`) by order of first appearance from left to right after sorting body literals.
- **Constants:**
  - WARMR bias constants are wrapped as `(const <symbol>)` in candidate metadata (`(Inheritance (var 0) (const man))`), and unwrapped to `<symbol>` when building MORK executable queries (`(Inheritance $v0 man)`).
  - *Adapter note:* MM2 uses bare symbols `(Inheritance (var 0) man)`. To compare patterns across WARMR and MM2 cleanly, the shared pattern adapter strips `(const c) -> c` during canonical cross-system serialization while preserving `(const c)` internally in WARMR where needed to distinguish constants from 2-element expressions or types.
- **Repeated Variables:** Supported natively (e.g. `((Parent (var 0) (var 0)))` or `((edge (var 0) (var 1)) (edge (var 1) (var 0)))`).
- **Shared Variables:** Any `(var i)` appearing in $\ge 2$ literals is a shared / joint variable.
- **Multi-Arity Relations:**
  - Arity 1: `(active (var 0))`
  - Arity 2: `(parent (var 0) (var 1))`
  - Arity 3: `(transfer (var 0) (var 1) (const citi))`
  - Arity 4: `(audit_log (var 0) (const login) (const mobile) (const success))`
  - Arbitrary arity $k \ge 1$ supported in generic canonicalization, conjunction expansion, and query evaluation (`indices_to_vars`).

### 1.2 Connectedness
A conjunctive query $Q = L_1 \wedge \dots \wedge L_k$ is **connected** (and key-rooted) iff:
1. Every literal $L_i$ shares at least one variable with $\{L_1, \dots, L_{i-1}\}$ (or contains `(var 0)`), forming a single connected component in the literal-variable incidence graph.
2. In WARMR key-rooted queries, `(var 0)` appears in $Q$ (for $k \ge 1$).

### 1.3 Canonical Serialization
Canonicalization (`src/canonicalize.metta`) enforces:
1. **Literal Sorting:** `sort-atom` over the body list `($L_1 ... $L_k)`.
2. **Duplicate Literal Removal:** Adjacent identical literals after sorting are collapsed to a single occurrence ($L \wedge L \equiv L$) and length is decremented accordingly.
3. **Alpha-Normalization:** `indices_to_vars` followed by `vars_to_indices` re-indexes variables sequentially `(var 0), (var 1), ...` by first occurrence in the sorted body.

**Boundary Note (Key Variable Preservation):**
If `sort-atom` reorders literals so that a literal NOT containing `(var 0)` moves before a literal containing `(var 0)`, then `vars_to_indices` would re-index that other variable to `(var 0)`!
- **Example:** `((Parent (var 0) (var 1)) (Active (var 1)))` -> `sort-atom` puts `(Active (var 1))` first -> `vars_to_indices` makes `((Active (var 0)) (Parent (var 1) (var 0)))`, shifting the key variable from `(var 0)` to `(var 1)`!
- **Mandatory Invariant for Key-Projected WARMR:** Every candidate MUST retain an explicit `(key_var <idx>)` (or keep `(key $kvar)` metadata, or sort only non-key positionally / track which canonical `(var i)` corresponds to the key variable) so key projection never projects onto the wrong variable after `sort-atom` + `vars_to_indices`! This is a critical discovery from auditing `src/canonicalize.metta`!

---

## 2. Expressiveness Boundaries vs. Pattern-miner-mm2

| Pattern Feature | Common Comparison Domain ($\mathcal{L}_{\text{common}}$) | Outside $\mathcal{L}_{\text{common}}$ |
|---|---|---|
| Flat unary/binary/ternary/4-ary predicates | Supported in WARMR + MM2 (triplets native in MM2 `conjunction-expansion-triplet`; 1..4-ary in general MM2 `candidate-patterns` / WARMR) | Arity $\ge 5$ unless extended |
| Constants & repeated/shared variables | Supported in both | Numeric inequality constraints `<`, `>` inside bodies |
| Nested S-expressions `(Inheritance $a (eval $b $c))` | Supported in MM2 `iterative-miner` via `shallow-abstraction`; requires either flattened reification or WARMR shallow-abstraction adapter | Not representable in flat Datalog WRMODE without flattening or adapter |
| Recursive Datalog intensional predicates | Supported natively in WARMR (`exec (datalog ...)`); requires pre-materialization in MM2 | Dynamic backward-chaining during matching |
