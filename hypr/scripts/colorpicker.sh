#!/usr/bin/env bash
# colorpicker.sh : click any pixel -> hex copied + notification with a swatch.
#   hyprpicker -a  : auto-copy to clipboard
#   hyprpicker -f  : output format (hex)
#   hyprpicker -r -z : freeze screen while picking, no zoom lens jitter
hex=$(hyprpicker -a -f hex -r) || exit 0
[[ -z $hex ]] && exit 0

swatch="${XDG_RUNTIME_DIR:-/tmp}/colorpicker-swatch.png"
magick -size 64x64 "xc:$hex" "$swatch" 2>/dev/null

notify-send -a "colorpicker" -i "$swatch" "COLOR // ${hex^^}" "copied to clipboard"
