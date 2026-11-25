-- ──────────────────────────────────────────────────────────────────────
--  plugins.lua : settings for Hyprland plugins (installed via hyprpm).
--
--  hyprexpo = workspace overview (Super+Tab).  Install: ~/.config/setup.sh
--  Plugins are compiled against your exact Hyprland version, so after a
--  Hyprland update run:  hyprpm update
--
--  Settings are only applied when the plugin is actually loaded, so this
--  file can never cause a config error on a machine without the plugin.
-- ──────────────────────────────────────────────────────────────────────
local T = require("conf.theme")

local function loaded(name)
    for _, p in ipairs(hl.get_loaded_plugins() or {}) do
        if p.name and p.name:lower():find(name) then return true end
    end
    return false
end

if loaded("hyprexpo") then
    local ok, err = pcall(hl.config, {
        plugin = {
            hyprexpo = {
                columns = 3,                 -- 3x3 grid of workspaces
                gap_size = 6,
                bg_col = T.rgba("BG"),
                workspace_method = "first 1", -- start the grid at workspace 1
                enable_gesture = false,      -- we use our own 4-finger gesture below
            },
        },
    })
    if not ok then
        hl.notification.create({ text = "hyprexpo config: " .. tostring(err), timeout = 8000 })
    end
end

-- 4-finger swipe up/down = overview (end4 gesture), plugin or fallback
hl.gesture({ fingers = 4, direction = "up",
             action = function() hl.dispatch(hl.dsp.exec_cmd("~/.config/hypr/scripts/overview.sh")) end })
