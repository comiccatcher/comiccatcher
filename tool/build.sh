#!/bin/sh
# A release build stamped with its version, commit and date (Settings > About).
#   tool/build.sh apk | linux | windows | macos | ios [more flutter build args]
set -e
cd "$(dirname "$0")/.."
target=${1:?usage: tool/build.sh <apk|linux|windows|macos|ios> [args]}
shift
# pubspec.yaml's version, without its +build number.
version=$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' pubspec.yaml)
commit=$(git rev-parse --short HEAD)
# Uncommitted changes to tracked files: say so.
if ! git diff --quiet HEAD --; then commit="$commit-dirty"; fi
exec flutter build "$target" --release --no-pub \
  --dart-define=CC_BUILD_VERSION="$version" \
  --dart-define=CC_BUILD_COMMIT="$commit" \
  --dart-define=CC_BUILD_DATE="$(date '+%F %H:%M')" "$@"
