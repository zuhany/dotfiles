#!/usr/bin/env bash
# ML4W Theme Glass

# Set swaync
echo '@import "themes/glass/style.css";' > $HOME/.config/swaync/style.css
swaync-client -rs

# Set Window Border
echo 'source = ~/.config/hypr/conf/windows/transparent.conf' > $HOME/.config/hypr/conf/window.conf

# Set rofi
echo '* { border-width: 1px; }' > $HOME/.config/ml4w/settings/rofi-border.rasi

echo ":: Theme set to Transparent"