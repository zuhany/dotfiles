#!/usr/bin/env bash

set -Eeuo pipefail

repo_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
packages_file="$repo_path/setup/dependencies/packages-debian"

if [[ ! -r /etc/os-release ]]; then
    echo "Unable to identify this operating system (/etc/os-release is missing)." >&2
    exit 1
fi

source /etc/os-release
if [[ "${ID:-}" != "debian" || "${VERSION_ID:-}" != "13" ]]; then
    echo "This installer requires Debian 13 (Trixie)." >&2
    exit 1
fi

if ! command -v sudo >/dev/null 2>&1; then
    echo "sudo is required to install Debian packages." >&2
    exit 1
fi

if ! grep -RqsE '^[[:space:]]*(deb(-src)?[[:space:]].*[[:space:]]trixie-backports([[:space:]]|$)|Suites:[[:space:]].*trixie-backports)' \
    /etc/apt/sources.list /etc/apt/sources.list.d 2>/dev/null; then
    sudo tee /etc/apt/sources.list.d/trixie-backports.sources >/dev/null <<'EOF'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
fi

curl -fsSL https://yazi-rs.github.io/builds/yazi-keyring.gpg \
    | sudo tee /usr/share/keyrings/yazi-keyring.gpg >/dev/null
echo 'deb [signed-by=/usr/share/keyrings/yazi-keyring.gpg] https://yazi-rs.github.io/builds/ stable main' \
    | sudo tee /etc/apt/sources.list.d/yazi.list >/dev/null

sudo apt-get update

mapfile -t backport_packages < <(grep -Ev '^[[:space:]]*(#|$)' "$repo_path/setup/dependencies/packages-debian-backports")
sudo apt-get install -y --no-install-recommends -t trixie-backports "${backport_packages[@]}"

mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' "$packages_file")
sudo apt-get install -y --no-install-recommends "${packages[@]}"

if dpkg-query -W -f='${db:Status-Abbrev}' swww 2>/dev/null | grep -q '^ii'; then
    sudo apt-get remove -y swww
fi

sudo systemctl enable --now NetworkManager
sudo systemctl enable --now bluetooth
