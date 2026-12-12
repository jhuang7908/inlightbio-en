#!/bin/bash
# EN publish gate. Call before committing / pushing any EN publish (publish_en*.py output, hand edits, PRs).
# usage: tools/publish_gate.sh [BASE_REF]      (default origin/main)
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
BASE=${1:-origin/main}
OUT=${GATE_OUT:-/tmp/inlight_gate_en}
mkdir -p "$OUT"
python3 "$REPO/tools/inlight_card_gate.py" --site en --repo "$REPO" --new-since "$BASE" --out "$OUT" | tee "$OUT/gate_en.txt" || {
  echo "GATE FAILED: do not publish. Report and montages: $OUT" >&2; exit 1; }
