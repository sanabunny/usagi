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

# ostree sets /usr mtimes to epoch 0, which makes GNU gzip exit 2 with a
# timestamp warning. Pipe u-boot through cat so gzip reads a stream instead.
bin=/usr/bin/update-m1n1
old='gzip -c "$U_BOOT" >>"${TARGET}.new"'
new='cat "$U_BOOT" | gzip -cn >>"${TARGET}.new"'

if grep -qxF "$old" "$bin"; then
    sed -i 's#^gzip -c "\$U_BOOT" >>"\${TARGET}\.new"$#cat "$U_BOOT" | gzip -cn >>"${TARGET}.new"#' "$bin"
elif ! grep -qxF "$new" "$bin"; then
    echo "update-m1n1 gzip patch no longer applies: $bin" >&2
    exit 1
fi
