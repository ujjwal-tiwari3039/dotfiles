#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  osd.sh <vol-up|vol-down|vol-mute|mic-mute|bri-up|bri-down>
#  Changes volume/brightness AND shows an on-screen popup.
#
#  Preferred: swayosd (swayosd-server must be running; autostart does it).
#  Fallback : wpctl/brightnessctl + a swaync notification with a progress
#             bar. The "synchronous" hint makes each popup REPLACE the
#             previous one instead of stacking up.
# ──────────────────────────────────────────────────────────────────────
STEP=5
MAXVOL=150

if command -v swayosd-client >/dev/null && pgrep -x swayosd-server >/dev/null; then
    case $1 in
        vol-up)   swayosd-client --output-volume +$STEP --max-volume $MAXVOL ;;
        vol-down) swayosd-client --output-volume -$STEP ;;
        vol-mute) swayosd-client --output-volume mute-toggle ;;
        mic-mute) swayosd-client --input-volume mute-toggle ;;
        bri-up)   swayosd-client --brightness +$STEP ;;
        bri-down) swayosd-client --brightness -$STEP ;;
    esac
    exit 0
fi

# ── fallback ──────────────────────────────────────────────────────────
popup() {   # $1 title  $2 value(0-100)
    notify-send -a osd -u low -t 1200 \
        -h string:x-canonical-private-synchronous:osd \
        -h "int:value:$2" "$1" ""
}
vol()  { wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{printf "%d", $2*100}'; }
muted(){ wpctl get-volume "$1" | grep -q MUTED; }
bri()  { brightnessctl -c backlight -m | awk -F, '{gsub("%","",$4); print $4}'; }

case $1 in
    vol-up)   wpctl set-volume -l $(awk "BEGIN{print $MAXVOL/100}") @DEFAULT_AUDIO_SINK@ $STEP%+ ;;
    vol-down) wpctl set-volume @DEFAULT_AUDIO_SINK@ $STEP%- ;;
    vol-mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    mic-mute) wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
              muted @DEFAULT_AUDIO_SOURCE@ && popup "MIC // MUTED" 0 || popup "MIC // LIVE" 100
              exit 0 ;;
    bri-up)   brightnessctl -c backlight -q set $STEP%+ ;;
    bri-down) brightnessctl -c backlight -q set $STEP%- ;;
esac

case $1 in
    vol-*) v=$(vol); muted @DEFAULT_AUDIO_SINK@ && popup "VOL // MUTED" 0 || popup "VOL // ${v}%" "$v" ;;
    bri-*) b=$(bri); popup "BRI // ${b}%" "$b" ;;
esac
