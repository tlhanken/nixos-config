#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

PACKAGE_FILE="nix/packages/ollama-bin.nix"

echo "Checking latest Ollama release on GitHub..."

LATEST_TAG=$(curl -fsSL "https://api.github.com/repos/ollama/ollama/releases/latest" \
  | grep -oE '"tag_name":[[:space:]]*"[^"]+"' \
  | head -n1 \
  | cut -d'"' -f4)

if [ -z "$LATEST_TAG" ]; then
  echo "Error: Failed to resolve latest Ollama release tag from GitHub." >&2
  exit 1
fi

LATEST_VERSION="${LATEST_TAG#v}"
CURRENT_VERSION=$(grep -E '^\s*version = ' "$PACKAGE_FILE" | head -n1 | cut -d'"' -f2)

echo "Current version: $CURRENT_VERSION"
echo "Latest version:  $LATEST_VERSION"

if [ "$CURRENT_VERSION" = "$LATEST_VERSION" ]; then
  echo "✔ ollama-bin is already at latest version ($CURRENT_VERSION)."
  exit 0
fi

echo "Updating ollama-bin from $CURRENT_VERSION to $LATEST_VERSION..."

CHECKSUMS_URL="https://github.com/ollama/ollama/releases/download/${LATEST_TAG}/sha256sum.txt"
HEX_SHA256=$(curl -fsSL "$CHECKSUMS_URL" \
  | awk '$2 ~ /ollama-linux-amd64\.tar\.zst$/ { print $1; exit }')

if [[ ! "$HEX_SHA256" =~ ^[0-9a-f]{64}$ ]]; then
  echo "Error: Could not parse SHA256 for ollama-linux-amd64.tar.zst from $CHECKSUMS_URL" >&2
  exit 1
fi

NEW_HASH=$(nix hash convert --hash-algo sha256 --to sri "$HEX_SHA256")

sed -i "s|version = \"[^\"]*\";|version = \"$LATEST_VERSION\";|" "$PACKAGE_FILE"
sed -i "s|hash = \"sha256-[^\"]*\";|hash = \"$NEW_HASH\";|" "$PACKAGE_FILE"

echo "Updated $PACKAGE_FILE:"
echo "  version: $LATEST_VERSION"
echo "  hash:    $NEW_HASH"
echo ""
echo "Next steps:"
echo "  1. Verify: nix build .#ollama-bin && just check"
echo "  2. Deploy: just remote-switch well-of-mimir-2"
