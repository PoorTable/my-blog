#!/usr/bin/env bash
# Shared helpers for the agent loop scripts. Source it, don't run it:
#   source "$(dirname "$0")/lib.sh"      # from a script in .github/scripts/
#   source "$MAIN_SCRIPTS/lib.sh"        # from a workflow step
# Needs REPO (owner/name), OWNER and GH_TOKEN. Functions print to stdout; empty output means "none".
# shellcheck shell=bash

# Mutating commands go through act. PRINT_ONLY=true prints them instead (local testing).
act() {
  if [ "${PRINT_ONLY:-false}" = true ]; then echo "  would run: $*" >&2; else "$@"; fi
}

# Issue numbers a PR body closes ("Fixes #3", "closes #4"), one per line, unique.
linked_issues() {
  grep -oiE '(fix(e[sd])?|close[sd]?|resolve[sd]?) +#[0-9]+' <<<"$1" | grep -oE '[0-9]+' | sort -u || true
}

remove_label() {
  act gh api -X DELETE "repos/$REPO/issues/$1/labels/$2" >/dev/null 2>&1 || true
}

add_label() {
  act gh api "repos/$REPO/issues/$1/labels" -f "labels[]=$2" >/dev/null
}

# The latest ci.yml pull_request run for a commit, as the API's run object. Empty if none.
ci_run_for_sha() {
  gh api "repos/$REPO/actions/workflows/ci.yml/runs?head_sha=$1&event=pull_request&per_page=1" \
    --jq '.workflow_runs[0] // empty'
}

# Jobs of a CI run's latest attempt, [{name, status, conclusion}]. CI status comes from here, not
# from check runs by name: any token with `checks: write` can create a check run called "build".
ci_jobs() {
  gh api "repos/$REPO/actions/runs/$1/jobs?filter=latest&per_page=100" \
    --jq '[.jobs[] | {name, status, conclusion}]'
}

# First comment on an issue/PR by github-actions[bot] that starts with a marker, as {id, body}.
# The author is checked: on a public repo anyone can post the marker text.
marker_comment() {
  gh api --paginate "repos/$REPO/issues/$1/comments" \
    --jq ".[] | select(.user.login == \"github-actions[bot]\" and (.body | startswith(\"$2\"))) | {id, body}" \
    | jq -cs '.[0] // empty'
}

# Create or update the marker comment. $1 number, $2 marker (first line of body), $3 body.
upsert_comment() {
  local existing id
  existing=$(marker_comment "$1" "$2")
  if [ -n "$existing" ]; then
    id=$(jq -r .id <<<"$existing")
    act gh api -X PATCH "repos/$REPO/issues/comments/$id" -f body="$3" >/dev/null
  else
    act gh api "repos/$REPO/issues/$1/comments" -f body="$3" >/dev/null
  fi
}

# Claude runs (uploaded transcripts) in the last 24 h, across all workflows.
claude_runs_24h() {
  local since
  since=$(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-24H +%Y-%m-%dT%H:%M:%SZ)
  gh api "repos/$REPO/actions/artifacts?per_page=100" \
    --jq "[.artifacts[] | select((.name | startswith(\"claude-transcript-\")) and .created_at >= \"$since\")] | length"
}

# Exit 0 when the daily Claude budget (AGENT_DAILY_CLAUDE_RUNS, default 20) is used up. Automated
# starts (judge fix rounds) check it; the owner's own requests (approve label, request changes) don't.
over_budget() {
  local cap=${AGENT_DAILY_CLAUDE_RUNS:-20} n
  [[ $cap =~ ^[0-9]+$ ]] || cap=20
  n=$(claude_runs_24h) || return 1   # can't tell: don't block
  echo "Claude runs in the last 24 h: $n (budget $cap)" >&2
  [ "$n" -ge "$cap" ]
}

# Does a failed-job log (stdin) look like infrastructure rather than the code? Exit 0 = flaky.
looks_flaky() {
  grep -qiE 'npm ERR! (network|code E(TIMEDOUT|CONNRESET|AI_AGAIN))|ETIMEDOUT|ECONNRESET|EAI_AGAIN|Read timed out|50[234] (Bad Gateway|Service Unavailable|Gateway Time)|lost communication with the server|runner has received a shutdown signal|Unable to (download|resolve) action'
}

# Stop the loop on a PR and tell the owner why. $1 PR number, $2 message (markdown).
handoff() {
  local pr=$1 msg=$2 body issue
  add_label "$pr" needs-human
  act gh api "repos/$REPO/issues/$pr/assignees" -f "assignees[]=$OWNER" >/dev/null 2>&1 || true
  act gh pr comment "$pr" -R "$REPO" --body "$(printf '**Agent loop: waiting for you.** %s\n\n[Run](%s)' "$msg" "${RUN_LINK:-}")"
  body=$(gh api "repos/$REPO/pulls/$pr" --jq '.body // ""')
  for issue in $(linked_issues "$body"); do
    add_label "$issue" needs-human
    remove_label "$issue" in-progress
  done
  echo "Handed off PR #$pr: $msg"
}
