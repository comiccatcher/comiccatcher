#!/bin/sh
# Wraps the Linux release build (tool/build.sh linux) into a Flatpak bundle,
# a single file installed without any repository (flatpak install --user):
#   build/ComicCatcher2-<version>-x86_64.flatpak
# Its runtime (the Freedesktop platform: GTK and the rest) comes from
# Flathub on install. The sandbox reaches the network, the display and the
# home folder (the library may be anywhere in it).
# Needs flatpak-builder, with the runtime and SDK from Flathub (installed
# for the user here when missing), and patchelf.
set -e
cd "$(dirname "$0")/.."
. tool/linux_package.sh

runtime_version=25.08
flathub=https://dl.flathub.org/repo/flathub.flatpakrepo
work=build/flatpak
stage=$work/stage
rm -rf "$work"
mkdir -p "$stage"
cp -a "$bundle" "$stage/app"
tidy_bundle "$stage/app"
cp "$bundle_icon" "$stage/icon.png"
printf '#!/bin/sh\nexec /app/lib/%s/comiccatcher_flutter "$@"\n' "$package" > "$stage/launch.sh"
write_desktop_entry "$package" "$app_id" "$stage/app.desktop"

cat > "$work/$app_id.yml" <<END
app-id: $app_id
runtime: org.freedesktop.Platform
runtime-version: '$runtime_version'
sdk: org.freedesktop.Sdk
command: $package
finish-args:
  - --share=ipc
  - --socket=fallback-x11
  - --socket=wayland
  - --device=dri
  - --share=network
  - --filesystem=home
modules:
  - name: $package
    buildsystem: simple
    build-commands:
      - mkdir -p /app/lib/$package
      - cp -a app/. /app/lib/$package/
      - install -Dm755 launch.sh /app/bin/$package
      - install -Dm644 app.desktop /app/share/applications/$app_id.desktop
      - install -Dm644 icon.png /app/share/icons/hicolor/256x256/apps/$app_id.png
    sources:
      - type: dir
        path: stage
END

flatpak remote-add --user --if-not-exists flathub "$flathub"
# No rofiles-fuse: a CI machine may lack FUSE (it only speeds up rebuilds).
flatpak-builder --user --install-deps-from=flathub --force-clean --disable-rofiles-fuse \
  --repo="$work/repo" "$work/build" "$work/$app_id.yml"
out=build/$app_name-$version-x86_64.flatpak
flatpak build-bundle --runtime-repo="$flathub" "$work/repo" "$out" "$app_id"
echo "Built $out"
