#!/usr/bin/env bash
# Automatically provision speakerguardd v2 speaker protection when online.
# Retries on offline boots, and records the attempted kernel+speakerguardd
# version once online so a failing self-check is not retried every boot.
set -euo pipefail

if [[ -e /etc/speakerguardd/speakerguardd.conf ]]; then
    exit 0
fi

speaker_bin=/usr/bin/aurora-speaker-upgrade
if [[ ! -x $speaker_bin ]]; then
    exit 0
fi

state_dir=/var/lib/usagi
state="$state_dir/aurora-speakers.ver"

ver=$(rpm -q kernel-aurora-core speakerguardd-v2 2>/dev/null | tr '\n' ' ')
if [[ -z $ver ]]; then
    exit 0
fi

if [[ -f $state && $(< "$state") == "$ver" ]]; then
    exit 0
fi

# Skip without recording state when offline so the next online boot retries.
if ! getent ahosts updates.cdn-apple.com >/dev/null 2>&1; then
    exit 0
fi

install -d "$state_dir"
if ! "$speaker_bin" run; then
    echo "aurora-speakers: warning: aurora-speaker-upgrade run did not enable speakerguardd-v2" >&2
fi
printf '%s\n' "$ver" > "$state"
