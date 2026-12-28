#!/usr/bin/env bash
set -euo pipefail

# wingpanel with the clock on the left and a panel that's at least as tall as
# the notch. Built from garaevdi's spec so his Mutter 51 patch stays in.
# Fails loudly if our patches stop applying so the build notices.
rpms=https://github.com/garaevdi/pantheon-rpms
rev=4c74cb193c4c1c34779078d0c53fe412723af93e
patches=/usr/share/usagi/patches/wingpanel

# remember what's installed so the build tools can be removed again
before=$(mktemp)
rpm -qa --qf '%{NAME}\n' | sort -u > "$before"

dnf -y install rpm-build rpmdevtools dnf-plugins-core git-core
# the dnf module cleans up its repos, we need the pantheon build deps again
dnf -y copr enable garaevdi/pantheon-rpm

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git clone -q "$rpms" "$work/rpms"
git -C "$work/rpms" checkout -q "$rev"

top=$work/rpmbuild
mkdir -p "$top"/{SOURCES,SPECS}
cp "$work"/rpms/wingpanel/*.patch "$patches"/*.patch "$top/SOURCES/"
cp "$work/rpms/wingpanel/wingpanel.spec" "$top/SPECS/"
spec=$top/SPECS/wingpanel.spec

# add our patches after his and make the release win over the copr build
sed -i '/^Patch0:/a Patch1:         0001-move-the-clock-to-the-left.patch\nPatch2:         0002-keep-the-panel-as-tall-as-the-notch.patch' "$spec"
sed -i 's/^Release:.*/Release:        99.usagi%{?dist}/' "$spec"
grep -q '^Patch2:' "$spec"

dnf -y builddep "$spec"
spectool -g -C "$top/SOURCES" "$spec"
rpmbuild -bb --define "_topdir $top" "$spec"

dnf -y install "$top"/RPMS/*/wingpanel-[0-9]*.rpm

# the build tools and -devel packages aren't needed in the image. Only remove
# what this script added, and only things that are clearly for building, so
# runtime dependencies are left alone.
dnf -y copr remove garaevdi/pantheon-rpm
rpm -qa --qf '%{NAME}\n' | sort -u | comm -13 "$before" - \
    | grep -xE -e '.*-devel' \
        -e 'rpm-build|rpmdevtools|dnf-plugins-core|git-core|meson|vala|gcc|gcc-c\+\+|desktop-file-utils|libappstream-glib|gettext' \
    | xargs -r dnf -y remove
rm -f "$before"
dnf clean all
rpm -q wingpanel
rm -rf "$patches"
