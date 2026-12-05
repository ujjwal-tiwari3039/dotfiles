#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  clipboard.sh : browse clipboard history (cliphist) in rofi.
#
#  How history is collected: autostart runs
#     wl-paste --type text  --watch cliphist store
#     wl-paste --type image --watch cliphist store
#  i.e. every time something is copied, it's stored in a local database.
#
#  Keys inside the menu:
#     Enter          copy the entry back to the clipboard
#     Alt+D          delete the selected entry
#     Alt+Shift+D    wipe the whole history
# ──────────────────────────────────────────────────────────────────────
. ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle clipboard || exit 0

while true; do
    # -display-columns 2: cliphist lines are "ID<TAB>text"; only show the text
    sel=$(cliphist list | rofi -dmenu -i -p "CLIP" \
            -display-columns 2 \
            -kb-custom-1 "Alt+d" -kb-custom-2 "Alt+D" \
            -mesg "ENTER copy  //  ALT+D delete  //  ALT+SHIFT+D wipe all")
    code=$?   # rofi exit code: 0 = Enter, 10 = custom-1, 11 = custom-2, 1 = Esc

    case $code in
        0)  [[ -n $sel ]] && cliphist decode <<<"$sel" | wl-copy
            exit 0 ;;
        10) [[ -n $sel ]] && cliphist delete <<<"$sel"
            continue ;;                     # reopen the list after deleting
        11) cliphist wipe
            notify-send "CLIPBOARD // WIPED" "History cleared"
            exit 0 ;;
        *)  exit 0 ;;
    esac
done
