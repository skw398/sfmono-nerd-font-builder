#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FONT_PATCHER_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FontPatcher.zip"
FONT_PATCHER_DIR="$SCRIPT_DIR/vendor/FontPatcher"
FONT_PATCHER_ZIP="$SCRIPT_DIR/vendor/FontPatcher.zip"
PATCHER="$FONT_PATCHER_DIR/font-patcher"
OUTPUT_DIR="$SCRIPT_DIR/dist"

collect_fonts_from_path() {
  local path="$1"

  if [[ -d "$path" ]]; then
    while IFS= read -r -d '' font; do
      fonts+=("$font")
    done < <(find "$path" -type f \( -iname 'SF-Mono*.otf' -o -iname 'SF-Mono*.ttf' -o -iname 'SFNSMono*.ttf' \) -print0 | sort -z)
  else
    case "$path" in
      *.otf|*.OTF|*.ttf|*.TTF)
        fonts+=("$path")
        ;;
      *)
        echo "Error: source file must be .otf or .ttf: $path" >&2
        exit 1
        ;;
    esac
  fi
}

detect_sf_mono_fonts() {
  local source="/System/Applications/Utilities/Terminal.app/Contents/Resources/Fonts"

  if [[ ! -d "$source" ]]; then
    echo "Error: default SF Mono source does not exist: $source" >&2
    exit 1
  fi

  echo "Using SF Mono source: $source"
  collect_fonts_from_path "$source"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if ! command -v fontforge >/dev/null 2>&1; then
  echo "Error: fontforge is not installed or not in PATH." >&2
  echo "Install it with: brew install fontforge" >&2
  exit 127
fi

if [[ ! -f "$PATCHER" ]]; then
  if ! command -v curl >/dev/null 2>&1; then
    echo "Error: curl is required to download Nerd Fonts FontPatcher.zip." >&2
    exit 127
  fi

  if ! command -v unzip >/dev/null 2>&1; then
    echo "Error: unzip is required to extract Nerd Fonts FontPatcher.zip." >&2
    exit 127
  fi

  mkdir -p "$FONT_PATCHER_DIR"
  echo "Downloading Nerd Fonts FontPatcher.zip"
  curl -fL "$FONT_PATCHER_URL" -o "$FONT_PATCHER_ZIP"
  echo "Extracting Nerd Fonts FontPatcher into: $FONT_PATCHER_DIR"
  unzip -q "$FONT_PATCHER_ZIP" -d "$FONT_PATCHER_DIR"
fi

if [[ ! -f "$PATCHER" ]]; then
  echo "Error: font-patcher was not found: $PATCHER" >&2
  exit 1
fi

mkdir -p "$OUTPUT_DIR"

fonts=()
detect_sf_mono_fonts

if [[ ${#fonts[@]} -eq 0 ]]; then
  echo "Error: no SF Mono .otf or .ttf files found in the default Terminal.app font directory." >&2
  exit 1
fi

echo "Patching ${#fonts[@]} font(s) into: $OUTPUT_DIR"

for font in "${fonts[@]}"; do
  echo "==> $(basename "$font")"
  fontforge -script "$PATCHER" \
    --complete \
    --careful \
    --mono \
    --outputdir "$OUTPUT_DIR" \
    "$font"
done

echo "Done. Patched fonts are in: $OUTPUT_DIR"
