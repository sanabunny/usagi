#!/usr/bin/env bash
set -euo pipefail

# Some AppImages (like OpenCode) link against unversioned libz.so instead of libz.so.1.
# Symlink it directly rather than shipping zlib-ng-compat-devel.
if [[ ! -e /usr/lib64/libz.so.1 ]]; then
    echo "/usr/lib64/libz.so.1 not found" >&2
    exit 1
fi

if [[ ! -e /usr/lib64/libz.so ]]; then
    ln -s libz.so.1 /usr/lib64/libz.so
fi
