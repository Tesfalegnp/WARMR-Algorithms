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
  --compat      Compatibility mode: 'none' (default native WARMR) or 'mm2'
  --root-pattern Root seed pattern for mm2 compatibility mode (e.g. '(Inheritance $x $y)')
  --support-mode Support cache mode for mm2: 'cached' (default) or 'uncached'
  --surp-mode   Surprisingness mode for mm2: 'none' (default), 'isurp', 'isurp-old', 'jsd'
  --db-size     Database size for scoring (defaults to fact count in dataset)
  --norm        Normalization flag for ISurp: TRUE (default) or FALSE
  --steps       MORK step limit for mm2 mode (default: 300000)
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
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MORK_BIN="${MORK_BIN:-/home/hope/.local/bin/mork}"
if [[ ! -x "$MORK_BIN" ]]; then
  if command -v mork &> /dev/null; then
    MORK_BIN="mork"
  elif [[ -x "$WORKSPACE_ROOT/bin/mork" ]]; then
    MORK_BIN="$WORKSPACE_ROOT/bin/mork"
  else
    echo "ERROR: MORK binary not found at '$MORK_BIN', PATH, or '$WORKSPACE_ROOT/bin/mork'." >&2
    exit 127
  fi
fi

# Parse CLI arguments
DATASET=""
KEYS=""
BIAS=""
MIN_SUPPORT=""
MAX_LENGTH=""
DATASET_ID=""
COMPAT_MODE="none"
ROOT_PATTERN=""
SUPPORT_MODE="cached"
SURP_MODE="none"
DB_SIZE=""
NORM_FLAG="TRUE"
STEPS="300000"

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
    --compat)
      COMPAT_MODE="$2"
      shift 2
      ;;
    --root-pattern)
      ROOT_PATTERN="$2"
      shift 2
      ;;
    --support-mode)
      SUPPORT_MODE="$2"
      shift 2
      ;;
    --surp-mode)
      SURP_MODE="$2"
      shift 2
      ;;
    --db-size)
      DB_SIZE="$2"
      shift 2
      ;;
    --norm)
      NORM_FLAG="$2"
      shift 2
      ;;
    --steps)
      STEPS="$2"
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
if [[ "$COMPAT_MODE" == "mm2" ]]; then
  if [[ -z "$DATASET" || -z "$ROOT_PATTERN" || -z "$MIN_SUPPORT" || -z "$MAX_LENGTH" ]]; then
    echo "ERROR: Missing required arguments for --compat mm2." >&2
    echo "Required: --compat mm2 --dataset <path> --root-pattern <expr> --min-support <int> --max-length <int>" >&2
    exit 1
  fi
else
  if [[ -z "$DATASET" || -z "$KEYS" || -z "$BIAS" || -z "$MIN_SUPPORT" || -z "$MAX_LENGTH" ]]; then
    echo "ERROR: Missing required arguments." >&2
    echo "Required: --dataset <path> --keys <path> --bias <path> --min-support <int> --max-length <int>" >&2
    echo "Run with -h or --help for detailed usage." >&2
    exit 1
  fi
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
PATH_VARS=(DATASET)
if [[ "$COMPAT_MODE" != "mm2" ]]; then
  PATH_VARS+=(KEYS BIAS)
fi
for var_name in "${PATH_VARS[@]}"; do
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

if [[ "$COMPAT_MODE" == "mm2" ]]; then
  if [[ -z "$DB_SIZE" ]]; then
    DB_SIZE="$(grep -cE '^[[:space:]]*\(' "$DATASET" || true)"
    [[ -z "$DB_SIZE" || "$DB_SIZE" -eq 0 ]] && DB_SIZE=1
  fi
  cat << EOF > "$TMP_CONFIG"
;; Runtime MM2 Compatibility Configuration
(INPUT COMPAT_MODE mm2)
(INPUT ROOT_PATTERN $ROOT_PATTERN)
(INPUT DB db)
(INPUT DB-SIZE $DB_SIZE)
(INPUT NORMALIZATION $NORM_FLAG)
(INPUT MIN-SUPPORT $MIN_SUPPORT)
(INPUT MAX-SIZE $MAX_LENGTH)
(INPUT SUPPORT-MODE $SUPPORT_MODE)
(INPUT SURP-MODE $SURP_MODE)
EOF

  AUX_COMPAT=(
    --aux-path "$WORKSPACE_ROOT/src/conjunction/utils.metta"
    --aux-path "$WORKSPACE_ROOT/src/conjunction/candidate-abstraction.metta"
    --aux-path "$WORKSPACE_ROOT/src/conjunction/conjunction-expansion.metta"
    --aux-path "$WORKSPACE_ROOT/src/surprisingness/dispatch.metta"
    --aux-path "$WORKSPACE_ROOT/src/conjunction/conjunction-pipeline.metta"
    --aux-path "$DATASET"
  )
  case "$SURP_MODE" in
    none) ;;
    isurp)
      AUX_COMPAT+=(--aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp.metta")
      ;;
    isurp-old)
      AUX_COMPAT+=(--aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp-old.metta")
      ;;
    jsd)
      AUX_COMPAT+=(
        --aux-path "$WORKSPACE_ROOT/src/surprisingness/isurp.metta"
        --aux-path "$WORKSPACE_ROOT/src/surprisingness/truth-values.metta"
        --aux-path "$WORKSPACE_ROOT/src/surprisingness/jsd.metta"
      )
      ;;
    *)
      echo "ERROR: Unknown --surp-mode '$SURP_MODE' (expected: none, isurp, isurp-old, jsd)." >&2
      exit 1
      ;;
  esac

  echo "================================================================================"
  echo "WARMR MM2 Compatibility Mode (MORK Engine)"
  echo "================================================================================"
  echo "Dataset:      $DATASET"
  echo "Root Pattern: $ROOT_PATTERN"
  echo "Min Support:  $MIN_SUPPORT"
  echo "Max Size:     $MAX_LENGTH"
  echo "Support Mode: $SUPPORT_MODE"
  echo "Surp Mode:    $SURP_MODE"
  echo "DB Size:      $DB_SIZE"
  echo "Norm:         $NORM_FLAG"
  echo "MORK Binary:  $MORK_BIN"
  echo "--------------------------------------------------------------------------------"

  RAW_OUTPUT="$("$MORK_BIN" run "$TMP_CONFIG" "${AUX_COMPAT[@]}" --steps "$STEPS" --instrumentation 0)"
  EXIT_CODE=$?
  if [[ $EXIT_CODE -ne 0 ]]; then
    echo "ERROR: MORK execution failed with exit code $EXIT_CODE" >&2
    echo "$RAW_OUTPUT" >&2
    exit $EXIT_CODE
  fi

  if [[ "$SURP_MODE" == "none" ]]; then
    echo "$RAW_OUTPUT" | grep -E "^\(frequent-pattern " || echo "  (No frequent patterns discovered)"
  else
    echo "$RAW_OUTPUT" | grep -E "^\(frequent-with-surprisingness " || echo "  (No scored patterns discovered)"
  fi
  echo "================================================================================"
  exit 0
fi

cat << EOF > "$TMP_CONFIG"
;; Runtime Execution Configuration
(INPUT MIN_SUPPORT $MIN_SUPPORT)
(INPUT MAX_LENGTH $MAX_LENGTH)
(INPUT DATASET_ID $DATASET_ID)
(configured_limits (min_support $MIN_SUPPORT) (max_length $MAX_LENGTH))
EOF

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
