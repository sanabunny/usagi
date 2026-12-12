#!/usr/bin/env bash
set -euo pipefail

install -d /usr/share/fonts/fluent-emoji

curl -fLo /usr/share/fonts/fluent-emoji/FluentEmojiColor.ttf \
  https://raw.githubusercontent.com/tetunori/fluent-emoji-webfont/b7fc5ad4ceb3c7d665087040073d4b64490af96f/dist/FluentEmojiColor.ttf

echo "6292f3ff969d800d55486e01b293248ccd9ee71a17e4f9770b4abea13d9cad25  /usr/share/fonts/fluent-emoji/FluentEmojiColor.ttf" \
  | sha256sum -c -

fc-cache -f /usr/share/fonts/fluent-emoji
