#!/usr/bin/env bash
# Prepares the daily digest run (no model): is there a reason not to write one today? Prints
# go=true|false for GITHUB_OUTPUT. Env: REPO GH_TOKEN; FORCE=true skips the "already done today" check.
# DIGEST_SLUG (default digest) names the digest: file `<slug>-DATE.md`, branch `<slug>/DATE`.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
today=$(date -u +%F)
slug=${DIGEST_SLUG:-digest}
[[ $slug =~ ^[a-z][a-z-]*$ ]] || { echo "::error::bad DIGEST_SLUG"; exit 1; }
if [ "${FORCE:-false}" != true ]; then
  if [ -e "src/content/blog/$slug-$today.md" ]; then
    echo "Skipping: a digest for $today is already on main" >&2; echo "go=false"; exit 0
  fi
  if [ -n "$(gh pr list -R "$REPO" --state open --head "$slug/$today" --json number --jq '.[].number')" ]; then
    echo "Skipping: a digest PR for $today is already open" >&2; echo "go=false"; exit 0
  fi
fi
if over_budget; then echo "Skipping: daily Claude budget used" >&2; echo "go=false"; exit 0; fi
echo "go=true"
