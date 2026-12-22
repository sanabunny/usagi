#!/usr/bin/env bash
# Keep aura, U-Boot, and Apple DTBs on the EFI partition in sync with the
# booted ostree image, without rewriting the ESP when nothing changed.
set -euo pipefail

state=/var/lib/usagi/aura.sha256

if [[ -e /etc/sysconfig/update-aura ]]; then
    # shellcheck source=/dev/null
    source /etc/sysconfig/update-aura
fi

if [[ -n ${AURA_UPDATE_DISABLED:-} ]]; then
    exit 0
fi

: "${AURA:=/usr/lib/aurora-boot/aura.bin}"
: "${U_BOOT:=/usr/lib/aurora-boot/u-boot-nodtb.bin}"
: "${DTBS:=/usr/lib/modules/$(uname -r)/dtb}"

if [[ -z ${CONFIG:-} ]]; then
    if [[ -e /etc/aura.conf ]]; then
        CONFIG=/etc/aura.conf
    else
        CONFIG=/etc/m1n1.conf
    fi
fi

target_name=boot.bin
if [[ -e /usr/share/aura/monitor-free ]] && [[ -e /proc/device-tree/compatible ]]; then
    while IFS= read -r compat; do
        case "$compat" in
            apple,t81[3-9a-f]?|apple,t8[2-9a-f]??|apple,t60[4-9a-f]?|apple,t6[1-9a-f]??)
                target_name=boot-ctxr.bin
                break
                ;;
        esac
    done < <(tr '\0' '\n' < /proc/device-tree/compatible)
fi

shopt -s nullglob
inputs=("$AURA" "$U_BOOT")
dtbs=()
if [[ -d $DTBS ]]; then
    dtbs=("$DTBS"/apple/t6*.dtb "$DTBS"/apple/t81*.dtb)
    if (( ${#dtbs[@]} == 0 )); then
        echo "no Apple DTBs found in $DTBS" >&2
        exit 1
    fi
    if [[ $target_name == boot-ctxr.bin ]]; then
        board=$(tr '\0' '\n' < /proc/device-tree/compatible | head -n1)
        matched_dtbs=()
        if [[ -n $board ]]; then
            for dtb in "${dtbs[@]}"; do
                dtb_compat=$(fdtget -t s "$dtb" / compatible 2>/dev/null || true)
                for c in $dtb_compat; do
                    if [[ $c == "$board" ]]; then
                        matched_dtbs+=("$dtb")
                        break
                    fi
                done
            done
        fi
        if (( ${#matched_dtbs[@]} == 0 )); then
            echo "no matching DTBs found for $board in $DTBS" >&2
            exit 1
        fi
        dtbs=("${matched_dtbs[@]}")
    fi
    inputs+=("${dtbs[@]}")
else
    echo "DTBs directory not found: $DTBS" >&2
    exit 1
fi

if [[ -e $CONFIG ]]; then
    inputs+=("$CONFIG")
fi

hash=$(sha256sum "${inputs[@]}" | sha256sum | cut -d' ' -f1)

if [[ -f $state ]] && [[ $(< "$state") == "$hash" ]]; then
    exit 0
fi

esp_node=/proc/device-tree/chosen/asahi,efi-system-partition
if [[ ! -e $esp_node ]]; then
    echo "missing $esp_node" >&2
    exit 1
fi

partuuid=$(tr -d '\0' < "$esp_node")
esp_dev=$(blkid -t "PARTUUID=$partuuid" -o device)
if [[ -z $esp_dev ]]; then
    echo "could not find ESP for PARTUUID=$partuuid" >&2
    exit 1
fi

esp_mnt=$(mktemp -d /run/usagi-esp.XXXXXX)
mounted=false
cleanup() {
    if $mounted; then
        umount "$esp_mnt"
    fi
    rmdir "$esp_mnt" 2>/dev/null || true
}
trap cleanup EXIT

mount "$esp_dev" "$esp_mnt"
mounted=true

target="$esp_mnt/m1n1/$target_name"
install -d "$(dirname "$target")"

tmp="$target.new"
cat "$AURA" "${dtbs[@]}" > "$tmp"
gzip -cn < "$U_BOOT" >> "$tmp"
if [[ -e $CONFIG ]]; then
    cat "$CONFIG" >> "$tmp"
fi

if [[ $target_name == boot-ctxr.bin ]]; then
    size=$(stat -c%s "$tmp")
    max_size=$((16 * 1024 * 1024))
    if (( size > max_size )); then
        rm -f "$tmp"
        echo "CTXR Stage 2 size ($size bytes) exceeds 16 MiB limit; keeping existing $target" >&2
        exit 1
    fi
fi

if [[ -e $target ]]; then
    mv -f "$target" "$target.old"
fi
mv -f "$tmp" "$target"
sync

install -d "$(dirname "$state")"
printf '%s\n' "$hash" > "$state"
