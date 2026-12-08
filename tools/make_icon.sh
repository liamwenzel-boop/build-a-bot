#!/bin/sh
set -e
cd "$(dirname "$0")/.."
out=BuildABot/Assets.xcassets/AppIcon.appiconset/icon-1024.png
tmp="${TMPDIR:-/tmp}/bab-icon"
swift tools/make_icon.swift "$tmp.png"
sips -s format jpeg -s formatOptions 100 "$tmp.png" --out "$tmp.jpg" >/dev/null
sips -s format png "$tmp.jpg" --out "$out" >/dev/null
sips -g hasAlpha "$out" | tail -1
