#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="$REPO_ROOT/nix/modules/apps/kokoro-tts.nix"

echo "Checking remsky/Kokoro-FastAPI latest release..."
LATEST="$(curl -fsSL https://api.github.com/repos/remsky/Kokoro-FastAPI/releases/latest | grep -oE '"tag_name":[[:space:]]*"[^"]+"' | head -n1 | cut -d'"' -f4)"
if [ -z "$LATEST" ]; then
  echo "Failed to fetch latest Kokoro-FastAPI release tag." >&2
  exit 1
fi

CURRENT="$(grep -oE 'ghcr\.io/remsky/kokoro-fastapi-cpu:[^"]+' "$TARGET" | head -n1 | cut -d: -f2)"
if [ "$CURRENT" = "$LATEST" ]; then
  echo "kokoro-tts already at $CURRENT."
  exit 0
fi

echo "Updating kokoro-tts: $CURRENT -> $LATEST"
sed -i "s|ghcr\.io/remsky/kokoro-fastapi-cpu:[^\"]*|ghcr.io/remsky/kokoro-fastapi-cpu:${LATEST}|" "$TARGET"
