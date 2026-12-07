-- Optional profile for the MacBook Air's built-in display and touchpad.
-- Leave monitor rules for all other outputs to the user config.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.33333 })
hl.env("GDK_SCALE", "1")

hl.config({
  input = {
    touchpad = {
      tap_to_click = true,
      disable_while_typing = true,
      drag_3fg = 1,
    },
  },
})
