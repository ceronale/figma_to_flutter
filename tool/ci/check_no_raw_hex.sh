#!/usr/bin/env bash
# Fail if Color(0x...) appears outside design_tokens.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
if grep -REn --include='*.dart' 'Color\(0x[0-9A-Fa-f]+\)' \
  "$ROOT/apps" "$ROOT/packages/ui" 2>/dev/null; then
  echo "Raw Color(0x...) found outside packages/design_tokens" >&2
  exit 1
fi
echo "OK: no raw hex colors in apps/ or packages/ui"
