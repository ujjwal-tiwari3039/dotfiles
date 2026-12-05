-- ──────────────────────────────────────────────────────────────────────
--  keybinds.lua : every shortcut, end4-style.
--
--  hl.bind("MODS + KEY", dispatcher, options)
--    dispatcher : hl.dsp.*(...)  or a Lua function
--    options    : description = shown in the Super+/ cheatsheet (phase 7)
--                 repeating   = fires repeatedly while held
--                 locked      = also works on the lock screen
--
--  Description format "Group: Action"; the cheatsheet groups by the prefix.
--  List live binds:  hyprctl binds
-- ──────────────────────────────────────────────────────────────────────
local exec = hl.dsp.exec_cmd

local terminal    = "ghostty"
local filemanager = "dolphin"
local browser     = "brave"
local scripts     = "~/.config/hypr/scripts/"
-- Launcher: rofi with APPS / CALC / RUN tabs. Pressing the key again closes it.
local launcher    = scripts .. "launcher.sh drun"

-- ════════════════════════════════ APPS ════════════════════════════════
hl.bind("SUPER + Return", exec(terminal),    { description = "App: Terminal" })
hl.bind("SUPER + T",      exec(terminal),    { description = "App: Terminal (alt)" })
hl.bind("SUPER + E",      exec(filemanager), { description = "App: File manager" })
hl.bind("SUPER + W",      exec(browser),     { description = "App: Browser" })
hl.bind("CTRL + SUPER + V", exec("pavucontrol"), { description = "App: Volume mixer" })
hl.bind("CTRL + SHIFT + Escape", exec(scripts .. "taskmgr.sh"), { description = "App: Task manager (open / close)" })

-- ═══════════════════════════════ LAUNCHER ═════════════════════════════
hl.bind("SUPER + D",     exec(launcher), { description = "Launcher: Apps" })
hl.bind("SUPER + space", exec(launcher), { description = "Launcher: Apps (alt)" })
hl.bind("SUPER + R",       exec(scripts .. "launcher.sh run"),  { description = "Launcher: Run command" })
hl.bind("SUPER + ALT + C", exec(scripts .. "launcher.sh calc"), { description = "Launcher: Calculator" })

-- ═══════════════════════════════ UTILITIES ════════════════════════════
hl.bind("SUPER + V",         exec(scripts .. "clipboard.sh"),   { description = "Utility: Clipboard history" })
hl.bind("SUPER + period",    exec(scripts .. "emoji.sh"),       { description = "Utility: Emoji picker" })
hl.bind("SUPER + SHIFT + C", exec(scripts .. "colorpicker.sh"), { description = "Utility: Color picker >> clipboard" })

-- ═══════════════════════════════ WINDOWS ══════════════════════════════
hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "Window: Close" })
hl.bind("ALT + F4",  hl.dsp.window.close())
hl.bind("SUPER + SHIFT + ALT + Q", hl.dsp.window.kill(), { description = "Window: Force kill" })

hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
    { description = "Window: Fullscreen" })
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),
    { description = "Window: Maximize (keep bar)" })
hl.bind("SUPER + ALT + space", hl.dsp.window.float({ action = "toggle" }), { description = "Window: Float / tile" })
hl.bind("SUPER + P", hl.dsp.window.pin(), { description = "Window: Pin (show on all workspaces)" })
hl.bind("SUPER + Y", hl.dsp.layout("togglesplit"), { description = "Window: Toggle split direction" })
hl.bind("SUPER + semicolon",  hl.dsp.layout("splitratio -0.1"), { repeating = true, description = "Window: Shrink split" })
hl.bind("SUPER + apostrophe", hl.dsp.layout("splitratio +0.1"), { repeating = true, description = "Window: Grow split" })

-- Arrows: focus / resize / reposition within workspace. (h j k l left free: Super+L is lock.)
local arrows = { "Left", "Right", "Up", "Down" }
local dirs   = { "l", "r", "u", "d" }
local resize = { { -40, 0 }, { 40, 0 }, { 0, -40 }, { 0, 40 } }
for i = 1, 4 do
    hl.bind("SUPER + " .. arrows[i], hl.dsp.focus({ direction = dirs[i] }),
        { description = "Window: Focus " .. arrows[i]:lower() })
    hl.bind("CTRL + SUPER + SHIFT + " .. arrows[i], hl.dsp.window.move({ direction = dirs[i] }),
        { description = "Window: Move " .. arrows[i]:lower() })
    hl.bind("SUPER + ALT + " .. arrows[i],
        hl.dsp.window.resize({ x = resize[i][1], y = resize[i][2], relative = true }),
        { repeating = true, description = "Window: Resize " .. arrows[i]:lower() })
end

-- Mouse: Super + left-drag = move, Super + right-drag = resize
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true, description = "Window: Move (drag)" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Window: Resize (drag)" })

-- ══════════════════════════════ WORKSPACES ════════════════════════════
-- Super + 1..0           : go to workspace 1..10
-- Super + Shift + 1..0   : move window there and follow it
-- Super + Alt + 1..0     : move window there silently (stay here)
for i = 1, 10 do
    local key = tostring(i % 10) -- the 10th workspace is on the "0" key
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }),
        { description = "Workspace: Go to " .. i })
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = true }),
        { description = "Workspace: Move window to " .. i })
    hl.bind("SUPER + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }),
        { description = "Workspace: Send window to " .. i .. " (silent)" })
end

-- Previous / next workspace (works cleanly across workspaces 1..10, even empty ones)
local function step_ws(delta, move_win)
    local ws = hl.get_active_workspace()
    local cur = (ws and ws.id) or 1
    local target = math.max(1, math.min(10, cur + delta))
    if target == cur then return end
    if move_win then
        hl.dispatch(hl.dsp.window.move({ workspace = target, follow = true }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = target }))
    end
end
hl.bind("CTRL + SUPER + Left",   function() step_ws(-1, false) end, { description = "Workspace: Previous" })
hl.bind("CTRL + SUPER + Right",  function() step_ws(1,  false) end, { description = "Workspace: Next" })
hl.bind("SUPER + SHIFT + Left",  function() step_ws(-1, true)  end, { description = "Workspace: Move window to previous" })
hl.bind("SUPER + SHIFT + Right", function() step_ws(1,  true)  end, { description = "Workspace: Move window to next" })
hl.bind("SUPER + SHIFT + Up",    hl.dsp.window.move({ direction = "u" }), { description = "Window: Move up" })
hl.bind("SUPER + SHIFT + Down",  hl.dsp.window.move({ direction = "d" }), { description = "Window: Move down" })
hl.bind("SUPER + mouse_up",     hl.dsp.focus({ workspace = "e+1" }), { description = "Workspace: Next (scroll)" })
hl.bind("SUPER + mouse_down",   hl.dsp.focus({ workspace = "e-1" }), { description = "Workspace: Previous (scroll)" })

-- Scratchpad: a hidden workspace that slides over everything
hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("special"), { description = "Workspace: Toggle scratchpad" })
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special", follow = false }),
    { description = "Workspace: Send window to scratchpad" })

-- ═══════════════════════ CONTROL CENTER / NOTIFICATIONS ═══════════════
hl.bind("SUPER + N",        exec("swaync-client -t -sw"),          { description = "Shell: Control center" })
hl.bind("CTRL + SUPER + N", exec(scripts .. "toggle.sh dnd"),      { description = "Shell: Do not disturb" })
hl.bind("SUPER + ALT + N",  exec(scripts .. "toggle.sh night"),    { description = "Shell: Night light" })
hl.bind("SUPER + ALT + A",  exec(scripts .. "awake.sh toggle"),    { description = "Shell: Stay awake (screen + lights on)" })
hl.bind("SUPER + ALT + K",  exec("~/.config/keysound/keysound.sh toggle"), { description = "Shell: Mechanical key sounds on/off" })
hl.bind("SUPER + ALT + X",  exec(scripts .. "cleaner.sh --popup"), { description = "Shell: Cleaner (caches, old packages)" })
hl.bind("SUPER + ALT + SHIFT + N", exec("swaync-client -C -sw"),   { description = "Shell: Clear notifications" })

hl.bind("SUPER + slash", exec(scripts .. "cheatsheet.sh"), { description = "Shell: Keybind cheatsheet" })
hl.bind("SUPER + Tab",   exec(scripts .. "overview.sh"),   { description = "Shell: Workspace overview" })

-- ═════════════════════════════════ BAR ════════════════════════════════
-- SIGUSR1 = waybar's built-in "toggle visibility" signal
hl.bind("SUPER + J", exec("pkill -SIGUSR1 -x waybar"), { description = "Shell: Toggle bar" })

-- ═══════════════════════════════ WALLPAPER ════════════════════════════
hl.bind("CTRL + SUPER + T",       exec(scripts .. "wallpaper.sh menu"),   { description = "Wallpaper: Pick (thumbnail grid)" })
hl.bind("CTRL + SUPER + ALT + T", exec(scripts .. "wallpaper.sh random"), { description = "Wallpaper: Random" })

-- ════════════════════════════════ THEME ═══════════════════════════════
-- Cycles theme/themes/*.conf: colors, corners, wallpaper AND keyboard RGB.
hl.bind("CTRL + SUPER + space",         exec(scripts .. "theme.sh next"), { description = "Theme: Next (colors + wallpaper + keyboard)" })
hl.bind("CTRL + SUPER + SHIFT + space", exec(scripts .. "theme.sh prev"), { description = "Theme: Previous" })

-- ═══════════════════════════════ SCREEN ═══════════════════════════════
-- Zoom: magnify around the cursor (handy for presentations)
local function zoom(delta)
    local z = (hl.get_config("cursor.zoom_factor") or 1.0) + delta
    hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(3.0, z)) } })
end
hl.bind("SUPER + minus", function() zoom(-0.3) end, { repeating = true, description = "Screen: Zoom out" })
hl.bind("SUPER + equal", function() zoom(0.3) end,  { repeating = true, description = "Screen: Zoom in" })

-- Screenshots: screenshot.sh <region|window|screen|menu> <copy|save|edit>
-- (Print sends keysym "Print" on this laptop, verified with wev.)
local shot = scripts .. "screenshot.sh "
hl.bind("Print",             exec(shot .. "region copy"), { description = "Screenshot: Region >> clipboard" })
hl.bind("SUPER + SHIFT + S", exec(shot .. "region copy"), { description = "Screenshot: Region >> clipboard (alt)" })
hl.bind("CTRL + Print",      exec(shot .. "screen save"), { description = "Screenshot: Screen >> clipboard + file" })
hl.bind("ALT + Print",       exec(shot .. "window save"), { description = "Screenshot: Window >> clipboard + file" })
hl.bind("SHIFT + Print",     exec(shot .. "region edit"), { description = "Screenshot: Region >> annotate" })
hl.bind("SUPER + Print",     exec(shot .. "menu"),        { description = "Screenshot: Menu (all options)" })

-- Screen recording: same key starts AND stops. Bar shows "● REC" meanwhile.
hl.bind("SUPER + SHIFT + R", exec(scripts .. "record.sh region"),       { description = "Record: Region (no audio) start/stop" })
hl.bind("SUPER + ALT + R",   exec(scripts .. "record.sh screen audio"), { description = "Record: Screen + audio start/stop" })

-- ═══════════════════════════ MEDIA / HARDWARE ═════════════════════════
-- locked = works on the lock screen; repeating = hold to keep changing
-- osd.sh changes the value AND shows the on-screen popup (swayosd).
local hw  = { locked = true, repeating = true }
local osd = scripts .. "osd.sh "
hl.bind("XF86AudioRaiseVolume",  exec(osd .. "vol-up"),   hw)
hl.bind("XF86AudioLowerVolume",  exec(osd .. "vol-down"), hw)
hl.bind("XF86MonBrightnessUp",   exec(osd .. "bri-up"),   hw)
hl.bind("XF86MonBrightnessDown", exec(osd .. "bri-down"), hw)
hl.bind("XF86AudioMute",    exec(osd .. "vol-mute"), { locked = true })
hl.bind("XF86AudioMicMute", exec(osd .. "mic-mute"), { locked = true })
hl.bind("XF86AudioPlay",    exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",   exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",    exec("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",    exec("playerctl previous"),   { locked = true })

-- ── ASUS ROG keys (asusctl) ───────────────────────────────────────────
-- ROG / Armoury key = XF86Launch1 (verified with wev).
hl.bind("XF86Launch1",           exec(scripts .. "rog.sh app"),          { description = "ROG: Control Center app (ROG key)" })
hl.bind("SHIFT + XF86Launch1",   exec(scripts .. "rog.sh menu"),         { description = "ROG: Quick menu (Shift+ROG key)" })
hl.bind("XF86Launch4",           exec(scripts .. "rog.sh profile-next"), { description = "ROG: Next fan profile (Fn+F5)" })
hl.bind("XF86KbdBrightnessUp",   exec(scripts .. "rog.sh kbd-next"), { locked = true })
hl.bind("XF86KbdBrightnessDown", exec(scripts .. "rog.sh kbd-prev"), { locked = true })
hl.bind("SUPER + ALT + P",       exec(scripts .. "rog.sh profile-next"), { description = "ROG: Next fan profile" })

-- Keyboard equivalents (end4)
hl.bind("SUPER + SHIFT + M", exec(osd .. "vol-mute"),   { description = "Media: Toggle mute" })
hl.bind("SUPER + ALT + M",   exec(osd .. "mic-mute"), { description = "Media: Toggle mic" })
hl.bind("SUPER + SHIFT + P", exec("playerctl play-pause"), { description = "Media: Play / pause" })
hl.bind("SUPER + SHIFT + N", exec("playerctl next"),       { description = "Media: Next track" })
hl.bind("SUPER + SHIFT + B", exec("playerctl previous"),   { description = "Media: Previous track" })

-- ═══════════════════════════════ SESSION ══════════════════════════════
-- Lock directly (works even if hypridle isn't running).
hl.bind("SUPER + L", exec("pidof hyprlock || hyprlock"), { description = "Session: Lock" })
hl.bind("SUPER + SHIFT + L", exec("(pidof hyprlock || hyprlock &) ; sleep 1 ; systemctl suspend"),
    { locked = true, description = "Session: Lock + suspend" })
hl.bind("SUPER + Escape",     exec(scripts .. "powerfx.sh"),   { description = "Session: Power overlay (cyber)" })
hl.bind("CTRL + ALT + Delete", exec(scripts .. "powermenu.sh"), { description = "Session: Power menu" })
hl.bind("SUPER + ALT + W", exec(scripts .. "wifi.sh menu"), { description = "Network: Wi-Fi menu (themed)" })
hl.bind("SUPER + ALT + D", exec(scripts .. "waydroid-tab.sh open"), { description = "Android: Waydroid (fullscreen)" })
hl.bind("SUPER + ALT + SHIFT + D", exec(scripts .. "waydroid-tab.sh rotate"), { description = "Android: Fullscreen -> tablet -> portrait" })
hl.bind("CTRL + SHIFT + ALT + SUPER + Delete", exec("systemctl poweroff"), { description = "Session: Shut down NOW" })
hl.bind("SUPER + SHIFT + E", hl.dsp.exit(), { description = "Session: Exit Hyprland (logout)" })
hl.bind("CTRL + SUPER + R",  hl.dsp.reload_config(), { description = "Session: Reload Hyprland config" })
