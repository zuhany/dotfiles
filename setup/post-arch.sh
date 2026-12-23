#!/usr/bin/env bash

repo_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

# --------------------------------------------------------------
# Oh My Posh
# --------------------------------------------------------------
curl -s https://ohmyposh.dev/install.sh | bash -s -- -d ~/.local/bin

# --------------------------------------------------------------
# ML4W Settings App
# --------------------------------------------------------------

bash <(curl -s https://raw.githubusercontent.com/mylinuxforwork/ml4w-dotfiles-settings/main/setup.sh)

# --------------------------------------------------------------
# Cursors
# --------------------------------------------------------------

source ./setup/_cursors.sh

# --------------------------------------------------------------
# Fonts
# --------------------------------------------------------------

source ./setup/_fonts.sh

# --------------------------------------------------------------
# Create XDG Directories
# --------------------------------------------------------------

xdg-user-dirs-update
"$repo_path/setup/scripts/configure-hyprland.sh"

