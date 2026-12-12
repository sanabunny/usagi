#!/usr/bin/env bash
set -euo pipefail

# Mona Sans is GitHub's OFL UI font and isn't packaged for Fedora; pinned to v2.0.27.
base=https://raw.githubusercontent.com/github/mona-sans/0f7dc66ddd766605eb0e75c3f47bf9d1dd38ceca
dir=/usr/share/fonts/mona-sans

install -d "$dir"

curl -fLo "$dir/MonaSansVF.ttf" \
  "$base/fonts/variable/MonaSansVF%5Bwdth,opsz,wght%5D.ttf"
curl -fLo "$dir/MonaSansVF-Italic.ttf" \
  "$base/fonts/variable/MonaSansVF-Italic%5Bwdth,opsz,wght%5D.ttf"
curl -fLo "$dir/OFL.txt" \
  "$base/OFL.txt"

sha256sum -c <<EOF
9d96bf1303b964cc9101ea2419de780204cb6ace16375b017b66d1fe98a3a435  $dir/MonaSansVF.ttf
a22a930591bff52f624a86e24f3172c51bb4c4b7fd252b07d170cdb163c4dea8  $dir/MonaSansVF-Italic.ttf
9261dcb61fb5e3c587d50d7a9fdae12bc7422d8822d7ac06b8f34550479575de  $dir/OFL.txt
EOF

# The upstream build declares OS/2 weight 400, but the wght axis defaults to
# 200 (ExtraLight). Firefox interpolates from the declared weight, so it
# ignores the axis. Make the declared weight match the axis default.
python3 - "$dir/MonaSansVF.ttf" "$dir/MonaSansVF-Italic.ttf" <<'PY'
import struct, sys

for path in sys.argv[1:]:
    data = bytearray(open(path, "rb").read())
    num_tables = struct.unpack(">H", data[4:6])[0]
    for i in range(num_tables):
        record = 12 + i * 16
        if data[record:record + 4] == b"OS/2":
            table = struct.unpack(">I", data[record + 8:record + 12])[0]
            struct.pack_into(">H", data, table + 4, 200)  # usWeightClass
            open(path, "wb").write(data)
            break
    else:
        sys.exit(f"no OS/2 table in {path}")
PY

fc-cache -f "$dir"
