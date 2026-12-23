#!/usr/bin/env bash

set -Eeuo pipefail

setup_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cursor_dir="$HOME/.local/share/icons/macOS-White"

install -d "$cursor_dir"
cp -a \
    "$setup_dir/cursors/macOS-White/index.theme" \
    "$setup_dir/cursors/macOS-White/cursor.theme" \
    "$setup_dir/cursors/macOS-White/cursors" \
    "$cursor_dir/"
