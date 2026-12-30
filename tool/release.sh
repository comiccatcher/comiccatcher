#!/bin/sh
# Tags a release: the version in pubspec.yaml, as v<version>, on the commit
# checked out, pushed to the public repo, where the tag starts the Build
# workflow (it makes the GitHub release). Run from a clean, pushed commit.
#   tool/release.sh
#
# Version rule (docs/port/DESKTOP_PARITY.md): MAJOR.MINOR.PATCH, numbers
# only; an odd minor is a beta (a pre-release), an even one a release. The
# build number (after + in pubspec.yaml) goes up every time.
#
# The public repo, not this clone's origin (CC_RELEASE_REMOTE to change it).
set -e
cd "$(dirname "$0")/.."
remote=${CC_RELEASE_REMOTE:-git@github.com:comiccatcher/comiccatcher.git}

fail() { echo "release: $*" >&2; exit 1; }

# pubspec.yaml's version and build number (version: 0.9.1+3).
spec=$(sed -n 's/^version: *\([^ ]*\).*/\1/p' pubspec.yaml)
version=${spec%%+*}
build=${spec#*+}
echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' ||
  fail "pubspec.yaml's version '$version' isn't MAJOR.MINOR.PATCH (numbers only)"
[ "$build" != "$spec" ] && echo "$build" | grep -Eq '^[0-9]+$' ||
  fail "pubspec.yaml's version '$spec' has no +build number"
tag=v$version

# What is tagged must be what was meant, and what GitHub has.
git diff --quiet && git diff --cached --quiet || fail "uncommitted changes"
head=$(git rev-parse HEAD)
remote_refs=$(git ls-remote "$remote") || fail "can't reach $remote"
echo "$remote_refs" | grep -q "^$head	refs/heads/" ||
  fail "this commit isn't the tip of a branch on $remote: push it first"

# A new version, higher than the last tagged, with a higher build number.
echo "$remote_refs" | grep -q "	refs/tags/$tag$" && fail "$tag already exists: bump the version in pubspec.yaml"
last=$(echo "$remote_refs" | sed -n 's|.*	refs/tags/v\([0-9][0-9.]*\)$|\1|p' | sort -V | tail -n 1)
if [ -n "$last" ]; then
  [ "$(printf '%s\n%s\n' "$last" "$version" | sort -V | tail -n 1)" = "$version" ] ||
    fail "$version isn't higher than the last release, $last"
  # (Tags before the Flutter app have no pubspec.yaml.)
  git fetch -q "$remote" "refs/tags/v$last:refs/tags/v$last" 2>/dev/null || true
  last_spec=$(git show "v$last:pubspec.yaml" 2>/dev/null | sed -n 's/^version: *\([^ ]*\).*/\1/p')
  case $last_spec in
    *+*) [ "$build" -gt "${last_spec#*+}" ] ||
           fail "build number $build isn't higher than v$last's, ${last_spec#*+}" ;;
  esac
fi

minor=$(echo "$version" | cut -d. -f2)
if [ $((minor % 2)) -eq 1 ]; then kind=beta; else kind=release; fi
echo "Tag $tag ($kind, build $build) on $(git log -1 --format='%h %s')"
echo "and push it to $remote (starts the Build workflow)?"
printf 'Type yes: '
read -r answer
[ "$answer" = yes ] || fail "not tagged"

git tag -a "$tag" -m "ComicCatcher $version ($kind)"
git push "$remote" "refs/tags/$tag" || { git tag -d "$tag" >/dev/null; fail "push failed; tag removed"; }
echo "Pushed $tag."
