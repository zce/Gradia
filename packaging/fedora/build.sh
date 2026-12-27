#!/usr/bin/env bash
# Runs inside the disposable Fedora 45 container.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)
cd "$root"
fedora=packaging/fedora

: "${GRADIA_VERSION:?GRADIA_VERSION is required}"
[[ $GRADIA_VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+-zce\.[0-9]+$ ]] || {
  echo "GRADIA_VERSION must look like 1.14.0-zce.1." >&2
  exit 2
}

meson_base=$(sed -nE "s/^[[:space:]]*version: '([^']+)',?[[:space:]]*$/\1/p" meson.build | head -n 1)
if [[ -z $meson_base || $GRADIA_VERSION != "$meson_base"-zce.* ]]; then
  echo "GRADIA_VERSION must derive from the meson.build version (${meson_base:-unknown})." >&2
  exit 2
fi

dnf -qy --disablerepo=fedora-cisco-openh264 --setopt=install_weak_deps=False \
  --setopt=timeout=30 --setopt=retries=2 install \
  meson ninja-build gcc vala gettext python3 blueprint-compiler \
  glib2-devel gtk4-devel libadwaita-devel gtksourceview5-devel libsoup3-devel \
  json-glib-devel libgee-devel libportal-devel libportal-gtk4-devel \
  pango-devel cairo-devel glycin-devel glycin-gtk4-devel libepoxy-devel \
  mesa-libgbm-devel vulkan-loader-devel systemd-devel \
  desktop-file-utils rpm-build

# Embed the personal version in the About dialog while keeping RELEASE_VER (the meson
# project version) at upstream's base so the upload provider feed URL stays valid.
python3 - "$GRADIA_VERSION" meson.build <<'PY'
import sys

version, path = sys.argv[1], sys.argv[2]
text = open(path, encoding='utf-8').read()
old = "conf.set('VERSION', meson.project_version() + VERSION_SUFFIX)"
new = f"conf.set('VERSION', '{version}')"
if text.count(old) != 1:
    raise SystemExit("Could not find the VERSION configuration line in meson.build")
open(path, 'w', encoding='utf-8').write(text.replace(old, new))
PY

work=$(mktemp -d)
build=$work/build
stage=$work/stage
DESTDIR="$stage" meson setup "$build" --prefix=/usr --libdir=lib64 --buildtype=release
grep -F "public const string VERSION = \"$GRADIA_VERSION\";" "$build/src/config.vala" >/dev/null
meson compile -C "$build"
DESTDIR="$stage" meson install -C "$build" --no-rebuild

pkg_version=${GRADIA_VERSION/-/\~}
pkg_version=${pkg_version//-/.}
rpmbuild -bb --define "_topdir $work/rpm" --define "desktop_src $PWD" \
  --define "stage_dir $stage" --define "gradia_version $pkg_version" \
  --define 'debug_package %{nil}' "$fedora/gradia.spec"

machine=$(uname -m)
shopt -s nullglob
packages=("$work/rpm/RPMS/$machine/"*.rpm)
[[ ${#packages[@]} == 1 ]] || { echo "Expected exactly one RPM, found ${#packages[@]}." >&2; exit 1; }
package=${packages[0]}
rpm -qp --list "$package" | grep -Fx /usr/bin/gradia >/dev/null
rpm -qp --list "$package" | grep -Fx /usr/bin/gradia-daemon >/dev/null
# This local package has no signing key; still verify its header and payload digests.
rpmkeys --define '_pkgverify_level digest' --checksig "$package"

if [[ -n ${GRADIA_FEDORA_OUT:-} ]]; then
  mkdir -p "$GRADIA_FEDORA_OUT"
  rpm_name="gradia-$GRADIA_VERSION-1.$machine.rpm"
  cp "$package" "$GRADIA_FEDORA_OUT/$rpm_name"
  {
    echo "version=$GRADIA_VERSION"
    echo "rpm_version=$pkg_version"
    echo "base_version=$meson_base"
    echo "rpm=$rpm_name"
  } > "$GRADIA_FEDORA_OUT/build-info.env"
  echo "Built $rpm_name"
fi