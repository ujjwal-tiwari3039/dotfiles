-- ──────────────────────────────────────────────────────────────────────
--  look.lua : gaps, borders, glow, layout.
--  Colors AND shape (rounding, gaps, glow, blur) come from the active
--  theme (theme/palette.conf -> theme/themes/<name>.conf) via conf.theme.
-- ──────────────────────────────────────────────────────────────────────
local T = require("conf.theme")

-- gradient stops for the active border, from the theme (falls back to cyan -> magenta -> cyan)
local border_colors = {}
for key in (T.BORDER_GRADIENT or "PRIMARY SECONDARY PRIMARY"):gmatch("%S+") do
    border_colors[#border_colors + 1] = T.rgba(key)
end

hl.config({
    general = {
        gaps_in = T.num("GAPS_IN", 3),     -- between windows
        gaps_out = T.num("GAPS_OUT", 6),   -- between windows and screen edge
        gaps_workspaces = 0,
        border_size = T.num("BORDER_SIZE", 2),

        col = {
            -- Gradient border: cyan -> magenta -> cyan. The angle is animated
            -- by the "borderangle" animation in animations.lua (rotating neon).
            -- BORDER_GRADIENT in the theme = palette keys, e.g. "PRIMARY SECONDARY INFO PRIMARY"
            active_border = { colors = border_colors, angle = T.num("BORDER_ANGLE", 45) },
            inactive_border = T.rgba("BORDER", 0.8),
        },

        layout = "dwindle",   -- binary-tree tiling (each new window splits the focused one)
        resize_on_border = true,
        extend_border_grab_area = 10,
        allow_tearing = true, -- lets the `immediate` window rule work for games

        snap = { enabled = true, window_gap = 3, monitor_gap = 6, respect_gaps = true },
    },

    decoration = {
        rounding = T.num("ROUNDING", 0), -- 0 = sharp (cyber), 14 = soft (sakura)

        -- Neon glow around the ACTIVE window only (native in Hyprland 0.57).
        glow = {
            enabled = true,
            range = T.num("GLOW_RANGE", 8),
            render_power = T.num("GLOW_POWER", 3),  -- 1 = wide soft haze, 4 = tight hot rim
            color = T.rgba(T.GLOW_COLOR or "PRIMARY", T.num("GLOW_ALPHA", 0.35)),
            -- inactive windows: a faint glow in a second color if GLOW_INACTIVE > 0
            color_inactive = T.rgba(T.GLOW_INACTIVE_COLOR or "BG", T.num("GLOW_INACTIVE", 0)),
        },

        -- No drop shadow: the glow replaces it, and it's cleaner.
        shadow = { enabled = false },

        -- Blur behind see-through windows (terminal): off for cyber, on for soft themes.
        blur = { enabled = T.num("BLUR", 0) == 1, size = T.num("BLUR_SIZE", 6), passes = T.num("BLUR_PASSES", 3),
                 vibrancy = T.num("BLUR_VIBRANCY", 0.2), noise = T.num("BLUR_NOISE", 0.0117), popups = true },

        -- Slightly dim unfocused windows so the active one pops.
        dim_inactive = true,
        dim_strength = T.num("DIM", 0.08),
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
        disable_keybind_grabbing = true, -- prevent games/browsers/apps from stealing Hyprland keybinds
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
