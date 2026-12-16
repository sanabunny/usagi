#!/usr/bin/env bash
set -euo pipefail

# On ostree/bootc images /boot/dtb doesn't exist; DTBs live under /usr/lib/modules.
# Fails loudly if upstream changes the line so the build notices.
cfg=/etc/sysconfig/update-m1n1
target='DTBS="/usr/lib/modules/$(uname -r)/dtb"'

if grep -qxF 'DTBS="/boot/dtb"' "$cfg"; then
    sed -i "s|^DTBS=\"/boot/dtb\"$|$target|" "$cfg"
elif ! grep -qxF "$target" "$cfg"; then
    echo "update-m1n1 patch no longer applies: $cfg" >&2
    exit 1
fi
