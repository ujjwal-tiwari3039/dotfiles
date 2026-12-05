-- ──────────────────────────────────────────────────────────────────────
--  autostart.lua : programs launched once at login.
--  Code inside the "hyprland.start" handler runs only on startup,
--  NOT on every `hyprctl reload` (that's the old exec-once).
-- ──────────────────────────────────────────────────────────────────────
local T = require("conf.theme")

hl.on("hyprland.start", function()
    -- Apply active theme's custom cursor immediately on login
    hl.exec_cmd("hyprctl setcursor " .. (T.CURSOR_THEME or "sugrx-cyber") .. " " .. tostring(T.num("CURSOR_SIZE", 28)))
    -- Make the Wayland session env visible to systemd user services & D-Bus
    -- (needed by portals, screen sharing, polkit agent, etc.)
    -- The polkit agent (password prompts for admin actions) is chained with
    -- && so it only starts AFTER the env is exported; started in parallel it
    -- can come up without WAYLAND_DISPLAY and die.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE"
        .. " && systemctl --user start hyprpolkitagent swaync")
    hl.exec_cmd("awww-daemon")                -- wallpaper daemon
    hl.exec_cmd("~/.config/hypr/scripts/wallpaper.sh restore") -- re-apply last wallpaper
    hl.exec_cmd("~/.config/waybar/launch.sh") -- top bar, layout of the active theme
    hl.exec_cmd("swayosd-server")             -- volume/brightness popups (OSD)
    if T.DESKTOP_CLOCK == "1" then
        hl.exec_cmd("qs -c clock")            -- 12-hour desktop clock (only themes with DESKTOP_CLOCK=1)
    end
    -- Plugins (hyprexpo): load them, then reload so conf/plugins.lua applies
    -- their settings. Silently skipped when hyprpm isn't installed.
    hl.exec_cmd("command -v hyprpm >/dev/null && hyprpm reload -n && hyprctl reload")
    hl.exec_cmd("hypridle")                   -- idle: dim -> lock -> screen off -> suspend
    -- (nm-applet removed: Wi-Fi is handled by the themed menu, hypr/scripts/wifi.sh)
    hl.exec_cmd("~/.config/keysound/keysound.sh start") -- typing sounds, one pack per theme (Super+Alt+K)

    -- Clipboard history: store every copied text / image in cliphist's database
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
