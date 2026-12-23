#!/usr/bin/env bash

set -Eeuo pipefail

repo_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

mkdir -p "$HOME/.local/bin"

build_dir="${XDG_CACHE_HOME:-$HOME/.cache}/ml4w-setup"
mkdir -p "$build_dir"

ensure_checkout() {
    local url="$1"
    local destination="$2"

    if [[ ! -d "$destination/.git" ]]; then
        git clone --depth 1 "$url" "$destination"
    fi
}

# Install Rust tools using the current stable toolchain; Debian's packaged
# compiler may be older than the minimum version required by these projects.
rustup toolchain install stable
rustup default stable

if ! command -v matugen >/dev/null 2>&1; then
    cargo install --locked matugen
fi
if ! command -v gum >/dev/null 2>&1; then
    GOBIN="$HOME/.local/bin" go install charm.land/gum/v2@latest
fi

# Build awww from its upstream source; keep its Cargo target cache between runs.
if ! command -v awww >/dev/null 2>&1 || ! command -v awww-daemon >/dev/null 2>&1; then
    ensure_checkout https://codeberg.org/LGFae/awww.git "$build_dir/awww"
    cargo build --release --locked --manifest-path "$build_dir/awww/Cargo.toml"
    install -Dm755 "$build_dir/awww/target/release/awww" "$HOME/.local/bin/awww"
    install -Dm755 "$build_dir/awww/target/release/awww-daemon" "$HOME/.local/bin/awww-daemon"
fi

# Build Wayle and its settings utility.
if ! command -v wayle >/dev/null 2>&1 || ! command -v wayle-settings >/dev/null 2>&1; then
    ensure_checkout https://github.com/wayle-rs/wayle.git "$build_dir/wayle"
    if ! command -v wayle >/dev/null 2>&1; then
        cargo install --locked --path "$build_dir/wayle/wayle"
    fi
    if ! command -v wayle-settings >/dev/null 2>&1; then
        cargo install --locked --path "$build_dir/wayle/crates/wayle-settings"
    fi
fi
if command -v wayle >/dev/null 2>&1; then
    wayle icons setup
fi

# Install Python tools in isolated environments managed by pipx.
pipx install --system-site-packages waypaper
pipx install pywalfox

# Install Oh My Zsh and the third-party plugins enabled in the checked-in config.
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    if [[ ! -d "$HOME/.oh-my-zsh/custom/plugins/$plugin" ]]; then
        git clone --depth 1 "https://github.com/zsh-users/$plugin.git" "$HOME/.oh-my-zsh/custom/plugins/$plugin"
    fi
done
if [[ ! -d "$HOME/.oh-my-zsh/custom/plugins/fast-syntax-highlighting" ]]; then
    git clone --depth 1 https://github.com/zdharma-continuum/fast-syntax-highlighting.git \
        "$HOME/.oh-my-zsh/custom/plugins/fast-syntax-highlighting"
fi

# Flatpak apps selected by the checked-in defaults.
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install --user --noninteractive flathub \
    org.gnome.Calculator \
    com.github.PintaProject.Pinta \
    com.tomjwatson.Emote

# Install Oh My Posh and the ML4W settings application.
curl -fsSL https://ohmyposh.dev/install.sh | bash -s -- -d "$HOME/.local/bin"

# Install the Nerd Font variants used by the terminal configuration.
font_dir="$HOME/.local/share/fonts/NerdFonts"
mkdir -p "$font_dir"
for font in FiraCode JetBrainsMono; do
    archive="$build_dir/${font}.zip"
    curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${font}.zip" -o "$archive"
    unzip -oq "$archive" -d "$font_dir/$font"
done

source "$repo_path/setup/_cursors.sh"
source "$repo_path/setup/_fonts.sh"
fc-cache -f
xdg-user-dirs-update
"$repo_path/setup/scripts/configure-hyprland.sh"
