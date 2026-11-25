-- ──────────────────────────────────────────────────────────────────────
--  autostart.lua : programs launched once at login.
--  Code inside the "hyprland.start" handler runs only on startup,
--  NOT on every `hyprctl reload` (that's the old exec-once).
-- ──────────────────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    -- Make the Wayland session env visible to systemd user services & D-Bus
    -- (needed by portals, screen sharing, polkit agent, etc.)
    -- The polkit agent (password prompts for admin actions) is chained with
    -- && so it only starts AFTER the env is exported; started in parallel it
    -- can come up without WAYLAND_DISPLAY and die.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE"
        .. " && systemctl --user start hyprpolkitagent")
    hl.exec_cmd("awww-daemon")                -- wallpaper daemon
    hl.exec_cmd("~/.config/hypr/scripts/wallpaper.sh restore") -- re-apply last wallpaper
    hl.exec_cmd("waybar")                     -- top bar                  (phase 2 restyles it)
    hl.exec_cmd("swaync")                     -- notifications + control center (Super+N)
    hl.exec_cmd("swayosd-server")             -- volume/brightness popups (OSD)
    -- Plugins (hyprexpo): load them, then reload so conf/plugins.lua applies
    -- their settings. Silently skipped when hyprpm isn't installed.
    hl.exec_cmd("command -v hyprpm >/dev/null && hyprpm reload -n && hyprctl reload")
    hl.exec_cmd("hypridle")                   -- idle: dim -> lock -> screen off -> suspend
    hl.exec_cmd("nm-applet --indicator")      -- Wi-Fi tray icon

    -- Clipboard history: store every copied text / image in cliphist's database
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
