#!/bin/sh
# Packages the Linux release build (tool/build.sh linux) as an RPM (Fedora,
# openSUSE and the like):
#   build/comiccatcher2-<version>-1.x86_64.rpm
# Laid out as the .deb (tool/deb.sh): the app in /opt, a command in
# /usr/bin, the launcher entry and icon. Its system library dependencies
# are worked out by rpmbuild, by library name; the app's own libraries
# (beside it in /opt) are neither required nor offered. Needs rpmbuild
# (Debian and Ubuntu: the rpm package) and patchelf.
set -e
cd "$(dirname "$0")/.."
. tool/linux_package.sh

work=$(pwd)/build/rpm
stage=$work/stage
opt=/opt/$package
icon_dir=/usr/share/icons/hicolor/256x256/apps
rm -rf "$work"
mkdir -p "$stage$opt" "$stage/usr/bin" "$stage/usr/share/applications" "$stage$icon_dir"
cp -a "$bundle/." "$stage$opt/"
tidy_bundle "$stage$opt"
cp "$bundle_icon" "$stage$icon_dir/$app_id.png"
printf '#!/bin/sh\nexec %s/comiccatcher_flutter "$@"\n' "$opt" > "$stage/usr/bin/$package"
chmod 755 "$stage/usr/bin/$package"
write_desktop_entry "$package" "$app_id" "$stage/usr/share/applications/$app_id.desktop"
chmod -R u+rwX,go+rX,go-w "$stage"

# Kept out of the dependencies: the app's own libraries, by name, and
# Java's (libjvm.so: libdartjni.so, from the jni package, links it, but is
# only loaded on Android).
own=$(cd "$stage$opt/lib" && { ls *.so; echo libjvm.so; } | sed 's/\./\\./g' | paste -sd'|')

cat > "$work/$package.spec" <<END
Name: $package
Version: $version
Release: 1
Summary: OPDS comic reader and downloader
License: Apache-2.0
URL: https://github.com/comiccatcher/comiccatcher
# Already built and stripped (tool/linux_package.sh): packaged as is.
%global debug_package %{nil}
%global _build_id_links none
%global __os_install_post %{nil}
%global __provides_exclude_from ^$opt/
%global __requires_exclude ^($own)
%description
Browses OPDS 2.0 catalogs (Codex, Komga, Stump), downloads and reads
comics (CBZ, CBR, CB7, CBT, PDF), and keeps a local library.
%install
cp -a $stage/. %{buildroot}/
%files
$opt
/usr/bin/$package
/usr/share/applications/$app_id.desktop
$icon_dir/$app_id.png
END

rpmbuild -bb --quiet --define "_topdir $work/top" --define "_rpmdir $work/out" \
  --define "_build_name_fmt %%{NAME}-%%{VERSION}-%%{RELEASE}.%%{ARCH}.rpm" "$work/$package.spec"
out=build/$package-$version-1.x86_64.rpm
mv "$work/out/$package-$version-1.x86_64.rpm" "$out"
echo "Built $out"
