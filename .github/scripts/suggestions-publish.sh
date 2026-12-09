#!/usr/bin/env bash
# Files the daily suggestions as issues (no model). They get the `suggestion` label and NOT `approved`:
# the agent does nothing until the owner adds that label. Issues made with GITHUB_TOKEN don't start workflows.
# Env: REPO OWNER GH_TOKEN; arg 1: suggestions.json. MAX_NEW (default 2), PRINT_ONLY for local testing.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
file=${1:?suggestions.json}; MAX_NEW=${MAX_NEW:-2}
jq -e '.suggestions | type == "array"' "$file" >/dev/null || { echo "::error::malformed suggestions file"; exit 1; }
echo "Note from the run: $(jq -r .note "$file")"
norm() { tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' ' ' | sed 's/^ *//; s/ *$//'; }
# Every suggestion title ever filed (open or closed), normalized: a dismissed idea is not filed again.
known=$(gh issue list -R "$REPO" --label suggestion --state all --limit 300 --json title --jq '.[].title' \
  | while IFS= read -r t; do norm <<<"$t"; done)
n=0
while IFS= read -r s; do
  [ "$n" -lt "$MAX_NEW" ] || break
  title=$(jq -r .title <<<"$s")
  key=$(norm <<<"$title")
  if [ -z "$key" ] || grep -qxF "$key" <<<"$known"; then
    echo "Skipping duplicate or empty title: $title"; continue
  fi
  # shellcheck disable=SC2016  # the backticks are markdown, not command substitution
  body=$(printf '%s\n\n---\n_Filed by the daily suggestions run (%s). Add the `approved` label to have the agent do this; close the issue to dismiss it._' \
    "$(jq -r .body <<<"$s")" "$(jq -r .kind <<<"$s")")
  act gh issue create -R "$REPO" --title "$title" --body "$body" --label suggestion --assignee "$OWNER"
  known+=$'\n'"$key"
  n=$((n + 1))
done < <(jq -c '.suggestions[]' "$file")
echo "Filed $n suggestion(s)."
