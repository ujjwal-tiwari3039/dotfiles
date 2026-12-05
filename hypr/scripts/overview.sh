#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  overview.sh : Super+Tab workspace overview.
#  1) hyprexpo plugin loaded  -> its zoomed-out grid of all workspaces
#  2) otherwise (fallback)    -> rofi list of every open window, grouped
#     by workspace; Enter jumps to that window.
#  Install the plugin with ~/.config/setup.sh
# ──────────────────────────────────────────────────────────────────────
if hyprctl plugin list 2>/dev/null | grep -qi hyprexpo; then
    # plugins expose their dispatchers under hl.plugin.<name> in Lua configs;
    # the classic "hyprexpo:expo" name is tried second for compatibility.
    out=$(hyprctl dispatch 'hl.plugin.hyprexpo.expo("toggle")' 2>&1)
    [[ $out == ok* ]] && exit 0
    out=$(hyprctl dispatch 'hl.dsp.global("hyprexpo:expo toggle")' 2>&1)
    [[ $out == ok* ]] && exit 0
fi

. ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle overview || exit 0

# Fallback: every window as "[WS] class  title", sorted by workspace.
# -format i returns the selected row index; we map it back to the window address.
mapfile -t addr < <(hyprctl clients -j | jq -r 'sort_by(.workspace.id) | .[] | select(.mapped) | .address')
sel=$(hyprctl clients -j | jq -r '
        sort_by(.workspace.id) | .[] | select(.mapped)
        | "[\(.workspace.name | if test("^special") then "SP" else (tonumber? // .) | tostring | if length < 2 then "0"+. else . end end)]  \(.class | .[0:18] | . + " " * (18 - length))  \(.title)"' \
    | rofi -dmenu -i -p "WIN" -no-custom -format i \
        -mesg "OVERVIEW // ${#addr[@]} windows  //  ENTER jump  //  grid view: install hyprexpo via ~/.config/setup.sh")
[[ -n $sel ]] && hyprctl dispatch "hl.dsp.focus({ window = \"address:${addr[$sel]}\" })" >/dev/null
