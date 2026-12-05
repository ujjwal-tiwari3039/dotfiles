-- ──────────────────────────────────────────────────────────────────────
--  pet.lua : Qwen desktop pet (~/Projects/qwen-pet), Super+M.
--  The pet is a transparent overlay as big as the screen. Only the pet and
--  its speech bubble take clicks; everything else passes through to your
--  windows. It never takes keyboard focus.
-- ──────────────────────────────────────────────────────────────────────
local pet = { class = "^(qwen-pet)$" }
hl.window_rule({ match = pet, float = true })
hl.window_rule({ match = pet, pin = true })
hl.window_rule({ match = pet, size = { "(monitor_w)", "(monitor_h)" } })
hl.window_rule({ match = pet, move = { 0, 0 } })
hl.window_rule({ match = pet, no_focus = true })
hl.window_rule({ match = pet, no_initial_focus = true })
hl.window_rule({ match = pet, border_size = 0 })
hl.window_rule({ match = pet, rounding = 0 })
hl.window_rule({ match = pet, no_shadow = true })
hl.window_rule({ match = pet, no_blur = true })
hl.window_rule({ match = pet, no_dim = true })
hl.window_rule({ match = pet, no_anim = true })

hl.bind("SUPER + M", hl.dsp.exec_cmd("~/Projects/qwen-pet/toggle.sh"),
    { description = "App: Qwen pet (show / hide)" })
