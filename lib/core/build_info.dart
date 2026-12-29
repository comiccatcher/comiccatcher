// Which build this is: stamped in by tool/build.sh (--dart-define), shown
// in Settings' About section. A build without a commit is a development
// build (tool/build.sh run stamps its date alone).

/// The app's version, from pubspec.yaml ('1.0.0', without the build
/// number); empty when not stamped.
const String kBuildVersion = String.fromEnvironment('CC_BUILD_VERSION');

/// The commit built ('e53dee3', '-dirty' after it when the tree had
/// uncommitted changes); empty when not stamped.
const String kBuildCommit = String.fromEnvironment('CC_BUILD_COMMIT');

/// When it was built, ISO 8601 with the builder's UTC offset
/// ('2026-12-29T10:44:05-08:00': a runner's is +00:00); empty when not
/// stamped.
const String kBuildDate = String.fromEnvironment('CC_BUILD_DATE');

/// The About section's title (Python: "ComicCatcher v{get_version_string()}"):
/// without a version when not stamped.
String appTitle({String version = kBuildVersion}) =>
    version.isEmpty ? 'ComicCatcher' : 'ComicCatcher v$version';
