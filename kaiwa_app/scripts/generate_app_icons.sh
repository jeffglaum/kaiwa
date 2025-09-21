#!/usr/bin/env bash
set -euo pipefail

# generate_app_icons.sh
# Usage: ./scripts/generate_app_icons.sh [path/to/source.png]
# If no argument provided, defaults to assets/icon_source.png

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$APP_DIR/assets/icon_source.png}"

if [ ! -f "$SRC" ]; then
  echo "Source image not found: $SRC"
  echo "Place your source logo at: $APP_DIR/assets/icon_source.png or pass its path as the first argument."
  exit 1
fi

# Prefer sips (macOS). If not available, try ImageMagick's convert.
if command -v sips >/dev/null 2>&1; then
  TOOL=sips
elif command -v convert >/dev/null 2>&1; then
  TOOL=convert
else
  echo "Error: neither 'sips' nor ImageMagick 'convert' found."
  echo "Install ImageMagick (brew install imagemagick) or run on macOS where sips is available." 
  exit 1
fi

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# Create a centered square from the source
if [ "$TOOL" = "sips" ]; then
  W=$(sips -g pixelWidth "$SRC" | awk '/pixelWidth/ {print $2}')
  H=$(sips -g pixelHeight "$SRC" | awk '/pixelHeight/ {print $2}')
  SIZE=$(( W < H ? W : H ))
  echo "Cropping to ${SIZE}x${SIZE} (center)"
  sips -c "$SIZE" "$SIZE" "$SRC" --out "$TMP_DIR/square.png"
else
  # ImageMagick: crop a centered square
  W=$(identify -format "%w" "$SRC")
  H=$(identify -format "%h" "$SRC")
  SIZE=$(( W < H ? W : H ))
  echo "Cropping to ${SIZE}x${SIZE} (center) using convert"
  convert "$SRC" -gravity center -crop ${SIZE}x${SIZE}+0+0 +repage "$TMP_DIR/square.png"
fi

# macOS app icon sizes (the repo already expects filenames like app_icon_16.png etc.)
MAC_OUT_DIR="$APP_DIR/macos/Runner/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$MAC_OUT_DIR"
mac_sizes=(16 32 64 128 256 512 1024)
for s in "${mac_sizes[@]}"; do
  out="$MAC_OUT_DIR/app_icon_${s}.png"
  echo "Generating mac icon: $out (${s}x${s})"
  if [ "$TOOL" = "sips" ]; then
    sips -z $s $s "$TMP_DIR/square.png" --out "$out" >/dev/null
  else
    convert "$TMP_DIR/square.png" -resize ${s}x${s} "$out"
  fi
done

# Web icons
WEB_OUT_DIR="$APP_DIR/web/icons"
mkdir -p "$WEB_OUT_DIR"
echo "Generating web icons"
web_sizes=(192 512)
for s in "${web_sizes[@]}"; do
  out="$WEB_OUT_DIR/Icon-${s}.png"
  mask_out="$WEB_OUT_DIR/Icon-maskable-${s}.png"
  echo "  $out"
  if [ "$TOOL" = "sips" ]; then
    sips -z $s $s "$TMP_DIR/square.png" --out "$out" >/dev/null
    sips -z $s $s "$TMP_DIR/square.png" --out "$mask_out" >/dev/null
  else
    convert "$TMP_DIR/square.png" -resize ${s}x${s} "$out"
    convert "$TMP_DIR/square.png" -resize ${s}x${s} "$mask_out"
  fi
done

# Also update any other Icon- or app_icon- files that follow a naming convention in repo root paths.
# If you have additional sizes you want to generate (e.g. Android mipmap sets), extend the arrays above.

echo "Finished generating icons."

cat <<EOF
Next steps:
 - Open the generated images and verify they look correct.
 - If satisfied, add/commit them: (from repo root)
     cd $APP_DIR
     git add web/icons Icon-*.png macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_*.png
     git commit -m "Generate app icons from source logo"
 - If you want the script executable: chmod +x $APP_DIR/scripts/generate_app_icons.sh
EOF
