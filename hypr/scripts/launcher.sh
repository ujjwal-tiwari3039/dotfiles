#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  launcher.sh [drun|run|calc] : open rofi on a given tab.
#  Pressing the key again while rofi is open closes it (toggle).
#  Tabs available: APPS (drun), CALC (if rofi-calc installed), RUN.
# ──────────────────────────────────────────────────────────────────────
start=${1:-drun}
. ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle "launcher-$start" || exit 0
modes="drun,run"
calc_opts=()
if [[ -e /usr/lib/rofi/calc.so ]]; then
    modes="drun,calc,run"
    # Enter in CALC copies the result to the clipboard.
    calc_opts=(-no-show-match -no-sort -calc-command "echo -n '{result}' | wl-copy")
elif [[ $start == calc ]]; then
    notify-send -u critical "LAUNCHER // CALC" "rofi-calc is not installed:\nsudo pacman -S rofi-calc"
    exit 1
fi

# Unknown argument -> fall back to apps
[[ ",$modes," == *",$start,"* ]] || start=drun

exec rofi -show "$start" -modes "$modes" "${calc_opts[@]}"
