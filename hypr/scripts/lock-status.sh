#!/usr/bin/env bash
# lock-status.sh [status|caps|media] : one-line readouts for hyprlock labels.
case ${1:-status} in
    status)
        bat=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
        ac=$(cat /sys/class/power_supply/ADP0/online 2>/dev/null)
        [[ $ac == 1 ]] && pwr="AC" || pwr="BAT"
        net=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
        echo "$pwr ${bat}% // NET ${net:-OFFLINE}" ;;
    caps)
        # any keyboard LED named *capslock* that's on
        for l in /sys/class/leds/*capslock*/brightness; do
            [[ $(cat "$l" 2>/dev/null) == 1 ]] && { echo "⚠ CAPS LOCK ON"; exit; }
        done
        echo "" ;;
    media)
        m=$(playerctl -i plasma-browser-integration metadata --format '{{status}}|{{artist}}|{{title}}' 2>/dev/null | head -1)
        IFS='|' read -r st ar ti <<<"$m"
        # Only real music (has an artist). Browser tabs report as players too,
        # and their titles shouldn't be readable on a lock screen.
        [[ $st == Playing && -n $ar ]] && echo "▸ $ar - ${ti:0:60}" || echo "" ;;
esac
