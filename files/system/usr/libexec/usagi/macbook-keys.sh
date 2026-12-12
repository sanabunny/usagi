#!/usr/bin/env bash
# On Apple MacBooks, make the key labelled "command" act as Ctrl by default,
# so Cmd+C/Cmd+V copy and paste like people expect. The key labelled
# "control" becomes Super.
#
# This writes a *system default* into the dconf "local" database, not a
# per-user setting. Users can still change it in Settings, and "Restore
# Default Settings" brings back the swap on a MacBook.
set -euo pipefail

dir=/etc/dconf/db/local.d
file=$dir/50-usagi-macbook-keys

product=$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)
vendor=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || true)

case "$product:$vendor" in
    MacBook*:*Apple*) ;;
    *)
        # not a MacBook (or it was moved to different hardware): no default
        if [[ -e $file ]]; then
            rm -f "$file"
            dconf update
        fi
        exit 0
        ;;
esac

install -d "$dir"
cat > "$file" <<'EOF'
[org/gnome/desktop/input-sources]
xkb-options=['grp:alt_shift_toggle', 'ctrl:swap_lwin_lctl', 'ctrl:swap_rwin_rctl']
EOF
dconf update
