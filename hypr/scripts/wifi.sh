#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  wifi.sh [menu|toggle] : themed Wi-Fi menu (rofi + nmcli).
#  Replaces nmtui / nm-applet / nm-connection-editor for everyday use.
#
#   - lists nearby networks (strongest first) with signal bars + lock icon
#   - Enter on a network: connect (saved -> instant, secured -> asks the
#     password in a themed prompt, open -> connects)
#   - Enter on the connected network: disconnect / forget / details
#   - top rows: Wi-Fi on/off, rescan, advanced (nmtui in the themed terminal)
#
#  Colors + font come from the active theme (rofi imports colors.rasi);
#  icons and wording follow the theme too (LOCK= in theme/themes/*.conf).
# ──────────────────────────────────────────────────────────────────────
. ~/.config/hypr/scripts/_rofi_toggle.sh
. ~/.config/theme/out/colors.sh

# ── per-theme voice ───────────────────────────────────────────────────
case ${C_LOCK:-cyber} in
    sakura)    T_PROMPT="☁ wifi";        T_ON="♡ wifi is on · turn off";  T_OFF="☁ wifi is off · turn on"
               T_SCAN="✿ look again";    T_ADV="⚙ advanced";              T_CUR="♥"; T_LOCKED="🔒"; T_OPEN=" "
               T_PASS="♡ password for"; T_OK="connected ♡";              T_FAIL="couldn't connect…"
               BAR_ON="●"; BAR_OFF="○" ;;
    blackhole) T_PROMPT="◉ SIGNALS";     T_ON="◉ RECEIVER ON · power down"; T_OFF="◌ RECEIVER OFF · power up"
               T_SCAN="✦ SWEEP THE VOID"; T_ADV="⚙ ADVANCED";            T_CUR="◉"; T_LOCKED="🔒"; T_OPEN=" "
               T_PASS="◉ KEY FOR";       T_OK="SIGNAL LOCKED";            T_FAIL="SIGNAL LOST"
               BAR_ON="▮"; BAR_OFF="▯" ;;
    winter)    T_PROMPT="❄ wi-fi";       T_ON="❄ wi-fi on · turn off";     T_OFF="❅ wi-fi off · turn on"
               T_SCAN="❆ rescan";        T_ADV="⚙ advanced";              T_CUR="❄"; T_LOCKED="🔒"; T_OPEN=" "
               T_PASS="❄ password for";  T_OK="connected";                T_FAIL="connection frozen out"
               BAR_ON="▮"; BAR_OFF="▯" ;;
    console)   T_PROMPT="▶ SELECT NETWORK"; T_ON="● WI-FI ON · press to turn off"; T_OFF="○ WI-FI OFF · press to turn on"
               T_SCAN="↻ SEARCH AGAIN";  T_ADV="⚙ OPTIONS";               T_CUR="▶"; T_LOCKED="🔒"; T_OPEN=" "
               T_PASS="▶ PASSWORD FOR";  T_OK="CONNECTED · 1UP";          T_FAIL="GAME OVER · couldn't connect"
               BAR_ON="♥"; BAR_OFF="♡" ;;
    *)         T_PROMPT="◢◤ NET // SCAN"; T_ON="[ WIFI: ON ] power down";  T_OFF="[ WIFI: OFF ] power up"
               T_SCAN="[ RESCAN ]";      T_ADV="[ ADVANCED ]";            T_CUR="◢"; T_LOCKED="🔒"; T_OPEN=" "
               T_PASS="AUTH // KEY FOR"; T_OK="LINK ESTABLISHED";         T_FAIL="LINK FAILED"
               BAR_ON="▮"; BAR_OFF="▯" ;;
esac

theme='
window   { width: 560px; }
mainbox  { children: [ "inputbar", "message", "listview" ]; }
listview { lines: 11; scrollbar: false; }
message  { padding: 6px 12px; }
'
osd() { notify-send -a osd -u "${3:-low}" -t 2500 -h string:x-canonical-private-synchronous:wifi "$1" "${2:-}"; }
esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<<"$1"; }

bars() {   # $1 = signal 0..100 -> 4 bars, unlit ones dimmed
    local n=$(( ($1 + 12) / 25 )) out="" i
    (( n < 1 )) && n=1; (( n > 4 )) && n=4
    for i in 1 2 3 4; do
        if (( i <= n )); then out+="<span foreground='$C_PRIMARY'>$BAR_ON</span>"
        else out+="<span foreground='$C_FG_MUTED'>$BAR_OFF</span>"; fi
    done
    printf '%s' "$out"
}

connected_ssid() { nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{sub(/^yes:/, ""); print; exit}'; }

ask_password() {   # $1 = ssid
    rofi -dmenu -password -p "$T_PASS" -mesg "$(esc "$1")" -lines 0 \
        -theme-str 'window { width: 460px; } mainbox { children: [ "inputbar", "message" ]; } listview { enabled: false; }'
}

connect() {   # $1 = ssid, $2 = security
    local ssid=$1 sec=$2 out
    if nmcli -t -f name,type con show | grep -Fxq "$ssid:802-11-wireless"; then
        osd "$T_PROMPT" "$ssid …"
        out=$(nmcli con up id "$ssid" 2>&1) && { osd "$T_OK" "$ssid"; return; }
        # saved but failing (password changed?): ask again
        [[ -n $sec ]] || { osd "$T_FAIL" "$ssid" normal; return; }
        local pw; pw=$(ask_password "$ssid") || return
        nmcli con modify id "$ssid" wifi-sec.psk "$pw" >/dev/null 2>&1
        out=$(nmcli con up id "$ssid" 2>&1)
    elif [[ -z $sec ]]; then
        osd "$T_PROMPT" "$ssid …"
        out=$(nmcli dev wifi connect "$ssid" 2>&1)
    else
        local pw; pw=$(ask_password "$ssid") || return
        [[ -n $pw ]] || return
        osd "$T_PROMPT" "$ssid …"
        out=$(nmcli dev wifi connect "$ssid" password "$pw" 2>&1)
        # a failed first try leaves a half-made profile behind: remove it
        [[ $? -ne 0 ]] && nmcli con delete id "$ssid" >/dev/null 2>&1
    fi
    if nmcli -t -f active,ssid dev wifi | grep -Fxq "yes:$ssid"; then osd "$T_OK" "$ssid"
    else osd "$T_FAIL" "$ssid\n${out##*: }" normal; fi
}

current_menu() {   # actions for the network we're on
    local ssid=$1 ip choice
    ip=$(nmcli -g IP4.ADDRESS dev show "$(nmcli -t -f device,type dev | awk -F: '$2=="wifi"{print $1; exit}')" 2>/dev/null | head -1)
    choice=$(printf '%s\n' "Disconnect" "Forget this network" "Back" \
        | rofi -dmenu -i -no-custom -p "$T_CUR $(esc "$ssid")" -mesg "IP ${ip:-?}" \
            -theme-str 'window { width: 460px; } mainbox { children: [ "inputbar", "message", "listview" ]; } listview { lines: 3; }')
    case $choice in
        Disconnect)            nmcli con down id "$ssid" >/dev/null 2>&1 && osd "$T_PROMPT" "disconnected · $ssid" ;;
        "Forget this network") nmcli con delete id "$ssid" >/dev/null 2>&1 && osd "$T_PROMPT" "forgot · $ssid" ;;
        Back)                  exec "$0" menu ;;
    esac
}

menu() {
    rofi_toggle wifi || exit 0
    local radio; radio=$(nmcli radio wifi)
    local rows=() kinds=() ssids=() secs=()
    if [[ $radio == enabled ]]; then rows+=("$T_ON"); else rows+=("$T_OFF"); fi; kinds+=(toggle); ssids+=(""); secs+=("")
    rows+=("$T_SCAN"); kinds+=(scan); ssids+=(""); secs+=("")

    local cur=""
    if [[ $radio == enabled ]]; then
        cur=$(connected_ssid)
        # IN-USE:SIGNAL:SECURITY:SSID, strongest first, one row per name
        while IFS=$'\037' read -r inuse sig sec ssid; do   # \037 = unit separator: empty fields don't collapse like tabs do
            [[ -z $ssid ]] && continue
            local mark="  " lock="$T_OPEN"
            [[ $ssid == "$cur" ]] && mark="<span foreground='$C_SECONDARY'><b>$T_CUR</b></span> "
            [[ -n $sec ]] && lock="$T_LOCKED"
            local name; name=$(esc "$ssid"); [[ $ssid == "$cur" ]] && name="<b>$name</b>"
            rows+=("$mark$(bars "$sig")  $lock  $name   <span foreground='$C_FG_MUTED' size='small'>${sec:-open}</span>")
            kinds+=(net); ssids+=("$ssid"); secs+=("$sec")
        done < <(nmcli -t -e yes -f in-use,signal,security,ssid dev wifi list --rescan auto 2>/dev/null \
                 | awk '{
                     line = $0; gsub(/\\\\/, "\001", line); gsub(/\\:/, "\002", line)
                     n = split(line, f, ":")
                     ssid = f[4]; for (i = 5; i <= n; i++) ssid = ssid ":" f[i]
                     gsub(/\002/, ":", ssid); gsub(/\001/, "\\", ssid); gsub(/\002/, ":", f[3])
                     if (ssid == "") next
                     sec = f[3]; if (sec == "--") sec = ""
                     printf "%s\037%s\037%s\037%s\n", f[1], f[2], sec, ssid
                   }' | sort -t$'\037' -k2,2nr | awk -F'\037' '!seen[$4]++')
    fi
    rows+=("$T_ADV"); kinds+=(adv); ssids+=(""); secs+=("")

    local mesg="${cur:+$T_CUR $(esc "$cur")}"; [[ -z $mesg ]] && mesg=$([[ $radio == enabled ]] && echo "not connected" || echo "wi-fi is off")
    local idx
    idx=$(printf '%s\n' "${rows[@]}" | rofi -dmenu -i -no-custom -markup-rows -format i \
            -p "$T_PROMPT" -mesg "$mesg" -theme-str "$theme") || exit 0
    [[ -n $idx ]] || exit 0

    case ${kinds[$idx]} in
        toggle) if [[ $radio == enabled ]]; then nmcli radio wifi off && osd "$T_PROMPT" "off"
                else nmcli radio wifi on && osd "$T_PROMPT" "on"; sleep 2; exec "$0" menu; fi ;;
        scan)   nmcli dev wifi rescan >/dev/null 2>&1; sleep 1.5; exec "$0" menu ;;
        adv)    ghostty --class=tui.float -e nmtui & disown ;;
        net)    if [[ ${ssids[$idx]} == "$cur" ]]; then current_menu "$cur"
                else connect "${ssids[$idx]}" "${secs[$idx]}"; fi ;;
    esac
}

case ${1:-menu} in
    menu)   menu ;;
    toggle) if [[ $(nmcli radio wifi) == enabled ]]; then nmcli radio wifi off; osd "$T_PROMPT" "off"
            else nmcli radio wifi on; osd "$T_PROMPT" "on"; fi ;;
    *)      echo "usage: $0 menu|toggle"; exit 1 ;;
esac
