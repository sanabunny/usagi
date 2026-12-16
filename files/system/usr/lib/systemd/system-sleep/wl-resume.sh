#!/bin/bash
# Reload the Broadcom wl driver after resume: BCM4331 fails every association
# after S3 until the module is reloaded.

[ "$1" = "post" ] || exit 0
grep -q '^wl ' /proc/modules || exit 0

logger -t wl-resume "resume: reloading wl"
/usr/sbin/modprobe -r wl 2>/dev/null
sleep 1
/usr/sbin/modprobe wl
sleep 1

# Restart a system wpa_supplicant so it re-grabs the recreated interface.
if systemctl -q is-active wpa_supplicant.service; then
    logger -t wl-resume "resume: restarting wpa_supplicant"
    systemctl restart wpa_supplicant.service
fi

logger -t wl-resume "resume: done"
