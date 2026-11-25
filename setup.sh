#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  CYBER MACHINE // one-time setup                                  ║
# ║  Run:  ~/.config/setup.sh        (asks for your sudo password once)║
# ║  Safe to re-run any time: it skips what's already done.           ║
# ╚══════════════════════════════════════════════════════════════════╝
#  1. installs the packages the dotfiles use (official repos only)
#  2. builds the hyprexpo overview plugin with hyprpm (Super+Tab grid)
#  3. starts the new services and checks every piece
set -u
C='\e[36m'; G='\e[32m'; R='\e[31m'; Y='\e[33m'; N='\e[0m'
step() { echo -e "\n${C}▸ $*${N}"; }
ok()   { echo -e "  ${G}[ OK ]${N} $*"; }
bad()  { echo -e "  ${R}[FAIL]${N} $*"; FAILS=$((FAILS+1)); }
FAILS=0

# ── 1. packages ───────────────────────────────────────────────────────
#   rofi-calc   calculator tab in the launcher (Super+Alt+C)
#   rofi-emoji  emoji picker (Super+.)
#   satty       screenshot annotation (Shift+Print, notification button)
#   bluez-utils bluetoothctl: BT toggle in bar + control center
#   swayosd     volume / brightness popups
#   hyprpm      Hyprland plugin manager (overview plugin)
PKGS=(rofi-calc rofi-emoji satty bluez-utils swayosd hyprpm)
step "Installing packages: ${PKGS[*]}"
missing=(); for p in "${PKGS[@]}"; do pacman -Q "$p" &>/dev/null || missing+=("$p"); done
if ((${#missing[@]})); then
    echo "  needs sudo for: sudo pacman -S --needed ${missing[*]}"
    sudo pacman -S --needed "${missing[@]}" || bad "pacman failed"
else
    ok "all packages already installed"
fi

step "Bluetooth service"
systemctl is-active --quiet bluetooth || sudo systemctl enable --now bluetooth
systemctl is-active --quiet bluetooth && ok "bluetooth running" || bad "bluetooth not running"

# ── 2. hyprexpo (workspace overview) ──────────────────────────────────
step "Building hyprexpo plugin (downloads hyprwm/hyprland-plugins from GitHub, compiles locally)"
if command -v hyprpm &>/dev/null; then
    hyprpm update                                   # fetch headers for THIS Hyprland version
    hyprpm list 2>/dev/null | grep -q "hyprland-plugins" \
        || hyprpm add https://github.com/hyprwm/hyprland-plugins
    hyprpm enable hyprexpo
    hyprpm reload -n && hyprctl reload >/dev/null
    hyprctl plugin list 2>/dev/null | grep -qi hyprexpo && ok "hyprexpo loaded (Super+Tab)" \
        || echo -e "  ${Y}[WARN]${N} hyprexpo not loaded; Super+Tab keeps using the window-list fallback"
else
    bad "hyprpm missing"
fi

# ── 3. (re)start services ─────────────────────────────────────────────
step "Restarting services"
pgrep -x swayosd-server >/dev/null || { swayosd-server &>/dev/null & disown; }
sleep 1; pgrep -x swayosd-server >/dev/null && ok "swayosd-server" || bad "swayosd-server not running"
pkill -x waybar; (waybar &>/dev/null & disown); ok "waybar restarted"
swaync-client -R -rs &>/dev/null && ok "swaync reloaded"

# ── 4. checks ─────────────────────────────────────────────────────────
step "Checking"
[[ -z $(hyprctl configerrors 2>/dev/null | tr -d '[:space:]') ]] && ok "Hyprland config: no errors" || bad "Hyprland config errors: run hyprctl configerrors"
[[ -e /usr/lib/rofi/calc.so ]]  && ok "calculator (Super+Alt+C)"  || bad "rofi-calc plugin missing"
[[ -e /usr/lib/rofi/emoji.so ]] && ok "emoji picker (Super+.)"    || bad "rofi-emoji plugin missing"
command -v satty &>/dev/null        && ok "annotate (Shift+Print)"  || bad "satty missing"
command -v bluetoothctl &>/dev/null && ok "bluetoothctl"            || bad "bluetoothctl missing"
for s in waybar swaync hypridle awww-daemon; do pgrep -x $s >/dev/null && ok "$s running" || bad "$s not running"; done

echo
((FAILS)) && echo -e "${R}$FAILS problem(s) above.${N}" || echo -e "${G}All good. Press Super+/ for the keybind cheatsheet.${N}"
