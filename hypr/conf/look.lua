-- ──────────────────────────────────────────────────────────────────────
--  look.lua : gaps, borders, glow, layout.  The "cyber machine" look.
--  All colors come from theme/palette.conf via conf.theme.
-- ──────────────────────────────────────────────────────────────────────
local T = require("conf.theme")

hl.config({
    general = {
        gaps_in = 3,          -- between windows
        gaps_out = 6,         -- between windows and screen edge
        gaps_workspaces = 0,
        border_size = 2,      -- thin neon line

        col = {
            -- Gradient border: cyan -> magenta -> cyan. The angle is animated
            -- by the "borderangle" animation in animations.lua (rotating neon).
            active_border = {
                colors = { T.rgba("PRIMARY"), T.rgba("SECONDARY"), T.rgba("PRIMARY") },
                angle = 45,
            },
            inactive_border = T.rgba("BORDER", 0.8),
        },

        layout = "dwindle",   -- binary-tree tiling (each new window splits the focused one)
        resize_on_border = true,
        extend_border_grab_area = 10,
        allow_tearing = true, -- lets the `immediate` window rule work for games

        snap = { enabled = true, window_gap = 3, monitor_gap = 6, respect_gaps = true },
    },

    decoration = {
        rounding = 0,         -- sharp corners. Max 2 if you ever want a hint of softness.

        -- Neon glow around the ACTIVE window only (native in Hyprland 0.57).
        glow = {
            enabled = true,
            range = 8,
            render_power = 3,
            color = T.rgba("PRIMARY", 0.35),
            color_inactive = T.rgba("BG", 0),   -- fully transparent = no glow
        },

        -- No drop shadow: the glow replaces it, and it's cleaner.
        shadow = { enabled = false },

        -- No blur: solid surfaces fit the terminal aesthetic and save GPU.
        blur = { enabled = false },

        -- Slightly dim unfocused windows so the active one pops.
        dim_inactive = true,
        dim_strength = 0.08,
        dim_special = 0.4,    -- dim the background when the scratchpad is open
    },

    dwindle = {
        preserve_split = true, -- keep a split direction once you set it
        smart_split = false,
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        font_family = T.FONT, -- font for Hyprland's own text (notifications, groupbar)
        background_color = T.rgba("BG"),
        force_default_wallpaper = 0,
        vrr = 0,              -- variable refresh rate off (1 = on, 2 = fullscreen only)
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        focus_on_activate = true,     -- apps asking for focus (e.g. a link opening the browser) get it
        on_focus_under_fullscreen = 2,
        allow_session_lock_restore = true, -- recover if hyprlock crashes
        enable_swallow = false,
        middle_click_paste = false,
    },

    binds = {
        scroll_event_delay = 0,
        hide_special_on_workspace_change = true,
    },

    cursor = {
        zoom_factor = 1,
        zoom_rigid = false,
        hotspot_padding = 1,
    },

    xwayland = {
        force_zero_scaling = true,    -- no blurry upscaled X11 apps
    },

    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
})

-- Pinned windows get a magenta border so you can tell they're "stuck".
hl.window_rule({ match = { pin = true }, border_color = T.rgba("SECONDARY") })
