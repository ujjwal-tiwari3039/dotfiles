#!/usr/bin/env bash
# Minimal power menu (temporary). Phase 5 replaces this with a themed one.
# rofi -dmenu reads choices from stdin and prints the one you pick.
choice=$(printf '%s\n' "LOCK" "SUSPEND" "LOGOUT" "REBOOT" "SHUTDOWN" \
    | rofi -dmenu -i -p "POWER //")
case "$choice" in
    LOCK)     pidof hyprlock || hyprlock ;;
    SUSPEND)  (pidof hyprlock || hyprlock &) ; sleep 1 ; systemctl suspend ;;
    LOGOUT)   hyprctl dispatch 'hl.dsp.exit()' ;;
    REBOOT)   systemctl reboot ;;
    SHUTDOWN) systemctl poweroff ;;
esac
