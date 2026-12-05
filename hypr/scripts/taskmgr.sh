#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  taskmgr.sh [filter] : Ctrl+Shift+Esc task manager, styled by the theme.
#
#  btop in a floating ghostty window: CPU / GPU / memory / network graphs
#  + process list (sort, filter, tree, kill). Its colors, corners and graph
#  style come from the active theme (theme/build.sh -> ~/.config/btop/).
#  Falls back to htop (themed through the terminal palette) if btop is
#  missing:  sudo pacman -S btop
#
#  Press the key again to close it. Inside btop:
#    f filter   e tree view   k/Del kill   t terminate   ←/→ sort column
#    m cycle box layouts   Esc menu / options   q quit
# ──────────────────────────────────────────────────────────────────────
CLASS="sugrx.taskmgr"

# toggle: already open -> close it (by its own PID, so nothing else is touched)
pids=$(hyprctl clients -j | jq -r --arg c "$CLASS" '.[] | select(.class == $c) | .pid')
if [[ -n $pids ]]; then
    kill $pids 2>/dev/null
    exit 0
fi

. ~/.config/theme/out/colors.sh
case ${C_LOCK:-cyber} in
    sakura)    title="✿  task manager" ;;
    blackhole) title="◉  EVENT HORIZON // PROCESSES" ;;
    winter)    title="❄  frost // processes" ;;
    console)   title="▶  task manager // player 1" ;;
    *)         title="◢◤ TASK MANAGER // SYS.PROC" ;;
esac

if command -v btop >/dev/null; then
    cmd=(btop); [[ -n $1 ]] && cmd+=(--filter "$1")
else
    cmd=(htop)
    notify-send -a osd -u low -t 4000 "TASK MANAGER // htop" "install the themed one:  sudo pacman -S btop"
fi
setsid -f ghostty --class="$CLASS" --title="$title" -e "${cmd[@]}" >/dev/null 2>&1
