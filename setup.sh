#!/usr/bin/env bash

repo_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$repo_path"

if [[ ! -r /etc/os-release ]]; then
    echo "Unable to identify this operating system (/etc/os-release is missing)." >&2
    exit 1
fi

source /etc/os-release

if [[ "${ID:-}" == "debian" ]]; then
    if [[ "${VERSION_ID:-}" != "13" ]]; then
        echo "This setup supports Debian 13 (Trixie), not ${PRETTY_NAME:-this Debian release}." >&2
        exit 1
    fi

    ./setup/preflight-debian.sh || exit $?
    stow dotfiles --adopt || exit $?
    ./setup/post-debian.sh
    exit $?
fi

case "${ID:-}" in
    arch)
        ./setup/preflight-arch.sh
        stow dotfiles --adopt
        ./setup/post-arch.sh
        ;;
    fedora)
        ./setup/preflight-fedora.sh
        stow dotfiles --adopt
        ./setup/post-fedora.sh
        ;;
    opensuse*)
        ./setup/preflight-opensuse.sh
        stow dotfiles --adopt
        ./setup/post-opensuse.sh
        ;;
    *)
        echo "Unsupported operating system: ${PRETTY_NAME:-${ID:-unknown}}" >&2
        exit 1
        ;;
esac
