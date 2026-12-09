#!/usr/bin/env bash
# The judge: rules, no model. Decides what happens to an in-scope PR once CI and the review finished:
# merge it, start a fix round, or hand it to the owner. Keeps one "Agent judge" comment per PR.
#
# Usage: agent-judge.sh <pr>
# Env:   REPO OWNER GH_TOKEN, MODE (comment|fix|merge), MERGE_TOKEN (merge mode), FORCE (true: decide
#        again on a head that already has a decision), RUN_LINK, PRINT_ONLY (local testing)
# Rules, in order (the README lists them too):
#   1 skip      closed, draft, fork, out-of-scope author, `hold`/`needs-human`, owner's "Request changes"
#   2 wait      CI unfinished, or no valid review for the current head
#   3 risk      the review's risk, raised to High by paths, size and author (no model)
#   4 flaky     infra-looking CI failure on the first attempt: re-run failed jobs once
#   5 clean     CI green + no open findings + mergeable: merge (merge mode) / "would merge" (fix mode)
#   6 High      clean but High: hand off, the owner merges
#   7 not clean next fix round (cap 3, daily budget), then hand off
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
PR=${1:?usage: agent-judge.sh <pr>}
MODE=${MODE:-off}
ROUND_CAP=3        # fix rounds per PR
DIFF_LIMIT=300     # changed lines outside content (src/content/**, *.md, *.mdx) before a PR is High
MERGE_CAP=10       # loop merges per 24 h
MARK='<!-- agent-judge -->'

stop() { echo "Skipping: $*"; exit 0; }
case "$MODE" in comment|fix|merge) ;; *) stop "AGENT_LOOP_MODE is '$MODE'" ;; esac

pr_json=$(gh api "repos/$REPO/pulls/$PR")
head=$(jq -r .head.sha <<<"$pr_json")
author=$(jq -r .user.login <<<"$pr_json")
branch=$(jq -r .head.ref <<<"$pr_json")
labels=$(jq -r '.labels[].name' <<<"$pr_json")

[ "$(jq -r .state <<<"$pr_json")" = open ] || stop "PR is closed"
[ "$(jq -r .draft <<<"$pr_json")" = false ] || stop "draft"
[ "$(jq -r '.head.repo.full_name // ""' <<<"$pr_json")" = "$REPO" ] || stop "fork PR"
case "$author" in "$OWNER"|claude\[bot\]|dependabot\[bot\]) ;; *) stop "author $author is out of scope" ;; esac
grep -qx hold <<<"$labels" && stop "labeled hold"
grep -qx needs-human <<<"$labels" && stop "labeled needs-human"
# The owner's "Request changes" on this head belongs to the fix agent (agent-events.yml), not the judge.
owner_review=$(gh api --paginate "repos/$REPO/pulls/$PR/reviews" \
  --jq "[.[] | select(.user.login == \"$OWNER\" and .state != \"COMMENTED\")] | last | select(. != null and .state == \"CHANGES_REQUESTED\" and .commit_id == \"$head\") | .id")
[ -z "$owner_review" ] || stop "the owner requested changes on this head"

# Already decided on this head (the judge runs on CI's workflow_run, and on label removals).
prior=$(marker_comment "$PR" "$MARK")
if [ "${FORCE:-false}" != true ] && [ -n "$prior" ] && grep -q "<!-- head $head -->" <<<"$(jq -r .body <<<"$prior")"; then
  stop "already decided on ${head:0:7} (FORCE=true to decide again)"
fi

# CI, from the jobs of the head's run.
run=$(ci_run_for_sha "$head")
[ -n "$run" ] || stop "no CI run for ${head:0:7}"
[ "$(jq -r .status <<<"$run")" = completed ] || stop "CI not finished"
run_id=$(jq -r .id <<<"$run")
jobs=$(ci_jobs "$run_id")
job() { jq -r --arg n "$1" '[.[] | select(.name == $n)][0].conclusion // "missing"' <<<"$jobs"; }
build=$(job build)
review=$(job review)

# Infra flake: re-run the failed jobs once before spending a fix round.
if [ "$build" = failure ] && [ "$(jq -r .run_attempt <<<"$run")" = 1 ]; then
  if gh run view "$run_id" -R "$REPO" --log-failed 2>/dev/null | tail -c 200000 | looks_flaky; then
    act gh run rerun "$run_id" -R "$REPO" --failed
    stop "CI failure looks like infrastructure: re-ran the failed jobs"
  fi
fi

# The review result: the review job succeeded AND its comment (github-actions[bot]) is for this head.
[ "$review" = success ] || { [ "$review" = failure ] && handoff "$PR" "The review job failed, so nothing can be decided." && exit 0; stop "review is $review"; }
rc=$(marker_comment "$PR" '<!-- claude-pr-review -->')
[ -n "$rc" ] || stop "no review comment yet"
line=$(jq -r .body <<<"$rc" | sed -n 's/^<!-- review-result \([0-9a-f]\{40\}\) \([A-Za-z0-9+\/=]*\) -->$/\1 \2/p' | head -n1)
[ "${line%% *}" = "$head" ] || stop "the review is for ${line%% *}, not ${head:0:7}"
result=$(base64 -d <<<"${line#* }")
risk=$(jq -r .risk <<<"$result")
open_findings=$(jq '.findings | length' <<<"$result")

# Risk: raised to High without a model.
files=$(gh api --paginate "repos/$REPO/pulls/$PR/files" --jq '.[] | {filename, additions, deletions}' | jq -s .)
reasons=()
jq -e 'any(.[]; .filename | test("^(\\.github/|\\.claude/|CLAUDE\\.md$|AGENTS\\.md$|package(-lock)?\\.json$|astro\\.config\\.|tsconfig\\.json$|\\.npmrc$|\\.env|public/CNAME$)"))' <<<"$files" >/dev/null \
  && reasons+=("touches the agent loop, dependencies, build config or deploy files")
changed=$(jq '[.[] | select(.filename | test("^src/content/|\\.mdx?$") | not) | .additions + .deletions] | add // 0' <<<"$files")
[ "$changed" -le "$DIFF_LIMIT" ] || reasons+=("$changed changed lines outside content (limit $DIFF_LIMIT)")
[ "$author" != "dependabot[bot]" ] || reasons+=("dependency update: the owner merges these")
if [ ${#reasons[@]} -gt 0 ]; then
  risk=High
  risk_why=$(IFS=';'; echo "${reasons[*]}")
else
  risk_why=$(jq -r .risk_reason <<<"$result")
fi

# Mergeable? (null while GitHub computes it.)
mergeable=null; state=unknown
for _ in 1 2 3; do
  m=$(gh api "repos/$REPO/pulls/$PR" --jq '"\(.mergeable) \(.mergeable_state)"'); mergeable=${m% *}; state=${m#* }
  [ "$mergeable" != null ] && break; sleep 5
done

clean=false
[ "$build" = success ] && [ "$open_findings" -eq 0 ] && [ "$mergeable" = true ] && clean=true
rounds=$(grep -c '^fix-round-' <<<"$labels" || true)

facts="CI build: **$build** · review: **$review** · risk: **$risk** ($risk_why) · open findings: **$open_findings** · mergeable: **$mergeable** ($state) · fix rounds: $rounds/$ROUND_CAP"
decide() { # $1 decision (one line), $2 detail
  # shellcheck disable=SC2016  # the backticks are markdown, not command substitution
  upsert_comment "$PR" "$MARK" "$(printf '%s\n<!-- head %s -->\n**Agent judge** (mode `%s`): %s\n\n%s\n\n%s' "$MARK" "$head" "$MODE" "$1" "$facts" "${2:-}")"
  echo "Decision: $1"
}

if [ "$clean" = true ] && [ "$risk" != High ]; then
  if [ "$MODE" != merge ]; then
    decide "would merge (mode is \`$MODE\`, not \`merge\`)"
  elif [ -z "${MERGE_TOKEN:-}" ]; then
    decide "clean, but \`MERGE_TOKEN\` is not set: merge it yourself"; handoff "$PR" "Clean and low risk, but no \`MERGE_TOKEN\` is configured. Merge it yourself."
  else
    since=$(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-24H +%Y-%m-%dT%H:%M:%SZ)
    merged=$(gh pr list -R "$REPO" --label agent --state merged --limit 100 --json mergedAt --jq "[.[] | select(.mergedAt >= \"$since\")] | length")
    if [ "$merged" -ge "$MERGE_CAP" ]; then
      decide "clean, but $merged PRs were merged by the loop in 24 h (cap $MERGE_CAP)"; handoff "$PR" "Clean, but the loop's merge cap ($MERGE_CAP per 24 h) is reached. Merge it yourself."
    elif [ "$state" = behind ]; then
      decide "behind main: updating the branch (CI runs again)"
      GH_TOKEN=$MERGE_TOKEN act gh api -X PUT "repos/$REPO/pulls/$PR/update-branch" -f expected_head_sha="$head" >/dev/null
    else
      decide "merging"
      del=(); [[ $branch == claude/* ]] && del=(--delete-branch)
      GH_TOKEN=$MERGE_TOKEN act gh pr merge "$PR" -R "$REPO" --merge --match-head-commit "$head" "${del[@]}"
    fi
  fi
elif [ "$clean" = true ]; then
  decide "clean, but High risk: waiting for you" "Review the diff and merge it yourself."
  [ "$MODE" = comment ] || handoff "$PR" "Clean, but High risk ($risk_why). Merge it yourself when you're happy."
else
  # Not clean: fix round or hand-off.
  why=()
  [ "$build" = success ] || why+=("CI build is $build")
  [ "$open_findings" -eq 0 ] || why+=("$open_findings open review finding(s)")
  [ "$mergeable" = true ] || why+=("not mergeable (conflict or unknown)")
  why_s=$(IFS=';'; echo "${why[*]}")
  if [ "$MODE" = comment ]; then
    decide "not clean ($why_s): would start a fix round"
  elif [ "$author" = "dependabot[bot]" ]; then
    decide "not clean ($why_s): dependency PRs get no fix rounds"; handoff "$PR" "Dependency update isn't clean ($why_s)."
  elif [ "$rounds" -ge "$ROUND_CAP" ]; then
    decide "not clean ($why_s): fix round cap reached"; handoff "$PR" "Still not clean after $ROUND_CAP fix rounds ($why_s)."
  elif over_budget; then
    decide "not clean ($why_s): daily Claude budget used"; handoff "$PR" "Not clean ($why_s) and the daily Claude budget is used up."
  else
    n=$((rounds + 1))
    decide "not clean ($why_s): starting fix round $n"
    add_label "$PR" "fix-round-$n"
    act gh workflow run agent-pr-fix.yml -R "$REPO" -f pr="$PR" -f reason=judge -f sha="$head"
  fi
fi
