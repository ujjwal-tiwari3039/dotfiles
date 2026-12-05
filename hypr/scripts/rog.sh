#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  rog.sh app | menu | profile-next | kbd-next | kbd-prev | status
#  ASUS ROG controls through asusctl (asusd service).
#
#  profile : Quiet / Balanced / Performance  (fans + power limits)
#  kbd     : keyboard backlight off / low / med / high
#  battery : charge limit (80% = better battery lifespan when plugged in a lot)
#
#  Bound to the ROG / Armoury key (sends XF86Launch1, verified with wev).
# ──────────────────────────────────────────────────────────────────────
profile() { asusctl profile get 2>/dev/null | awk -F': ' '/Active profile/{print $2}'; }
# Lighting presets: name=hex. Neon first (matches the theme), then basics.
COLORS="neon blue=00f0ff
neon pink=ff2bd6
purple=8a2be2
deep blue=0040ff
red=ff0000
green=00ff40
orange=ff6a00
yellow=ffd000
white=ffffff"
pick() { rofi -dmenu -i -p "$1" -mesg "${2:-}"; }
light() {   # 2-step: effect, then colour/speed as the effect needs
    local fx col hex spd args=()
    fx=$(printf '%s\n' static breathe pulse comet flash highlight laser ripple stars rain rainbow-cycle rainbow-wave \
         | pick "LIGHT" "EFFECT  //  then colour + speed") || return
    [[ -z $fx ]] && return
    case $fx in
        rainbow-cycle|rain) ;;
        rainbow-wave) args+=(--direction right) ;;
        *) col=$(cut -d= -f1 <<<"$COLORS" | pick "COLOUR" "${fx^^}") || return
           hex=$(grep -m1 "^$col=" <<<"$COLORS" | cut -d= -f2)
           [[ -z $hex ]] && hex=${col#\#}          # typed a raw hex like ff8800
           if [[ $fx == breathe || $fx == stars ]]; then   # 2nd colour: pink, or blue if pink was picked
               args+=(--colour "$hex" --colour2 "$( [[ $hex == ff2bd6 ]] && echo 00f0ff || echo ff2bd6 )")
           else
               args+=(-c "$hex")
           fi ;;
    esac
    case $fx in static|pulse|comet|flash) ;; *)
        spd=$(printf '%s\n' med low high | pick "SPEED" "${fx^^}") || return
        args+=(--speed "${spd:-med}") ;;
    esac
    asusctl aura effect "$fx" "${args[@]}" >/dev/null 2>&1 \
        && osd "ROG // LIGHT ${fx^^}" "${col:-}" || osd "ROG // LIGHT FAILED" "$fx ${args[*]}"
}
osd() { notify-send -a osd -u low -t 1500 -h string:x-canonical-private-synchronous:rog "$1" "${2:-}"; }

case ${1:-menu} in
    app)             # ROG Control Center (GUI); falls back to the rofi menu if not installed
        if command -v rog-control-center >/dev/null; then
            hyprctl clients | grep -qi 'rog.control.center' \
                && hyprctl dispatch 'hl.dsp.focus({ window = "class:.*rog.control.center.*" })' >/dev/null \
                || setsid -f rog-control-center >/dev/null 2>&1
        else
            exec "$0" menu
        fi ;;
    status)          # for waybar: {"text","class","tooltip"}
        p=$(profile)
        printf '{"text":"PRF %s","class":"%s","tooltip":"ASUS profile: %s\\nclick: next // right-click: Control Center // middle: quick menu"}\n' \
            "$(tr a-z A-Z <<<"$p")" "$(tr A-Z a-z <<<"$p")" "$p" ;;
    profile-next)
        asusctl profile next >/dev/null 2>&1; osd "ROG // PROFILE $(profile | tr a-z A-Z)"
        pkill -RTMIN+8 -x waybar ;;   # refresh the bar module now
    kbd-next) asusctl leds next >/dev/null 2>&1; osd "ROG // KBD $(asusctl leds get 2>/dev/null | awk '{print toupper($NF)}')" ;;
    kbd-prev) asusctl leds prev >/dev/null 2>&1; osd "ROG // KBD $(asusctl leds get 2>/dev/null | awk '{print toupper($NF)}')" ;;
    menu)
        . ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle rog || exit 0
        cur=$(profile)
        lim=$(asusctl battery info 2>/dev/null | grep -oE '[0-9]+' | head -1)
        choice=$(printf '%s\n' \
            "PROFILE  // Quiet" "PROFILE  // Balanced" "PROFILE  // Performance" \
            "LIGHT    // effect + colour" \
            "KBD      // off" "KBD      // low" "KBD      // med" "KBD      // high" \
            "BATTERY  // limit 80%" "BATTERY  // limit 100%" \
            | rofi -dmenu -i -p "ROG" -mesg "PROFILE ${cur^^}  //  CHARGE LIMIT ${lim:-?}%")
        [[ -z $choice ]] && exit 0
        val=${choice##*// }
        case $choice in
            PROFILE*) asusctl profile set "$val" >/dev/null && osd "ROG // PROFILE ${val^^}"; pkill -RTMIN+8 -x waybar ;;
            LIGHT*)   light ;;
            KBD*)     asusctl leds set "$val" >/dev/null && osd "ROG // KBD ${val^^}" ;;
            BATTERY*) n=$(grep -oE '[0-9]+' <<<"$val"); asusctl battery limit "$n" >/dev/null && osd "ROG // CHARGE LIMIT ${n}%" ;;
        esac ;;
esac
