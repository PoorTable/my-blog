#!/usr/bin/env bash
# Posts the weekly audit (no model): one summary issue with the script's metrics table on top, and one
# `[audit]` issue per finding. A finding with the id of an open audit issue gets a "seen again" comment
# instead of a duplicate. Issues are made with GITHUB_TOKEN, so they never start the agent: add
# `approved` to one to hand it to the loop.
# Env: REPO OWNER GH_TOKEN RUN_LINK; args: audit.json data.json metrics.md
set -euo pipefail
source "$(dirname "$0")/lib.sh"
audit=${1:?audit.json}; data=${2:?data.json}; metrics=${3:?metrics.md}
jq -e '.findings | type == "array"' "$audit" >/dev/null || { echo "::error::malformed audit file"; exit 1; }
if [ "$(jq .activity "$data")" -eq 0 ]; then echo "No loop activity this week: nothing to post."; exit 0; fi
from=$(jq -r .from "$data"); to=$(jq -r .to "$data")
title="Agent loop audit: $from – $to"

previous=$(gh issue list -R "$REPO" --label audit-summary --state open --limit 20 --json number --jq '.[].number')
body=$(printf '%s\n\n## Metrics\n\n%s\n\n## Analysis\n\n%s\n\n[Run](%s)' "Weekly audit of the agent loop. The metrics come from a script, the analysis from Claude." \
  "$(cat "$metrics")" "$(jq -r .summary_markdown "$audit")" "${RUN_LINK:-}")
act gh issue create -R "$REPO" --title "$title" --body "$body" --label audit-summary --assignee "$OWNER"
for n in $previous; do act gh issue close "$n" -R "$REPO" --reason completed --comment "Superseded by the audit for $from – $to."; done

open_audits=$(gh issue list -R "$REPO" --label agent-audit --state open --limit 100 --json number,body)
while IFS= read -r f; do
  id=$(jq -r .id <<<"$f" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9-' '-' | sed 's/^-*//; s/-*$//' | cut -c1-60)
  [ -n "$id" ] || continue
  # Visible marker: agent-issue.yml refuses issues with hidden text such as HTML comments. The old
  # hidden marker is still matched so findings filed before this change are not filed twice.
  existing=$(jq -r --arg m "Audit ID: \`$id\`" --arg old "<!-- audit-id $id -->" \
    '[.[] | select((.body // "") | contains($m) or contains($old))][0].number // empty' <<<"$open_audits")
  if [ -n "$existing" ]; then
    act gh issue comment "$existing" -R "$REPO" --body "Seen again in the audit for $from – $to. [Run](${RUN_LINK:-})"
  else
    # shellcheck disable=SC2016  # the backticks are markdown, not command substitution
    fbody=$(printf '_Audit ID: `%s`_\n\n**Severity: %s**\n\n%s\n\n---\n_Filed by the weekly audit (%s – %s). Add `approved` to have the agent fix it; close to dismiss._' \
      "$id" "$(jq -r .severity <<<"$f")" "$(jq -r .body <<<"$f")" "$from" "$to")
    act gh issue create -R "$REPO" --title "[audit] $(jq -r .title <<<"$f")" --body "$fbody" --label agent-audit --assignee "$OWNER"
  fi
done < <(jq -c '.findings[]' "$audit")
