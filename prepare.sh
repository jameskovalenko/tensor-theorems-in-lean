#!/usr/bin/env bash
# Prepares one of GitHub's machines: room on the disk, some swap, Lean, OpenAI's files, and Mathlib already compiled.
set -euo pipefail
cd "$(dirname "$0")"
sudo rm -rf /usr/local/lib/android /usr/share/dotnet /opt/ghc /usr/local/.ghcup /usr/share/swift
sudo fallocate -l 12G /more-swap && sudo chmod 600 /more-swap && sudo mkswap /more-swap > /dev/null && sudo swapon /more-swap
df -h / | tail -1
free -h
curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh -s -- -y --default-toolchain none
export PATH="$HOME/.elan/bin:$PATH"
echo "$HOME/.elan/bin" >> "$GITHUB_PATH"
lean --version
bash fetch.sh
lake exe cache get
