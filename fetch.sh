#!/usr/bin/env bash
# Fetches OpenAI's Lean files at the version named in targets.json, and only the folders that its theorems need. Nearly all of
# them are in the folder on number theory, and the others are added when an import asks for them.
set -euo pipefail
cd "$(dirname "$0")"
read -r URL VERSION < <(python3 -c 'import json, sys; t = json.load(open(sys.argv[1])); print(t["repository"], t["version"])' "${TARGETS:-targets.json}")
URL="${REPOSITORY_URL:-$URL}"
mkdir -p openai-math
cd openai-math
[ -d .git ] || git init --quiet .
git remote get-url origin > /dev/null 2>&1 || git remote add origin "$URL"
git sparse-checkout set --cone lean/OAI/NumberTheory
git fetch --quiet --depth 1 --filter=blob:none origin "$VERSION"
git checkout --quiet --detach FETCH_HEAD
while more=$(cd .. && python3 files.py --missing) && [ -n "$more" ]; do
  echo "also" $more
  git sparse-checkout add $more
  [ "$(cd .. && python3 files.py --missing)" != "$more" ] || { echo "These folders are not in version $VERSION."; exit 1; }
done
[ "$(git rev-parse HEAD)" = "$VERSION" ] || { echo "This is not version $VERSION."; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "The files are not those of version $VERSION."; exit 1; }
echo "$URL at $VERSION, $(find lean -name '*.lean' | wc -l) Lean files"
