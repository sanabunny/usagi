#!/usr/bin/env bash
set -euo pipefail

install -d /usr/share/fonts/fluent-emoji

curl -fLo /usr/share/fonts/fluent-emoji/FluentEmojiColor.ttf \
  https://raw.githubusercontent.com/tetunori/fluent-emoji-webfont/b7fc5ad4ceb3c7d665087040073d4b64490af96f/dist/FluentEmojiColor.ttf

fc-cache -f /usr/share/fonts/fluent-emoji
