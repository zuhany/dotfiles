#!/usr/bin/env bash

set -Eeuo pipefail

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

zsh_path="$(command -v zsh || true)"
if [[ -z "$zsh_path" ]]; then
    echo "zsh is not installed; cannot set it as the default shell." >&2
    exit 1
fi

user="$(id -un)"
current_shell="$(getent passwd "$user" | cut -d: -f7)"
if [[ "$current_shell" != "$zsh_path" ]]; then
    sudo chsh -s "$zsh_path" "$user"
fi

if command -v wayle >/dev/null 2>&1 || [[ -x "$HOME/.cargo/bin/wayle" ]]; then
    systemctl --user daemon-reload
    systemctl --user enable wayle.service
else
    echo "Wayle is not installed; skipping its systemd autostart." >&2
fi

if command -v flatpak >/dev/null 2>&1 && flatpak info com.valvesoftware.Steam >/dev/null 2>&1; then
    flatpak override --user \
        --env=XCURSOR_THEME=Bibata-Modern-Ice \
        --env=XCURSOR_SIZE=24 \
        --env=XCURSOR_PATH=/run/host/user-share/icons:/run/host/share/icons:/usr/share/icons \
        com.valvesoftware.Steam
fi

if ! command -v hyprpm >/dev/null 2>&1; then
    echo "hyprpm is required to install the Hyprbars plugin." >&2
    exit 1
fi
