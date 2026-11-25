#!/usr/bin/env bash
# Waybar custom/recording: show "● REC mm:ss" while wf-recorder runs.
# Prints JSON {"text","class","tooltip"}; empty text = module hidden.
pid=$(pgrep -x wf-recorder | head -1)
if [[ -z $pid ]]; then
    echo '{"text": ""}'
    exit 0
fi
secs=$(ps -o etimes= -p "$pid" | tr -d ' ')
t=$(printf '%02d:%02d' $((secs / 60)) $((secs % 60)))
# alternate the CSS class every second for a hard blink
if (( secs % 2 )); then cls="blink"; else cls="on"; fi
printf '{"text": "● REC %s", "class": "%s", "tooltip": "Recording // click to stop"}\n' "$t" "$cls"
