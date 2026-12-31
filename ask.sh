#!/usr/bin/env bash
# ask.sh NAME KEY ...: asks Lean which of these proofs uses which theorem, and keeps the answer as out/NAME.txt and out/NAME.json.
set -uo pipefail
cd "$(dirname "$0")"
name=$1
shift
mkdir -p out
lake env lean --run Uses.lean "${TARGETS:-targets.json}" "out/$name.json" "$@" 2>&1 | tee "out/$name.txt"
status=${PIPESTATUS[0]}
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  { echo '```'; cat "out/$name.txt"; echo '```'; } >> "$GITHUB_STEP_SUMMARY"
fi
exit "$status"
