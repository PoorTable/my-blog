#!/usr/bin/env bash
# Creates (or updates) the labels the agent loop uses. Run once when setting the loop up:
#   .github/scripts/create-labels.sh [owner/repo]
set -euo pipefail
repo=${1:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}
label() { gh label create "$1" -R "$repo" --color "$2" --description "$3" --force; }
label approved    0E8A16 "Owner approves this issue for the agent: nothing runs without it"
label agent       5319E7 "PR opened by the issue agent"
label in-progress FEF2C0 "Agent loop is working on this issue"
label needs-human B60205 "Agent loop stopped here; the owner must act"
label hold        000000 "Agent loop: judge and fix agent leave this PR alone"
label fix-round-1 FBCA04 "Agent loop: fix rounds done on this PR"
label fix-round-2 F9A825 "Agent loop: fix rounds done on this PR"
label fix-round-3 E65100 "Agent loop: fix rounds done on this PR"
label suggestion    FBCA04 "Improvement idea filed by the daily suggestions run: add approved to have the agent do it"
label agent-audit   1D76DB "Filed by the weekly audit of the agent loop: for the owner"
label audit-summary C5DEF5 "Weekly audit summary of the agent loop"
label digest        0E8A16 "Daily mobile digest post written by the agent: read it, then merge or close"
