#!/bin/sh
# A release build stamped with its commit and date (Settings > About).
#   tool/build.sh apk | linux | windows | macos | ios [more flutter build args]
set -e
cd "$(dirname "$0")/.."
target=${1:?usage: tool/build.sh <apk|linux|windows|macos|ios> [args]}
shift
commit=$(git rev-parse --short HEAD)
# Uncommitted changes to tracked files: say so.
if ! git diff --quiet HEAD --; then commit="$commit-dirty"; fi
exec flutter build "$target" --release --no-pub \
  --dart-define=CC_BUILD_COMMIT="$commit" \
  --dart-define=CC_BUILD_DATE="$(date '+%F %H:%M')" "$@"
