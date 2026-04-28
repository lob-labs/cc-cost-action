#!/usr/bin/env bash
# Invocation script for cc-cost GitHub Action.
#
# Reads inputs from environment variables, runs cc-cost in markdown mode,
# writes the report to a file under $RUNNER_TEMP, and emits two outputs:
#   - report:      multiline markdown body
#   - report-path: filesystem path to the markdown file
#
# Exits non-zero if cc-cost itself fails (e.g. transcript not found).

set -euo pipefail

: "${INPUT_PATH:?INPUT_PATH is required}"
: "${CC_COST_SCRIPT:?CC_COST_SCRIPT is required (set by the Download step)}"
: "${RUNNER_TEMP:?RUNNER_TEMP is required (provided by GitHub Actions)}"
: "${GITHUB_OUTPUT:?GITHUB_OUTPUT is required (provided by GitHub Actions)}"

TOP="${INPUT_TOP:-5}"
DIAGNOSE="${INPUT_DIAGNOSE:-false}"

if [ ! -e "$INPUT_PATH" ]; then
  echo "::error::cc-cost: path not found: $INPUT_PATH" >&2
  exit 1
fi

REPORT_PATH="${RUNNER_TEMP}/cc-cost-report.md"

# Build args. Always pass --md and --top; conditionally pass --diagnose.
ARGS=(--md --top "$TOP")
if [ "$DIAGNOSE" = "true" ]; then
  ARGS+=(--diagnose)
fi
ARGS+=("$INPUT_PATH")

echo "Running: python3 $CC_COST_SCRIPT ${ARGS[*]}"
python3 "$CC_COST_SCRIPT" "${ARGS[@]}" > "$REPORT_PATH"

echo "Wrote report to $REPORT_PATH ($(wc -c < "$REPORT_PATH") bytes)"

# Emit report-path as a single-line output.
echo "report-path=${REPORT_PATH}" >> "$GITHUB_OUTPUT"

# Emit report as a multiline output using the heredoc-style delimiter.
DELIM="CCCOST_EOF_$(date +%s%N)"
{
  echo "report<<${DELIM}"
  cat "$REPORT_PATH"
  echo "${DELIM}"
} >> "$GITHUB_OUTPUT"
