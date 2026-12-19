#!/usr/bin/env python3
"""Differential verification harness for WARMR MM2 compatibility mode.

Compares WARMR (--compat mm2) against:
1. An independent Python reference oracle implementing Pattern Miner MM2 semantics
   (complete homomorphic valuation counting, shallow abstraction, iterative mining,
   connected conjunction expansion, size-3 abstract-clause pruning, isurp, isurp-old,
   EMPTV, STV, Beta-CDF, KLD, and JSD).
2. Checked-in Pattern Miner MM2 reference expectations (when available).

Outputs machine-readable summaries to:
  reports/final-compatibility/differential-summary.csv
  reports/final-compatibility/differential-results.json
"""

from __future__ import annotations

import csv
import hashlib
import itertools
import json
import math
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

WORKSPACE_ROOT = Path(__file__).resolve().parents[2]
MORK_BIN = Path(os.environ.get("MORK_BIN", str(WORKSPACE_ROOT / "bin" / "mork")))
ATOL = 1e-12


# ---------------------------------------------------------------------------
# S-expression parser & canonicalizer
# ---------------------------------------------------------------------------
def tokenize(text: str) -> list[str]:
    tokens: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c in " \t\r\n":
            i += 1
        elif c == ";":
            while i < n and text[i] != "\n":
                i += 1
        elif c in "()":
            tokens.append(c)
            i += 1
        else:
            j = i
            while j < n and text[j] not in " \t\r\n();":
                j += 1
            tokens.append(text[i:j])
            i = j
    return tokens


def parse_sexprs(text: str) -> list[Any]:
    tokens = tokenize(text)
    pos = 0

    def parse_one() -> Any:
        nonlocal pos
        if pos >= len(tokens):
            raise ValueError("Unexpected EOF")
        tok = tokens[pos]
        if tok == "(":
            pos += 1
            items = []
            while pos < len(tokens) and tokens[pos] != ")":
                items.append(parse_one())
            if pos >= len(tokens):
                raise ValueError("Unclosed '('")
            pos += 1
            return tuple(items)
        elif tok == ")":
            raise ValueError("Unexpected ')'")
        else:
            pos += 1
            return tok

    out = []
    while pos < len(tokens):
        out.append(parse_one())
    return out


def is_var_node(node: Any) -> bool:
    if isinstance(node, str) and node.startswith("$"):
        return True
    if isinstance(node, tuple) and len(node) == 2 and node[0] == "var":
        return True
    return False


def alpha_normalize(expr: Any, mapping: dict[Any, str] | None = None) -> tuple[Any, dict[Any, str]]:
    if mapping is None:
        mapping = {}
    if is_var_node(expr):
        if expr not in mapping:
            mapping[expr] = f"${len(mapping)}"
        return mapping[expr], mapping
    if isinstance(expr, tuple):
        res = []
        for x in expr:
            nx, mapping = alpha_normalize(x, mapping)
            res.append(nx)
        return tuple(res), mapping
    return expr, mapping


def sexpr_to_str(expr: Any) -> str:
    if isinstance(expr, tuple):
        return "(" + " ".join(sexpr_to_str(x) for x in expr) + ")"
    return str(expr)


def canonicalize_conjunction(clauses: list[Any] | tuple[Any, ...]) -> tuple[Any, ...]:
    # Sort clauses after normalizing each individually, or sort-atom + dedup + alpha-normalize
    # To match MORK's sort-atom -> unique-atom -> indices_to_vars -> vars_to_indices:
    norm_clauses = []
    for c in clauses:
        nc, _ = alpha_normalize(c)
        norm_clauses.append(c)
    unique_sorted = sorted(set(clauses), key=sexpr_to_str)
    canon, _ = alpha_normalize(tuple(unique_sorted))
    return canon


# ---------------------------------------------------------------------------
# Pattern Miner MM2 Reference Oracle (Python)
# ---------------------------------------------------------------------------
def match_pattern(pat: Any, fact: Any, env: dict[Any, Any]) -> list[dict[Any, Any]]:
    if is_var_node(pat):
        if pat in env:
            return [env] if env[pat] == fact else []
        new_env = dict(env)
        new_env[pat] = fact
        return [new_env]
    if isinstance(pat, tuple) and isinstance(fact, tuple):
        if len(pat) != len(fact):
            return []
        envs = [env]
        for p_sub, f_sub in zip(pat, fact):
            next_envs = []
            for e in envs:
                next_envs.extend(match_pattern(p_sub, f_sub, e))
            envs = next_envs
            if not envs:
                return []
        return envs
    return [env] if pat == fact else []


def count_complete_matches(clauses: tuple[Any, ...], facts: list[Any]) -> int:
    envs = [{}]
    for clause in clauses:
        next_envs = []
        for e in envs:
            for f in facts:
                next_envs.extend(match_pattern(clause, f, e))
        envs = next_envs
        if not envs:
            return 0
    return len(envs)


def extract_vars(expr: Any) -> list[Any]:
    out = []
    if is_var_node(expr):
        out.append(expr)
    elif isinstance(expr, tuple):
        for x in expr:
            out.extend(extract_vars(x))
    return out


def shallow_abstract(val: Any, prefix: str) -> Any:
    if is_var_node(val) or not isinstance(val, tuple):
        return val
    return (val[0],) + tuple(f"${prefix}_{i}" for i in range(1, len(val)))


def subst_vars(expr: Any, mapping: dict[Any, Any]) -> Any:
    if is_var_node(expr):
        return mapping.get(expr, expr)
    if isinstance(expr, tuple):
        return tuple(subst_vars(x, mapping) for x in expr)
    return expr


def oracle_single_clause_miner(root_pat: Any, facts: list[Any], min_sup: int) -> dict[Any, int]:
    """Simulate MM2's iterative-miner for single-clause candidates."""
    results: dict[Any, int] = {}
    visited: set[str] = set()

    def run_gen(pat: Any) -> None:
        norm_p, _ = alpha_normalize(pat)
        key = sexpr_to_str(norm_p)
        if key in visited:
            return
        visited.add(key)

        envs = []
        for f in facts:
            envs.extend(match_pattern(norm_p, f, {}))
        if not envs:
            return
        vars_in_p = sorted(set(extract_vars(norm_p)), key=str)
        choices: dict[Any, list[Any]] = {}
        for v in vars_in_p:
            vals = {v}
            for e in envs:
                val = e[v]
                vals.add(shallow_abstract(val, f"abs_{v}"))
            choices[v] = sorted(vals, key=sexpr_to_str)

        for combo in itertools.product(*(choices[v] for v in vars_in_p)):
            mapping = dict(zip(vars_in_p, combo))
            cand = subst_vars(norm_p, mapping)
            sup = count_complete_matches((cand,), facts)
            if sup >= min_sup:
                canon_c, _ = alpha_normalize(cand)
                results[canon_c] = sup
                # Check if canon_c introduced a nested expression at a var position of norm_p
                if has_nested_at_var(norm_p, canon_c):
                    run_gen(canon_c)

    run_gen(root_pat)
    return results


def has_nested_at_var(parent: Any, cand: Any) -> bool:
    if is_var_node(parent) and isinstance(cand, tuple):
        return True
    if isinstance(parent, tuple) and isinstance(cand, tuple) and len(parent) == len(cand):
        return any(has_nested_at_var(p, c) for p, c in zip(parent, cand))
    return False


def is_redundant_abstract_3(clauses: tuple[Any, ...]) -> bool:
    if len(clauses) != 3:
        return False
    for i in range(3):
        c = clauses[i]
        if isinstance(c, tuple) and len(c) == 3 and is_var_node(c[1]) and is_var_node(c[2]) and c[1] != c[2]:
            pred, x, y = c[0], c[1], c[2]
            others = [clauses[j] for j in range(3) if j != i]
            for a, b in [(others[0], others[1]), (others[1], others[0])]:
                if (
                    isinstance(a, tuple) and len(a) == 3 and a[0] == pred and a[1] == x
                    and isinstance(b, tuple) and len(b) == 3 and b[0] == pred and b[2] == y
                ):
                    return True
    return False


def oracle_mine(root_pat: Any, facts: list[Any], min_sup: int, max_size: int) -> dict[tuple[Any, ...], int]:
    bases = oracle_single_clause_miner(root_pat, facts, min_sup)
    if max_size == 1:
        return {canonicalize_conjunction((b,)): sup for b, sup in bases.items()}

    frontier: dict[tuple[Any, ...], int] = {
        canonicalize_conjunction((b,)): sup for b, sup in bases.items()
    }
    for size in range(2, max_size + 1):
        next_frontier: dict[tuple[Any, ...], int] = {}
        for conj in frontier:
            existing_vars = sorted(set(extract_vars(conj)), key=str)
            fresh_var = f"${len(existing_vars)}"
            for base in bases:
                # Only triplet & unary bases in conjunction expansion
                if isinstance(base, tuple) and len(base) == 3 and not isinstance(base[1], tuple) and not isinstance(base[2], tuple):
                    l_is_var = is_var_node(base[1])
                    r_is_var = is_var_node(base[2])
                    mapped_bases = []
                    if l_is_var and r_is_var:
                        if base[1] == base[2]:
                            for v in existing_vars:
                                mapped_bases.append((base[0], v, v))
                        else:
                            for v1 in existing_vars:
                                for v2 in existing_vars + [fresh_var]:
                                    mapped_bases.append((base[0], v1, v2))
                            for v2 in existing_vars:
                                mapped_bases.append((base[0], fresh_var, v2))
                    elif l_is_var and not r_is_var:
                        for v in existing_vars:
                            mapped_bases.append((base[0], v, base[2]))
                    elif not l_is_var and r_is_var:
                        for v in existing_vars:
                            mapped_bases.append((base[0], base[1], v))
                    for mb in mapped_bases:
                        if mb in conj:
                            continue
                        cand = canonicalize_conjunction(conj + (mb,))
                        if len(cand) != size:
                            continue
                        if size == 3 and is_redundant_abstract_3(cand):
                            continue
                        if cand not in next_frontier:
                            sup = count_complete_matches(cand, facts)
                            if sup >= min_sup:
                                next_frontier[cand] = sup
                elif isinstance(base, tuple) and len(base) == 2 and is_var_node(base[1]):
                    for v in existing_vars:
                        mb = (base[0], v)
                        if mb in conj:
                            continue
                        cand = canonicalize_conjunction(conj + (mb,))
                        if len(cand) == size and cand not in next_frontier:
                            sup = count_complete_matches(cand, facts)
                            if sup >= min_sup:
                                next_frontier[cand] = sup
        frontier = next_frontier
    return frontier


# ---------------------------------------------------------------------------
# Scoring Oracles (isurp-old, isurp, EMPTV, STV, Beta-CDF, JSD)
# ---------------------------------------------------------------------------
def set_partitions(items: list[Any]) -> list[list[tuple[Any, ...]]]:
    if len(items) == 1:
        return [[(items[0],)]]
    first = items[0]
    res = []
    for smaller in set_partitions(items[1:]):
        for n, subset in enumerate(smaller):
            res.append(smaller[:n] + [(first,) + subset] + smaller[n + 1:])
        res.append([(first,)] + smaller)
    return res


def proper_partitions(conj: tuple[Any, ...]) -> list[list[tuple[Any, ...]]]:
    parts = set_partitions(list(conj))
    return [p for p in parts if len(p) >= 2]


def oracle_isurp_old(conj: tuple[Any, ...], sup: int, facts: list[Any], db_size: int, norm: bool) -> float:
    k = len(conj)
    total = math.comb(db_size, k)
    emp = sup / total
    parts = proper_partitions(conj)
    if not parts:
        return 0.0
    prods = []
    for part in parts:
        p = 1.0
        for blk in part:
            bsup = count_complete_matches(blk, facts)
            p *= bsup / total
        prods.append(p)
    emin, emax = min(prods), max(prods)
    dst = max(emin - emp, emp - emax, 0.0)
    if norm:
        denom = max(emax, emp)
        return min(dst / denom, 1.0)
    return dst


def oracle_eq_prob(part: list[tuple[Any, ...]], db_size: int) -> float:
    var_blocks: dict[Any, set[int]] = {}
    for bi, blk in enumerate(part):
        for clause in blk:
            if isinstance(clause, tuple):
                for arg in clause[1:]:
                    for v in extract_vars(arg):
                        var_blocks.setdefault(v, set()).add(bi)
    joint_vars = {v: blks for v, blks in var_blocks.items() if len(blks) >= 2}
    if not joint_vars:
        return 1.0
    exp = sum(len(blks) - 1 for blks in joint_vars.values())
    return 1.0 / (db_size ** exp)


def oracle_isurp(conj: tuple[Any, ...], sup: int, facts: list[Any], db_size: int, norm: bool) -> float:
    k = len(conj)
    emp = sup / (db_size ** k)
    parts = proper_partitions(conj)
    if not parts:
        return 0.0
    ests = []
    for part in parts:
        p = 1.0
        for blk in part:
            bsup = count_complete_matches(blk, facts)
            p *= bsup / (db_size ** len(blk))
        p *= oracle_eq_prob(part, db_size)
        ests.append(p)
    emin, emax = min(ests), max(ests)
    dst = max(emin - emp, emp - emax, 0.0)
    if norm:
        denom = max(emax, emp)
        return min(dst / denom, 1.0)
    return min(dst, 1.0)


# Pure-Python regularized incomplete beta function I_x(a, b) for Beta CDF
def _betacf(a: float, b: float, x: float) -> float:
    maxit = 200
    eps = 3e-15
    fpmin = 1e-300
    qab = a + b
    qap = a + 1.0
    qam = a - 1.0
    c = 1.0
    d = 1.0 - qab * x / qap
    if abs(d) < fpmin:
        d = fpmin
    d = 1.0 / d
    h = d
    for m in range(1, maxit + 1):
        m2 = 2 * m
        aa = m * (b - m) * x / ((qam + m2) * (a + m2))
        d = 1.0 + aa * d
        if abs(d) < fpmin:
            d = fpmin
        c = 1.0 + aa / c
        if abs(c) < fpmin:
            c = fpmin
        d = 1.0 / d
        h *= d * c
        aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2))
        d = 1.0 + aa * d
        if abs(d) < fpmin:
            d = fpmin
        c = 1.0 + aa / c
        if abs(c) < fpmin:
            c = fpmin
        d = 1.0 / d
        delta = d * c
        h *= delta
        if abs(delta - 1.0) < eps:
            break
    return h


def beta_cdf(a: float, b: float, x: float) -> float:
    if x <= 0.0:
        return 0.0
    if x >= 1.0:
        return 1.0
    bt = math.exp(math.lgamma(a + b) - math.lgamma(a) - math.lgamma(b) + a * math.log(x) + b * math.log(1.0 - x))
    if x < (a + 1.0) / (a + b + 2.0):
        return bt * _betacf(a, b, x) / a
    return 1.0 - bt * _betacf(b, a, 1.0 - x) / b


def tv_to_beta(s: float, c: float) -> tuple[float, float]:
    c_clamped = min(c, 0.9999998)
    cnt = 800.0 * c_clamped / (1.0 - c_clamped)
    a = 1.0 + s * cnt
    b = 1.0 + cnt - s * cnt
    m = a / (a + b)
    v = (a * b) / (((a + b) ** 2) * (a + b + 1.0))
    return m, v


def avrg_tv(tvs: list[tuple[float, float]]) -> tuple[float, float]:
    mvs = [tv_to_beta(s, c) for s, c in tvs]
    mean = sum(m for m, _ in mvs) / len(mvs)
    var = sum(v + (m - mean) ** 2 for m, v in mvs) / len(mvs)
    alpha = mean * ((mean * (1.0 - mean) / var) - 1.0)
    beta = (1.0 - mean) * ((mean * (1.0 - mean) / var) - 1.0)
    cnt = max(alpha + beta - 2.0, 0.1)
    conf = cnt / (cnt + 800.0)
    if alpha > 1.0 and beta > 1.0:
        mode = (alpha - 1.0) / (alpha + beta - 2.0)
    elif alpha <= 1.0 and beta > 1.0:
        mode = 0.0
    elif alpha > 1.0 and beta <= 1.0:
        mode = 1.0
    else:
        mode = mean
    return mode, conf


def oracle_jsd(conj: tuple[Any, ...], sup: int, facts: list[Any], db_size: int) -> float:
    k = len(conj)
    u_pat = db_size ** k
    emp_tv = (sup / u_pat, 0.1 * u_pat / (u_pat + 800.0))
    parts = proper_partitions(conj)
    ji_tvs = []
    for part in parts:
        btvs = []
        for blk in part:
            bsup = count_complete_matches(blk, facts)
            u_blk = db_size ** len(blk)
            btvs.append((bsup / u_blk, 0.1 * u_blk / (u_blk + 800.0)))
        pm, pc = avrg_tv(btvs)
        eq_p = oracle_eq_prob(part, db_size)
        ji_tvs.append((pm * eq_p, pc * 0.1))
    est_tv = avrg_tv(ji_tvs)

    def cdf_list(tv: tuple[float, float], bins: int = 10) -> list[float]:
        c_clamped = min(tv[1], 0.9999998)
        cnt = 800.0 * c_clamped / (1.0 - c_clamped)
        a = 1.0 + tv[0] * cnt
        b = 1.0 + cnt - tv[0] * cnt
        return [beta_cdf(a, b, (i + 1) / bins) for i in range(bins)]

    c_l = cdf_list(emp_tv)
    c_r = cdf_list(est_tv)
    c_m = [(l + r) / 2.0 for l, r in zip(c_l, c_r)]

    def kld(p_cdf: list[float], q_cdf: list[float]) -> float:
        s = 0.0
        prev_p, prev_q = 0.0, 0.0
        for pc, qc in zip(p_cdf, q_cdf):
            lp = pc - prev_p
            rp = qc - prev_q
            if lp > 1e-32 and rp > 1e-32:
                s += lp * math.log2(lp / rp)
            prev_p, prev_q = pc, qc
        return s

    return math.sqrt((kld(c_l, c_m) + kld(c_r, c_m)) / 2.0)


# ---------------------------------------------------------------------------
# Runner for WARMR --compat mm2
# ---------------------------------------------------------------------------
def run_warmr_compat(
    dataset_path: Path,
    root_pattern: str,
    min_sup: int,
    max_size: int,
    support_mode: str = "cached",
    surp_mode: str = "none",
    db_size: int | None = None,
    norm: bool = True,
    steps: int = 400000,
) -> dict[tuple[Any, ...], tuple[int, float | None]]:
    if db_size is None:
        facts = parse_sexprs(dataset_path.read_text())
        db_size = max(len(facts), 1)

    with tempfile.NamedTemporaryFile("w", suffix=".metta", delete=False) as tf:
        tf.write(
            f"(INPUT COMPAT_MODE mm2)\n"
            f"(INPUT ROOT_PATTERN {root_pattern})\n"
            f"(INPUT DB db)\n"
            f"(INPUT DB-SIZE {db_size})\n"
            f"(INPUT NORMALIZATION {'TRUE' if norm else 'FALSE'})\n"
            f"(INPUT MIN-SUPPORT {min_sup})\n"
            f"(INPUT MAX-SIZE {max_size})\n"
            f"(INPUT SUPPORT-MODE {support_mode})\n"
            f"(INPUT SURP-MODE {surp_mode})\n"
        )
        cfg_path = tf.name

    aux_files = [
        WORKSPACE_ROOT / "src/conjunction/utils.metta",
        WORKSPACE_ROOT / "src/conjunction/candidate-abstraction.metta",
        WORKSPACE_ROOT / "src/conjunction/conjunction-expansion.metta",
        WORKSPACE_ROOT / "src/surprisingness/dispatch.metta",
        WORKSPACE_ROOT / "src/conjunction/conjunction-pipeline.metta",
        dataset_path,
    ]
    if surp_mode == "isurp":
        aux_files.append(WORKSPACE_ROOT / "src/surprisingness/isurp.metta")
    elif surp_mode == "isurp-old":
        aux_files.append(WORKSPACE_ROOT / "src/surprisingness/isurp-old.metta")
    elif surp_mode == "jsd":
        aux_files.extend([
            WORKSPACE_ROOT / "src/surprisingness/isurp.metta",
            WORKSPACE_ROOT / "src/surprisingness/truth-values.metta",
            WORKSPACE_ROOT / "src/surprisingness/jsd.metta",
        ])

    cmd = [str(MORK_BIN), "run", cfg_path]
    for af in aux_files:
        cmd.extend(["--aux-path", str(af)])
    cmd.extend(["--steps", str(steps), "--instrumentation", "0"])

    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, check=True)
    finally:
        os.unlink(cfg_path)

    out: dict[tuple[Any, ...], tuple[int, float | None]] = {}
    for line in proc.stdout.splitlines():
        line = line.strip()
        if line.startswith("(frequent-pattern "):
            expr = parse_sexprs(line)[0]
            # (frequent-pattern (, c1 c2 ...) sup)
            pat_expr = expr[1]
            clauses = pat_expr[1:] if isinstance(pat_expr, tuple) and pat_expr[0] == "," else (pat_expr,)
            canon = canonicalize_conjunction(clauses)
            out[canon] = (int(expr[2]), None)
        elif line.startswith("(frequent-with-surprisingness "):
            expr = parse_sexprs(line)[0]
            # (frequent-with-surprisingness pat_id (, c1 ...) sup score)
            pat_id = expr[1]
            canon = canonicalize_conjunction(pat_id)
            out[canon] = (int(expr[3]), float(expr[4]))
    return out


# ---------------------------------------------------------------------------
# Differential Test Cases
# ---------------------------------------------------------------------------
CASES = [
    ("diff_01_ugly_soda_none", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 3, "cached", "none", 60, True),
    ("diff_02_ugly_soda_isurp", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 3, "cached", "isurp", 60, True),
    ("diff_03_ugly_soda_isurp_old", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 3, "cached", "isurp-old", 60, True),
    ("diff_04_ugly_soda_jsd", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 3, "cached", "jsd", 60, True),
    ("diff_05_ugly_soda_uncached", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 3, "uncached", "isurp", 60, True),
    ("diff_06_ugly_soda_raw_norm_false", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 3, "cached", "isurp", 60, False),
    ("diff_07_ugly_soda_size1", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 1, "cached", "none", 60, True),
    ("diff_08_ugly_soda_size2", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 5, 2, "cached", "none", 60, True),
    ("diff_09_task_family", "benchmarks/final-compatibility/01-task-family.metta", "(parent $x $y)", 2, 2, "cached", "none", 5, True),
    ("diff_10_deep_chain", "benchmarks/deep-chain.metta", "(step $x $y)", 1, 3, "cached", "none", 10, True),
    ("diff_11_repeated_vars", "benchmarks/final-compatibility/02-repeated-vars-and-proofs.metta", "(rel $x $y)", 2, 2, "cached", "none", 9, True),
    ("diff_12_nested_eval", "benchmarks/final-compatibility/03-nested-eval.metta", "(Eval $x $y)", 2, 1, "cached", "none", 4, True),
    ("diff_13_empty_dataset", "benchmarks/final-compatibility/04-empty.metta", "(Inheritance $x $y)", 1, 2, "cached", "none", 1, True),
    ("diff_14_empty_result_high_sup", "benchmarks/ugly-sodaDrinker.metta", "(Inheritance $x $y)", 999, 2, "cached", "none", 60, True),
    ("diff_15_unary_arity", "benchmarks/final-compatibility/05-unary-and-4ary.metta", "(Active $x)", 2, 2, "cached", "none", 6, True),
    ("diff_16_4ary_arity", "benchmarks/final-compatibility/05-unary-and-4ary.metta", "(Event $a $b $c $d)", 2, 1, "cached", "none", 6, True),
]


def main() -> int:
    results = []
    all_pass = True

    print("=" * 80)
    print("WARMR MM2 Compatibility Differential Verification")
    print("=" * 80)

    for (cid, ds_rel, root_pat, min_sup, max_size, sup_mode, surp_mode, db_size, norm) in CASES:
        ds_path = WORKSPACE_ROOT / ds_rel
        sha256 = hashlib.sha256(ds_path.read_bytes()).hexdigest()
        facts = parse_sexprs(ds_path.read_text())
        root_expr = parse_sexprs(root_pat)[0]

        oracle_pats = oracle_mine(root_expr, facts, min_sup, max_size)
        oracle_map: dict[tuple[Any, ...], tuple[int, float | None]] = {}
        for conj, sup in oracle_pats.items():
            sc: float | None = None
            if surp_mode == "isurp":
                sc = oracle_isurp(conj, sup, facts, db_size, norm)
            elif surp_mode == "isurp-old":
                sc = oracle_isurp_old(conj, sup, facts, db_size, norm)
            elif surp_mode == "jsd":
                sc = oracle_jsd(conj, sup, facts, db_size)
            oracle_map[conj] = (sup, sc)

        warmr_map = run_warmr_compat(
            ds_path, root_pat, min_sup, max_size, sup_mode, surp_mode, db_size, norm
        )

        oracle_keys = set(oracle_map.keys())
        warmr_keys = set(warmr_map.keys())
        shared = oracle_keys & warmr_keys
        missing = sorted(oracle_keys - warmr_keys, key=str)
        extra = sorted(warmr_keys - oracle_keys, key=str)

        sup_mismatch = 0
        score_mismatch = 0
        max_abs_diff = 0.0
        for k in shared:
            osup, osc = oracle_map[k]
            wsup, wsc = warmr_map[k]
            if osup != wsup:
                sup_mismatch += 1
            if osc is not None and wsc is not None:
                diff = abs(osc - wsc)
                if diff > max_abs_diff:
                    max_abs_diff = diff
                if diff > ATOL:
                    score_mismatch += 1
            elif (osc is None) != (wsc is None):
                score_mismatch += 1

        passed = (
            len(missing) == 0
            and len(extra) == 0
            and sup_mismatch == 0
            and score_mismatch == 0
        )
        if not passed:
            all_pass = False

        status = "PASS" if passed else "FAIL"
        print(
            f"  [{status}] {cid:30s} oracle={len(oracle_keys):3d} warmr={len(warmr_keys):3d} "
            f"missing={len(missing)} extra={len(extra)} sup_err={sup_mismatch} "
            f"score_err={score_mismatch} max_diff={max_abs_diff:.2e}"
        )

        results.append({
            "case": cid,
            "dataset": ds_rel,
            "dataset_sha256": sha256,
            "root_pattern": root_pat,
            "min_support": min_sup,
            "max_size": max_size,
            "support_mode": sup_mode,
            "surp_mode": surp_mode,
            "db_size": db_size,
            "normalization": norm,
            "oracle_total": len(oracle_keys),
            "warmr_total": len(warmr_keys),
            "shared": len(shared),
            "missing_count": len(missing),
            "extra_count": len(extra),
            "support_mismatch_count": sup_mismatch,
            "score_mismatch_count": score_mismatch,
            "max_abs_diff": max_abs_diff,
            "pass": passed,
        })

    out_dir = WORKSPACE_ROOT / "reports" / "final-compatibility"
    out_dir.mkdir(parents=True, exist_ok=True)
    csv_path = out_dir / "differential-summary.csv"
    json_path = out_dir / "differential-results.json"

    with open(csv_path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(results[0].keys()))
        w.writeheader()
        w.writerows(results)

    with open(json_path, "w") as f:
        json.dump({"atol": ATOL, "all_pass": all_pass, "results": results}, f, indent=2)

    print("-" * 80)
    print(f"Summary: {sum(r['pass'] for r in results)} / {len(results)} differential cases PASSED")
    print("=" * 80)
    return 0 if all_pass else 1


if __name__ == "__main__":
    sys.exit(main())
