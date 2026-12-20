#!/usr/bin/env bash
# Ralph loop for carol-or-chaos — agent-agnostic shell around `opencode run`.
# Usage: ./scripts/ralph.sh [MAX_ITERATIONS]
# Each iteration: fresh opencode context, reads prompt.md + prd.json on disk,
# implements the first failing story, verifies, commits, updates memory.
set -uo pipefail
cd "$(dirname "$0")/.."

MAX_ITER="${1:-10}"
PROMPT_FILE="prompt.md"

remaining() {
  python3 - <<'PY'
import json
d = json.load(open("prd.json"))
print(sum(1 for s in d.get("stories", []) if not s.get("passes")))
PY
}

for i in $(seq 1 "$MAX_ITER"); do
  LEFT=$(remaining | tr -d '[:space:]')
  if [ "$LEFT" = "0" ]; then
    echo "ralph: all stories pass. COMPLETE"
    exit 0
  fi
  echo "=== ralph iteration $i — stories left: $LEFT ==="
  opencode run "$(cat "$PROMPT_FILE")" || true
  echo "=== iteration $i done ==="
done

echo "ralph: max iterations ($MAX_ITER) reached with $LEFT stories left."
