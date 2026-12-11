#!/bin/bash
# Reload the Broadcom wl driver after resume.
# BCM4331 (and other wl devices) fail every association after S3:
# wpa_supplicant logs "Association request to the driver failed" until the
# module is reloaded. Reload it, then restart wpa_supplicant so it re-grabs
# the recreated interface; NetworkManager then reconnects on its own.

[ "$1" = "post" ] || exit 0

logger -t wl-resume "resume: reloading wl"
/usr/sbin/modprobe -r wl 2>/dev/null
sleep 1
/usr/sbin/modprobe wl
sleep 1

# Some images run wpa_supplicant as a system service instead of letting
# NetworkManager spawn it; in that case it keeps a stale handle to the
# interface and must be restarted.
if systemctl -q is-active wpa_supplicant.service; then
    logger -t wl-resume "resume: restarting wpa_supplicant"
    systemctl restart wpa_supplicant.service
fi

logger -t wl-resume "resume: done"
