-- ──────────────────────────────────────────────────────────────────────
--  theme.lua : load ~/.config/theme/palette.conf into a Lua table.
--
--  Usage in other modules:
--      local T = require("conf.theme")
--      T.PRIMARY          -> "00f0ff"            (hex without '#')
--      T.rgba("PRIMARY", 0.5) -> "rgba(00f0ff80)"  (Hyprland color string)
--      T.FONT             -> "JetBrainsMono Nerd Font"
--
--  Hyprland parses the palette itself, so editing palette.conf + `hyprctl
--  reload` is enough here; no generated file in between.
-- ──────────────────────────────────────────────────────────────────────
local T = {}
local path = os.getenv("HOME") .. "/.config/theme/palette.conf"

local f = io.open(path, "r")
if f then
    for line in f:lines() do
        -- match KEY=VALUE, ignoring comments and blank lines
        local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
        if k then
            v = v:gsub("%s+#.*$", "")  -- drop an inline "  # comment"
            T[k] = v:gsub("^#", "")    -- strip leading '#' from hex colors
        end
    end
    f:close()
else
    -- Fallback so a missing palette never leaves you with a broken desktop.
    hl.notification.create({ text = "theme: palette.conf not found, using fallback", timeout = 5000 })
    T = { BG = "0a0a0f", FG = "d4e4f7", PRIMARY = "00f0ff", SECONDARY = "ff2bd6",
          BORDER = "2a2a3d", CRIT = "ff2a4d", FONT = "monospace" }
end

-- rgba("PRIMARY", 0.5) -> "rgba(00f0ff80)"; alpha 0..1, defaults to opaque
function T.rgba(key, alpha)
    local hex = T[key] or key
    local a = string.format("%02x", math.floor((alpha or 1) * 255 + 0.5))
    return "rgba(" .. hex .. a .. ")"
end

-- num("ROUNDING", 0) -> look values from the theme file, with a default
function T.num(key, default)
    return tonumber(T[key]) or default
end

return T
