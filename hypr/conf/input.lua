-- ──────────────────────────────────────────────────────────────────────
--  input.lua : keyboard, touchpad, gestures.
-- ──────────────────────────────────────────────────────────────────────
hl.config({
    input = {
        kb_layout = "us",
        numlock_by_default = true,
        repeat_delay = 250,   -- ms before a held key starts repeating
        repeat_rate = 35,     -- repeats per second

        follow_mouse = 1,     -- focus follows the mouse pointer
        off_window_axis_events = 2,

        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            clickfinger_behavior = true, -- 2-finger click = right click, 3 = middle
            scroll_factor = 0.7,
        },
    },

    gestures = {
        workspace_swipe_distance = 700,
        workspace_swipe_cancel_ratio = 0.2,
        workspace_swipe_create_new = true,
        workspace_swipe_direction_lock = true,
    },
})

-- Touchpad gestures (same as end4)
hl.gesture({ fingers = 3, direction = "swipe", action = "move" })          -- 3-finger drag: move window
hl.gesture({ fingers = 3, direction = "pinch", action = "fullscreen" })    -- 3-finger pinch: fullscreen
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" }) -- 4-finger swipe: switch workspace
-- 4-finger swipe up: overview (defined in plugins.lua)
