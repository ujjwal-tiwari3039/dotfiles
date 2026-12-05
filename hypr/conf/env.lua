-- ──────────────────────────────────────────────────────────────────────
--  env.lua : environment variables, set before any app starts.
--  Apps launched by Hyprland (and from its binds) inherit these.
-- ──────────────────────────────────────────────────────────────────────

-- ── NVIDIA ────────────────────────────────────────────────────────────
-- Your ROG G16's internal screen (eDP-1) is wired to the NVIDIA GPU,
-- i.e. the MUX switch is in dGPU ("Ultimate") mode, so Hyprland renders
-- on NVIDIA. These tell apps to use NVIDIA's libraries.
--
--   !! If you switch the MUX to Hybrid/Optimus (eDP on the Intel iGPU),
--   !! comment these three out; they'd point apps at the wrong GPU.
--   Check with:  for c in /sys/class/drm/card*-eDP-1; do readlink -f $c/../device/driver; done
hl.env("LIBVA_DRIVER_NAME", "nvidia")          -- hardware video decode (VA-API) via nvidia-vaapi-driver
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")  -- OpenGL (GLX) vendor for XWayland apps
hl.env("NVD_BACKEND", "direct")                -- backend for libva-nvidia-driver
-- Deliberately NOT set: GBM_BACKEND=nvidia-drm (known to crash Firefox).

-- ── Wayland-native toolkits ───────────────────────────────────────────
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto") -- Electron apps (VS Code, Discord...) run on Wayland
hl.env("QT_QPA_PLATFORM", "wayland;xcb")       -- Qt: try Wayland, fall back to X11
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1") -- no Qt client-side title bars
hl.env("GDK_BACKEND", "wayland,x11,*")         -- GTK: same idea
hl.env("SDL_VIDEODRIVER", "wayland,x11")       -- SDL games
hl.env("MOZ_ENABLE_WAYLAND", "1")              -- Firefox

-- ── Session identity (some portals / apps check these) ────────────────
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- ── Cursor (per-theme custom Hyprcursor + Xcursor) ────────────────────
local T = require("conf.theme")
local cur_theme = T.CURSOR_THEME or "sugrx-cyber"
local cur_size  = tostring(T.num("CURSOR_SIZE", 28))
hl.env("XCURSOR_THEME", cur_theme)
hl.env("HYPRCURSOR_THEME", cur_theme)
hl.env("XCURSOR_SIZE", cur_size)
hl.env("HYPRCURSOR_SIZE", cur_size)
