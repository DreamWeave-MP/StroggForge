#!/usr/bin/env bash
# Delete the workspace's own packages from a target directory before a cache saves it. A fresh
# checkout gives every source file a new modification time, so Cargo rebuilds the workspace's
# packages whatever the cache holds: their artifacts (for a test job, every linked test binary)
# only take cache space, and push other caches out of the repository's 10 GB.
#
# Usage: trim-target-cache.sh <manifest-path> [cargo clean options...]
# Pass --release for a release build's directory, --target <triple> for a cross build's. The target
# directory is CARGO_TARGET_DIR's, as for the build.
set -euo pipefail

manifest=${1:?usage: trim-target-cache.sh <manifest-path> [cargo clean options...]}
shift

before=$(du -sk "${CARGO_TARGET_DIR:-target}" 2>/dev/null | cut -f1 || echo 0)
# cargo tree rather than cargo metadata: the EL9 builder images carry no jq.
packages=$(cargo tree --workspace --depth 0 --prefix none --manifest-path "$manifest" \
  | cut -d' ' -f1 | grep -v '^$' | LC_ALL=C sort -u)
clean=(cargo clean --manifest-path "$manifest")
for package in $packages; do
  clean+=(--package "$package")
done
if [ $# -gt 0 ]; then
  clean+=("$@")
fi
"${clean[@]}"
after=$(du -sk "${CARGO_TARGET_DIR:-target}" 2>/dev/null | cut -f1 || echo 0)
echo "trim-target-cache: $(( (before - after) / 1024 )) MiB of $(( before / 1024 )) MiB were the workspace's own: $(echo "$packages" | tr '\n' ' ')"
