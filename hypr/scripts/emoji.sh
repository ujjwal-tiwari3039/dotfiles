#!/usr/bin/env bash
# emoji.sh : rofi-emoji picker.
# -emoji-mode insert : types the emoji into the focused window (wtype)
#                      and also puts it on the clipboard.
. ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle emoji || exit 0
if [[ ! -e /usr/lib/rofi/emoji.so ]]; then
    notify-send -u critical "EMOJI" "rofi-emoji is not installed:\nsudo pacman -S rofi-emoji"
    exit 1
fi
exec rofi -show emoji -modes emoji -emoji-mode insert -mesg "ENTER type + copy"
