#!/usr/bin/env bash
# --------------------------------------------------------------
# Fonts
# --------------------------------------------------------------

setup_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
font_dir="$HOME/.local/share/fonts"
mkdir -p "$font_dir"
cp -rf "$setup_dir/fonts/FiraCode" "$setup_dir/fonts/Fira_Sans" "$setup_dir/fonts/Material-Icons" "$font_dir/"
