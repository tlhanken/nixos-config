#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="$REPO_ROOT/nix/modules/apps/kolibri.nix"

echo "Checking learningequality/kolibri latest release tag..."
LATEST="$(
  curl -fsSL "https://hub.docker.com/v2/repositories/learningequality/kolibri/tags/?page_size=20&ordering=last_updated" \
    | grep -oE '"name":"[0-9]+\.[0-9]+\.[0-9]+"' \
    | head -n1 \
    | cut -d'"' -f4
)"
if [ -z "$LATEST" ]; then
  echo "Failed to fetch latest learningequality/kolibri semver tag." >&2
  exit 1
fi

CURRENT="$(grep -oE 'learningequality/kolibri:[^"]+' "$TARGET" | head -n1 | cut -d: -f2)"
if [ "$CURRENT" = "$LATEST" ]; then
  echo "kolibri already at $CURRENT."
  exit 0
fi

echo "Updating kolibri: $CURRENT -> $LATEST"
sed -i "s|learningequality/kolibri:[^\"]*|learningequality/kolibri:${LATEST}|" "$TARGET"
