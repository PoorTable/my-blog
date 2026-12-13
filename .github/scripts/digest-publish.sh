#!/usr/bin/env bash
# Turns the digest answer into a pull request (no model). The text came from the open web through a
# model, so it is checked here before it becomes a post: plain markdown only, https links only, no raw HTML,
# no images. The owner still reads and merges the PR; nothing goes live by itself.
# Two phases so the workflow can build in between: `write` checks the answer and writes the post (exit 0
# with no file when the run skipped), `push` commits it and opens the PR.
# Env: REPO OWNER GH_TOKEN; DIGEST_SLUG (default digest) and DIGEST_NAME (default "daily digest") tell digests apart; args: digest.json write|push. PRINT_ONLY=true for local testing.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
file=${1:?digest.json}; phase=${2:?write|push}
fail() { echo "::error::$*"; exit 1; }
today=$(date -u +%F)
slug=${DIGEST_SLUG:-digest}; name=${DIGEST_NAME:-daily digest}
[[ $slug =~ ^[a-z][a-z-]*$ ]] || fail "bad DIGEST_SLUG"
post="src/content/blog/$slug-$today.md"; branch="$slug/$today"

if [ "$phase" = push ]; then
  [ -s "$post" ] || { echo "No post to push (the run skipped or wrote nothing)."; exit 0; }
  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  git checkout -b "$branch"
  git add "$post"
  git commit -q -m "content: $name $today"
  # The checkout keeps no credentials (the build ran without them): give GH_TOKEN to this push only.
  auth=$(printf 'x-access-token:%s' "${GH_TOKEN:?GH_TOKEN is required to push}" | base64 | tr -d '\n')
  git -c "http.https://github.com/.extraheader=AUTHORIZATION: basic $auth" push -q origin "$branch"
  pr_body=$(printf '%s for %s, written by an AI agent from public web sources.\n\nRead it, check the sources, and merge to publish (or close to discard). The build was run on this branch before the PR was opened. Nothing is published until you merge.\n' "$name" "$today")
  act gh pr create -R "$REPO" --head "$branch" --base main --title "content: $name $today" --body "$pr_body" --label digest --assignee "$OWNER"
  exit 0
fi

jq -e '(.skip | type == "boolean") and (.sources | type == "array")' "$file" >/dev/null || fail "malformed digest file"
echo "Note from the run: $(jq -r .note "$file")"
if [ "$(jq -r .skip "$file")" = true ]; then echo "The run skipped today: no post."; exit 0; fi

title=$(jq -r .title "$file"); desc=$(jq -r .description "$file"); body=$(jq -r .body "$file")
[ "${#title}" -ge 10 ] && [ "${#title}" -le 100 ] || fail "title length ${#title} not in 10..100"
[ "${#desc}" -ge 10 ] && [ "${#desc}" -le 200 ] || fail "description length ${#desc} not in 10..200"
[ "${#body}" -ge 600 ] && [ "${#body}" -le 12000 ] || fail "body length ${#body} not in 600..12000"
[[ $title$desc != *$'\n'* ]] || fail "newline in title or description"
# Raw HTML or MDX tags, images, code fences, and anything that is not an https or #anchor link.
if grep -qE '<[A-Za-z/!?]' <<<"$body"; then fail "raw HTML in body"; fi
if grep -qE '!\[' <<<"$body"; then fail "image in body"; fi
if grep -q '```' <<<"$body"; then fail "code fence in body"; fi
if grep -oE '\]\([^)]*\)' <<<"$body" | grep -vE '^\]\((https://[^ )]+|#[^ )]*)\)$' | grep -q .; then fail "non-https link in body"; fi
if grep -qiE '(^|[^a-z])(javascript|data|vbscript):' <<<"$body"; then fail "script-like URL in body"; fi
# Markdown decodes character references in URLs (`javascript&#58;` becomes `javascript:`), and reference
# definitions (`[r]: url`) skip the inline-link check above: allow neither.
if grep -qE '&(#[0-9]+|#[xX][0-9a-fA-F]+|[A-Za-z][A-Za-z0-9]*);' <<<"$body"; then fail "character reference in body"; fi
if grep -qE '^[[:blank:]]*\[[^]]+\]:' <<<"$body"; then fail "reference-style link definition in body"; fi

{
  echo "---"
  printf 'title: %s\n' "$(jq -c .title "$file")"
  printf 'description: %s\n' "$(jq -c .description "$file")"
  printf "pubDate: '%s'\n" "$today"
  echo "---"
  echo
  echo "_An automated digest of recent public sources, written by an AI agent. Check the linked sources before relying on anything here._"
  echo
  printf '%s\n' "$body"
  echo
  echo "## Sources"
  echo
  jq -r '.sources[] | select(.url | test("^https://[^ ()<>]+$")) | "- [\(.title | gsub("[\\[\\]\\n]"; " "))](\(.url))"' "$file"
} > "$post"
echo "Wrote $post"
