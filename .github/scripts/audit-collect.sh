#!/usr/bin/env bash
# Collects the week's facts for the audit (no model): workflow runs, PRs, what the loop merged by itself,
# hand-offs, stuck PRs, CI on main. Writes data.json, metrics.md and, for every PR the loop merged
# without the owner, pr-<n>.md (judge + review comments) and pr-<n>.diff into $OUT.
# Env: REPO OWNER GH_TOKEN OUT; DAYS (default 7)
set -euo pipefail
source "$(dirname "$0")/lib.sh"
OUT=${OUT:?}; DAYS=${DAYS:-7}
[[ $DAYS =~ ^[0-9]+$ ]] || { echo "::error::DAYS must be a number"; exit 1; }
mkdir -p "$OUT"
since=$(date -u -d "$DAYS days ago" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-"${DAYS}"d +%Y-%m-%dT%H:%M:%SZ)
from=${since%%T*}; to=$(date -u +%Y-%m-%d)

runs=$(gh api -X GET "repos/$REPO/actions/runs" -f "created=>=$since" -f per_page=100 --paginate \
  --jq '.workflow_runs[] | {id, name, event, conclusion, head_branch, created_at, html_url}' | jq -s '.')
by_workflow=$(jq 'group_by(.name) | map({workflow: .[0].name, runs: length,
  failed: (map(select(.conclusion == "failure")) | length)})' <<<"$runs")
main_failures=$(jq '[.[] | select(.name == "CI" and .event == "push" and .head_branch == "main" and .conclusion == "failure") | {id, html_url, created_at}]' <<<"$runs")

prs=$(gh pr list -R "$REPO" --state all --limit 200 \
  --json number,title,author,state,createdAt,mergedAt,closedAt,labels,url \
  | jq --arg since "$since" --arg owner "$OWNER" '[.[]
      | select(.author.login == $owner or .author.login == "claude[bot]" or .author.login == "dependabot[bot]")
      | select(.createdAt >= $since or (.mergedAt // "") >= $since or (.closedAt // "") >= $since)
      | {number, title, author: .author.login, state, createdAt, mergedAt, closedAt, url, labels: [.labels[].name]}]')

# "Merged by the loop": merged in the window and the judge's decision comment says "merging".
loop_merged='[]'
for n in $(jq -r --arg since "$since" '.[] | select((.mergedAt // "") >= $since) | .number' <<<"$prs"); do
  judge=$(marker_comment "$n" '<!-- agent-judge -->' | jq -r '.body // ""')
  if grep -q ': merging' <<<"$judge"; then
    review=$(marker_comment "$n" '<!-- claude-pr-review -->' | jq -r '.body // ""' | sed '/^<!-- review-result /d')
    printf '# PR #%s\n\n## Judge\n%s\n\n## Review\n%s\n' "$n" "$judge" "$review" > "$OUT/pr-$n.md"
    gh pr diff "$n" -R "$REPO" | head -c 60000 > "$OUT/pr-$n.diff" || true
    loop_merged=$(jq --argjson n "$n" '. + [$n]' <<<"$loop_merged")
  fi
done

handoffs=$(gh issue list -R "$REPO" --label needs-human --state open --limit 100 --json number,title,url,createdAt)
cutoff=$(date -u -d '3 days ago' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-3d +%Y-%m-%dT%H:%M:%SZ)
stuck=$(gh pr list -R "$REPO" --state open --limit 100 --json number,title,url,createdAt,labels \
  | jq --arg c "$cutoff" '[.[] | select(.createdAt < $c and (.labels | any(.name == "agent"))) | {number, title, url, createdAt}]')
claude_runs=$(gh api "repos/$REPO/actions/artifacts?per_page=100" \
  --jq "[.artifacts[] | select((.name | startswith(\"claude-transcript-\")) and .created_at >= \"$since\")] | length")

bot_prs=$(jq '[.[] | select(.author == "claude[bot]")]' <<<"$prs")
merged_all=$(jq '[.[] | select(.mergedAt != null)] | length' <<<"$bot_prs")
merged_loop=$(jq 'length' <<<"$loop_merged")
closed_unmerged=$(jq '[.[] | select(.state == "CLOSED" and .mergedAt == null)] | length' <<<"$bot_prs")
agent_runs=$(jq '[.[] | select(.name | test("^Agent|^Claude Code|^CI$"))] | length' <<<"$runs")
activity=$(( $(jq length <<<"$prs") + $(jq '[.[] | select(.name | startswith("Agent"))] | length' <<<"$runs") ))

jq -n --arg from "$from" --arg to "$to" --argjson activity "$activity" --argjson by_workflow "$by_workflow" \
  --argjson prs "$prs" --argjson loop_merged "$loop_merged" --argjson handoffs "$handoffs" --argjson stuck "$stuck" \
  --argjson main_failures "$main_failures" --argjson claude_runs "$claude_runs" \
  '{from: $from, to: $to, activity: $activity, workflows: $by_workflow, prs: $prs, loop_merged: $loop_merged,
    handoffs: $handoffs, stuck: $stuck, main_failures: $main_failures, claude_runs: $claude_runs}' > "$OUT/data.json"

per_merge="n/a"
[ "$merged_loop" -eq 0 ] || per_merge=$(awk -v r="$claude_runs" -v m="$merged_loop" 'BEGIN{printf "%.1f", r/m}')
{
  echo "| Metric | This week |"; echo "|---|---|"
  echo "| Bot PRs opened or updated | $(jq length <<<"$bot_prs") |"
  echo "| Bot PRs merged | $merged_all (by the loop alone: **$merged_loop**, by you: $((merged_all - merged_loop))) |"
  echo "| Bot PRs closed unmerged | $closed_unmerged |"
  echo "| Claude runs | $claude_runs (per loop merge: $per_merge) |"
  echo "| Open hand-offs (\`needs-human\`) | $(jq length <<<"$handoffs") |"
  echo "| Agent PRs open > 3 days | $(jq length <<<"$stuck") |"
  echo "| CI failures on \`main\` | $(jq length <<<"$main_failures") |"
  echo "| Workflow runs (all) | $(jq length <<<"$runs") |"
} > "$OUT/metrics.md"
echo "activity=$activity"
