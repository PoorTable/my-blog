#!/usr/bin/env bash
# Prepares the daily suggestions run (no model): is there room for more suggestions, and what must the
# agent not repeat? Writes existing.md and recent.md into $OUT and prints go=true|false for GITHUB_OUTPUT.
# Env: REPO GH_TOKEN OUT; MAX_OPEN_SUGGESTIONS (default 5)
set -euo pipefail
source "$(dirname "$0")/lib.sh"
OUT=${OUT:?}; MAX=${MAX_OPEN_SUGGESTIONS:-5}
mkdir -p "$OUT"
open=$(gh issue list -R "$REPO" --label suggestion --state open --limit 100 --json number,title)
if [ "$(jq length <<<"$open")" -ge "$MAX" ]; then
  echo "Skipping: $(jq length <<<"$open") open suggestions (limit $MAX)" >&2
  echo "go=false"; exit 0
fi
if over_budget; then echo "Skipping: daily Claude budget used" >&2; echo "go=false"; exit 0; fi
since=$(date -u -d '60 days ago' +%Y-%m-%d 2>/dev/null || date -u -v-60d +%Y-%m-%d)
{
  echo "## Open suggestions"; jq -r '.[] | "- #\(.number) \(.title)"' <<<"$open"
  echo; echo "## Suggestions closed in the last 60 days (dismissed or done)"
  gh issue list -R "$REPO" --label suggestion --state closed --search "closed:>=$since" --limit 100 --json number,title \
    --jq '.[] | "- #\(.number) \(.title)"'
  echo; echo "## Other open issues"
  gh issue list -R "$REPO" --state open --limit 50 --json number,title,labels \
    --jq '.[] | select(.labels | all(.name != "suggestion")) | "- #\(.number) \(.title)"'
} > "$OUT/existing.md"
git log --oneline -30 > "$OUT/recent.md"
echo "go=true"
