#!/usr/bin/env bash
# Keep m1n1, U-Boot, and Apple DTBs on the EFI partition in sync with the
# booted ostree image, without rewriting the ESP when nothing changed.
set -euo pipefail

state=/var/lib/usagi/m1n1.sha256

if [[ -e /etc/sysconfig/update-m1n1 ]]; then
    # shellcheck source=/dev/null
    source /etc/sysconfig/update-m1n1
fi

if [[ -n ${M1N1_UPDATE_DISABLED:-} ]]; then
    exit 0
fi

: "${SOURCE:=/usr/lib/asahi-boot/}"
: "${M1N1:=$SOURCE/m1n1.bin}"
: "${U_BOOT:=$SOURCE/u-boot-nodtb.bin}"
: "${CONFIG:=/etc/m1n1.conf}"

shopt -s nullglob
inputs=("$M1N1" "$U_BOOT")
if [[ -d ${DTBS:-} ]]; then
    dtbs=("$DTBS"/apple/t6*.dtb "$DTBS"/apple/t81*.dtb)
    if (( ${#dtbs[@]} == 0 )); then
        echo "no Apple DTBs found in $DTBS" >&2
        exit 1
    fi
    inputs+=("${dtbs[@]}")
elif [[ -n ${DTBS:-} ]]; then
    # shellcheck disable=SC2206
    inputs+=($DTBS)
fi

if [[ -e $CONFIG ]]; then
    inputs+=("$CONFIG")
fi

hash=$(sha256sum "${inputs[@]}" | sha256sum | cut -d' ' -f1)

if [[ -f $state ]] && [[ $(< "$state") == "$hash" ]]; then
    exit 0
fi

/usr/bin/update-m1n1

install -d "$(dirname "$state")"
printf '%s\n' "$hash" > "$state"
