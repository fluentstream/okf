#!/usr/bin/env bash
# Usage: fs/verify-assets.sh <goos> <goarch>
# Fails unless every asset pinned for the platform in fs/asset-checksums.txt
# exists with that SHA-256, and every native library fetched for the
# platform is pinned there.
set -euo pipefail

goos="${1:?usage: verify-assets.sh <goos> <goarch>}"
goarch="${2:?usage: verify-assets.sh <goos> <goarch>}"
platform="$goos/$goarch"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"

pinned="$(awk -v p="$platform" '$1 == p { print $2 "  " $3 }' fs/asset-checksums.txt)"
if [[ -z "$pinned" ]]; then
  echo "error: no pinned checksums for $platform" >&2
  exit 1
fi

for library in internal/embeddings/assets/libs/"$platform"/*; do
  if ! grep -q " $library\$" <<<"$pinned"; then
    echo "error: $library is not pinned in fs/asset-checksums.txt" >&2
    exit 1
  fi
done

shasum -a 256 -c - <<<"$pinned"
