#!/usr/bin/env bash
# lock-status.sh [status|caps|media][-cute] : one-line readouts for hyprlock labels.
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
    # ── soft wording for the SAKURA lock screen ──
    status-cute)
        bat=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
        ac=$(cat /sys/class/power_supply/ADP0/online 2>/dev/null)
        [[ $ac == 1 ]] && pwr="⚡" || pwr="♥"
        net=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
        echo "$pwr ${bat}%  ·  ☁ ${net:-offline}" ;;
    caps-cute)
        for l in /sys/class/leds/*capslock*/brightness; do
            [[ $(cat "$l" 2>/dev/null) == 1 ]] && { echo "☁ psst… caps lock is on"; exit; }
        done
        echo "" ;;
    media-cute)
        out=$("$0" media); [[ -n $out ]] && echo "♪ ${out#▸ }" || echo "" ;;
    # ── cosmic wording for the BLACK HOLE lock screen ──
    status-void)
        bat=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
        ac=$(cat /sys/class/power_supply/ADP0/online 2>/dev/null)
        [[ $ac == 1 ]] && pwr="⚡" || pwr="◉"
        net=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
        echo "$pwr ${bat}%  ·  ✦ ${net:-VOID}" ;;
    caps-void)
        for l in /sys/class/leds/*capslock*/brightness; do
            [[ $(cat "$l" 2>/dev/null) == 1 ]] && { echo "◉  CAPS LOCK ENGAGED"; exit; }
        done
        echo "" ;;
    media-void)
        out=$("$0" media); [[ -n $out ]] && echo "✦ ${out#▸ }" || echo "" ;;
    # ── frosty wording for the WINTER FROST lock screen ──
    status-frost)
        bat=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
        ac=$(cat /sys/class/power_supply/ADP0/online 2>/dev/null)
        [[ $ac == 1 ]] && pwr="⚡" || pwr="❄"
        net=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
        echo "$pwr ${bat}%  ·  ❅ ${net:-offline}" ;;
    caps-frost)
        for l in /sys/class/leds/*capslock*/brightness; do
            [[ $(cat "$l" 2>/dev/null) == 1 ]] && { echo "❄  caps lock is on"; exit; }
        done
        echo "" ;;
    media-frost)
        out=$("$0" media); [[ -n $out ]] && echo "♪ ${out#▸ }" || echo "" ;;
    # ── game wording for the MINT CONSOLE lock screen ──
    status-console)
        bat=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
        ac=$(cat /sys/class/power_supply/ADP0/online 2>/dev/null)
        [[ $ac == 1 ]] && pwr="⚡" || pwr="♥"
        net=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
        echo "$pwr ${bat}%  ·  ★ ${net:-offline}" ;;
    caps-console)
        for l in /sys/class/leds/*capslock*/brightness; do
            [[ $(cat "$l" 2>/dev/null) == 1 ]] && { echo "▲ CAPS LOCK ON"; exit; }
        done
        echo "" ;;
    media-console)
        out=$("$0" media); [[ -n $out ]] && echo "♪ ${out#▸ }" || echo "" ;;
esac
