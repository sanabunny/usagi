#!/usr/bin/env bash
# On MacBooks, make Command act as Ctrl by default (Control becomes Super).
# Written as a dconf system default, so user changes still win and
# "Restore Default Settings" brings the swap back.
set -euo pipefail

dir=/etc/dconf/db/local.d
file=$dir/50-usagi-macbook-keys

product=$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)
vendor=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || true)
dt_model=$(tr -d '\0' < /proc/device-tree/model 2>/dev/null || true)

case "$product:$vendor:$dt_model" in
    MacBook*:*Apple*:* | *:*:Apple\ MacBook*) ;;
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
