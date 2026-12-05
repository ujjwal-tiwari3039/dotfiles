#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  screenshot.sh <target> <action>
#     target : region | window | screen | menu
#     action : copy   | save   | edit
#
#  copy : clipboard only
#  save : clipboard AND ~/Pictures/Screenshots/shot_<date>.png
#  edit : open in satty (annotate), Enter there copies, Ctrl+S saves
#
#  After a save, the notification offers ANNOTATE / OPEN buttons.
#  Tools: grim (capture), slurp (select area), hyprpicker -r -z (freeze).
# ──────────────────────────────────────────────────────────────────────
. ~/.config/theme/out/colors.sh   # palette colors: $C_BG, $C_PRIMARY, $C_CRIT ...
DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR"
file="$DIR/shot_$(date +%Y-%m-%d_%H-%M-%S).png"
tmp="${XDG_RUNTIME_DIR:-/tmp}/screenshot-tmp.png"

target=${1:-region}
action=${2:-copy}

# ── menu: pick target+action from a rofi list ─────────────────────────
if [[ $target == menu ]]; then
    . ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle screenshot || exit 0
    choice=$(printf '%s\n' \
        "REGION  // copy" "REGION  // save" "REGION  // annotate" \
        "WINDOW  // copy" "WINDOW  // save" "WINDOW  // annotate" \
        "SCREEN  // copy" "SCREEN  // save" "SCREEN  // annotate" \
        | rofi -dmenu -i -p "SHOT" -mesg "save = clipboard + ~/Pictures/Screenshots")
    [[ -z $choice ]] && exit 0
    t=$(awk '{print tolower($1)}' <<<"$choice")
    a=$(awk '{print $3}' <<<"$choice"); [[ $a == annotate ]] && a=edit
    sleep 0.2   # let rofi disappear so it isn't in the shot
    exec "$0" "$t" "$a"
fi

# ── capture into $tmp ─────────────────────────────────────────────────
case $target in
    region)
        pidof slurp >/dev/null && exit 0          # already selecting
        pkill -x hyprpicker 2>/dev/null || true   # clear any stray freeze overlay
        freeze=""
        trap '[[ -n $freeze ]] && kill "$freeze" 2>/dev/null' EXIT
        hyprpicker -r -z & freeze=$!              # freeze the screen while you drag
        sleep 0.1
        geom=$(slurp -d -b "${C_BG#\#}88" -c "${C_PRIMARY#\#}ff" -s "${C_PRIMARY#\#}14" -w 1)
        [[ -z $geom ]] && exit 0                  # Esc pressed (trap kills $freeze)
        grim -g "$geom" "$tmp"
        kill "$freeze" 2>/dev/null; freeze="" ;;
    window)
        # geometry of the focused window from Hyprland, as "x,y wxh"
        geom=$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
        [[ $geom == "null"* || -z $geom ]] && { notify-send "SHOT" "no active window"; exit 1; }
        grim -g "$geom" "$tmp" ;;
    screen)
        # only the monitor the cursor is on
        mon=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
        grim -o "$mon" "$tmp" ;;
    *) echo "usage: $0 region|window|screen|menu copy|save|edit"; exit 1 ;;
esac
[[ -s $tmp ]] || { notify-send -u critical "SHOT // FAILED" "capture failed"; exit 1; }

# ── do something with it ─────────────────────────────────────────────
case $action in
    copy)
        wl-copy < "$tmp"
        notify-send -a screenshot -i "$tmp" "SHOT // ${target^^}" "copied to clipboard" ;;
    save)
        mv "$tmp" "$file"
        wl-copy < "$file"
        # Background: wait for a button press on the notification (non-blocking for you)
        (
            act=$(notify-send -a screenshot -i "$file" "SHOT // ${target^^} // SAVED" \
                    "${file/#$HOME/\~}" -A "edit=ANNOTATE" -A "open=OPEN FOLDER")
            case $act in
                edit) satty --filename "$file" --output-filename "$file" ;;
                open) xdg-open "$DIR" ;;
            esac
        ) & disown ;;
    edit)
        if ! command -v satty >/dev/null; then
            notify-send -u critical "SHOT" "satty is not installed:\nsudo pacman -S satty"; exit 1
        fi
        satty --filename "$tmp" ;;   # output path & behavior: ~/.config/satty/config.toml
esac
