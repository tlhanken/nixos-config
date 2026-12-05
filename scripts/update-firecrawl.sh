#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_PATH="$SCRIPT_DIR/$(basename "${BASH_SOURCE[0]}")"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if ! command -v skopeo >/dev/null 2>&1; then
  exec nix shell nixpkgs#skopeo --command "$SCRIPT_PATH" "$@"
fi

cd "$REPO_ROOT"

MODULE_FILE="nix/modules/apps/firecrawl.nix"

IMAGES=(
  "ghcr.io/firecrawl/playwright-service:latest"
  "docker.io/library/redis:alpine"
  "docker.io/library/rabbitmq:3-management"
  "ghcr.io/firecrawl/nuq-postgres:latest"
  "ghcr.io/firecrawl/firecrawl:latest"
)

UPDATED=0

echo "Checking Firecrawl OCI image digests (linux/amd64)..."

for ref in "${IMAGES[@]}"; do
  MATCH=$(grep -oE "${ref}@sha256:[0-9a-f]{64}" "$MODULE_FILE" | head -n1 || true)
  if [ -z "$MATCH" ]; then
    echo "Error: Could not find pinned digest entry for '$ref' in $MODULE_FILE" >&2
    exit 1
  fi
  CURRENT_DIGEST="${MATCH##*@}"

  NEW_DIGEST=$(skopeo inspect --no-creds --override-os linux --override-arch amd64 --format '{{.Digest}}' "docker://${ref}")
  if [[ ! "$NEW_DIGEST" =~ ^sha256:[0-9a-f]{64}$ ]]; then
    echo "Error: Unexpected digest format '$NEW_DIGEST' for $ref" >&2
    exit 1
  fi

  if [ "$CURRENT_DIGEST" = "$NEW_DIGEST" ]; then
    echo "  ✔ $ref is up to date ($CURRENT_DIGEST)"
  else
    echo "  ↑ Updating $ref:"
    echo "      $CURRENT_DIGEST -> $NEW_DIGEST"
    sed -i "s|${ref}@${CURRENT_DIGEST}|${ref}@${NEW_DIGEST}|g" "$MODULE_FILE"
    UPDATED=$((UPDATED + 1))
  fi
done

echo ""
if [ "$UPDATED" -eq 0 ]; then
  echo "All Firecrawl images are already at their latest digests."
else
  echo "Updated $UPDATED Firecrawl image digest(s) in $MODULE_FILE."
  echo ""
  echo "Next steps:"
  echo "  1. Verify: just check"
  echo "  2. Deploy: just remote-switch well-of-mimir-2"
fi

