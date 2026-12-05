#!/usr/bin/env bash
# keysound.sh start | stop | restart | toggle | on | off | status | panel | volume [+5|-5|N]
# toggle/on/off only mute the sounds; the daemon keeps running.
dir=$(dirname "$(readlink -f "$0")")
muted=${XDG_RUNTIME_DIR:-/tmp}/keysound.muted
osd() { notify-send -a osd -u low -t 1200 -h string:x-canonical-private-synchronous:keysound "$1"; }
running() { pgrep -f "^python3 -I $dir/keysound.py" >/dev/null; }
start() { running || setsid -f python3 -I "$dir/keysound.py" >/dev/null 2>&1; }
case ${1:-toggle} in
    start)   start ;;
    stop)    pkill -f "^python3 -I $dir/keysound.py" ;;
    restart) pkill -f "^python3 -I $dir/keysound.py"; sleep 0.3; start ;;
    toggle)  if [[ -n ${SWAYNC_TOGGLE_STATE:-} ]]; then
                 if [[ $SWAYNC_TOGGLE_STATE == true ]]; then rm -f "$muted"; start
                 else touch "$muted"; fi
             elif ! running; then rm -f "$muted"; start; msg="KEYS // SOUND ON"
             elif [[ -e $muted ]]; then rm -f "$muted"; msg="KEYS // SOUND ON"
             else touch "$muted"; msg="KEYS // SOUND OFF"; fi
             [[ -z ${SWAYNC_TOGGLE_STATE:-} ]] && osd "$msg" ;;   # panel button shows state itself
    panel)   [[ $("$0" status) == on ]] && echo true || echo false ;;   # swaync toggle state
    on)      rm -f "$muted"; start ;;
    off)     touch "$muted" ;;
    volume)  # Key Sounds stream volume. no arg: print %; "+5"/"-5": step; "40": set
             id=$(pactl -f json list sink-inputs 2>/dev/null | python3 -I -c '
import json,sys
for i in json.load(sys.stdin):
    if i["properties"].get("node.name")=="keysound.out": print(i["index"]); break')
             [[ -z $id ]] && { echo "keysound not running" >&2; exit 1; }
             if [[ -z $2 ]]; then
                 pactl -f json list sink-inputs | python3 -I -c '
import json,sys
for i in json.load(sys.stdin):
    if i["properties"].get("node.name")=="keysound.out":
        print(i["volume"]["front-left"]["value_percent"].rstrip("%")); break'
             else
                 [[ $2 == [+-]* ]] && v="$2%" || v="${2%%%}%"
                 pactl set-sink-input-volume "$id" "$v"
                 osd "KEYS // VOL $("$0" volume)%"
             fi ;;
    status)  running && { [[ -e $muted ]] && echo muted || echo on; } || echo stopped ;;
esac
