local function tabs()
  local result = {}
  for _, workspace in ipairs(hl.get_workspaces()) do
    if workspace.id > 0 and not workspace.special then
      result[#result + 1] = workspace.id
    end
  end
  table.sort(result)
  return result
end

local function focus_workspace(id)
  hl.dispatch(hl.dsp.focus({ workspace = tostring(id) }))
end

local function cycle_workspace(step)
  local current = hl.get_active_workspace()
  local ids = tabs()
  if not current or #ids < 2 then return end
  for index, id in ipairs(ids) do
    if id == current.id then
      focus_workspace(ids[(index - 1 + step) % #ids + 1])
      return
    end
  end
end

local function new_workspace()
  local next_id = 1
  for _, id in ipairs(tabs()) do
    if id ~= next_id then break end
    next_id = next_id + 1
  end
  focus_workspace(next_id)
end

local function rename_workspace()
  local workspace = hl.get_active_workspace()
  if not workspace or workspace.id < 1 then return end
  local name = "'" .. workspace.name:gsub("'", "'\\''") .. "'"
  hl.exec_cmd('bash "$HOME/.config/hypr/dotfiles/rename-workspace" ' .. workspace.id .. " " .. name)
end

local function split(direction)
  return function()
    local workspace = hl.get_active_workspace()
    if workspace and workspace.tiled_layout == "dwindle" and hl.get_active_window() then
      hl.dispatch(hl.dsp.layout("preselect " .. direction))
    end
    hl.exec_cmd("omarchy-launch-terminal")
  end
end

local directions = {
  { key = "H", arrow = "Left", direction = "l", x = -10, y = 0 },
  { key = "J", arrow = "Down", direction = "d", x = 0, y = 10 },
  { key = "K", arrow = "Up", direction = "u", x = 0, y = -10 },
  { key = "L", arrow = "Right", direction = "r", x = 10, y = 0 },
}

local close = hl.dsp.window.close()
local reset = hl.dsp.submap("reset")
local prefix = hl.dsp.submap("tmux-workspaces")
local sequence = hl.dsp.submap("workspace-escape")
local sequence_generation = 0
local function forward_escape()
  hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "Escape", state = "down" }))
  hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "Escape", state = "up" }))
end

local function cancel_sequence()
  hl.dispatch(reset)
  forward_escape()
end

local function await_space()
  sequence_generation = sequence_generation + 1
  local generation = sequence_generation
  hl.dispatch(sequence)
  hl.timer(function()
    if generation == sequence_generation and hl.get_current_submap() == "workspace-escape" then
      cancel_sequence()
    end
  end, { timeout = 650, type = "oneshot" })
end

hl.bind("Escape", await_space, { description = "Start workspace prefix (then Space)" })
hl.define_submap("workspace-escape", function()
  hl.bind("Space", prefix, { description = "Tmux-style workspace prefix" })
  hl.bind("Escape", function()
    forward_escape()
    await_space()
  end)
  hl.bind("catchall", cancel_sequence, { non_consuming = true })
end)
hl.define_submap("tmux-workspaces", "reset", function()
  o.bind("C", "Create workspace", new_workspace)
  hl.unbind("R")
  o.bind("R", "Rename workspace", rename_workspace)
  o.bind("U", "Reload Hyprland configuration", hl.dsp.reload_config())
  o.bind("Backslash", "Split pane left/right", split("r"))
  o.bind("Minus", "Split pane top/bottom", split("d"))
  o.bind("X", "Close pane", close)
  o.bind("G", "Toggle scratchpad", hl.dsp.workspace.toggle_special("scratchpad"))
  o.bind("N", "Next workspace", function() cycle_workspace(1) end)
  o.bind("P", "Previous workspace", function() cycle_workspace(-1) end)
  o.bind("Escape", "Cancel workspace prefix", hl.dsp.submap("reset"))
  for _, entry in ipairs(directions) do
    o.bind(entry.key, "Focus pane " .. entry.arrow:lower(), hl.dsp.focus({ direction = entry.direction }))
  end
  for index = 1, 9 do
    o.bind(tostring(index), "Select workspace tab " .. index, function()
      local id = tabs()[index]
      if id then focus_workspace(id) end
    end)
  end
end)

for _, entry in ipairs(directions) do
  o.bind("ALT + " .. entry.arrow, "Resize pane " .. entry.arrow:lower(),
    hl.dsp.window.resize({ x = entry.x, y = entry.y, relative = true }), { repeating = true })
end
