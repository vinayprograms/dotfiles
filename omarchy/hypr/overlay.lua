-- Load after Omarchy defaults and user modules, but before Omarchy toggles.
local home = os.getenv("HOME")
local wrapper_bin = home .. "/.config/omarchy/dotfiles-shell/bin"
local omarchy_bin = (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/bin"

-- Keep Omarchy's bin on the dispatcher PATH even if it isn't in os.getenv("PATH").
local path = { wrapper_bin, omarchy_bin }
for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
  if entry ~= wrapper_bin and entry ~= omarchy_bin then
    path[#path + 1] = entry
  end
end
hl.env("PATH", table.concat(path, ":"))

hl.config({
  input = {
    kb_options = "caps:escape,shift:both_capslock_cancel",
    -- Alternative: Caps as Compose and both Alt keys to switch layouts.
    -- kb_layout = "us,dk,eu",
    -- kb_options = "compose:caps,shift:both_capslock_cancel,grp:alts_toggle",
    -- kb_variant = "intl", -- optional international variant
  },
  general = { gaps_in = 1, gaps_out = 2 },
  decoration = { rounding = 5, blur = { enabled = true } },
})

hl.layer_rule({
  match = { namespace = "^omarchy-notification-ticker$" },
  blur = true,
  ignore_alpha = 0.1,
  xray = false,
})

local function close_focused_tab()
  local focused = hl.get_active_window()
  if not focused then return end
  if focused.class == "foot" or focused.initial_class == "foot" then return end
  local target = "address:" .. focused.address
  hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL", key = "W", state = "down", window = target }))
  hl.timer(function()
    hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL", key = "W", state = "up", window = target }))
  end, { timeout = 50, type = "oneshot" })
end

hl.unbind("SUPER + W")
o.bind("SUPER + W", "Close focused tab", close_focused_tab)

hl.on("hyprland.start", function()
  hl.exec_cmd('/bin/sh -c \'[ ! -x "$HOME/.local/bin/toolsh/restore-omarchy" ] || exec "$HOME/.local/bin/toolsh/restore-omarchy"\'')
end)

dofile(home .. "/.config/hypr/dotfiles/tmux-workspaces.lua")
