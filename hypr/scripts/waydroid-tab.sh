#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  waydroid-tab.sh [open|rotate|full|landscape|portrait|setup|status]
#  Waydroid fullscreen (default, for games: whole screen, tearing allowed)
#  or as a tablet: the full Android UI in a floating 16:10 window
#  (rules.lua: rounded corners + thick theme-colored bezel), rendered at
#  exactly that size, with tablet density so Android uses its tablet
#  layout (taskbar dock, two-pane settings, bigger notification shade).
#
#    open      start the session if needed and show the tablet  (Super+Alt+D)
#    rotate    full -> tablet landscape -> tablet portrait -> full
#              (restarts the Android session, ~10 s)   (Super+Alt+Shift+D)
#    setup     ONE TIME, needs sudo: tablet screen density (DPI) ->
#              run it yourself:  ~/.config/hypr/scripts/waydroid-tab.sh setup
# ──────────────────────────────────────────────────────────────────────
STATE=~/.cache/waydroid-tab
DENSITY=180          # 1280x800 -> 711 dp wide, 700x1120 -> 622 dp: both >= 600 dp = tablet UI
mode() { cat "$STATE" 2>/dev/null || echo full; }
osd()  { notify-send -a osd -u low -t 2500 -h string:x-canonical-private-synchronous:waydroid "$1" "${2:-}"; }

size() {   # Android display size for the current mode (must match rules.lua)
    case $(mode) in
        portrait)  echo "700 1120" ;;
        landscape) echo "1280 800" ;;
        *)         hyprctl monitors -j | python3 -I -c 'import json,sys
m=[m for m in json.load(sys.stdin) if m["focused"]][0]; print(int(m["width"]/m["scale"]), int(m["height"]/m["scale"]))' ;;
    esac
}

apply_size() {
    read -r w h <<<"$(size)"
    waydroid prop set persist.waydroid.width "$w"
    waydroid prop set persist.waydroid.height "$h"
}

running() { waydroid status 2>/dev/null | grep -q "Session:.*RUNNING"; }

open() {
    if ! running; then
        osd "Android tablet" "starting…"
        setsid -f waydroid session start >/dev/null 2>&1
        for _ in $(seq 40); do running && break; sleep 0.5; done
    fi
    apply_size 2>/dev/null                # props only stick while the session runs
    setsid -f waydroid show-full-ui >/dev/null 2>&1
}

restart_with() {   # $1 = landscape | portrait
    mkdir -p "${STATE%/*}"; echo "$1" > "$STATE"
    hyprctl reload >/dev/null             # rules.lua picks up the new window size
    osd "Android tablet" "switching to $1…"
    waydroid session stop >/dev/null 2>&1
    sleep 2
    open
}

case ${1:-open} in
    open)      open ;;
    rotate)    case $(mode) in full) restart_with landscape ;; landscape) restart_with portrait ;; *) restart_with full ;; esac ;;
    full|landscape|portrait) restart_with "$1" ;;
    setup)
        cfg=/var/lib/waydroid/waydroid.cfg
        echo "Setting Waydroid screen density to $DENSITY (tablet layout)…"
        if grep -q '^ro.sf.lcd_density' "$cfg"; then
            sudo sed -i "s/^ro.sf.lcd_density.*/ro.sf.lcd_density = $DENSITY/" "$cfg"
        else
            sudo sed -i "/^\[properties\]/a ro.sf.lcd_density = $DENSITY" "$cfg"
        fi
        sudo waydroid upgrade --offline      # rewrites waydroid_base.prop from waydroid.cfg
        apply_size
        waydroid session stop >/dev/null 2>&1; sleep 2
        echo "Done. Opening the tablet…"; open ;;
    status)    echo "mode=$(mode) size=$(size) density=$(grep -o 'lcd_density.*' /var/lib/waydroid/waydroid_base.prop 2>/dev/null || echo default)" ;;
    *)         echo "usage: $0 open|rotate|landscape|portrait|setup|status"; exit 1 ;;
esac
