#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  theme.sh next | prev | set <name> | list | current
#  Switch the whole desktop theme (Super+Ctrl+Space = next).
#
#  Themes live in ~/.config/theme/themes/<name>.conf. The active one is
#  the symlink ~/.config/theme/palette.conf -> themes/<name>.conf.
#  Switching = move the symlink, run build.sh (colors, shapes, keyboard
#  RGB, reloads), then put on that theme's wallpaper.
#
#  Each theme remembers the wallpaper you last used with it
#  (~/.cache/theme/wall-<name>); first time it uses WALLPAPER= from its file.
#  Add a theme: copy a .conf in themes/, change it, press the key.
# ──────────────────────────────────────────────────────────────────────
TDIR="$HOME/.config/theme"
CACHE="$HOME/.cache/theme"; mkdir -p "$CACHE"
mapfile -t themes < <(find "$TDIR/themes" -maxdepth 1 -name '*.conf' -printf '%f\n' | sed 's/\.conf$//' | sort)

current() { basename "$(readlink "$TDIR/palette.conf")" .conf; }
val() {   # val <theme> <KEY> -> value without inline comment
    sed -n "s/^$2=//p" "$TDIR/themes/$1.conf" | head -1 | sed -E 's/[[:space:]]+#.*$//; s/[[:space:]]+$//'
}
osd() { notify-send -a osd -u low -t 1800 -h string:x-canonical-private-synchronous:theme "$1" "${2:-}"; }

apply() {
    local new=$1 old; old=$(current)
    [[ -f $TDIR/themes/$new.conf ]] || { osd "THEME // NOT FOUND" "$new"; exit 1; }

    # one switch at a time (mashing the key would run builds in parallel)
    exec 9>"$CACHE/lock"; flock -n 9 || exit 0

    # remember the wallpaper of the theme we're leaving
    [[ -n $old && $old != "$new" ]] && readlink -f "$HOME/.cache/wallpaper/current" > "$CACHE/wall-$old" 2>/dev/null

    ln -sfn "themes/$new.conf" "$TDIR/palette.conf"

    # pick this theme's wallpaper: the remembered one, else its default
    local wall; wall=$(cat "$CACHE/wall-$new" 2>/dev/null)
    [[ -f $wall ]] || wall=$(val "$new" WALLPAPER); wall=${wall/#\~/$HOME}

    # draw wallpapers only if this theme's set doesn't exist yet (saves ~5 s)
    # Close fd 9 (9>&-) for child scripts so background daemons (waybar, swayosd,
    # awww-daemon, magick) don't inherit the flock and block future theme switches.
    local flags=()
    [[ -n $wall && -f $wall ]] && flags+=(--no-wallpapers)
    THEME_SWITCH=1 "$TDIR/build.sh" "${flags[@]}" 9>&- >"$CACHE/build.log" 2>&1 \
        || { osd "THEME // BUILD FAILED" "see ~/.cache/theme/build.log"; exit 1; }
    [[ -z $wall || ! -f $wall ]] && { wall=$(val "$new" WALLPAPER); wall=${wall/#\~/$HOME}; }
    [[ -f $wall ]] && "$HOME/.config/hypr/scripts/wallpaper.sh" set "$wall" 9>&-

    osd "THEME // $(val "$new" NAME)" "$(( ${#themes[@]} )) themes  //  Super+Ctrl+Space = next" 9>&-
}

step() {   # step +1 / -1 through the sorted list
    local cur i n=${#themes[@]}; cur=$(current)
    for i in "${!themes[@]}"; do [[ ${themes[$i]} == "$cur" ]] && break; done
    [[ ${themes[$i]} == "$cur" ]] || i=0
    apply "${themes[$(( (i + $1 + n) % n ))]}"
}

case ${1:-next} in
    next)    step 1 ;;
    prev)    step -1 ;;
    set)     apply "$2" ;;
    list)    printf '%s\n' "${themes[@]}" ;;
    current) current ;;
    *) echo "usage: $0 next|prev|set <name>|list|current"; exit 1 ;;
esac
