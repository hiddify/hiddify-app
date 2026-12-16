#!/usr/bin/env bash
# Rebuilds assets/fonts/Hiddify-{Regular,Medium,Bold}.ttf, the app's font (see build_app_font.py):
# downloads Shabnam v5.0.1 and Roboto v3.016 and merges them. Needs curl, unzip and uv
# (https://docs.astral.sh/uv/, which brings Python and fontTools), or python3 with fonttools.
#
#   tool/fonts/build_app_font.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/shabnam" "$work/roboto"
curl -fsSL -o "$work/shabnam.zip" https://github.com/rastikerdar/shabnam-font/releases/download/v5.0.1/shabnam-font-v5.0.1.zip
curl -fsSL -o "$work/roboto.zip" https://github.com/googlefonts/roboto-3-classic/releases/download/v3.016/Roboto_v3.016.zip
unzip -q "$work/shabnam.zip" -d "$work/shabnam"
unzip -q "$work/roboto.zip" -d "$work/roboto"
if command -v uv >/dev/null; then
  py=(uv run -q --no-project --with fonttools python3 -I)
else
  py=(python3 -I)
fi
"${py[@]}" tool/fonts/build_app_font.py "$work/shabnam" "$work/roboto" assets/fonts
