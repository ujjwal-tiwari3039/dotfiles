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
-- Launcher: toggle (pressing again closes it). Phase 3 replaces this with
-- a themed rofi + calculator; the bind stays the same.
local launcher    = "pkill -x rofi || rofi -show drun"

-- ════════════════════════════════ APPS ════════════════════════════════
hl.bind("SUPER + Return", exec(terminal),    { description = "App: Terminal" })
hl.bind("SUPER + T",      exec(terminal),    { description = "App: Terminal (alt)" })
hl.bind("SUPER + E",      exec(filemanager), { description = "App: File manager" })
hl.bind("SUPER + W",      exec(browser),     { description = "App: Browser" })
hl.bind("CTRL + SUPER + V", exec("pavucontrol"), { description = "App: Volume mixer" })
hl.bind("CTRL + SHIFT + Escape", exec(terminal .. " -e htop"), { description = "App: Task manager" })

-- ═══════════════════════════════ LAUNCHER ═════════════════════════════
hl.bind("SUPER + D",     exec(launcher), { description = "Launcher: Apps" })
hl.bind("SUPER + Space", exec(launcher), { description = "Launcher: Apps (alt)" })

-- ═══════════════════════════════ WINDOWS ══════════════════════════════
hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "Window: Close" })
hl.bind("ALT + F4",  hl.dsp.window.close())
hl.bind("SUPER + SHIFT + ALT + Q", hl.dsp.window.kill(), { description = "Window: Force kill" })

hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
    { description = "Window: Fullscreen" })
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),
    { description = "Window: Maximize (keep bar)" })
hl.bind("SUPER + ALT + Space", hl.dsp.window.float({ action = "toggle" }), { description = "Window: Float / tile" })
hl.bind("SUPER + P", hl.dsp.window.pin(), { description = "Window: Pin (show on all workspaces)" })
hl.bind("SUPER + Y", hl.dsp.layout("togglesplit"), { description = "Window: Toggle split direction" })
hl.bind("SUPER + Semicolon",  hl.dsp.layout("splitratio -0.1"), { repeating = true, description = "Window: Shrink split" })
hl.bind("SUPER + Apostrophe", hl.dsp.layout("splitratio +0.1"), { repeating = true, description = "Window: Grow split" })

-- Arrows: focus / move / resize.  (h j k l are left free on purpose: Super+L is lock.)
local arrows = { "Left", "Right", "Up", "Down" }
local dirs   = { "l", "r", "u", "d" }
local resize = { { -40, 0 }, { 40, 0 }, { 0, -40 }, { 0, 40 } }
for i = 1, 4 do
    hl.bind("SUPER + " .. arrows[i], hl.dsp.focus({ direction = dirs[i] }),
        { description = "Window: Focus " .. arrows[i]:lower() })
    hl.bind("SUPER + SHIFT + " .. arrows[i], hl.dsp.window.move({ direction = dirs[i] }),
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

-- Previous / next workspace
hl.bind("CTRL + SUPER + Left",  hl.dsp.focus({ workspace = "r-1" }), { description = "Workspace: Previous" })
hl.bind("CTRL + SUPER + Right", hl.dsp.focus({ workspace = "r+1" }), { description = "Workspace: Next" })
hl.bind("SUPER + mouse_up",     hl.dsp.focus({ workspace = "e+1" }), { description = "Workspace: Next (scroll)" })
hl.bind("SUPER + mouse_down",   hl.dsp.focus({ workspace = "e-1" }), { description = "Workspace: Previous (scroll)" })

-- Scratchpad: a hidden workspace that slides over everything
hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("special"), { description = "Workspace: Toggle scratchpad" })
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special", follow = false }),
    { description = "Workspace: Send window to scratchpad" })

-- ═════════════════════════════════ BAR ════════════════════════════════
-- SIGUSR1 = waybar's built-in "toggle visibility" signal
hl.bind("SUPER + J", exec("pkill -SIGUSR1 -x waybar"), { description = "Shell: Toggle bar" })

-- ═══════════════════════════════ SCREEN ═══════════════════════════════
-- Zoom: magnify around the cursor (handy for presentations)
local function zoom(delta)
    local z = hl.get_config("cursor:zoom_factor") + delta
    hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(3.0, z)) } })
end
hl.bind("SUPER + Minus", function() zoom(-0.3) end, { repeating = true, description = "Screen: Zoom out" })
hl.bind("SUPER + Equal", function() zoom(0.3) end,  { repeating = true, description = "Screen: Zoom in" })

-- Screenshots (temporary: region -> clipboard). Phase 3 replaces these with
-- a full region/window/screen + save + annotate script.
-- Print sends keysym "Print" on this laptop (verified with `wev`, keycode 107).
local shotdir = "$HOME/Pictures/Screenshots"
local region  = "pidof slurp || grim -g \"$(slurp)\" - | wl-copy"
hl.bind("SUPER + SHIFT + S", exec(region), { description = "Utility: Screenshot region >> clipboard" })
hl.bind("Print",             exec(region), { description = "Utility: Screenshot region >> clipboard" })
hl.bind("CTRL + Print", exec("mkdir -p " .. shotdir .. " && f=" .. shotdir .. "/$(date +%F_%H-%M-%S).png"
        .. " && grim \"$f\" && wl-copy < \"$f\""),
    { description = "Utility: Screenshot full screen >> clipboard & file" })

-- ═══════════════════════════ MEDIA / HARDWARE ═════════════════════════
-- locked = works on the lock screen; repeating = hold to keep changing
local hw = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  exec("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"), hw)
hl.bind("XF86AudioLowerVolume",  exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), hw)
hl.bind("XF86MonBrightnessUp",   exec("brightnessctl set 5%+"), hw)
hl.bind("XF86MonBrightnessDown", exec("brightnessctl set 5%-"), hw)
hl.bind("XF86AudioMute",    exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),   { locked = true })
hl.bind("XF86AudioMicMute", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioPlay",    exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",   exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",    exec("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",    exec("playerctl previous"),   { locked = true })

-- Keyboard equivalents (end4)
hl.bind("SUPER + SHIFT + M", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),   { description = "Media: Toggle mute" })
hl.bind("SUPER + ALT + M",   exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { description = "Media: Toggle mic" })
hl.bind("SUPER + SHIFT + P", exec("playerctl play-pause"), { description = "Media: Play / pause" })
hl.bind("SUPER + SHIFT + N", exec("playerctl next"),       { description = "Media: Next track" })
hl.bind("SUPER + SHIFT + B", exec("playerctl previous"),   { description = "Media: Previous track" })

-- ═══════════════════════════════ SESSION ══════════════════════════════
-- Phase 5 swaps these for hypridle-aware commands + a power menu.
hl.bind("SUPER + L", exec("pidof hyprlock || hyprlock"), { description = "Session: Lock" })
hl.bind("SUPER + SHIFT + L", exec("(pidof hyprlock || hyprlock &) ; sleep 1 ; systemctl suspend"),
    { locked = true, description = "Session: Lock + suspend" })
hl.bind("SUPER + SHIFT + E", hl.dsp.exit(), { description = "Session: Exit Hyprland (logout)" })
hl.bind("CTRL + SUPER + R",  hl.dsp.reload_config(), { description = "Session: Reload Hyprland config" })
