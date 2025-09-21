Place the logo image you attached to this chat here and name it `icon_source.png`.

Path: `assets/icon_source.png`

The repository includes a script to generate all required icon pngs from this source:

  ./scripts/generate_app_icons.sh assets/icon_source.png

Notes:
- The script uses macOS `sips` if available, otherwise ImageMagick's `convert`.
- The script will overwrite existing files named `app_icon_*.png` in `macos/Runner/Assets.xcassets/AppIcon.appiconset` and `Icon-*.png` in `web/icons`.
- After generating, visually verify the icons before committing them to the repo.
