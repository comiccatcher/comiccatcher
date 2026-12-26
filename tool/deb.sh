#!/bin/sh
# Packages the Linux release build (tool/build.sh linux) as a .deb:
#   build/comiccatcher2_<version>_amd64.deb
# Laid out as the Python app's: the app in /opt, a command in /usr/bin, the
# launcher entry and icon. Its library dependencies are worked out by
# dpkg-shlibdeps (the app uses the system's GTK). Needs patchelf.
set -e
cd "$(dirname "$0")/.."
. tool/linux_package.sh

stage=build/deb/$package
opt=/opt/$package
icon_dir=/usr/share/icons/hicolor/256x256/apps
rm -rf build/deb
mkdir -p "$stage/DEBIAN" "$stage$opt" "$stage/usr/bin" "$stage/usr/share/applications" "$stage$icon_dir"
cp -a "$bundle/." "$stage$opt/"
tidy_bundle "$stage$opt"
cp "$bundle_icon" "$stage$icon_dir/$app_id.png"
printf '#!/bin/sh\nexec %s/comiccatcher_flutter "$@"\n' "$opt" > "$stage/usr/bin/$package"
chmod 755 "$stage/usr/bin/$package"
write_desktop_entry "$package" "$app_id" "$stage/usr/share/applications/$app_id.desktop"
chmod -R u+rwX,go+rX,go-w "$stage"

# The shared libraries the app needs from the system, as package names.
# dpkg-shlibdeps reads a debian/control, so it runs in a scratch folder.
shlibs=build/deb/shlibs
mkdir -p "$shlibs/debian"
printf 'Source: %s\n\nPackage: %s\nArchitecture: amd64\n' "$package" "$package" > "$shlibs/debian/control"
root=$(pwd)
depends=$(cd "$shlibs" && dpkg-shlibdeps -O -l"$root/$stage$opt/lib" \
  "$root/$stage$opt/comiccatcher_flutter" "$root/$stage$opt"/lib/*.so 2>/dev/null |
  sed -n 's/^shlibs:Depends=//p')

cat > "$stage/DEBIAN/control" <<EOF
Package: $package
Version: $version
Section: graphics
Priority: optional
Architecture: amd64
Maintainer: ComicCatcher Developers <info@comiccatcher.org>
Installed-Size: $(du -sk "$stage" | cut -f1)
Depends: $depends
Description: OPDS comic reader and downloader
 Browses OPDS 2.0 catalogs (Codex, Komga, Stump), downloads and reads
 comics (CBZ, CBR, CB7, CBT, PDF), and keeps a local library.
EOF

out=build/${package}_${version}_amd64.deb
dpkg-deb --root-owner-group -Zxz --build "$stage" "$out" >/dev/null
echo "Built $out"
