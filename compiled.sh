#!/usr/bin/env bash
# compiled.sh pack NAME: packs what this job has compiled.   compiled.sh unpack: unpacks what earlier jobs have compiled.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .lake/build
if [ "$1" = pack ]; then
  new=()
  [ -e .lake/unpacked ] && new=(-newer .lake/unpacked)
  find .lake/build -type f "${new[@]}" -print0 | tar --null --files-from=- --zstd -cf "compiled-$2.tar.zst"
  ls -lh "compiled-$2.tar.zst"
else
  for f in compiled-*.tar.zst; do
    tar --zstd -xf "$f"
    rm "$f"
  done
  touch .lake/unpacked
fi
