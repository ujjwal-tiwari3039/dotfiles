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
float_centered({ class = "^(com.gabm.satty|swappy)$" })                 -- screenshot editors (phase 3)
float_centered({ class = "^(xdg-desktop-portal-gtk)$" })
float_centered({ title = "^(Open File|Save File|Save As|Open Folder|Select a File|Choose Files?)(.*)$" },
               "(monitor_w*0.55)", "(monitor_h*0.65)")
float_centered({ class = "^(org.kde.dolphin)$", title = "^(Copying|Moving|Deleting).*" })

-- Terminal popups launched from the bar (nmtui, bluetoothctl, htop) use
-- `ghostty --class=tui.float`, so they float instead of tiling.
float_centered({ class = "^(tui\\.float)$" }, "(monitor_w*0.50)", "(monitor_h*0.60)")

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

-- Control center slides in from the right edge; popups slide too.
hl.layer_rule({ match = { namespace = "swaync-control-center" }, animation = "slide right" })
hl.layer_rule({ match = { namespace = "swaync-notification-window" }, animation = "slide right" })
hl.layer_rule({ match = { namespace = "swayosd" }, no_anim = true })   -- OSD must feel instant
