-- ──────────────────────────────────────────────────────────────────────
--  rules.lua : per-window / per-layer behavior.
--  Find a window's class/title with:  hyprctl clients
-- ──────────────────────────────────────────────────────────────────────

-- Small helper: float + size + center a window class in one line.
local function float_centered(match, w, h)
    hl.window_rule({ match = match, float = true })
    if w then hl.window_rule({ match = match, size = { w, h } }) end
    hl.window_rule({ match = match, center = true })
end

-- ── Utility windows that make no sense tiled ──────────────────────────
float_centered({ class = "^(org.pulseaudio.pavucontrol|pavucontrol)$" }, "(monitor_w*0.45)", "(monitor_h*0.55)")
float_centered({ class = "^(nm-connection-editor)$" },                   "(monitor_w*0.40)", "(monitor_h*0.50)")
float_centered({ class = "^(.*blueman-manager.*|.*bluedevil.*)$" },      "(monitor_w*0.40)", "(monitor_h*0.50)")
float_centered({ class = "^(hyprpolkitagent|.*polkit.*)$" })
float_centered({ class = "^(com.gabm.satty|swappy)$" })                  -- screenshot editors
float_centered({ class = "^(.*rog.control.center.*)$" }, "(monitor_w*0.55)", "(monitor_h*0.70)")  -- Armoury Crate replacement
float_centered({ class = "^(xdg-desktop-portal-gtk)$" })
float_centered({ title = "^(Open File|Save File|Save As|Open Folder|Select a File|Choose Files?)(.*)$" },
               "(monitor_w*0.55)", "(monitor_h*0.65)")
float_centered({ class = "^(org.kde.dolphin)$", title = "^(Copying|Moving|Deleting).*" })

-- Terminal popups launched from the bar (nmtui, bluetoothctl, htop) use
-- `ghostty --class=tui.float`, so they float instead of tiling.
float_centered({ class = "^(tui\\.float)$" }, "(monitor_w*0.50)", "(monitor_h*0.60)")

-- Task manager (Ctrl+Shift+Esc, hypr/scripts/taskmgr.sh): big floating panel
float_centered({ class = "^(sugrx\\.taskmgr)$" }, "(monitor_w*0.72)", "(monitor_h*0.78)")

-- ── Picture-in-picture: small, pinned, bottom-right ───────────────────
local pip = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" }
hl.window_rule({ match = pip, float = true })
hl.window_rule({ match = pip, pin = true })
hl.window_rule({ match = pip, keep_aspect_ratio = true })
hl.window_rule({ match = pip, size = { "(monitor_w*0.25)", "(monitor_h*0.25)" } })
hl.window_rule({ match = pip, move = { "(monitor_w*0.74)", "(monitor_h*0.73)" } })

-- ── Screen-sharing indicator popups (browsers) ────────────────────────
local share = { title = ".*is sharing (a window|your screen).*" }
hl.window_rule({ match = share, float = true })
hl.window_rule({ match = share, pin = true })

-- ── Tiling discipline ─────────────────────────────────────────────────
-- Apps that ask to start maximized would break the tiling layout; ignore them.
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- ── Idle: never dim/lock while ANY window is fullscreen (movies, games, slides)
hl.window_rule({ match = { class = ".*" }, idle_inhibit = "fullscreen" })

-- ── Games: allow tearing (lower input latency) ────────────────────────
hl.window_rule({ match = { class = "^(steam_app).*" }, immediate = true })
hl.window_rule({ match = { title = ".*\\.exe" }, immediate = true })

-- ── Scratchpad workspace gets bigger outer gaps (looks like an overlay) ─
hl.workspace_rule({ workspace = "special:special", gaps_out = 40 })

-- ── Layers: screenshot selection & color picker must appear instantly ─
hl.layer_rule({ match = { namespace = "selection" }, no_anim = true })  -- slurp
hl.layer_rule({ match = { namespace = "hyprpicker" }, no_anim = true })

-- Waybar: real frosted glass blur behind translucent bar, pills & tooltips
hl.layer_rule({ match = { namespace = "waybar" }, blur = true, blur_popups = true, ignore_alpha = 0.2 })

-- swaync / rofi entrance animations depend on the theme: see animations.lua
hl.layer_rule({ match = { namespace = "logout_dialog" }, animation = "fade" })  -- powerfx: CSS does the glitch-in
hl.layer_rule({ match = { namespace = "swayosd" }, no_anim = true })   -- OSD must feel instant

-- ── Waydroid: fullscreen for games (default) or a floating tablet ─────
-- hypr/scripts/waydroid-tab.sh writes the mode to ~/.cache/waydroid-tab
-- (full | landscape | portrait) and Android renders at exactly that size.
do
    local f = io.open(os.getenv("HOME") .. "/.cache/waydroid-tab", "r")
    local mode = f and f:read("l") or "full"
    if f then f:close() end
    local tab = { class = "^(Waydroid)$" }
    if mode == "full" then
        hl.window_rule({ match = tab, fullscreen = true })    -- whole screen, no bar, no borders
        hl.window_rule({ match = tab, immediate = true })     -- allow tearing: lower input lag in games
    else
        local W, H = 1280, 800                               -- landscape 16:10 tablet
        if mode == "portrait" then W, H = 700, 1120 end
        hl.window_rule({ match = tab, float = true })
        hl.window_rule({ match = tab, size = { W, H } })
        hl.window_rule({ match = tab, center = true })
        hl.window_rule({ match = tab, rounding = 22 })        -- rounded tablet corners
        hl.window_rule({ match = tab, border_size = 8 })      -- thick theme-colored "bezel"
    end
    hl.window_rule({ match = tab, no_dim = true })
end
