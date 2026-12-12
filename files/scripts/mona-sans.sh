#!/usr/bin/env bash
set -euo pipefail

# Mona Sans is GitHub's UI font (SIL Open Font License). Websites such as
# GitHub ask for it by name, so install it instead of forcing a substitute.
# Pinned to the v2.0.27 release commit.
base=https://raw.githubusercontent.com/github/mona-sans/0f7dc66ddd766605eb0e75c3f47bf9d1dd38ceca

install -d /usr/share/fonts/mona-sans

curl -fLo /usr/share/fonts/mona-sans/MonaSansVF.ttf \
  "$base/fonts/variable/MonaSansVF%5Bwdth,opsz,wght%5D.ttf"
curl -fLo /usr/share/fonts/mona-sans/MonaSansVF-Italic.ttf \
  "$base/fonts/variable/MonaSansVF-Italic%5Bwdth,opsz,wght%5D.ttf"
curl -fLo /usr/share/fonts/mona-sans/OFL.txt \
  "$base/OFL.txt"

fc-cache -f /usr/share/fonts/mona-sans
