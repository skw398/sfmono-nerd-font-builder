#!/usr/bin/env bash
set -euo pipefail

RAW_BASE="https://raw.githubusercontent.com/skw398/sfmono-nerd-font-builder/main"

if ! command -v curl >/dev/null 2>&1; then
  echo "Error: curl is required." >&2
  exit 127
fi

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

curl -fsSL "$RAW_BASE/build-sfmono-nerd-font.sh" -o "$work_dir/build-sfmono-nerd-font.sh"
chmod +x "$work_dir/build-sfmono-nerd-font.sh"

"$work_dir/build-sfmono-nerd-font.sh"

patched_fonts=()
while IFS= read -r -d '' font; do
  patched_fonts+=("$font")
done < <(find "$work_dir/dist" -type f \( -iname '*.otf' -o -iname '*.ttf' \) -print0 | sort -z)

if [[ ${#patched_fonts[@]} -eq 0 ]]; then
  echo "Error: no patched .otf or .ttf files were found in: $work_dir/dist" >&2
  exit 1
fi

install_dir="$HOME/Library/Fonts"
mkdir -p "$install_dir"
echo "Installing ${#patched_fonts[@]} font(s) into: $install_dir"

for font in "${patched_fonts[@]}"; do
  cp "$font" "$install_dir/"
done

echo "Done. Installed patched fonts into: $install_dir"
