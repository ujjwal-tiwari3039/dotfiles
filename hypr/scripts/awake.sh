#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  awake.sh toggle | on | off | status | panel | waybar [cyber|sakura|blackhole|winter|console]
#
#  Stay Awake mode:
#   - Inhibits hypridle via D-Bus (org.freedesktop.ScreenSaver.Inhibit) so
#     the screen never dims/locks/turns off AND keyboard lights never turn off.
#   - Inhibits systemd-logind idle & sleep via systemd-inhibit.
#   - If keyboard backlight is currently off (0), turns it back on so lights
#     are glowing right away.
#   - Updates waybar immediately via RTMIN+10.
# ──────────────────────────────────────────────────────────────────────
DIR=$(dirname "$(readlink -f "$0")")
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/stay-awake.pid"
KBD_LED="/sys/class/leds/asus::kbd_backlight/brightness"

osd() {
    notify-send -a osd -u low -t 1800 \
        -h string:x-canonical-private-synchronous:awake "$1" "${2:-}"
}

refresh_bar() {
    pkill -RTMIN+10 -x waybar 2>/dev/null || true
}

get_pid() {
    local pid=""
    if [[ -f $PIDFILE ]]; then
        pid=$(cat "$PIDFILE" 2>/dev/null)
        if [[ -n $pid && -r /proc/$pid/cmdline ]] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep -q "awake-daemon.py"; then
            echo "$pid"
            return 0
        fi
        rm -f "$PIDFILE"
    fi
    pid=$(pgrep -f "awake-daemon\.py" | head -1)
    [[ -n $pid ]] && { echo "$pid"; return 0; }
    return 1
}

running() {
    get_pid >/dev/null
}

ensure_lights_on() {
    # If keyboard lights are already glowing (>0), preserve user's brightness.
    # If they are off (0), restore previous level or turn on to medium.
    if [[ -r $KBD_LED ]] && [[ $(cat "$KBD_LED" 2>/dev/null) == "0" ]]; then
        brightnessctl -rd asus::kbd_backlight >/dev/null 2>&1 || true
        if [[ $(cat "$KBD_LED" 2>/dev/null) == "0" ]]; then
            brightnessctl -d asus::kbd_backlight set 2 >/dev/null 2>&1 \
                || asusctl leds set med >/dev/null 2>&1 || true
        fi
    fi
}

turn_on() {
    if ! running; then
        setsid -f systemd-inhibit --what=idle:sleep \
            --who="Stay Awake" --why="Stay Awake mode active" --mode=block \
            python3 -I "$DIR/awake-daemon.py" 9>&- >/dev/null 2>&1
        for _ in $(seq 20); do
            running && break
            sleep 0.05
        done
    fi
    ensure_lights_on
    refresh_bar
}

turn_off() {
    local pid
    if pid=$(get_pid); then
        kill "$pid" 2>/dev/null || true
        for _ in $(seq 20); do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.05
        done
    fi
    rm -f "$PIDFILE"
    refresh_bar
}

case ${1:-toggle} in
    on)
        turn_on
        [[ -z ${SWAYNC_TOGGLE_STATE:-} ]] && osd "AWAKE // ON" "PC stays awake & lights stay glowing"
        ;;
    off)
        turn_off
        [[ -z ${SWAYNC_TOGGLE_STATE:-} ]] && osd "AWAKE // OFF" "Normal idle & sleep restored"
        ;;
    toggle)
        if [[ -n ${SWAYNC_TOGGLE_STATE:-} ]]; then
            if [[ $SWAYNC_TOGGLE_STATE == true ]]; then turn_on; else turn_off; fi
        elif running; then
            turn_off
            osd "AWAKE // OFF" "Normal idle & sleep restored"
        else
            turn_on
            osd "AWAKE // ON" "PC stays awake & lights stay glowing"
        fi
        ;;
    status)
        running && echo on || echo off
        ;;
    panel)
        running && echo true || echo false
        ;;
    waybar)
        style=${2:-cyber}
        if running; then
            case $style in
                sakura)    printf '{"text":"☕ awake","class":"on","tooltip":"stay awake: on ♡\\npc & keyboard lights stay glowing\\nclick: turn off"}\n' ;;
                blackhole) printf '{"text":"✦ AWAKE","class":"on","tooltip":"STAY AWAKE: ACTIVE\\nPC & keyboard lights stay glowing\\nclick: turn off"}\n' ;;
                winter)    printf '{"text":"󰜗 awake","class":"on","tooltip":"stay awake: on\\npc & keyboard lights stay lit\\nclick: turn off"}\n' ;;
                console)   printf '{"text":"● awake","class":"on","tooltip":"stay awake: on\\npc & keyboard lights stay lit\\nclick: turn off"}\n' ;;
                *)         printf '{"text":"AWAKE ●","class":"on","tooltip":"STAY AWAKE // ON\\nPC & keyboard lights stay glowing\\nclick: turn off"}\n' ;;
            esac
        else
            case $style in
                sakura)    printf '{"text":"☕","class":"off","tooltip":"stay awake: off\\nclick: keep pc & lights awake"}\n' ;;
                blackhole) printf '{"text":"◌ AWAKE","class":"off","tooltip":"STAY AWAKE: OFF\\nNormal idle active\\nclick: keep PC & lights awake"}\n' ;;
                winter)    printf '{"text":"󰜗","class":"off","tooltip":"stay awake: off\\nclick: keep pc & lights awake"}\n' ;;
                console)   printf '{"text":"○ awake","class":"off","tooltip":"stay awake: off\\nclick: keep pc & lights awake"}\n' ;;
                *)         printf '{"text":"AWAKE","class":"off","tooltip":"STAY AWAKE // OFF\\nNormal idle active\\nclick: keep PC & lights awake"}\n' ;;
            esac
        fi
        ;;
    *)
        echo "usage: $0 toggle|on|off|status|panel|waybar [cyber|sakura|blackhole|winter|console]"
        exit 1
        ;;
esac
