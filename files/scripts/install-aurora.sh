#!/usr/bin/env bash
# Swap the Fedora Asahi Remix hardware stack for Aurora Silicon's Fedora 45
# stack before common.yml installs Pantheon and rebuilds the initramfs.
set -euo pipefail

# 1. Bootstrap Aurora's signing key and repository definition.
install -d /etc/pki/rpm-gpg /etc/yum.repos.d
curl -fsSL https://raw.githubusercontent.com/aurora-silicon/fedora-aurora/main/keys/RPM-GPG-KEY-aurora \
    -o /etc/pki/rpm-gpg/RPM-GPG-KEY-aurora
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-aurora

cat <<'EOF' > /etc/yum.repos.d/aurora.repo
[aurora]
name=Aurora Silicon for Fedora
baseurl=https://aurorasilicon.org/fedora-aurora/$releasever/testing/aarch64
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-aurora
priority=1
skip_if_unavailable=False
EOF

# 2. Install aurora-repos for official repo, dnf5 vendor policies, and fork overrides.
dnf5 install -y aurora-repos

# 3. Install Aurora's Apple Silicon hardware stack.
# Uses aurora-platform-core instead of aurora-platform to avoid pulling in
# aurora-release and aurora-logos (usagi sets its own os-release and logos).
dnf5 install -y --allowerasing \
    aurora-platform-core \
    kernel-aurora \
    kernel-aurora-modules-extra \
    aurora-userpages \
    aura \
    uboot-aurora \
    update-aura \
    aurora-vendor-firmware \
    aurora-firmware \
    avd-fw \
    libva-v4l2-request-avd \
    mesa-aurora-dri-drivers \
    mesa-aurora-vulkan-drivers \
    mesa-aurora-va-drivers \
    aurora-flatpak-gl \
    alsa-ucm-conf-aurora \
    aurora-audio \
    speakerguardd-v2 \
    aurora-bless \
    aurora-sep \
    aurora-kbd-light \
    upower \
    fprintd-pam \
    tiny-dfr \
    dtc

# 4. Remove any remaining Asahi-only packages that were not replaced.
asahi_pkgs=(
    kernel-16k
    kernel-16k-core
    kernel-16k-modules
    kernel-16k-modules-core
    kernel-16k-modules-extra
    m1n1
    uboot-images-armv8
    update-m1n1
    asahi-scripts
    asahi-audio
    alsa-ucm-asahi
    speakersafetyd
    asahi-repos
    fedora-asahi-remix-scripts
    dracut-asahi
    asahi-fwupdate
    asahi-platform-metapackage-mesa
    python3-asahi_firmware
)
to_remove=()
for pkg in "${asahi_pkgs[@]}"; do
    if rpm -q "$pkg" &>/dev/null; then
        to_remove+=("$pkg")
    fi
done
if (( ${#to_remove[@]} > 0 )); then
    dnf5 remove -y --noautoremove "${to_remove[@]}"
fi

# 5. Sync forked packages (upower, pipewire, libfprint, bluez, NetworkManager, etc.).
dnf5 distro-sync -y --allowerasing

# 6. Keep only the kernel-aurora modules directory so initramfs picks a single
# kernel. Aurora's kernels don't use the RPM version-release as uname -r, so
# take the directory from the package's own file list.
aurora_moddir=$(rpm -ql kernel-aurora-core | sed -n 's|^/usr/lib/modules/\([^/]*\)/vmlinuz$|\1|p' | head -n1)
if [[ -z $aurora_moddir ]]; then
    echo "kernel-aurora-core has no modules directory" >&2
    exit 1
fi
for moddir in /usr/lib/modules/*; do
    [[ -d "$moddir" ]] || continue
    if [[ $(basename "$moddir") != "$aurora_moddir" ]]; then
        rm -rf "$moddir"
    fi
done

# 6b. Patch M3 14.7 DTBs so dcpext_dart/dispext0_dart use the 1-TiB IOVA
# range (matching t8122-j613-dcp-25g83.dtsi); without this, 31930c000.iommu
# fails with -ERANGE on 14.7 stubs and blocks apple-drm from binding.
shopt -s nullglob
for dtb in "/usr/lib/modules/$aurora_moddir"/dtb/apple/t8122-*.dtb; do
    [[ -f "$dtb" ]] || continue
    if [[ $(fdtget -tx "$dtb" /soc/iommu@31930c000 apple,dma-range 2>/dev/null || true) == "8 0 7 ffff0000" ]]; then
        fdtput -t x "$dtb" /soc/iommu@31930c000 apple,dma-range 0x100 0x0 0x10 0x0
        fdtput -t x "$dtb" /soc/iommu@319304000 apple,dma-range 0x100 0x0 0x10 0x0
    fi
done
shopt -u nullglob

# 7. Disable Aurora's BLS-based Stage 2 services; usagi-update-aura.service handles ostree.
systemctl disable \
    aurora-stage2-commit.service \
    aurora-stage2-guard.timer \
    aurora-kernel-install-repair.service 2>/dev/null || true

dnf5 clean all
