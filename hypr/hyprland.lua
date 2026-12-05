-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  CYBER MACHINE // Hyprland entry point                            ║
-- ║  Hyprland 0.57+ loads this file (hyprland.lua wins over .conf).   ║
-- ║  It only pulls in the modules in ./conf/, in order.               ║
-- ╚══════════════════════════════════════════════════════════════════╝
--
--  conf/theme.lua      colors from ~/.config/theme/palette.conf
--  conf/env.lua        environment variables (NVIDIA, Wayland toolkits)
--  conf/monitors.lua   displays
--  conf/input.lua      keyboard, touchpad, gestures
--  conf/look.lua       gaps, borders, glow, misc
--  conf/animations.lua animation curves & speeds
--  conf/rules.lua      window / layer rules
--  conf/autostart.lua  programs launched at login
--  conf/keybinds.lua   all shortcuts
--  conf/plugins.lua    hyprpm plugins (hyprexpo overview), only if installed
--
--  After editing:  Hyprland auto-reloads on save, or press Ctrl+Super+R.
--  Check for errors:  hyprctl configerrors

-- Load a module fresh every time (so `hyprctl reload` picks up edits even
-- if Lua kept an old copy cached).
local function load(name)
    package.loaded[name] = nil
    local ok, err = pcall(require, name)
    if not ok then
        -- One broken module shouldn't take down the rest of the config.
        hl.notification.create({ text = "config error in " .. name .. ": " .. tostring(err),
                                 timeout = 10000, color = "rgb(ff2a4d)" })
    end
end

load("conf.theme")
load("conf.env")
load("conf.monitors")
load("conf.input")
load("conf.look")
load("conf.animations")
load("conf.rules")
load("conf.autostart")
load("conf.keybinds")
load("conf.plugins")
load("conf.pet")          -- Qwen desktop pet (Super+M)
