#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  powerfx.sh : full-screen cyber power overlay (wlogout), Super+Esc.
#  Press again or Esc to close.  Keys: L lock  S suspend  E logout
#  R reboot  P shutdown.  Looks: ~/.config/wlogout/style.css
#  (The compact rofi version is still on Ctrl+Alt+Del: powermenu.sh)
# ──────────────────────────────────────────────────────────────────────
pkill -x wlogout && exit 0

# Icons: Nerd Font glyphs -> SVG in the theme colors (re-drawn each launch, so
# a palette change via theme/build.sh is picked up automatically).
. ~/.config/theme/out/colors.sh
ic=${XDG_RUNTIME_DIR:-/run/user/$UID}/powerfx; mkdir -p "$ic"
svg() {  # name glyph color ring_color
    if [[ ${C_LOCK:-cyber} == blackhole ]]; then
        printf '<svg xmlns="http://www.w3.org/2000/svg" width="220" height="220" viewBox="0 0 220 220"><circle cx="110" cy="110" r="96" fill="none" stroke="%s" stroke-width="2" stroke-opacity="0.35"/><circle cx="110" cy="110" r="82" fill="none" stroke="%s" stroke-width="4" stroke-opacity="0.75"/><ellipse cx="110" cy="110" rx="104" ry="28" transform="rotate(-14 110 110)" fill="none" stroke="%s" stroke-width="3" stroke-opacity="0.55"/><text x="110" y="142" font-family="JetBrainsMono Nerd Font" font-size="96" text-anchor="middle" fill="%s">%s</text></svg>' \
            "$C_INFO" "$4" "$4" "$3" "$2" > "$ic/$1.svg"
    else
        printf '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200"><text x="100" y="150" font-family="JetBrainsMono Nerd Font" font-size="150" text-anchor="middle" fill="%s">%s</text></svg>' \
            "$3" "$2" > "$ic/$1.svg"
    fi
}
for e in "lock 󰌾" "suspend 󰒲" "logout 󰍃" "reboot 󰜉" "shutdown ⏻"; do
    set -- $e
    ring="$C_PRIMARY"; [[ $1 == shutdown || $1 == reboot ]] && ring="$C_CRIT"
    svg "$1" "$2" "$C_FG" "$ring"
    svg "$1-on" "$2" "$C_BG" "$C_BG"
done
read -r w h s < <(hyprctl monitors -j | python3 -I -c '
import json,sys
m=next(m for m in json.load(sys.stdin) if m["focused"])
print(m["width"], m["height"], m["scale"])')
s=${s:-1}; w=$(awk -v a="$w" -v b="$s" 'BEGIN{print int(a/b)}'); h=$(awk -v a="$h" -v b="$s" 'BEGIN{print int(a/b)}')
band=$(( h * 24 / 100 ))                      # buttons fill a 24%-tall strip mid-screen
tb=$(( (h - band) / 2 )); lr=$(( w * 9 / 100 ))
css="$HOME/.config/wlogout/${C_LOCK:-cyber}.css"
[[ -f $css ]] || css="$HOME/.config/wlogout/style.css"
exec wlogout -b 5 -T "$tb" -B "$tb" -L "$lr" -R "$lr" -c 0 -r 0 \
    -l ~/.config/wlogout/layout -C "$css" -n
