# ◢◤ CYBER MACHINE // Hyprland dotfiles

Arch Linux + Hyprland 0.57 (Lua config) on an ASUS ROG G16 (RTX 4050, screen wired to the NVIDIA GPU).
Same features and keys as end4's illogical-impulse, different look: sharp edges, near-black, neon cyan/magenta, monospace HUD.

## First-time setup

```bash
~/.config/setup.sh   # installs missing packages (sudo), builds the overview plugin, checks everything
```

## Re-theme everything from ONE file

1. Edit `~/.config/theme/palette.conf` (colors + font).
2. Run `~/.config/theme/build.sh`.

That regenerates every app's color file, redraws the cyber wallpapers, and live-reloads Hyprland, Waybar and swaync. Ghostty picks it up in new windows.

## Layout

| Path | What it is |
|---|---|
| `theme/palette.conf` | **the** color + font definitions |
| `theme/build.sh` | generates `theme/out/*` (css, rasi, hyprlang, sh), satty + ghostty themes, wallpapers |
| `theme/make-wallpapers.sh` | draws `~/Pictures/Wallpapers/cyber/{grid,scanlines,hud}.png` from the palette |
| `hypr/hyprland.lua` | Hyprland entry point; loads `hypr/conf/*.lua` |
| `hypr/conf/env.lua` | env vars (NVIDIA, Wayland toolkits) |
| `hypr/conf/look.lua` / `animations.lua` | borders, glow, gaps / snappy animations |
| `hypr/conf/keybinds.lua` | every shortcut (descriptions feed the Super+/ cheatsheet) |
| `hypr/conf/rules.lua` | window / layer rules |
| `hypr/conf/autostart.lua` | programs started at login |
| `hypr/conf/plugins.lua` | hyprexpo settings (applied only if the plugin is loaded) |
| `hypr/scripts/*.sh` | launcher, clipboard, emoji, colorpicker, screenshot, record, osd, toggle, powermenu, wallpaper, cheatsheet, overview, rog, lock-status |
| `hypr/hyprlock.conf` / `hypridle.conf` | lock screen / idle chain |
| `waybar/` | top bar (`config.jsonc` layout, `style.css` looks) |
| `rofi/` | launcher + every menu (`cyber.rasi` theme) |
| `swaync/` | notifications + control center |
| `swayosd/` | volume / brightness popups |

## Useful commands

| Command | Why |
|---|---|
| `hyprctl configerrors` | show Hyprland config errors |
| `hyprctl reload` (or Ctrl+Super+R) | reload Hyprland |
| `hyprpm update` | **after every Hyprland update**: rebuild plugins |
| `git -C ~/.config log --oneline` | history; `git checkout <commit> -- <file>` to roll back |

## Idle chain
dim + keyboard light off **2.5 min** → lock **5 min** → screen off **5.5 min** → suspend **15 min** (battery only). Fullscreen apps pause it. Always locks before sleep.

## Keybinds

| Group | Keys | Action |
|---|---|---|
| APP | `SUPER+ENTER` | Terminal |
| APP | `SUPER+T` | Terminal (alt) |
| APP | `SUPER+E` | File manager |
| APP | `SUPER+W` | Browser |
| APP | `SUPER+CTRL+V` | Volume mixer |
| APP | `CTRL+SHIFT+ESCAPE` | Task manager |
| LAUNCHER | `SUPER+D` | Apps |
| LAUNCHER | `SUPER+SPACE` | Apps (alt) |
| LAUNCHER | `SUPER+R` | Run command |
| LAUNCHER | `SUPER+ALT+C` | Calculator |
| MEDIA | `SUPER+SHIFT+M` | Toggle mute |
| MEDIA | `SUPER+ALT+M` | Toggle mic |
| MEDIA | `SUPER+SHIFT+P` | Play / pause |
| MEDIA | `SUPER+SHIFT+N` | Next track |
| MEDIA | `SUPER+SHIFT+B` | Previous track |
| RECORD | `SUPER+SHIFT+R` | Region (no audio) start/stop |
| RECORD | `SUPER+ALT+R` | Screen + audio start/stop |
| ROG | `ROG-KEY` | Control menu (ROG key) |
| ROG | `FN+F5` | Next fan profile (Fn+F5) |
| ROG | `SUPER+ALT+P` | Next fan profile |
| SCREEN | `SUPER+-` | Zoom out |
| SCREEN | `SUPER+=` | Zoom in |
| SCREENSHOT | `PRINT` | Region >> clipboard |
| SCREENSHOT | `SUPER+SHIFT+S` | Region >> clipboard (alt) |
| SCREENSHOT | `CTRL+PRINT` | Screen >> clipboard + file |
| SCREENSHOT | `ALT+PRINT` | Window >> clipboard + file |
| SCREENSHOT | `SHIFT+PRINT` | Region >> annotate |
| SCREENSHOT | `SUPER+PRINT` | Menu (all options) |
| SESSION | `SUPER+L` | Lock |
| SESSION | `SUPER+SHIFT+L` | Lock + suspend |
| SESSION | `CTRL+ALT+DELETE` | Power menu |
| SESSION | `SUPER+CTRL+ALT+SHIFT+DELETE` | Shut down NOW |
| SESSION | `SUPER+SHIFT+E` | Exit Hyprland (logout) |
| SESSION | `SUPER+CTRL+R` | Reload Hyprland config |
| SHELL | `SUPER+N` | Control center |
| SHELL | `SUPER+CTRL+N` | Do not disturb |
| SHELL | `SUPER+ALT+N` | Night light |
| SHELL | `SUPER+ALT+SHIFT+N` | Clear notifications |
| SHELL | `SUPER+/` | Keybind cheatsheet |
| SHELL | `SUPER+TAB` | Workspace overview |
| SHELL | `SUPER+J` | Toggle bar |
| UTILITY | `SUPER+V` | Clipboard history |
| UTILITY | `SUPER+.` | Emoji picker |
| UTILITY | `SUPER+SHIFT+C` | Color picker >> clipboard |
| WALLPAPER | `SUPER+CTRL+T` | Pick (thumbnail grid) |
| WALLPAPER | `SUPER+CTRL+ALT+T` | Random |
| WINDOW | `SUPER+Q` | Close |
| WINDOW | `SUPER+ALT+SHIFT+Q` | Force kill |
| WINDOW | `SUPER+F` | Fullscreen |
| WINDOW | `SUPER+SHIFT+F` | Maximize (keep bar) |
| WINDOW | `SUPER+ALT+SPACE` | Float / tile |
| WINDOW | `SUPER+P` | Pin (show on all workspaces) |
| WINDOW | `SUPER+Y` | Toggle split direction |
| WINDOW | `SUPER+;` | Shrink split |
| WINDOW | `SUPER+'` | Grow split |
| WINDOW | `SUPER+LEFT` | Focus left |
| WINDOW | `SUPER+SHIFT+LEFT` | Move left |
| WINDOW | `SUPER+ALT+LEFT` | Resize left |
| WINDOW | `SUPER+RIGHT` | Focus right |
| WINDOW | `SUPER+SHIFT+RIGHT` | Move right |
| WINDOW | `SUPER+ALT+RIGHT` | Resize right |
| WINDOW | `SUPER+UP` | Focus up |
| WINDOW | `SUPER+SHIFT+UP` | Move up |
| WINDOW | `SUPER+ALT+UP` | Resize up |
| WINDOW | `SUPER+DOWN` | Focus down |
| WINDOW | `SUPER+SHIFT+DOWN` | Move down |
| WINDOW | `SUPER+ALT+DOWN` | Resize down |
| WINDOW | `SUPER+LMB` | Move (drag) |
| WINDOW | `SUPER+RMB` | Resize (drag) |
| WORKSPACE | `SUPER+1-0` | Go to 1-10 |
| WORKSPACE | `SUPER+SHIFT+1-0` | Move window to 1-10 |
| WORKSPACE | `SUPER+ALT+1-0` | Send window to 1-10 (silent) |
| WORKSPACE | `SUPER+CTRL+LEFT` | Previous |
| WORKSPACE | `SUPER+CTRL+RIGHT` | Next |
| WORKSPACE | `SUPER+SCROLL↑` | Next (scroll) |
| WORKSPACE | `SUPER+SCROLL↓` | Previous (scroll) |
| WORKSPACE | `SUPER+S` | Toggle scratchpad |
| WORKSPACE | `SUPER+ALT+S` | Send window to scratchpad |

**Hardware keys** (no Super needed): volume up/down/mute, mic mute, brightness up/down, play/pause/next/prev, keyboard backlight up/down. They also work on the lock screen.
**Touchpad**: 3-finger drag = move window, 3-finger pinch = fullscreen, 4-finger left/right = workspaces, 4-finger up = overview.
**Mouse on the bar**: scroll VOL/BRI, click NET (nmtui) / BT (bluetoothctl) / CPU (htop) / PRF (next profile) / NOTIF (control center) / ⏻ (power menu); right-click PRF = ROG menu, NOTIF = DND.
