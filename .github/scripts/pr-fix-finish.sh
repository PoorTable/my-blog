#!/usr/bin/env bash
# Ends a fix-agent run: every run ends in a push (CI, review and judge run again) or a hand-off.
# Env: REPO OWNER PR START (head sha before the run) STRUCTURED CLAUDE_OUTCOME RUN_LINK GH_TOKEN
set -euo pipefail
source "$(dirname "$0")/lib.sh"
needs_human=$(jq -r '.needs_human // false' <<<"${STRUCTURED:-}" 2>/dev/null || echo false)
reason=$(jq -r '.reason // ""' <<<"${STRUCTURED:-}" 2>/dev/null || true)
summary=$(jq -r '.summary // ""' <<<"${STRUCTURED:-}" 2>/dev/null || true)
head=$(gh api "repos/$REPO/pulls/$PR" --jq .head.sha)
if [ "$needs_human" = true ]; then
  handoff "$PR" "The fix agent can't finish this: $reason"
elif [ "$head" = "$START" ]; then
  handoff "$PR" "The fix agent pushed nothing (outcome: ${CLAUDE_OUTCOME:-unknown}). ${reason:-$summary}"
else
  act gh pr comment "$PR" -R "$REPO" --body "$(printf '**Fix agent pushed %s.** %s\n\n[Run](%s)' "${head:0:7}" "$summary" "${RUN_LINK:-}")"
fi
