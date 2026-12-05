#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  powermenu.sh : [ LOCK ] [ SUSPEND ] [ LOGOUT ] [ REBOOT ] [ SHUTDOWN ]
#  A one-row rofi menu.  Arrows/mouse + Enter, or press the letter:
#     L lock   S suspend   E exit (logout)   R reboot   P power off
#  Reboot / shutdown / logout ask for confirmation (Y / N).
# ──────────────────────────────────────────────────────────────────────
. ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle powermenu || exit 0

# Shared rofi look for both menus: one horizontal row, no search box.
row_theme='
window    { width: 720px; y-offset: 0; }
mainbox   { children: [ "message", "listview" ]; }
listview  { columns: 5; lines: 1; layout: vertical; scrollbar: false; padding: 10px; spacing: 8px; fixed-columns: true; }
element   { padding: 12px 0; border: 1px; border-color: @border; }
element selected { background-color: @primary; border-color: @primary; text-color: @bg; }
element-text { horizontal-align: 0.5; }
message   { padding: 6px 12px; }
'

ask() {   # $1 = question  -> returns 0 on yes
    local r
    r=$(printf '%s\n' "[ YES ]" "[ NO ]" | rofi -dmenu -i -no-custom -p "" \
        -theme-str "$row_theme listview { columns: 2; } window { width: 360px; }" \
        -mesg "$1  //  Y / N" -kb-custom-1 y -kb-custom-2 n -selected-row 1)
    local code=$?
    [[ $code == 10 || $r == "[ YES ]" ]]
}

uptime_s=$(uptime -p | sed 's/up //')
choice=$(printf '%s\n' "[ LOCK ]" "[ SUSPEND ]" "[ LOGOUT ]" "[ REBOOT ]" "[ SHUTDOWN ]" \
    | rofi -dmenu -i -no-custom -p "" -theme-str "$row_theme" \
        -mesg "POWER // up $uptime_s  //  L S E R P" \
        -kb-custom-1 l -kb-custom-2 s -kb-custom-3 e -kb-custom-4 r -kb-custom-5 p)
code=$?
case $code in
    10) choice="[ LOCK ]" ;;  11) choice="[ SUSPEND ]" ;;  12) choice="[ LOGOUT ]" ;;
    13) choice="[ REBOOT ]" ;; 14) choice="[ SHUTDOWN ]" ;;
    0)  ;;                      # Enter on a highlighted entry
    *)  exit 0 ;;               # Esc
esac

case $choice in
    "[ LOCK ]")     pidof hyprlock || hyprlock ;;
    "[ SUSPEND ]")  systemctl suspend ;;          # hypridle locks first (before_sleep_cmd)
    "[ LOGOUT ]")   ask "LOGOUT?"   && hyprctl dispatch 'hl.dsp.exit()' ;;
    "[ REBOOT ]")   ask "REBOOT?"   && systemctl reboot ;;
    "[ SHUTDOWN ]") ask "SHUTDOWN?" && systemctl poweroff ;;
esac
