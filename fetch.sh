#!/usr/bin/env bash
# Fetches OpenAI's Lean files at the version named in targets.json, and only the folders that are needed.
set -euo pipefail
cd "$(dirname "$0")"
read -r URL VERSION < <(python3 -c 'import json; t = json.load(open("targets.json")); print(t["repository"], t["version"])')
URL="${REPOSITORY_URL:-$URL}"
mkdir -p openai-math
cd openai-math
[ -d .git ] || git init --quiet .
git remote get-url origin > /dev/null 2>&1 || git remote add origin "$URL"
git sparse-checkout set --cone lean/OAI/NumberTheory
git fetch --quiet --depth 1 --filter=blob:none origin "$VERSION"
git checkout --quiet --detach FETCH_HEAD
[ "$(git rev-parse HEAD)" = "$VERSION" ] || { echo "This is not version $VERSION."; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "The files are not those of version $VERSION."; exit 1; }
echo "$URL at $VERSION, $(find lean -name '*.lean' | wc -l) Lean files"
