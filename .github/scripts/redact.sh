#!/usr/bin/env bash
# Redacts secrets from a Claude transcript before it is uploaded as an artifact (public repo).
# Usage: REDACT_VALUES=$'one\ntwo' redact.sh <file>   (prints the redacted text)
set -euo pipefail
REDACT_VALUES="${REDACT_VALUES:-}" python3 - "$1" <<'PY'
import os, re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
for value in os.environ.get("REDACT_VALUES", "").splitlines():
    if len(value.strip()) >= 8:
        text = text.replace(value.strip(), "***")
for pattern in (r"sk-ant-[A-Za-z0-9_\-]+", r"gh[pousr]_[A-Za-z0-9]{20,}", r"github_pat_[A-Za-z0-9_]{20,}"):
    text = re.sub(pattern, "***", text)
sys.stdout.write(text)
PY
