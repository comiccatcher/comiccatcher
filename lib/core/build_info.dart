// Which build this is: stamped in by tool/build.sh (--dart-define), shown
// in Settings' About section. A build made without it is a development
// build.

/// The app's version, from pubspec.yaml ('1.0.0', without the build
/// number); empty when not stamped.
const String kBuildVersion = String.fromEnvironment('CC_BUILD_VERSION');

/// The commit built ('e53dee3', '-dirty' after it when the tree had
/// uncommitted changes); empty when not stamped.
const String kBuildCommit = String.fromEnvironment('CC_BUILD_COMMIT');

/// When it was built, local time ('2026-12-23 14:25'); empty when not
/// stamped.
const String kBuildDate = String.fromEnvironment('CC_BUILD_DATE');

/// Shown when the build wasn't stamped.
const String kDevelopmentBuild = 'Development build';

/// The About section's title (Python: "ComicCatcher v{get_version_string()}"):
/// without a version when not stamped.
String appTitle({String version = kBuildVersion}) =>
    version.isEmpty ? 'ComicCatcher' : 'ComicCatcher v$version';

/// 'Build e53dee3 · 2026-12-23 14:25', or [kDevelopmentBuild].
String buildString({String commit = kBuildCommit, String date = kBuildDate}) {
  if (commit.isEmpty) return kDevelopmentBuild;
  return ['Build $commit', if (date.isNotEmpty) date].join(' · ');
}
