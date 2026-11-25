#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  record.sh <region|screen> [audio] : toggle screen recording.
#  Running it while a recording is active STOPS it (any mode).
#  Output: ~/Videos/Recordings/rec_<date>.mp4
#  The bar shows "● REC mm:ss" while wf-recorder runs (waybar/scripts/recording.sh).
#
#  Encoder: libx264 on the CPU. (NVIDIA's VA-API driver only decodes, so
#  hardware encoding would need NVENC via gpu-screen-recorder, an option for later.)
# ──────────────────────────────────────────────────────────────────────
. ~/.config/theme/out/colors.sh   # palette colors: $C_BG, $C_PRIMARY, $C_CRIT ...
DIR="$HOME/Videos/Recordings"
mkdir -p "$DIR"

# ── stop ──────────────────────────────────────────────────────────────
if pgrep -x wf-recorder >/dev/null; then
    pkill -INT -x wf-recorder           # SIGINT = finish file cleanly
    sleep 0.5
    last=$(ls -t "$DIR"/rec_*.mp4 2>/dev/null | head -1)
    ( act=$(notify-send -a recorder "REC // STOPPED" "${last/#$HOME/\~}" -A "open=OPEN FOLDER" -A "play=PLAY")
      case $act in open) xdg-open "$DIR" ;; play) xdg-open "$last" ;; esac ) & disown
    exit 0
fi

# ── start ─────────────────────────────────────────────────────────────
mode=${1:-region}
file="$DIR/rec_$(date +%Y-%m-%d_%H-%M-%S).mp4"
args=(-f "$file" -c libx264 -p preset=veryfast -p crf=23)

case $mode in
    region)
        geom=$(slurp -d -b "${C_BG#\#}88" -c "${C_CRIT#\#}ff" -s "${C_CRIT#\#}14" -w 1) || exit 0
        args+=(-g "$geom") ;;
    screen)
        args+=(-o "$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')") ;;
esac

if [[ $2 == audio ]]; then
    # record what you HEAR: the ".monitor" of the default output device
    args+=(--audio="$(pactl get-default-sink).monitor")
fi

notify-send -a recorder -t 1500 "REC // ${mode^^}${2:+ + AUDIO}" "press the same key again to stop"
wf-recorder "${args[@]}" >/dev/null 2>&1 & disown
