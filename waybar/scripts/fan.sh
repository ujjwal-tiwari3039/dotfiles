#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  fan.sh status | menu | set <auto|silent|cool|max>
#  Fan readout + control through asusctl custom fan curves (asusd).
#
#  Curves are stored per ASUS profile (Quiet/Balanced/Performance), so a
#  mode applies to the profile that's active when you pick it.
#  auto   = firmware default curve (custom curves off)
#  silent = quieter than stock, ramps late
#  cool   = ramps early, runs cooler
#  max    = 100% at every temperature
# ──────────────────────────────────────────────────────────────────────
hw=$(grep -l '^asus$' /sys/class/hwmon/hwmon*/name 2>/dev/null | head -1); hw=${hw%/name}
state=${XDG_STATE_HOME:-$HOME/.local/state}/fan-mode
profile() { asusctl profile get 2>/dev/null | awk -F': ' '/Active profile/{print $2}'; }
osd() { notify-send -a osd -u low -t 1500 -h string:x-canonical-private-synchronous:fan "$1" "${2:-}"; }

declare -A CURVE=(
    [silent]="40c:5%,55c:10%,62c:18%,68c:26%,74c:36%,80c:50%,85c:68%,90c:90%"
    [cool]="40c:20%,50c:30%,58c:42%,64c:52%,70c:64%,75c:76%,80c:90%,85c:100%"
    [max]="30c:100%,40c:100%,50c:100%,60c:100%,70c:100%,80c:100%,90c:100%,100c:100%"
)

mode() {   # AUTO unless custom curves are enabled for the active profile
    local p; p=$(profile)
    if asusctl fan-curve --get-enabled 2>/dev/null | grep -q 'enabled: true'; then
        grep -m1 "^$p=" "$state" 2>/dev/null | cut -d= -f2 || echo custom
    else
        echo auto
    fi
}

set_mode() {
    local m=$1 p; p=$(profile)
    if [[ $m == auto ]]; then
        asusctl fan-curve --mod-profile "$p" --enable-fan-curves false >/dev/null || return 1
    else
        [[ -n ${CURVE[$m]} ]] || { echo "unknown mode: $m" >&2; return 1; }
        for f in cpu gpu mid; do
            asusctl fan-curve --mod-profile "$p" --fan "$f" --data "${CURVE[$m]}" >/dev/null || return 1
        done
        asusctl fan-curve --mod-profile "$p" --enable-fan-curves true >/dev/null || return 1
    fi
    mkdir -p "${state%/*}"; { grep -v "^$p=" "$state" 2>/dev/null; echo "$p=$m"; } > "$state.tmp" && mv "$state.tmp" "$state"
    osd "FAN // ${m^^}" "profile ${p}"
    pkill -RTMIN+9 -x waybar
}

case ${1:-status} in
    status)
        read -r c < "$hw/fan1_input"; read -r g < "$hw/fan2_input"; read -r m < "$hw/fan3_input"
        md=$(mode); top=$(( c > g ? c : g ))
        printf '{"text": " // FAN %d", "class": "%s", "tooltip": "CPU fan %d rpm\\nGPU fan %d rpm\\nMID fan %d rpm\\nMode %s (%s)\\nclick: fan mode menu"}\n' \
            "$top" "$md" "$c" "$g" "$m" "${md^^}" "$(profile)" ;;
    set) set_mode "$2" ;;
    menu)
        pkill -x rofi && exit 0
        choice=$(printf '%s\n' "FAN // auto" "FAN // silent" "FAN // cool" "FAN // max" \
            | rofi -dmenu -i -p "FAN" -mesg "MODE $(mode | tr a-z A-Z)  //  PROFILE $(profile | tr a-z A-Z)")
        [[ -n $choice ]] && set_mode "${choice##*// }" ;;
esac
