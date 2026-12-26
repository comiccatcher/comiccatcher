#!/bin/sh
# Wraps the Linux release build (tool/build.sh linux) into an AppImage:
#   build/ComicCatcher-<version>-x86_64.AppImage
# Needs appimagetool (AppImage/appimagetool's continuous release): on the
# PATH, or named by $APPIMAGETOOL; and patchelf.
set -e
cd "$(dirname "$0")/.."
. tool/linux_package.sh
tool=${APPIMAGETOOL:-appimagetool}

appdir=build/appimage/ComicCatcher.AppDir
rm -rf build/appimage
mkdir -p "$appdir"
cp -a "$bundle" "$appdir/app"
tidy_bundle "$appdir/app"
cp "$bundle_icon" "$appdir/$app_id.png"

printf '#!/bin/sh\nexec "$(dirname "$(readlink -f "$0")")/app/comiccatcher_flutter" "$@"\n' > "$appdir/AppRun"
chmod +x "$appdir/AppRun"
write_desktop_entry comiccatcher_flutter "$app_id" "$appdir/$app_id.desktop"

out=build/ComicCatcher-$version-x86_64.AppImage
ARCH=x86_64 "$tool" "$appdir" "$out"
echo "Built $out"
