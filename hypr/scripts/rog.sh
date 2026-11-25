#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  rog.sh menu | profile-next | kbd-next | kbd-prev | status
#  ASUS ROG controls through asusctl (asusd service).
#
#  profile : Quiet / Balanced / Performance  (fans + power limits)
#  kbd     : keyboard backlight off / low / med / high
#  battery : charge limit (80% = better battery lifespan when plugged in a lot)
#
#  Bound to the ROG / Armoury key (sends XF86Launch1, verified with wev).
# ──────────────────────────────────────────────────────────────────────
profile() { asusctl profile get 2>/dev/null | awk -F': ' '/Active profile/{print $2}'; }
osd() { notify-send -a osd -u low -t 1500 -h string:x-canonical-private-synchronous:rog "$1" "${2:-}"; }

case ${1:-menu} in
    status)          # for waybar: {"text","class","tooltip"}
        p=$(profile)
        printf '{"text":"PRF %s","class":"%s","tooltip":"ASUS profile: %s\\nclick: next // right-click: ROG menu"}\n' \
            "$(tr a-z A-Z <<<"$p")" "$(tr A-Z a-z <<<"$p")" "$p" ;;
    profile-next)
        asusctl profile next >/dev/null 2>&1; osd "ROG // PROFILE $(profile | tr a-z A-Z)"
        pkill -RTMIN+8 -x waybar ;;   # refresh the bar module now
    kbd-next) asusctl leds next >/dev/null 2>&1; osd "ROG // KBD $(asusctl leds get 2>/dev/null | awk '{print toupper($NF)}')" ;;
    kbd-prev) asusctl leds prev >/dev/null 2>&1; osd "ROG // KBD $(asusctl leds get 2>/dev/null | awk '{print toupper($NF)}')" ;;
    menu)
        pkill -x rofi && exit 0
        cur=$(profile)
        lim=$(asusctl battery info 2>/dev/null | grep -oE '[0-9]+' | head -1)
        choice=$(printf '%s\n' \
            "PROFILE  // Quiet" "PROFILE  // Balanced" "PROFILE  // Performance" \
            "KBD      // off" "KBD      // low" "KBD      // med" "KBD      // high" \
            "BATTERY  // limit 80%" "BATTERY  // limit 100%" \
            | rofi -dmenu -i -p "ROG" -mesg "PROFILE ${cur^^}  //  CHARGE LIMIT ${lim:-?}%")
        [[ -z $choice ]] && exit 0
        val=${choice##*// }
        case $choice in
            PROFILE*) asusctl profile set "$val" >/dev/null && osd "ROG // PROFILE ${val^^}"; pkill -RTMIN+8 -x waybar ;;
            KBD*)     asusctl leds set "$val" >/dev/null && osd "ROG // KBD ${val^^}" ;;
            BATTERY*) n=$(grep -oE '[0-9]+' <<<"$val"); asusctl battery limit "$n" >/dev/null && osd "ROG // CHARGE LIMIT ${n}%" ;;
        esac ;;
esac
