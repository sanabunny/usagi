#!/usr/bin/env bash
set -oue pipefail

shopt -s nullglob
for css in /usr/share/themes/io.elementary.stylesheet.*/gtk-{3,4}.0/gtk{,-dark}.css; do
    sed -i 's|^@define-color theme_selected_bg_color @selected_bg_color;|@define-color theme_selected_bg_color @accent_color;|' "$css"
done
