-- ──────────────────────────────────────────────────────────────────────
--  animations.lua : fast and snappy, no overshoot / bounce.
--
--  speed is in deciseconds (ds): speed = 2 -> 200 ms.
--  Bezier points are {x1,y1},{x2,y2}; y-values > 1 cause overshoot
--  (the "bouncy" Material feel), so every curve here stays within 0..1.
-- ──────────────────────────────────────────────────────────────────────
hl.config({ animations = { enabled = true } })

hl.curve("snap",   { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } }) -- quick ease-out
hl.curve("sharp",  { type = "bezier", points = { { 0.2, 0.0 }, { 0.0, 1.0 } } }) -- crisp in-out
hl.curve("exit",   { type = "bezier", points = { { 0.4, 0.0 }, { 1.0, 0.6 } } }) -- accelerate away
hl.curve("linear", { type = "bezier", points = { { 0.0, 0.0 }, { 1.0, 1.0 } } }) -- constant speed

local function anim(leaf, speed, bezier, style)
    hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = bezier, style = style })
end

-- windows: pop in from 90% size (subtle, not bouncy)
anim("windowsIn",   2.0, "snap",  "popin 90%")
anim("windowsOut",  1.5, "exit",  "popin 90%")
anim("windowsMove", 2.0, "snap",  "slide")
anim("fadeIn",      1.5, "snap")
anim("fadeOut",     1.5, "exit")
anim("fadeDim",     2.0, "snap")

-- layers (bar, launcher, notifications)
anim("layersIn",      1.5, "snap", "slide")
anim("layersOut",     1.2, "exit", "fade")
anim("fadeLayersIn",  1.5, "snap")
anim("fadeLayersOut", 1.2, "exit")

-- workspaces: hard horizontal slide
anim("workspaces",          2.5, "sharp", "slide")
anim("specialWorkspaceIn",  2.0, "snap",  "slidevert")
anim("specialWorkspaceOut", 1.5, "exit",  "slidevert")

-- border color changes (focus switch)
anim("border", 3.0, "snap")

-- The rotating neon gradient: borderangle with style "loop" spins forever.
-- speed 60 = one full turn every ~6 s.
-- NOTE: this redraws the border every frame. If battery life matters more
-- than eye candy, change enabled=true to false here (static gradient).
hl.animation({ leaf = "borderangle", enabled = true, speed = 60, bezier = "linear", style = "loop" })

-- zoom (Super + / Super -)
anim("zoomFactor", 2.0, "snap")
