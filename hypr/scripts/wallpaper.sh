#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  wallpaper.sh menu | random | restore | set <file>
#
#  menu    : rofi grid with thumbnails of everything in $WALLDIR (recursive)
#  random  : pick a random one
#  restore : re-apply the last one (used at login)
#  set     : apply a specific file
#
#  How it works:
#   - awww-daemon draws the wallpaper; `awww img` sends it a new image
#     with an animated transition ("grow" = expanding circle from cursor).
#   - the current choice is remembered in ~/.cache/wallpaper/current
#   - a 1920x1200 PNG copy (lock.png) is made for hyprlock's background
# ──────────────────────────────────────────────────────────────────────
WALLDIR="$HOME/Pictures/Wallpapers"
CACHE="$HOME/.cache/wallpaper"
THUMBS="$CACHE/thumbs"
mkdir -p "$THUMBS"

list() { find -L "$WALLDIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort; }

apply() {   # $1 = file, $2 = transition type
    local f=$1 type=${2:-grow}
    [[ -f $f ]] || { notify-send -u critical "WALLPAPER" "not found: $f"; exit 1; }

    # make sure the daemon is up (it may still be starting at login)
    pgrep -x awww-daemon >/dev/null || { awww-daemon >/dev/null 2>&1 & disown; }
    for _ in $(seq 20); do awww query >/dev/null 2>&1 && break; sleep 0.1; done

    # transition origin = mouse cursor. awww measures y from the BOTTOM edge,
    # Hyprland from the top, so flip it.
    local pos="center"
    if read -r cx cy < <(hyprctl cursorpos 2>/dev/null | tr -d ','); then
        local mh; mh=$(hyprctl monitors -j | jq '.[] | select(.focused) | .height')
        [[ -n $cx && -n $mh ]] && pos="$cx,$((mh - cy))"
    fi

    awww img "$f" \
        --transition-type "$type" --transition-pos "$pos" \
        --transition-duration 0.7 --transition-fps 165 \
        --transition-bezier 0.2,0,0,1 --resize crop

    ln -sf "$f" "$CACHE/current"
    # lock-screen copy in the background (big JPEGs take a moment to convert)
    ( magick "$f" -resize '1920x1200^' -gravity center -extent 1920x1200 "$CACHE/lock.png.tmp.png" \
        && mv "$CACHE/lock.png.tmp.png" "$CACHE/lock.png" ) >/dev/null 2>&1 & disown
}

thumb() {   # cached 320px thumbnail path for $1 (rebuilt when the image changes)
    local key; key=$(printf '%s' "$1" | md5sum | cut -c1-16)
    local t="$THUMBS/$key.png"
    [[ $t -nt $1 ]] || magick "$1"[0] -thumbnail '320x200^' -gravity center -extent 320x200 "$t" 2>/dev/null
    echo "$t"
}

case ${1:-menu} in
    set)     apply "$2" ;;
    restore) [[ -e $CACHE/current ]] && apply "$(readlink -f "$CACHE/current")" simple \
                 || apply "$WALLDIR/cyber/grid.png" simple ;;
    random)  cur=$(readlink -f "$CACHE/current" 2>/dev/null)
             f=$(list | grep -vxF "$cur" | shuf -n1)
             apply "$f" wipe ;;
    menu)
        pkill -x rofi && exit 0
        mapfile -t files < <(list)
        # rofi dmenu rows: "label\0icon\x1f<thumbnail>" shows an image per row
        sel=$(for f in "${files[@]}"; do
                  name=${f#"$WALLDIR"/}; printf '%s\0icon\x1f%s\n' "${name%.*}" "$(thumb "$f")"
              done | rofi -dmenu -i -p "WALL" -show-icons -format i \
                  -mesg "ENTER apply  //  ${#files[@]} images in ${WALLDIR/#$HOME/\~}" \
                  -theme-str '
                    window   { width: 1000px; }
                    listview { columns: 4; lines: 3; flow: horizontal; spacing: 8px; padding: 10px; }
                    element  { orientation: vertical; padding: 6px; border: 1px; border-color: @border; }
                    element selected { border-color: @primary; }
                    element-icon { size: 200px; margin: 0; }
                    element-text { horizontal-align: 0.5; }')
        [[ -n $sel ]] && apply "${files[$sel]}" grow ;;
    *) echo "usage: $0 menu|random|restore|set <file>"; exit 1 ;;
esac
