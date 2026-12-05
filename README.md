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

## Themes (Super+Ctrl+Space)

| Theme | Look | Keyboard RGB |
|---|---|---|
| `black-hole` | pitch-black void, blazing accretion amber/gold, Space Grotesk | breathing amber <-> ultraviolet |
| `cyber-machine` | near-black, neon cyan/magenta, sharp corners | static cyan |
| `sakura-dream` | plum night, pastel pink/lavender, rounded, blur | breathing pink <-> lavender |
| `mint-console` | deep-teal casing, mint LCD, yellow/red/blue/green button pills, chunky outlines, Rubik | breathing mint <-> yellow |
| `winter-frost` | polar-night navy, glacier blue + aurora teal/violet, frosted glass, Readex Pro | breathing glacier blue <-> snow white |

- `Super+Ctrl+Space` next theme, `Super+Ctrl+Shift+Space` previous (`hypr/scripts/theme.sh`).
- Each theme is one file in `theme/themes/<name>.conf`: colors, corners, gaps, glow, blur, wallpaper, keyboard effect.
  `theme/palette.conf` is a symlink to the active one.
- Each theme remembers the wallpaper you last used with it.
- New theme: copy a `.conf` in `theme/themes/`, edit it, press the key.

### Motion: every theme moves differently

| | CYBER MACHINE | SAKURA DREAM | BLACK HOLE | WINTER FROST | MINT CONSOLE |
|---|---|---|---|---|---|
| Windows open / close | snap in (88%), hard cut out | bloom open with a soft overshoot, wilt away | emerge from a singularity (12% -> full), get sucked back in | crystallize in (90%), melt away | boot up with a springy bounce (60%), poof away |
| Workspaces | hard horizontal cut | drift + fade | warp (deep slide-fade) | drift down like snow (vertical slide-fade) | side-scroll like game levels (wind-up + bounce) |
| Workspace in / out | new slams in sideways, old blinks out | new drifts in, old fades like a petal | new warps in, old sinks into the void | new drifts down like snow, old melts | both side-scroll with a wind-up + bounce |
| Floating tools (popups, task manager, dialogs) | drop down like a quake terminal | bloom open from 60% | born from a 5% speck | frost into place | spring open from 50% |
| Focus glow | switches on like a tube light | blossoms slowly | swings on in orbit | condenses like frost | blips on (player-1 highlight) |
| Right-click menus | instant | soft drift | emerge / get pulled away | snowfall fade | hop in, poof out |
| Bar / desktop clock entrance | slide from top / fade | soft pop / soft pop | out of the void | float down / fade | title-screen bounce |
| Menus (rofi) | drop from the top edge | bubble up from the middle | come out of the void | float down from the top | pop up like a pause screen |
| Border | cyan/magenta, fast spin | pink/lavender/blue, slow dreamy spin | amber/gold/ultraviolet accretion orbit, faint UV glow on unfocused windows | ice/snow/aurora teal/violet, slow shimmer, faint frost halo | cycles mint -> yellow -> red -> blue -> green, thick toy outline |
| Waybar | logo glitch burst, flickering neon workspace | breathing pill halos, glowing petal workspace, heartbeat on unread | photon-ring logo, clock rim orbiting amber -> gold -> UV | glinting ice logo, twinkling snowflake workspace, aurora drifting around the clock | blinking yellow PLAY button, hopping colored workspace buttons, modules that press in on hover |
| Notifications | flicker "boot" in, red alarm strobe for critical | bloom in with a pink halo, heartbeat for critical | emerge with an amber flare, red-shift pulse for critical | frost in with a white flash, blizzard pulse for critical | pop in with a bounce, blinking alarm border for critical |
| Lock screen | snaps on, instant red on wrong password | drifts in, dots bounce | slowly sinks into darkness, bursts out on unlock | frosts over behind a rounded ice pane, melts on unlock | handheld LCD with the clock, D-pad + button row, "press start" / GAME OVER |
| Wallpaper change | hard 30° wipe | soft wave sweep | old wallpaper collapses into the center | new one falls in from the top | level-start iris from the cursor |
| Terminal (ghostty) | cyan -> magenta cursor blaze, 90% opaque | pink cursor smear, 82% + blur | amber -> UV frozen trail, 80% + blur | ice blue -> aurora teal frozen trail, 80% + blur | mint -> yellow tapered blaze, 88% |
| Pointer (cursor) | sharp angular mecha-HUD blade (`sugrx-cyber`) | rounded pastel pearl arrow + sakura charm (`sugrx-sakura`) | cosmic crescent dart + singularity orb (`sugrx-blackhole`) | crystalline six-armed snowflake, spinning flake while busy (`sugrx-winter`) | chunky mint plastic arrow + yellow D-pad charm, spinning colored buttons while busy (`sugrx-console`) |
| Desktop clock (12 h, `DESKTOP_CLOCK=1`; only on in MINT CONSOLE) | HUD readout in sharp brackets, blinking colon, seconds bar | bubbly Fredoka, pink glow, spinning blossom, am/pm pill | thin Space Grotesk, a photon sweeping the accretion line each minute | frosted-glass card, spinning snowflake, ice glow | mint LCD in chunky casing, D-pad and hopping buttons, "LEVEL" = day of year |
| Spotify widget (hover the music chip; drawer: prev / play / next, card: artist, album, progress) | glitches on, controls boot in with a flicker | pill blooms with a bouncy pink halo, controls float out as bubbles | slow amber bloom, controls emerge from the dark | breath fog on glass, controls frost in with a white flash | icon-only cartridge, controls hop in as colored buttons that press down |
| Typing sounds (`KEY_SOUND=`, `Super+Alt+K` on/off) | bit-crushed data ticks, glitchy backspace, 2-tone "ACK" Enter | soft bubble pops, tiny wind chime on Enter | deep thocks sinking into a dark tail, sub-bass space | glassy ice tinks, snow-crunch space, crystal-chime Enter | 8-bit blips pitched by key row, jump-sound space, coin Enter |

Tune it in the theme file (`theme/themes/<name>.conf`, "motion & effects" section):
`ANIM` (cyber / sakura / blackhole / winter / console profile in `hypr/conf/animations.lua`), `BORDER_GRADIENT`, `BORDER_SPIN` (0 = static, saves battery; max 100),
`GLOW_POWER`, `GLOW_INACTIVE`, `DIM`, `BLUR_*`, `TERM_OPACITY`, `TERM_SHADER` (any file in `ghostty/shaders/`, re-colored to the palette),
`WALL_TRANSITION` / `WALL_DURATION` / `WALL_BEZIER` / `WALL_ANGLE` / `WALL_WAVE` (awww).
Bar / notification animations are plain CSS at the bottom of `waybar/**/style.css` and `swaync/<theme>.css` ("MOTION" section).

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
| `waybar/scripts/spotify.sh` | Spotify drawer + hover card (per-theme glyphs; hides when Spotify is closed) |
| `rofi/` | launcher + every menu (`cyber.rasi` theme) |
| `swaync/` | notifications + control center |
| `swayosd/` | volume / brightness popups |
| `hypr/scripts/taskmgr.sh` + `btop/` | task manager (Ctrl+Shift+Esc); colors / corners / graph style generated per theme by `theme/build.sh` (`TASK_GRAPH=`) |
| `hypr/scripts/wifi.sh` | themed Wi-Fi menu (rofi + nmcli): bar Wi-Fi click / `Super+Alt+W`; right-click the bar module = Wi-Fi on/off; icons + wording per theme; `nmtui` is still under ADVANCED |
| `hypr/scripts/waydroid-tab.sh` | Waydroid as a tablet: full Android UI in a floating 16:10 window with rounded corners and a thick theme-colored bezel (`rules.lua`); `Super+Alt+D` open, `Super+Alt+Shift+D` rotate landscape/portrait; `setup` (one time, sudo) sets tablet density 180 so Android uses its tablet layout |
| `keysound/` | typing sounds: `keysound.py` daemon (reads `/dev/input`, plays from the PipeWire sample cache, own "Key Sounds" volume slider); `keysound.conf` `PACK=theme` follows the theme's `KEY_SOUND=`; `make-packs.py` synthesizes the five theme packs into `~/.local/share/keysound/theme-*` (set `KEY_SOUND=cherrymx-red-abs` for real switch recordings) |
| `quickshell/clock/` | 12-hour desktop clock on the wallpaper (`qs -c clock`), shown only for themes with `DESKTOP_CLOCK=1` (now: `mint-console`); every theme still has its own design; `ClockTheme.qml` is generated by `theme/build.sh` |

## Useful commands

| Command | Why |
|---|---|
| `hyprctl configerrors` | show Hyprland config errors |
| `hyprctl reload` (or Ctrl+Super+R) | reload Hyprland |
| `hyprpm update` | **after every Hyprland update**: rebuild plugins |
| `git -C ~/.config log --oneline` | history; `git checkout <commit> -- <file>` to roll back |

## Idle chain
dim + keyboard light off **2.5 min** → lock **5 min** → screen off **5.5 min** → suspend **15 min** (battery only). Fullscreen apps pause it. Toggle **Stay Awake** (`Super+Alt+A`, Waybar `AWAKE` button, or Control Center `AWAKE`) to pause the entire chain and keep keyboard lights glowing. Always locks before sleep.

## Keybinds

| Group | Keys | Action |
|---|---|---|
| APP | `SUPER+ENTER` | Terminal |
| APP | `SUPER+T` | Terminal (alt) |
| APP | `SUPER+E` | File manager |
| APP | `SUPER+W` | Browser |
| APP | `SUPER+CTRL+V` | Volume mixer |
| APP | `CTRL+SHIFT+ESCAPE` | Task manager (btop, themed; same key closes) |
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
| SHELL | `SUPER+ALT+A` | Stay awake (keep PC & lights on) |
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
| WINDOW | `SUPER+CTRL+SHIFT+LEFT` | Move left |
| WINDOW | `SUPER+ALT+LEFT` | Resize left |
| WINDOW | `SUPER+RIGHT` | Focus right |
| WINDOW | `SUPER+CTRL+SHIFT+RIGHT` | Move right |
| WINDOW | `SUPER+ALT+RIGHT` | Resize right |
| WINDOW | `SUPER+UP` | Focus up |
| WINDOW | `SUPER+CTRL+SHIFT+UP` | Move up |
| WINDOW | `SUPER+ALT+UP` | Resize up |
| WINDOW | `SUPER+DOWN` | Focus down |
| WINDOW | `SUPER+CTRL+SHIFT+DOWN` | Move down |
| WINDOW | `SUPER+ALT+DOWN` | Resize down |
| WINDOW | `SUPER+LMB` | Move (drag) |
| WINDOW | `SUPER+RMB` | Resize (drag) |
| WORKSPACE | `SUPER+1-0` | Go to 1-10 |
| WORKSPACE | `SUPER+SHIFT+1-0` | Move window to 1-10 |
| WORKSPACE | `SUPER+ALT+1-0` | Send window to 1-10 (silent) |
| WORKSPACE | `SUPER+CTRL+LEFT` | Previous |
| WORKSPACE | `SUPER+CTRL+RIGHT` | Next |
| WORKSPACE | `SUPER+SHIFT+LEFT` | Move window to previous workspace |
| WORKSPACE | `SUPER+SHIFT+RIGHT` | Move window to next workspace |
| WORKSPACE | `SUPER+SCROLL↑` | Next (scroll) |
| WORKSPACE | `SUPER+SCROLL↓` | Previous (scroll) |
| WORKSPACE | `SUPER+S` | Toggle scratchpad |
| WORKSPACE | `SUPER+ALT+S` | Send window to scratchpad |

**Hardware keys** (no Super needed): volume up/down/mute, mic mute, brightness up/down, play/pause/next/prev, keyboard backlight up/down. They also work on the lock screen.
**Touchpad**: 3-finger drag = move window, 3-finger pinch = fullscreen, 4-finger left/right = workspaces, 4-finger up = overview.
**Mouse on the bar**: scroll VOL/BRI, click NET (nmtui) / BT (bluetoothctl) / CPU (task manager) / PRF (next profile) / AWAKE (stay awake mode) / NOTIF (control center) / ⏻ (power menu); right-click PRF = ROG menu, NOTIF = DND.
