# Shared by tool/appimage.sh and tool/deb.sh (sourced, from the project root).
# The launcher values match lib/ui/platform/linux_launcher.dart.

app_id=com.comiccatcher.comiccatcher_flutter
# The Python app's names: the .deb (package comiccatcher, a higher
# version) replaces it.
app_name=ComicCatcher
package=comiccatcher
version=$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' pubspec.yaml)
bundle=build/linux/x64/release/bundle
# The bundle's program (linux/CMakeLists.txt BINARY_NAME).
binary=comiccatcher
bundle_icon=$bundle/data/flutter_assets/assets/app_icon.png
test -x "$bundle/$binary" || { echo "no release build: run tool/build.sh linux first" >&2; exit 1; }

# The launcher entry, running $1 with the icon $2, into the file $3.
write_desktop_entry() {
  cat > "$3" <<END
[Desktop Entry]
Type=Application
Name=$app_name
Comment=OPDS Comic Reader for Codex, Komga and Stump
Icon=$2
Exec=$1
Terminal=false
Categories=Graphics;Viewer;
StartupWMClass=$app_id
StartupNotify=true
END
}

# Readies a copy of the app folder ($1) for a package: strips debugging
# symbols, as the Python app's packaging does (not libapp.so, the compiled
# Dart code, which is read by symbol), and drops library search paths that
# point into the build machine (the app finds its libraries beside itself).
tidy_bundle() {
  for f in "$1/$binary" "$1"/lib/*.so; do
    case "$f" in */libapp.so) continue ;; esac
    strip --strip-unneeded "$f"
    case "$(patchelf --print-rpath "$f")" in /*) patchelf --remove-rpath "$f" ;; esac
  done
  chmod -R u+rwX,go+rX,go-w "$1"
}
