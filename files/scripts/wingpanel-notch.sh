#!/usr/bin/env bash
set -euo pipefail

# wingpanel with the clock on the left, a panel that's at least as tall as the
# notch, and no applications button; elementary-dock with an applications
# button that toggles wingpanel's launcher. Built from garaevdi's specs so his
# Mutter 51 patch stays in. Fails loudly if our patches stop applying.
rpms=https://github.com/garaevdi/pantheon-rpms
rev=8d249f5c59e3d0745d61ccffd3273b456dd085b7
wingpanel_patches=/usr/share/usagi/patches/wingpanel
dock_patches=/usr/share/usagi/patches/dock
datetime_patches=/usr/share/usagi/patches/wingpanel-indicator-datetime
sound_patches=/usr/share/usagi/patches/wingpanel-indicator-sound
keyboard_patches=/usr/share/usagi/patches/switchboard-plug-keyboard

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

cp "$wingpanel_patches"/*.patch "$top/SOURCES/"
cp "$work/rpms/wingpanel/wingpanel.spec" "$top/SPECS/"
spec=$top/SPECS/wingpanel.spec

# add our patches and make the release win over the copr build
sed -i '/^%description$/i Patch0:         0001-move-the-clock-to-the-left.patch\nPatch1:         0002-keep-the-panel-as-tall-as-the-notch.patch\nPatch2:         0003-hide-the-panel-app-launcher.patch\nPatch3:         0004-add-spacing-before-battery-percentage.patch' "$spec"
sed -i 's/^Release:.*/Release:        99.usagi%{?dist}/' "$spec"
grep -q '^Patch3:' "$spec"

dnf -y builddep "$spec"
spectool -g -C "$top/SOURCES" "$spec"
rpmbuild -bb --define "_topdir $top" "$spec"

# elementary-dock links against wingpanel-9 to host the applications popover;
# wingpanel-devel is stripped again by the cleanup step below.
rpm -Uvh --replacepkgs --nosignature \
    "$top"/RPMS/*/wingpanel-[0-9]*.rpm \
    "$top"/RPMS/*/wingpanel-devel-[0-9]*.rpm

cp "$work/rpms/elementary-dock/elementary-dock.spec" "$top/SPECS/"
cp "$dock_patches"/*.patch "$top/SOURCES/"
dock_spec=$top/SPECS/elementary-dock.spec

sed -i '/^%description$/i Patch0:         0001-add-applications-launcher-to-dock.patch' "$dock_spec"
sed -i 's/^Release:.*/Release:        99.usagi%{?dist}/' "$dock_spec"
grep -q '^Patch0:' "$dock_spec"

dnf -y builddep "$dock_spec"
spectool -g -C "$top/SOURCES" "$dock_spec"
rpmbuild -bb --define "_topdir $top" "$dock_spec"

rpm -Uvh --replacepkgs --nosignature \
    "$top"/RPMS/*/elementary-dock-[0-9]*.rpm

cp "$work/rpms/wingpanel-indicator-datetime/wingpanel-indicator-datetime.spec" "$top/SPECS/"
cp "$datetime_patches"/*.patch "$top/SOURCES/"
dt_spec=$top/SPECS/wingpanel-indicator-datetime.spec

sed -i '/^%description$/i Patch0:         0001-strip-day-padding-in-panel-date.patch' "$dt_spec"
sed -i 's/^Release:.*/Release:        99.usagi%{?dist}/' "$dt_spec"
grep -q '^Patch0:' "$dt_spec"

dnf -y builddep "$dt_spec"
spectool -g -C "$top/SOURCES" "$dt_spec"
rpmbuild -bb --define "_topdir $top" "$dt_spec"

rpm -Uvh --replacepkgs --nosignature \
    "$top"/RPMS/*/wingpanel-indicator-datetime-[0-9]*.rpm

cp "$work/rpms/wingpanel-indicator-sound/wingpanel-indicator-sound.spec" "$top/SPECS/"
cp "$sound_patches"/*.patch "$top/SOURCES/"
snd_spec=$top/SPECS/wingpanel-indicator-sound.spec

sed -i '/^%description$/i Patch0:         0001-unmute-on-volume-up.patch' "$snd_spec"
sed -i 's/^Release:.*/Release:        99.usagi%{?dist}/' "$snd_spec"
grep -q '^Patch0:' "$snd_spec"

dnf -y builddep "$snd_spec"
spectool -g -C "$top/SOURCES" "$snd_spec"
rpmbuild -bb --define "_topdir $top" "$snd_spec"

rpm -Uvh --replacepkgs --nosignature \
    "$top"/RPMS/*/wingpanel-indicator-sound-[0-9]*.rpm

cp "$work/rpms/switchboard-plug-keyboard/switchboard-plug-keyboard.spec" "$top/SPECS/"
cp "$keyboard_patches"/*.patch "$top/SOURCES/"
kb_spec=$top/SPECS/switchboard-plug-keyboard.spec

sed -i '/^%description$/i Patch0:         0001-simplify-add-engine-dialog.patch' "$kb_spec"
sed -i 's/^Release:.*/Release:        99.usagi%{?dist}/' "$kb_spec"
grep -q '^Patch0:' "$kb_spec"

dnf -y builddep "$kb_spec"
spectool -g -C "$top/SOURCES" "$kb_spec"
rpmbuild -bb --define "_topdir $top" "$kb_spec"

rpm -Uvh --replacepkgs --nosignature \
    "$top"/RPMS/*/switchboard-plug-keyboard-[0-9]*.rpm

# the build tools and -devel packages aren't needed in the image. Only remove
# what this script added, and only things that are clearly for building, so
# runtime dependencies are left alone.
dnf -y copr remove garaevdi/pantheon-rpm
rpm -qa --qf '%{NAME}\n' | sort -u | comm -13 "$before" - \
    | { grep -xE -e '.*-devel' \
        -e 'rpm-build|rpmdevtools|dnf-plugins-core|git-core|meson|vala|gcc|gcc-c\+\+|desktop-file-utils|libappstream-glib|gettext' || true; } \
    | xargs -r dnf -y remove
rm -f "$before"
dnf clean all
rpm -q wingpanel elementary-dock wingpanel-indicator-datetime wingpanel-indicator-sound switchboard-plug-keyboard
rm -rf "$wingpanel_patches" "$dock_patches" "$datetime_patches" "$sound_patches" "$keyboard_patches"
