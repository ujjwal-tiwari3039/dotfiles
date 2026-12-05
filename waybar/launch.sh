#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  waybar/launch.sh : (re)start waybar with the active theme's layout.
#  Theme file key WAYBAR=default -> waybar/config.jsonc + style.css
#                 WAYBAR=sakura  -> waybar/sakura/config.jsonc + style.css
#  Used by autostart, setup.sh and theme/build.sh.
# ──────────────────────────────────────────────────────────────────────
W=$(sed -n 's/^WAYBAR=//p' "$HOME/.config/theme/palette.conf" | sed -E 's/[[:space:]]+#.*$//; s/[[:space:]]+$//' | head -1)
DIR="$HOME/.config/waybar"
[[ -n $W && $W != default && -f $DIR/$W/config.jsonc ]] && DIR="$DIR/$W"

case ${1:-start} in
    dir) echo "$DIR"; exit 0 ;;   # which layout the theme wants
esac

pkill -x waybar
for _ in $(seq 20); do pgrep -x waybar >/dev/null || break; sleep 0.05; done
setsid -f waybar -c "$DIR/config.jsonc" -s "$DIR/style.css" 9>&- >/dev/null 2>&1
