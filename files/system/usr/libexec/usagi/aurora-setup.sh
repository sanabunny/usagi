#!/usr/bin/env bash
# Configure Aurora Flatpak GL, additive vendor firmware refresh, and dynamic
# M3 14.7 s2idle sleep fallback on ostree systems without manual steps.
set -euo pipefail

state_dir=/var/lib/usagi
install -d "$state_dir"

# A. Enable Aurora's Flatpak GL extension.
# aurora-flatpak-gl's RPM %posttrans runs during image build, so /var/lib/flatpak
# on ostree hosts never receives org.freedesktop.Platform.GL.aurora otherwise.
flatpak_gl_bin=/usr/libexec/aurora-flatpak-gl/aurora-flatpak-gl
flatpak_gl_repo=/usr/share/aurora-flatpak-gl/repo
flatpak_gl_state="$state_dir/aurora-flatpak-gl.sha256"

if [[ -x $flatpak_gl_bin && -d $flatpak_gl_repo ]]; then
    shopt -s nullglob
    commit_files=("$flatpak_gl_repo"/aurora-mesa-commit.*)
    shopt -u nullglob
    if (( ${#commit_files[@]} > 0 )); then
        gl_hash=$(sha256sum "${commit_files[@]}" | sha256sum | cut -d' ' -f1)
    else
        gl_hash=$(find "$flatpak_gl_repo/refs" -type f -print0 2>/dev/null | sort -z | xargs -0 -r sha256sum | sha256sum | cut -d' ' -f1)
    fi

    gl_installed=false
    if flatpak list --system --runtime --columns=application 2>/dev/null | grep -qxF org.freedesktop.Platform.GL.aurora; then
        gl_installed=true
    fi

    if [[ ! -f $flatpak_gl_state || $(< "$flatpak_gl_state") != "$gl_hash" || $gl_installed == false ]]; then
        if "$flatpak_gl_bin" enable; then
            printf '%s\n' "$gl_hash" > "$flatpak_gl_state"
        else
            echo "aurora-setup: warning: aurora-flatpak-gl enable failed" >&2
        fi
    fi
fi

# B. Refresh additive vendor firmware (e.g. display/dcfg.bin) from ESP archive.
fw_refresh_bin=/usr/bin/aurora-firmware-refresh
fw_state="$state_dir/aurora-vendor-fw.ver"

if [[ -x $fw_refresh_bin ]]; then
    fw_ver=$(rpm -q aurora-vendor-firmware 2>/dev/null || true)
    if [[ -n $fw_ver && ( ! -f $fw_state || $(< "$fw_state") != "$fw_ver" ) ]]; then
        if "$fw_refresh_bin"; then
            printf '%s\n' "$fw_ver" > "$fw_state"
        else
            echo "aurora-setup: warning: aurora-firmware-refresh failed" >&2
        fi
    fi
fi

# C. Dynamic s2idle fallback for M3 (t8122) on non-25G83/14.7 stubs.
# Deep sleep returns -EBUSY on 14.7 stubs. Must live in /etc (etc_t) because
# SELinux denies systemd-sleep read access to /run/systemd/sleep.conf.d.
compat_file=/proc/device-tree/compatible
profile_node=/proc/device-tree/soc/dcp@28ec00000/apple,j613-25g83-profile
sleep_conf=/etc/systemd/sleep.conf.d/99-usagi-s2idle.conf

if [[ -e $compat_file ]] && tr '\0' '\n' < "$compat_file" | grep -qxF 'apple,t8122' && [[ ! -e $profile_node ]]; then
    install -d /etc/systemd/sleep.conf.d
    cat <<'EOF' > "$sleep_conf"
[Sleep]
MemorySleepMode=s2idle
EOF
    if command -v restorecon >/dev/null 2>&1; then
        restorecon -R /etc/systemd/sleep.conf.d 2>/dev/null || true
    fi
elif [[ -f $sleep_conf ]]; then
    rm -f "$sleep_conf"
fi
