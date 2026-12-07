#!/usr/bin/env bash
# Usage: fs/build-release.sh <tag> <goos> <goarch>
# Writes dist/okf_<tag>_<goos>_<goarch>.tar.gz holding okf, LICENSE and README.md.
#   1. Fetch the platform's embedded assets with upstream's scripts.
#   2. Refuse to build unless they match fs/asset-checksums.txt.
#   3. Build with the release version stamped in.
#   4. Package the archive.
set -euo pipefail

tag="${1:?usage: build-release.sh <tag> <goos> <goarch>}"
goos="${2:?usage: build-release.sh <tag> <goos> <goarch>}"
goarch="${3:?usage: build-release.sh <tag> <goos> <goarch>}"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"

bash scripts/fetch-ort.sh "$goos" "$goarch"
bash scripts/fetch-tokenizers.sh "$goos" "$goarch"
bash scripts/fetch-model.sh "$goarch"

bash fs/verify-assets.sh "$goos" "$goarch"

version="${tag#v}"
commit="$(git rev-parse --short=8 HEAD)"
# The commit date, not today, so a rebuild from the same tag stamps the same date.
build_date="$(git log -1 --format=%cs HEAD)"
meta_package="github.com/superops-team/okf/pkg/okf/meta"
ldflags="-s -w -X main.Version=${version}"
ldflags+=" -X ${meta_package}.Version=${version}+${commit}"
ldflags+=" -X ${meta_package}.BuildDate=${build_date}"

archive_name="okf_${tag}_${goos}_${goarch}"
staging_dir="dist/${archive_name}"
rm -rf "$staging_dir"
mkdir -p "$staging_dir"

CGO_ENABLED=0 GOOS="$goos" GOARCH="$goarch" \
  go build -trimpath -ldflags "$ldflags" -o "$staging_dir/okf" ./cmd/okf
cp LICENSE README.md "$staging_dir/"

tar -C "$staging_dir" -czf "dist/${archive_name}.tar.gz" okf LICENSE README.md
echo "==> wrote dist/${archive_name}.tar.gz"
