#!/bin/sh
# A release build stamped with its version, commit and date (Settings > About).
#   tool/build.sh apk | linux | windows | macos | ios [more flutter build args]
# Or a development run, stamped with its date alone:
#   tool/build.sh run [flutter run args]
set -e
cd "$(dirname "$0")/.."
target=${1:?usage: tool/build.sh <apk|linux|windows|macos|ios|run> [args]}
shift
# ISO 8601 with the builder's UTC offset (a runner's is +00:00):
# 2026-12-29T10:44:05-08:00. BSD date has no %:z: the colon put in.
date=$(date '+%Y-%m-%dT%H:%M:%S%z' | sed 's/\(..\)$/:\1/')
if [ "$target" = run ]; then
  exec flutter run --dart-define=CC_BUILD_DATE="$date" "$@"
fi
# pubspec.yaml's version, without its +build number.
version=$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' pubspec.yaml)
commit=$(git rev-parse --short HEAD)
# Uncommitted changes to tracked files: say so.
if ! git diff --quiet HEAD --; then commit="$commit-dirty"; fi
exec flutter build "$target" --release --no-pub \
  --dart-define=CC_BUILD_VERSION="$version" \
  --dart-define=CC_BUILD_COMMIT="$commit" \
  --dart-define=CC_BUILD_DATE="$date" "$@"
