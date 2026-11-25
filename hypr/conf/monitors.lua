-- ──────────────────────────────────────────────────────────────────────
--  monitors.lua : displays.  `hyprctl monitors` lists names & modes.
-- ──────────────────────────────────────────────────────────────────────

-- Built-in 16" panel at its native 1920x1200 @ 165 Hz.
hl.monitor({ output = "eDP-1", mode = "1920x1200@165", position = "0x0", scale = 1 })

-- Any other monitor you plug in: best mode, placed automatically to the right.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
