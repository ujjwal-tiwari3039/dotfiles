-- ──────────────────────────────────────────────────────────────────────
--  animations.lua : every theme moves differently.
--
--  The active theme picks a motion profile with  ANIM=<name>  in its
--  theme/themes/<name>.conf:
--
--    cyber      CYBER MACHINE : instant, hard-edged, no overshoot. Windows
--               snap in like a HUD panel, workspaces hard-cut sideways while
--               the old one blinks out, menus drop from the top edge, popups
--               are instant, floating tools drop down like a quake terminal.
--    sakura     SAKURA DREAM  : soft and bubbly. Windows bloom open with a
--               little overshoot (like a petal opening), the new workspace
--               drifts in while the old one fades like falling petals,
--               floating windows bloom from small, the glow blossoms slowly.
--    blackhole  BLACK HOLE    : gravity. Windows emerge from a singularity
--               (tiny point -> full size) and get sucked back in; the new
--               workspace warps in while the old one sinks into the void;
--               floating windows are born from a 5% speck.
--    winter     WINTER FROST  : snowfall. Windows crystallize in and melt
--               away, the new workspace drifts down like snow while the old
--               one melts, menus and the bar float down from the top.
--    console    MINT CONSOLE  : playful. Windows boot up with a springy bounce,
--               workspaces side-scroll like game levels, menus pop like a
--               pause screen, the bar and clock bounce in like a title screen.
--
--  Each profile sets: windows, fades, glow, popups (right-click menus),
--  layers, workspaces (separate in / out), special workspace, border, and
--  per-surface extras (bar, desktop clock, floating windows, menus).
--
--  speed is in deciseconds (ds): speed = 2 -> 200 ms.
--  Bezier points are {x1,y1},{x2,y2}; a y-value > 1 overshoots (bounce),
--  a y-value < 0 winds up first (anticipation).
--  BORDER_SPIN in the theme = border rotation speed (0 = static, saves power).
-- ──────────────────────────────────────────────────────────────────────
local T = require("conf.theme")
hl.config({ animations = { enabled = true } })

local function curve(name, x1, y1, x2, y2)
    hl.curve(name, { type = "bezier", points = { { x1, y1 }, { x2, y2 } } })
end
local function anim(leaf, speed, bezier, style)
    hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = bezier, style = style })
end
local function layer(namespace, animation)
    hl.layer_rule({ match = { namespace = namespace }, animation = animation })
end
-- floating tool windows (bar popups, task manager, dialogs) get their own entrance
local FLOATERS = { "^(tui\\.float)$", "^(sugrx\\.taskmgr)$", "^(org.pulseaudio.pavucontrol|pavucontrol)$",
                   "^(nm-connection-editor)$", "^(com.gabm.satty|swappy)$", "^(xdg-desktop-portal-gtk)$" }
local function floaters(animation)
    for _, cls in ipairs(FLOATERS) do
        hl.window_rule({ match = { class = cls }, animation = animation })
    end
end
-- the surfaces every profile styles
local function surfaces(s)
    layer("waybar", s.bar)                               -- bar entrance (login / theme switch)
    layer("rofi", s.menu)                                -- launcher + every menu
    layer("desktop-clock", s.clock)                      -- quickshell desktop clock
    layer("swaync-notification-window", s.notif)
    layer("swaync-control-center", s.center)
    floaters(s.float)
end

curve("linear", 0.0, 0.0, 1.0, 1.0)

local profiles = {}

-- ═══════════════════════════ CYBER MACHINE ════════════════════════════
profiles.cyber = function()
    curve("snap",  0.05, 0.9, 0.1, 1.0)   -- quick ease-out
    curve("sharp", 0.2,  0.0, 0.0, 1.0)   -- crisp in-out
    curve("exit",  0.4,  0.0, 1.0, 0.6)   -- accelerate away
    curve("cut",   0.9,  0.0, 0.1, 1.0)   -- holds, then slams: a hard "cut"
    curve("step",  1.0,  0.0, 1.0, 0.0)   -- nothing, then everything: a digital blink

    anim("windowsIn",   1.8, "snap", "popin 88%")
    anim("windowsOut",  1.2, "exit", "popin 70%")
    anim("windowsMove", 1.6, "snap", "slide")
    anim("fadeIn",      1.2, "snap")
    anim("fadeOut",     1.0, "exit")
    anim("fadeSwitch",  1.2, "snap")
    anim("fadeDim",     1.5, "snap")
    anim("fadeGlow",    1.0, "step")              -- neon glow switches on like a tube light
    anim("fadeDpms",    3.0, "sharp")
    anim("fadePopupsIn",  0.6, "snap")             -- right-click menus: instant HUD
    anim("fadePopupsOut", 0.5, "exit")

    anim("layersIn",      1.4, "snap", "slide")
    anim("layersOut",     1.0, "exit", "fade")
    anim("fadeLayersIn",  1.2, "snap")
    anim("fadeLayersOut", 1.0, "exit")

    anim("workspacesIn",        2.2, "cut",  "slide")            -- new one slams in sideways
    anim("workspacesOut",       1.6, "exit", "slidefade 60%")    -- old one blinks out
    anim("specialWorkspaceIn",  1.6, "snap", "slidevert")
    anim("specialWorkspaceOut", 1.2, "exit", "slidevert")

    anim("border",      2.0, "snap")
    anim("zoomFactor",  1.6, "sharp")
    anim("monitorAdded", 3.0, "sharp")

    surfaces({
        bar = "slide top", menu = "slide top", clock = "fade",
        notif = "slide right", center = "slide right",
        float = "slide top",                         -- tool windows drop like a quake terminal
    })
end

-- ═══════════════════════════ SAKURA DREAM ═════════════════════════════
profiles.sakura = function()
    curve("bloom",  0.34, 1.45, 0.64, 1.0)  -- petal opening: overshoots ~6%, settles
    curve("float",  0.25, 1.1,  0.5,  1.0)  -- tiny overshoot, for moving things
    curve("drift",  0.45, 0.0,  0.2,  1.0)  -- slow-in slow-out, like falling petals
    curve("wilt",   0.5,  0.0,  0.9,  0.5)  -- soft fade away
    curve("breeze", 0.4,  0.0,  0.6,  1.0)  -- even, gentle sway

    anim("windowsIn",   4.2, "bloom", "popin 75%")
    anim("windowsOut",  2.8, "wilt",  "popin 85%")
    anim("windowsMove", 3.6, "float", "slide")
    anim("fadeIn",      3.0, "drift")
    anim("fadeOut",     2.4, "wilt")
    anim("fadeSwitch",  3.5, "drift")
    anim("fadeDim",     4.0, "drift")
    anim("fadeGlow",    5.0, "breeze")            -- the pink halo blossoms slowly onto the focused window
    anim("fadeDpms",    6.0, "drift")
    anim("fadePopupsIn",  2.2, "drift")
    anim("fadePopupsOut", 1.8, "wilt")

    anim("layersIn",      3.5, "bloom", "popin 85%")
    anim("layersOut",     2.2, "wilt",  "fade")
    anim("fadeLayersIn",  3.0, "drift")
    anim("fadeLayersOut", 2.2, "wilt")

    anim("workspacesIn",        4.5, "drift", "slidefade 18%")   -- the new one drifts in on a breeze
    anim("workspacesOut",       3.5, "wilt",  "fade")            -- the old one fades like a petal
    anim("specialWorkspaceIn",  4.0, "bloom", "slidefadevert 30%")
    anim("specialWorkspaceOut", 3.0, "wilt",  "slidefadevert 30%")

    anim("border",      5.0, "drift")
    anim("zoomFactor",  3.5, "float")
    anim("monitorAdded", 6.0, "drift")

    surfaces({
        bar = "popin 92%", menu = "popin 85%", clock = "popin 90%",
        notif = "slide right", center = "slide right",
        float = "popin 60%",                         -- tool windows bloom open from small
    })
end

-- ════════════════════════════ BLACK HOLE ══════════════════════════════
profiles.blackhole = function()
    curve("emerge",   0.16, 1.0,  0.3,  1.0)   -- expo-out: bursts from the singularity, then slows
    curve("spaghet",  0.7,  0.0,  0.84, 0.0)   -- expo-in: lingers, then gets pulled in hard
    curve("orbit",    0.37, 0.0,  0.63, 1.0)   -- symmetric, like a planet on its path
    curve("lensing",  0.22, 1.0,  0.36, 1.0)   -- smooth deceleration for moves / warps

    anim("windowsIn",   5.0, "emerge",  "popin 12%")   -- grows out of a point
    anim("windowsOut",  3.2, "spaghet", "popin 8%")    -- collapses into a point
    anim("windowsMove", 3.5, "lensing", "slide")
    anim("fadeIn",      4.0, "emerge")
    anim("fadeOut",     3.0, "spaghet")
    anim("fadeSwitch",  4.0, "orbit")
    anim("fadeDim",     5.0, "orbit")
    anim("fadeGlow",    6.0, "orbit")               -- accretion glow slowly swings onto the focused window
    anim("fadeDpms",    8.0, "orbit")               -- the screen sinks slowly into the dark
    anim("fadePopupsIn",  2.4, "emerge")
    anim("fadePopupsOut", 1.6, "spaghet")

    anim("layersIn",      3.8, "emerge",  "popin 40%")
    anim("layersOut",     2.6, "spaghet", "popin 60%")
    anim("fadeLayersIn",  3.2, "emerge")
    anim("fadeLayersOut", 2.4, "spaghet")

    anim("workspacesIn",        5.5, "lensing", "slidefade 35%")   -- the new one warps in through space
    anim("workspacesOut",       3.5, "spaghet", "fade")            -- the old one sinks into the void
    anim("specialWorkspaceIn",  4.5, "emerge",  "slidefadevert 40%")
    anim("specialWorkspaceOut", 3.0, "spaghet", "slidefadevert 40%")

    anim("border",      6.0, "orbit")
    anim("zoomFactor",  4.0, "lensing")
    anim("monitorAdded", 8.0, "emerge")

    surfaces({
        bar = "popin 40%", menu = "popin 40%", clock = "popin 20%",
        notif = "slide right", center = "slide right",
        float = "popin 5%",                          -- tool windows are born from a speck
    })
end

-- ═══════════════════════════ WINTER FROST ═════════════════════════════
profiles.winter = function()
    curve("crystal",  0.22, 1.12, 0.36, 1.0)   -- frost forming: quick, a tiny settle at the end
    curve("snowfall", 0.35, 0.0,  0.25, 1.0)   -- slow-in slow-out, like a drifting flake
    curve("melt",     0.55, 0.0,  0.85, 0.45)  -- softens, then slips away
    curve("glide",    0.2,  0.9,  0.3,  1.0)   -- skating: smooth deceleration
    curve("shiver",   0.3,  1.3,  0.5,  0.9)   -- a cold little shudder past the target

    anim("windowsIn",   3.6, "crystal",  "popin 90%")   -- windows frost over into place
    anim("windowsOut",  2.6, "melt",     "popin 94%")   -- and melt away
    anim("windowsMove", 3.2, "glide",    "slide")       -- moved windows skate on ice
    anim("fadeIn",      3.2, "snowfall")
    anim("fadeOut",     2.4, "melt")
    anim("fadeSwitch",  3.5, "snowfall")
    anim("fadeDim",     4.0, "snowfall")
    anim("fadeGlow",    4.5, "snowfall")            -- the ice halo condenses onto the focused window
    anim("fadeDpms",    7.0, "snowfall")             -- the screen fades out like a whiteout
    anim("fadePopupsIn",  2.0, "snowfall")
    anim("fadePopupsOut", 1.8, "melt")

    anim("layersIn",      3.0, "snowfall", "slide")
    anim("layersOut",     2.2, "melt",     "fade")
    anim("fadeLayersIn",  2.8, "snowfall")
    anim("fadeLayersOut", 2.2, "melt")

    anim("workspacesIn",        4.8, "snowfall", "slidefadevert 25%")   -- the new one drifts down like snow
    anim("workspacesOut",       3.0, "melt",     "fade")                -- the old one melts away
    anim("specialWorkspaceIn",  4.0, "crystal",  "slidefadevert 30%")
    anim("specialWorkspaceOut", 2.8, "melt",     "slidefadevert 30%")

    anim("border",      5.0, "snowfall")
    anim("zoomFactor",  3.5, "shiver")
    anim("monitorAdded", 6.0, "snowfall")

    surfaces({
        bar = "slide top", menu = "slide top", clock = "fade",
        notif = "slide right", center = "slide right",
        float = "popin 90%",                         -- tool windows frost into place
    })
end

-- ═══════════════════════════ MINT CONSOLE ═════════════════════════════
profiles.console = function()
    curve("boing",  0.3,  1.6,  0.55, 1.0)   -- big springy overshoot: a game sprite popping in
    curve("hop",    0.25, 1.25, 0.5,  1.0)   -- small hop, for moves
    curve("level",  0.6,  -0.25, 0.3, 1.25)  -- wind-up, scroll, little bounce at the end
    curve("poof",   0.5,  -0.4, 0.9,  0.5)   -- tiny anticipation, then gone
    curve("blip",   0.0,  0.0,  0.0,  1.0)   -- instant 8-bit on

    anim("windowsIn",   3.2, "boing", "popin 60%")   -- windows boot up with a bounce
    anim("windowsOut",  2.0, "poof",  "popin 60%")
    anim("windowsMove", 2.8, "hop",   "slide")       -- moved windows hop into place
    anim("fadeIn",      2.0, "hop")
    anim("fadeOut",     1.8, "poof")
    anim("fadeSwitch",  2.0, "blip")
    anim("fadeDim",     2.5, "hop")
    anim("fadeGlow",    1.6, "blip")              -- focus = the player-1 highlight blips on
    anim("fadeDpms",    4.0, "hop")
    anim("fadePopupsIn",  1.4, "hop")
    anim("fadePopupsOut", 1.0, "poof")

    anim("layersIn",      2.8, "boing", "popin 70%")
    anim("layersOut",     1.6, "poof",  "popin 80%")
    anim("fadeLayersIn",  2.2, "hop")
    anim("fadeLayersOut", 1.6, "poof")

    anim("workspacesIn",        4.0, "level", "slide")   -- side-scroll into the next level
    anim("workspacesOut",       4.0, "level", "slide")
    anim("specialWorkspaceIn",  3.2, "boing", "slidevert")   -- the pause menu drops in
    anim("specialWorkspaceOut", 2.2, "poof",  "slidevert")

    anim("border",      3.0, "hop")
    anim("zoomFactor",  3.0, "boing")
    anim("monitorAdded", 4.0, "boing")

    surfaces({
        bar = "popin 80%", menu = "popin 70%", clock = "popin 50%",   -- title-screen bounce
        notif = "slide right", center = "slide right",
        float = "popin 50%",                         -- tool windows spring open
    })
end

-- pick the profile (unknown / missing ANIM= -> cyber)
local name = T.ANIM or "cyber"
local profile = profiles[name] or profiles.cyber
profile()

-- The rotating gradient border: borderangle with style "loop" spins forever.
-- BORDER_SPIN = speed in ds per full turn (60 = ~6 s). It redraws the border
-- every frame: set BORDER_SPIN=0 in the theme to make it static (battery).
local spin = math.min(T.num("BORDER_SPIN", 60), 100)   -- Hyprland caps speed at 100
if spin > 0 then
    hl.animation({ leaf = "borderangle", enabled = true, speed = spin, bezier = "linear", style = "loop" })
else
    hl.animation({ leaf = "borderangle", enabled = false, speed = 1, bezier = "linear" })
end
