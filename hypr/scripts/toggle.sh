#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  toggle.sh <wifi|bt|dnd|night|mic> [status|toggle|on|off]
#
#  status : prints "true"/"false"  (swaync uses this to light up buttons)
#  toggle : flips it               (default)
#  on/off : forces a state
#
#  swaync's toggle buttons set $SWAYNC_TOGGLE_STATE to the NEW wanted
#  state, so when called from the control center we obey that.
#
#  Night light: hyprsunset tints the screen warm (lower color temperature
#  = less blue light). Edit NIGHT_TEMP to taste (6500 = neutral).
# ──────────────────────────────────────────────────────────────────────
NIGHT_TEMP=4500
NIGHT_FLAG="${XDG_RUNTIME_DIR:-/tmp}/nightlight.on"   # exists = night light on

what=$1
op=${2:-toggle}
[[ -n $SWAYNC_TOGGLE_STATE && $op == toggle ]] && { [[ $SWAYNC_TOGGLE_STATE == true ]] && op=on || op=off; }

state() {   # -> true|false
    case $what in
        wifi)  [[ $(nmcli radio wifi) == enabled ]] ;;
        bt)    bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' ;;
        dnd)   [[ $(swaync-client -D 2>/dev/null) == true ]] ;;
        night) [[ -f $NIGHT_FLAG ]] ;;
        mic)   ! wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED ;;
    esac && echo true || echo false
}

set_state() {   # $1 = on|off
    case $what in
        wifi)  nmcli radio wifi "$1" ;;
        bt)    if command -v bluetoothctl >/dev/null; then
                   rfkill unblock bluetooth 2>/dev/null; bluetoothctl power "$1" >/dev/null
               else
                   notify-send -u critical "BT" "bluetoothctl missing:\nsudo pacman -S bluez-utils"
               fi ;;
        dnd)   [[ $1 == on ]] && swaync-client -dn >/dev/null || swaync-client -df >/dev/null ;;
        # hyprsunset keeps running (systemd starts it at login); we just
        # change its temperature over IPC: "identity" = no tint at all.
        night) if [[ $1 == on ]]; then
                   pgrep -x hyprsunset >/dev/null || { hyprsunset >/dev/null 2>&1 & disown; sleep 0.5; }
                   hyprctl hyprsunset temperature "$NIGHT_TEMP" >/dev/null && touch "$NIGHT_FLAG"
               else
                   hyprctl hyprsunset identity >/dev/null 2>&1; rm -f "$NIGHT_FLAG"
               fi ;;
        mic)   wpctl set-mute @DEFAULT_AUDIO_SOURCE@ "$([[ $1 == on ]] && echo 0 || echo 1)" ;;
    esac
}

case $op in
    status) state ;;
    on|off) set_state "$op" ;;
    toggle) [[ $(state) == true ]] && set_state off || set_state on
            # feedback when used from a keybind (not from the panel, which shows it already)
            [[ -z $SWAYNC_TOGGLE_STATE ]] && notify-send -a osd -u low -t 1200 \
                -h string:x-canonical-private-synchronous:toggle "${what^^} // $([[ $(state) == true ]] && echo ON || echo OFF)" ;;
    *) echo "usage: $0 <wifi|bt|dnd|night|mic> [status|toggle|on|off]"; exit 1 ;;
esac
