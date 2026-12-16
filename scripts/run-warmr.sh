#!/usr/bin/env bash
# =============================================================================
# scripts/run-warmr.sh
# =============================================================================
# Purpose:
#   Command-line runner for the independent WARMR relational pattern miner
#   in MeTTa/MM2 on MORK.
#
# Usage:
#   ./scripts/run-warmr.sh \
#     --dataset <path_to_facts.metta> \
#     --keys <path_to_keys.metta> \
#     --bias <path_to_bias.metta> \
#     --min-support <integer> \
#     --max-length <integer> \
#     [--dataset-id <name>]
# =============================================================================

set -euo pipefail

# Print help if requested before checking prerequisites
for arg in "$@"; do
  if [[ "$arg" == "-h" || "$arg" == "--help" ]]; then
    cat << 'EOF'
WARMR Relational Pattern Miner (MORK Engine) CLI

Usage:
  ./scripts/run-warmr.sh \
    --dataset <path_to_facts.metta> \
    --keys <path_to_keys.metta> \
    --bias <path_to_bias.metta> \
    --min-support <integer> \
    --max-length <integer> \
    [--dataset-id <name>]

Options:
  --dataset     Path to background relational facts file (.metta)
  --keys        Path to positive example keys file (.metta)
  --bias        Path to language-bias mode declarations file (.metta)
  --min-support Non-negative integer threshold for frequent patterns (>= 0)
  --max-length  Maximum pattern length to explore (positive integer >= 1)
  --dataset-id  Optional identifier for the dataset (defaults to dataset basename)
  -h, --help    Show this help message and exit

Examples:
  # Shared MM2 Benchmark
  ./scripts/run-warmr.sh \
    --dataset benchmarks/ugly-sodaDrinker.metta \
    --keys benchmarks/ugly-sodaDrinker-keys.metta \
    --bias config/mm2-bias.metta \
    --min-support 2 \
    --max-length 3

  # Unary Properties Benchmark
  ./scripts/run-warmr.sh \
    --dataset benchmarks/unary-properties.metta \
    --keys benchmarks/unary-properties-keys.metta \
    --bias config/unary-bias.metta \
    --min-support 5 \
    --max-length 2

  # Recursive Family Benchmark
  ./scripts/run-warmr.sh \
    --dataset benchmarks/recursive-family.metta \
    --keys benchmarks/family-keys.metta \
    --bias config/family-bias.metta \
    --min-support 2 \
    --max-length 2
EOF
    exit 0
  fi
done

# Locate MORK binary
MORK_BIN="${MORK_BIN:-/home/hope/.local/bin/mork}"
if ! command -v "$MORK_BIN" &> /dev/null; then
  if command -v mork &> /dev/null; then
    MORK_BIN="mork"
  else
    echo "ERROR: MORK binary not found at '$MORK_BIN' and not in PATH." >&2
    echo "Please set MORK_BIN or install mork into /home/hope/.local/bin/mork or PATH." >&2
    exit 127
  fi
fi

# Workspace root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Parse CLI arguments
DATASET=""
KEYS=""
BIAS=""
MIN_SUPPORT=""
MAX_LENGTH=""
DATASET_ID=""
CONJ_EXPAND=""
SUPPORT_MODE=""
KEY_PRED="positive_example"
SUPPORT_CACHE=""
CACHE_RUN_ID=""
SURP_MODE="none"
DB_SIZE=""
SURP_DENOM=""
NORM_FLAG=""
RANK_BY=""
JSON_OUT=""
CSV_OUT=""
EXTENDED_MODE="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dataset)
      DATASET="$2"
      shift 2
      ;;
    --keys)
      KEYS="$2"
      shift 2
      ;;
    --bias)
      BIAS="$2"
      shift 2
      ;;
    --min-support)
      MIN_SUPPORT="$2"
      shift 2
      ;;
    --max-length|--max-depth)
      MAX_LENGTH="$2"
      shift 2
      ;;
    --dataset-id)
      DATASET_ID="$2"
      shift 2
      ;;
    --conj-expand)
      CONJ_EXPAND="TRUE"
      EXTENDED_MODE="true"
      shift
      ;;
    --support-mode)
      SUPPORT_MODE="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --key-pred)
      KEY_PRED="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --cache)
      SUPPORT_CACHE="TRUE"
      EXTENDED_MODE="true"
      shift
      ;;
    --no-cache)
      SUPPORT_CACHE="FALSE"
      EXTENDED_MODE="true"
      shift
      ;;
    --cache-run-id)
      CACHE_RUN_ID="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --surp-mode)
      SURP_MODE="$2"
      if [[ "$SURP_MODE" != "none" ]]; then
        EXTENDED_MODE="true"
      fi
      shift 2
      ;;
    --db-size)
      DB_SIZE="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --denom)
      SURP_DENOM="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --norm)
      NORM_FLAG="TRUE"
      EXTENDED_MODE="true"
      shift
      ;;
    --rank-by)
      RANK_BY="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --json)
      JSON_OUT="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    --csv)
      CSV_OUT="$2"
      EXTENDED_MODE="true"
      shift 2
      ;;
    *)
      echo "ERROR: Unknown option '$1'" >&2
      echo "Run with -h or --help for usage instructions." >&2
      exit 1
      ;;
  esac
done

# Validate required arguments
if [[ -z "$DATASET" || -z "$KEYS" || -z "$BIAS" || -z "$MIN_SUPPORT" || -z "$MAX_LENGTH" ]]; then
  echo "ERROR: Missing required arguments." >&2
  echo "Required: --dataset <path> --keys <path> --bias <path> --min-support <int> --max-length <int>" >&2
  echo "Run with -h or --help for detailed usage." >&2
  exit 1
fi

# Validate numeric constraints
if ! [[ "$MIN_SUPPORT" =~ ^[0-9]+$ ]]; then
  echo "ERROR: --min-support must be a non-negative integer (got '$MIN_SUPPORT')." >&2
  exit 1
fi

if ! [[ "$MAX_LENGTH" =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: --max-length must be a positive integer >= 1 (got '$MAX_LENGTH')." >&2
  exit 1
fi

# Resolve and validate file paths
for var_name in DATASET KEYS BIAS; do
  file_val="${!var_name}"
  if [[ ! -f "$file_val" ]]; then
    # Try relative to WORKSPACE_ROOT
    if [[ -f "$WORKSPACE_ROOT/$file_val" ]]; then
      file_val="$WORKSPACE_ROOT/$file_val"
    else
      echo "ERROR: File for --$(echo "$var_name" | tr '[:upper:]' '[:lower:]') not found: '${!var_name}'" >&2
      exit 2
    fi
  fi
  # Convert to absolute path
  abs_path="$(cd "$(dirname "$file_val")" && pwd)/$(basename "$file_val")"
  eval "$var_name=\"$abs_path\""
done

if [[ -z "$DATASET_ID" ]]; then
  DATASET_ID="$(basename "$DATASET" .metta)"
fi

# Create a temporary run configuration file in /tmp
TMP_CONFIG="$(mktemp /tmp/warmr_run_XXXXXX.metta)"
trap 'rm -f "$TMP_CONFIG"' EXIT

cat << EOF > "$TMP_CONFIG"
;; Runtime Execution Configuration
(INPUT MIN_SUPPORT $MIN_SUPPORT)
(INPUT MAX_LENGTH $MAX_LENGTH)
(INPUT DATASET_ID $DATASET_ID)
(configured_limits (min_support $MIN_SUPPORT) (max_length $MAX_LENGTH))
EOF

EXTRA_AUX_PATHS=()
if [[ "$EXTENDED_MODE" == "true" ]]; then
  if [[ -n "$SUPPORT_CACHE" ]]; then
    echo "(SUPPORT_CACHE $SUPPORT_CACHE)" >> "$TMP_CONFIG"
  fi
  if [[ -n "$CACHE_RUN_ID" ]]; then
    echo "(CACHE_RUN_ID $CACHE_RUN_ID)" >> "$TMP_CONFIG"
  fi
  if [[ "$CONJ_EXPAND" == "TRUE" ]]; then
    EFF_SUPP_MODE="${SUPPORT_MODE:-key_projected}"
    echo "(CONJ_USE_BIAS TRUE)" >> "$TMP_CONFIG"
    echo "(CONJ_SUPPORT_MODE $EFF_SUPP_MODE)" >> "$TMP_CONFIG"
    echo "(CONJ_KEY_PRED $KEY_PRED)" >> "$TMP_CONFIG"
    EXTRA_AUX_PATHS+=(
      --aux-path "$WORKSPACE_ROOT/src/conjunction/connectedness.metta"
      --aux-path "$WORKSPACE_ROOT/src/conjunction/conjunction-support.metta"
      --aux-path "$WORKSPACE_ROOT/src/conjunction/conjunction-expansion.metta"
    )
  fi
  if [[ "$SURP_MODE" != "none" && -n "$SURP_MODE" ]]; then
    if [[ -z "$DB_SIZE" ]]; then
      DB_SIZE="$(grep -cE '^[[:space:]]*\(' "$DATASET" || true)"
    fi
    EFF_DENOM="${SURP_DENOM:-$DB_SIZE}"
    echo "(INPUT DB-SIZE $DB_SIZE)" >> "$TMP_CONFIG"
    echo "(SURP_DENOM $EFF_DENOM)" >> "$TMP_CONFIG"
    echo "(SURP_METHOD $SURP_MODE)" >> "$TMP_CONFIG"
    if [[ "$NORM_FLAG" == "TRUE" ]]; then
      echo "(INPUT NORMALIZATION TRUE)" >> "$TMP_CONFIG"
    fi
    if [[ "$CONJ_EXPAND" == "TRUE" ]]; then
      echo "(CONJ_SURP_AUTO TRUE)" >> "$TMP_CONFIG"
    else
      echo "(WARMR_SURP_BRIDGE TRUE)" >> "$TMP_CONFIG"
    fi
    EXTRA_AUX_PATHS+=(
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/partitions.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/block-support.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/abstractness.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/equality-probability.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/independence-estimation.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/empirical-probability.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/interval.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp/isurp.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/truth-values/empirical-truth.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/truth-values/estimated-truth.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/jsd/distributions.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/jsd/divergence.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/jsd/distance.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/surp-i.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/surp-ii.metta"
      --aux-path "$WORKSPACE_ROOT/src/surprisingness/surp.metta"
    )
  fi
  if [[ -n "$RANK_BY" ]]; then
    echo "(RANK_BY $RANK_BY)" >> "$TMP_CONFIG"
  fi
  EXTRA_AUX_PATHS+=(
    --aux-path "$WORKSPACE_ROOT/src/evaluation/metrics.metta"
    --aux-path "$WORKSPACE_ROOT/src/evaluation/ranking.metta"
  )
fi

echo "================================================================================"
echo "WARMR Relational Pattern Miner (MORK Engine)"
echo "================================================================================"
echo "Dataset:     $DATASET"
echo "Keys:        $KEYS"
echo "Bias:        $BIAS"
echo "Min Support: $MIN_SUPPORT"
echo "Max Length:  $MAX_LENGTH"
echo "Dataset ID:  $DATASET_ID"
echo "MORK Binary: $MORK_BIN"
echo "--------------------------------------------------------------------------------"

# Execute MORK pipeline
RAW_OUTPUT="$("$MORK_BIN" run \
  --aux-path "$WORKSPACE_ROOT/src/language-bias.metta" \
  --aux-path "$WORKSPACE_ROOT/src/canonicalize.metta" \
  --aux-path "$WORKSPACE_ROOT/src/support-calc.metta" \
  --aux-path "$WORKSPACE_ROOT/src/warmr.metta" \
  --aux-path "$WORKSPACE_ROOT/src/pruning.metta" \
  --aux-path "$WORKSPACE_ROOT/src/search-loop.metta" \
  --aux-path "$WORKSPACE_ROOT/src/output.metta" \
  --aux-path "$DATASET" \
  --aux-path "$KEYS" \
  --aux-path "$BIAS" \
  "${EXTRA_AUX_PATHS[@]}" \
  "$TMP_CONFIG")"

EXIT_CODE=$?
if [[ $EXIT_CODE -ne 0 ]]; then
  echo "ERROR: MORK execution failed with exit code $EXIT_CODE" >&2
  echo "$RAW_OUTPUT" >&2
  exit $EXIT_CODE
fi

# Print Discovered Frequent Patterns
echo "Discovered Frequent Patterns:"
echo "$RAW_OUTPUT" | grep -E "^\(warmr_pattern" || echo "  (No frequent patterns discovered at threshold $MIN_SUPPORT)"

if [[ "$EXTENDED_MODE" == "true" ]]; then
  if [[ "$CONJ_EXPAND" == "TRUE" ]]; then
    echo ""
    echo "Connected Conjunction Patterns:"
    echo "$RAW_OUTPUT" | grep -E "^\(conj_frequent_pattern" || echo "  (No connected conjunction patterns)"
  fi
  if [[ "$SURP_MODE" != "none" && -n "$SURP_MODE" ]]; then
    echo ""
    echo "Surprisingness Evaluations:"
    echo "$RAW_OUTPUT" | grep -E "^\(unified_surp_result" || echo "  (No surprisingness evaluations emitted)"
  fi
  if [[ -n "$RANK_BY" ]]; then
    echo ""
    echo "Ranked Patterns ($RANK_BY):"
    echo "$RAW_OUTPUT" | grep -E "^\(ranked_pattern" || echo "  (No ranked patterns)"
  fi
  echo ""
  echo "Pipeline Metrics & Cache Stats:"
  echo "$RAW_OUTPUT" | grep -E "^\((eval_metric|support_cache_hits|support_cache_misses|support_cache_stored)" || true

  if [[ -n "$JSON_OUT" || -n "$CSV_OUT" ]]; then
    TMP_RAW="$(mktemp /tmp/warmr_raw_XXXXXX.txt)"
    printf '%s\n' "$RAW_OUTPUT" > "$TMP_RAW"
    python3 - "$TMP_RAW" "$DATASET_ID" "$MIN_SUPPORT" "$MAX_LENGTH" "$SURP_MODE" "$JSON_OUT" "$CSV_OUT" << 'PYEOF'
import sys, re, json, csv, os

raw_path, dataset_id, min_sup, max_len, surp_mode, json_out, csv_out = sys.argv[1:8]
with open(raw_path, "r") as rf:
    lines = rf.read().splitlines()

warmr_pats = [l for l in lines if l.startswith("(warmr_pattern ")]
conj_pats = [l for l in lines if l.startswith("(conj_frequent_pattern ")]
surp_res = [l for l in lines if l.startswith("(unified_surp_result ")]
ranked = [l for l in lines if l.startswith("(ranked_pattern ")]
metrics = {}
for l in lines:
    m = re.match(r"^\(eval_metric\s+(\S+)\s+(\S+)\)$", l)
    if m:
        metrics[m.group(1)] = int(m.group(2)) if m.group(2).isdigit() else m.group(2)

records = []
for l in surp_res:
    def extract(field):
        mm = re.search(r"\(" + field + r"\s+(.*?)\)\s*(?:\(|$)", l)
        return mm.group(1) if mm else ""
    records.append({
        "dataset": dataset_id,
        "min_support": int(min_sup) if min_sup.isdigit() else min_sup,
        "max_length": int(max_len) if max_len.isdigit() else max_len,
        "method": extract("method"),
        "pattern": extract("pattern"),
        "support": extract("support"),
        "expected": extract("expected"),
        "actual": extract("actual"),
        "score": extract("score"),
        "status": extract("status"),
    })

if json_out:
    os.makedirs(os.path.dirname(os.path.abspath(json_out)), exist_ok=True)
    payload = {
        "dataset": dataset_id,
        "min_support": min_sup,
        "max_length": max_len,
        "surp_mode": surp_mode,
        "metrics": metrics,
        "warmr_patterns": warmr_pats,
        "conj_patterns": conj_pats,
        "surprisingness_results": records,
        "ranked_patterns": ranked,
    }
    with open(json_out, "w") as f:
        json.dump(payload, f, indent=2)

if csv_out:
    os.makedirs(os.path.dirname(os.path.abspath(csv_out)), exist_ok=True)
    fieldnames = ["dataset", "min_support", "max_length", "method", "pattern", "support", "expected", "actual", "score", "status"]
    with open(csv_out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fieldnames)
        w.writeheader()
        if records:
            w.writerows(records)
        else:
            for p in conj_pats or warmr_pats:
                w.writerow({
                    "dataset": dataset_id,
                    "min_support": min_sup,
                    "max_length": max_len,
                    "method": "frequent_only",
                    "pattern": p,
                    "support": "",
                    "expected": "",
                    "actual": "",
                    "score": "",
                    "status": "ok",
                })
PYEOF
    rm -f "$TMP_RAW"
  fi
fi

# Print Summary Status
echo "--------------------------------------------------------------------------------"
STATUS="$(echo "$RAW_OUTPUT" | grep -E "^\(warmr_search_status" || echo "(warmr_search_status unknown)")"
TOTAL_KEYS="$(echo "$RAW_OUTPUT" | grep -E "^\(total_positive_keys" || echo "(total_positive_keys unknown)")"
FREQ_COUNT="$(echo "$RAW_OUTPUT" | grep -c -E "^\(warmr_pattern" || true)"

echo "Search Status:       $STATUS"
echo "Total Domain Keys:   $TOTAL_KEYS"
echo "Frequent Patterns:   $FREQ_COUNT"
echo "================================================================================"
exit 0
