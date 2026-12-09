#!/usr/bin/env bash
# Posts the review job's result as one "Claude review" comment per PR (edited on every push).
# The comment ends with a hidden line "review-result <head sha> <base64 of the result JSON>" that the
# judge reads. Only github-actions[bot] comments are trusted by the judge, and the build job (which runs
# PR code) has a read-only token, so it can't forge one.
# Env: REPO PR HEAD STRUCTURED (the review JSON) GH_TOKEN. Needs MAIN_SCRIPTS' lib.sh next to it.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
: "${STRUCTURED:?review produced no structured output}"
jq -e '.risk and (.findings | type == "array") and .review_markdown' <<<"$STRUCTURED" >/dev/null \
  || { echo "::error::review result is malformed"; exit 1; }
b64=$(jq -c '{risk, risk_reason, findings}' <<<"$STRUCTURED" | base64 | tr -d '\n')
body=$(printf '<!-- claude-pr-review -->\n%s\n\n<sub>Reviewed %s · [run](%s)</sub>\n<!-- review-result %s %s -->' \
  "$(jq -r .review_markdown <<<"$STRUCTURED")" "${HEAD:0:7}" "${RUN_LINK:-}" "$HEAD" "$b64")
upsert_comment "$PR" '<!-- claude-pr-review -->' "$body"
echo "Posted the review for ${HEAD:0:7}: risk $(jq -r .risk <<<"$STRUCTURED"), $(jq '.findings | length' <<<"$STRUCTURED") finding(s)."
