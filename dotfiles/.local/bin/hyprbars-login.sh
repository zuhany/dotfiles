#!/usr/bin/env bash
# hyprbars for Hyprland on Debian 13.
#   ./hyprbars-login.sh install   run once, in a terminal inside Hyprland
#   (no argument)                 runs at login and loads the plugin
set -euo pipefail

PKG=hyprland-plugin-hyprbars
REPO=https://github.com/hyprwm/hyprland-plugins
LOCAL_SO="$HOME/.local/lib/hyprbars.so"
SRC="$HOME/.local/src/hyprland-plugins"
PIN=3aa21f2e0ca72412f1b434c3126f8f1fec3c716c   # upstream hyprbars pin for 0.55.x
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
SELF="$HOME/.local/bin/hyprbars-login.sh"

die() { echo "error: $*" >&2; exit 1; }
so_path() {
    if [[ -f $LOCAL_SO ]]; then echo "$LOCAL_SO"
    else dpkg -L "$PKG" 2>/dev/null | grep -m1 '\.so$' || true; fi
}
loaded() { hyprctl plugin list | grep -qi hyprbars; }

load() {
    loaded && return 0
    local so
    so=$(so_path)
    [[ -n $so ]] || return 1
    hyprctl plugin load "$so"
    sleep 1
    loaded || return 1
    hyprctl reload >/dev/null   # apply bar settings now that the plugin exists
}

install_plugin() {
    local ver minor sys candidate
    ver=$(hyprctl version | awk '/^Hyprland /{print $2; exit}')
    [[ -n $ver ]] || die "run this inside a Hyprland session"
    minor=${ver%.*}

    sys=$(dpkg-query -W -f='${Version}' hyprland 2>/dev/null || true)
    candidate=$(apt-cache madison "$PKG" | awk -F'|' '{gsub(/ /,"",$2); print $2}' \
        | grep -m1 "^${minor//./\\.}\." || true)

    if [[ $sys == "$minor".* && $(command -v Hyprland) == /usr/bin/* && -n $candidate ]]; then
        echo "Installing Debian's prebuilt $PKG $candidate"
        sudo apt-get install "$PKG=$candidate"
        rm -f "$LOCAL_SO"
    else
        build_plugin "$sys" "$minor"
    fi
}

# Compile against Debian's own headers, which match the installed Hyprland.
build_plugin() {
    local sys=$1 minor=$2 lua hu hudir
    [[ $sys == 0.55.* && $minor == 0.55 ]] || die "source build needs Debian's Hyprland 0.55"
    lua=$(ldd /usr/bin/Hyprland | grep -o 'lua5\.[0-9]' | head -n1 || true)
    [[ -n $lua ]] || lua=lua5.4

    echo "Building hyprbars against Debian's headers"
    sudo apt-get install -t trixie-backports \
        git g++ make pkgconf "hyprland-dev=$sys" "lib$lua-dev"

    [[ -d $SRC ]] || git clone "$REPO" "$SRC"
    git -C "$SRC" checkout -q "$PIN"
    # Use the hyprutils headers Hyprland was built with, not the newer system ones.
    hu=$(hyprctl version | awk '/^Hyprutils:/{sub(/,$/,"",$4); print $4; exit}')
    [[ -n $hu ]] || die "cannot read the hyprutils version from hyprctl"
    hudir="$HOME/.local/src/hyprutils-$hu"
    [[ -d $hudir ]] || git clone -q --depth 1 -b "v$hu" \
        https://github.com/hyprwm/hyprutils "$hudir"

    CXXFLAGS="-O2 -I$hudir/include $(pkg-config --cflags "$lua")" make -B -C "$SRC/hyprbars" CXX=g++
    install -D -m 755 "$SRC/hyprbars/hyprbars.so" "$LOCAL_SO"
}

write_config() {
    mkdir -p "$CFG"
    local main line
    if [[ -f $CFG/hyprland.lua ]]; then
        main=$CFG/hyprland.lua
        [[ -f $CFG/hyprbars.lua ]] || cat > "$CFG/hyprbars.lua" <<'EOF'
hl.on("hyprland.start", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/hyprbars-login.sh")
end)

-- only valid once the plugin is loaded
if hl.plugin.hyprbars then
    hl.config({ plugin = { hyprbars = { bar_height = 24 } } })

    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(ff4040)", fg_color = "rgb(ffffff)", size = 12, icon = "x",
        action = "hyprctl dispatch 'hl.dsp.window.close()'",
    })
    hl.plugin.hyprbars.add_button({
        bg_color = "rgb(eeee11)", fg_color = "rgb(000000)", size = 12, icon = "+",
        action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
    })
end
EOF
        line='require("hyprbars")'
    elif [[ -f $CFG/hyprland.conf ]]; then
        main=$CFG/hyprland.conf
        [[ -f $CFG/hyprbars.conf ]] || cat > "$CFG/hyprbars.conf" <<'EOF'
exec-once = ~/.local/bin/hyprbars-login.sh

plugin {
    hyprbars {
        bar_height = 24
        hyprbars-button = rgb(ff4040), 12, x, hyprctl dispatch killactive
        hyprbars-button = rgb(eeee11), 12, +, hyprctl dispatch fullscreen 1
    }
}
EOF
        line="source = $CFG/hyprbars.conf"
    else
        die "no hyprland.lua or hyprland.conf in $CFG"
    fi

    if ! grep -qxF "$line" "$main"; then
        cp "$main" "$main.bak.$(date +%s)"
        printf '\n%s\n' "$line" >> "$main"
    fi
}

case ${1:-login} in
    install)
        install_plugin
        mkdir -p "$(dirname "$SELF")"
        [[ $(readlink -f "$0") == "$(readlink -f "$SELF")" ]] || install -m 755 "$0" "$SELF"
        write_config
        load || die "plugin did not load; see the output above"
        echo "hyprbars is installed and loaded."
        ;;
    login)
        load || hyprctl notify 3 15000 0 "hyprbars failed to load: run $SELF install"
        ;;
    *) die "usage: $0 [install]" ;;
esac
