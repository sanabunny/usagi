#!/usr/bin/env bash
set -oue pipefail

# Backport elementary/stylesheet#1358: use the accent color for selections.
# Fails loudly when upstream changes the line, so the build notices.
shopt -s nullglob
for css in /usr/share/themes/io.elementary.stylesheet.*/gtk-{3,4}.0/gtk{,-dark}.css; do
    if grep -q '^@define-color theme_selected_bg_color @selected_bg_color;' "$css"; then
        sed -i 's|^@define-color theme_selected_bg_color @selected_bg_color;|@define-color theme_selected_bg_color @accent_color;|' "$css"
    elif ! grep -q '^@define-color theme_selected_bg_color @accent_color;' "$css"; then
        echo "theme patch no longer applies: $css" >&2
        exit 1
    fi
done
