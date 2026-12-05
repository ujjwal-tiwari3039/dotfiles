#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  cleaner.sh            scan, show what can be freed, ask, then clean
#  cleaner.sh --scan     only show sizes (changes nothing)
#  cleaner.sh --popup    open in a floating terminal (keybind / panel)
#
#  Cleans only things that rebuild or re-download by themselves:
#   PKG    pacman cache: old versions + uninstalled packages   (sudo)
#   AUR    yay build folders
#   LOGS   systemd journal older than 2 weeks                  (sudo)
#   DEV    go-build, pip, uv caches
#   WEB    Brave cache (only while Brave is closed)
#   THUMB  thumbnails
#   TRASH  ~/.local/share/Trash
#   ORPH   packages nothing depends on (asked separately)       (sudo)
#  Never touched: shader caches (games would stutter), configs, profiles.
# ──────────────────────────────────────────────────────────────────────
C=$HOME/.cache
if [[ $1 == --popup ]]; then
    exec ghostty --class=tui.float -e bash -c "$0; echo; read -rsn1 -p 'press any key to close'"
fi

cy=$'\e[1;36m'; mg=$'\e[1;35m'; dim=$'\e[2m'; yl=$'\e[1;33m'; rs=$'\e[0m'
human() { numfmt --to=iec --suffix=B "${1:-0}"; }
bytes() { du -sb "$@" 2>/dev/null | awk '{s+=$1} END{print s+0}'; }

# pacman: cached files that aren't the installed version (= what `pacman -Sc` deletes)
pkg_old() {
    python3 -I - <<'EOF'
import os, subprocess
keep = {f"{n}-{v}-" for n, v in (l.split() for l in subprocess.run(
        ["pacman", "-Q"], capture_output=True, text=True).stdout.splitlines())}
d = "/var/cache/pacman/pkg"; tot = 0
for f in os.listdir(d):
    if ".pkg.tar" not in f or f.endswith(".sig"): continue
    if not any(f.startswith(k) and f[len(k):].count("-") == 0 for k in keep):
        tot += os.path.getsize(os.path.join(d, f))
print(tot)
EOF
}
journal() { journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMGT]' | numfmt --from=iec; }

brave_open() { pgrep -x brave >/dev/null || pgrep -f '/opt/brave' >/dev/null; }

echo "${cy}◢◤ CLEANER // scanning...${rs}"
declare -A SZ
SZ[PKG]=$(pkg_old)
SZ[AUR]=$(bytes "$C"/yay/*/)
SZ[LOGS]=$(journal)            # total; vacuum keeps the last 2 weeks
SZ[DEV]=$(bytes "$C/go-build" "$C/pip" "$C/uv")
SZ[WEB]=$(bytes "$C/BraveSoftware")
SZ[THUMB]=$(bytes "$C/thumbnails")
SZ[TRASH]=$(bytes "$HOME/.local/share/Trash")
# build tools setup.sh / hyprpm need (overview plugin) stay, even if pacman calls them orphans
KEEP=" meson go go-tools cmake extra-cmake-modules cpio pkgconf "
mapfile -t ORPH < <(pacman -Qdtq 2>/dev/null | while read -r p; do [[ $KEEP == *" $p "* ]] || echo "$p"; done)

total=0
printf '\n'
row() { printf "  ${mg}%-6s${rs} %9s  ${dim}%s${rs}\n" "$1" "$(human "${SZ[$1]}")" "$2"; total=$((total + ${SZ[$1]:-0})); }
row PKG   "old/uninstalled package files (keeps installed versions)"
row AUR   "yay build folders"
row LOGS  "system journal (keeps last 2 weeks)"
row DEV   "go-build, pip, uv"
if brave_open; then printf "  ${mg}%-6s${rs} %9s  ${yl}%s${rs}\n" WEB "$(human "${SZ[WEB]}")" "skipped: close Brave first"; SZ[WEB]=0
else row WEB "Brave cache (logins/history are NOT touched)"; fi
row THUMB "file thumbnails"
row TRASH "trash"
printf "  ${cy}%-6s %9s${rs}  ${dim}(up to; logs keep 2 weeks)${rs}\n" TOTAL "$(human $total)"
printf "  ${mg}%-6s${rs} %9s  ${dim}%s${rs}\n" ORPH "${#ORPH[@]} pkgs" "unused dependencies (asked separately)"
[[ $1 == --scan ]] && exit 0

echo
read -rp "${cy}Clean everything above (not ORPH)? [y/N] ${rs}" a
if [[ $a == [yY]* ]]; then
    echo "${dim}sudo is needed for PKG + LOGS${rs}"
    sudo pacman -Sc --noconfirm >/dev/null && echo "  ✓ PKG"
    sudo journalctl --vacuum-time=2weeks >/dev/null 2>&1 && echo "  ✓ LOGS"
    rm -rf "$C"/yay/*/ && echo "  ✓ AUR"
    { command -v go >/dev/null && go clean -cache; rm -rf "$C/pip" "$C/uv" "$C/go-build"; } 2>/dev/null; echo "  ✓ DEV"
    if ! brave_open; then rm -rf "$C/BraveSoftware" && echo "  ✓ WEB"; fi
    rm -rf "$C/thumbnails" && echo "  ✓ THUMB"
    rm -rf "$HOME/.local/share/Trash/files" "$HOME/.local/share/Trash/info" && echo "  ✓ TRASH"
fi

if (( ${#ORPH[@]} )); then
    echo; echo "${cy}Unused packages:${rs} ${ORPH[*]}"
    read -rp "${cy}Remove these? [y/N] ${rs}" a
    [[ $a == [yY]* ]] && sudo pacman -Rns --noconfirm "${ORPH[@]}" && echo "  ✓ ORPH"
fi

echo; echo "${cy}◢◤ DONE${rs}  free space now: $(df -h --output=avail / | tail -1 | tr -d ' ')"
notify-send -a osd -u low -t 2500 "CLEANER // DONE" "free: $(df -h --output=avail / | tail -1 | tr -d ' ')" 2>/dev/null
