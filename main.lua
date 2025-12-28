local M = {}
local PackageName = "Jumplist"

local set_state = ya.sync(function(state, key, value)
  if not state then
    state = {}
  end
  state[key] = value
end)

local get_state = ya.sync(function(state, key)
  return state and state[key]
end)

---@enum STATE
local STATE = {
  INITIALIZED = "initialized",
  BACK_STACK = "back_stack",
  CURRENT = "current",
  FORWARD_STACK = "forward_stack",
}

local function error(s, ...)
  ya.notify({ title = PackageName, content = string.format(s, ...), timeout = 5, level = "error" })
end

---@class SetupOptions

--- Setup plugin, add it to yazi/init.lua file
---@param opts? SetupOptions
function M:setup(opts)
  if opts and type(opts) ~= "table" then
    return
  end

  set_state(STATE.INITIALIZED, true)
  set_state(STATE.BACK_STACK, {})
  set_state(STATE.FORWARD_STACK, {})

  ps.sub("cd", function()
    local current = get_state(STATE.CURRENT)

    if not current then
      set_state(STATE.CURRENT, tostring(cx.active.current.cwd))
      return
    end

    if tostring(cx.active.current.cwd) == current then
      return
    end

    local back_stack = get_state(STATE.BACK_STACK) or {}
    table.insert(back_stack, current)
    set_state(STATE.BACK_STACK, back_stack)
    set_state(STATE.CURRENT, tostring(cx.active.current.cwd))
    set_state(STATE.FORWARD_STACK, {})

    ya.dbg("New cwd:", get_state(STATE.BACK_STACK), get_state(STATE.CURRENT), get_state(STATE.FORWARD_STACK))
  end)
end

local function jump_back()
  local back_stack = get_state(STATE.BACK_STACK) or {}

  if #back_stack == 0 then
    error("No more entries in back stack.")
    return
  end

  local current = get_state(STATE.CURRENT)
  local forward_stack = get_state(STATE.FORWARD_STACK) or {}

  table.insert(forward_stack, current)
  current = table.remove(back_stack)

  set_state(STATE.BACK_STACK, back_stack)
  set_state(STATE.CURRENT, current)
  set_state(STATE.FORWARD_STACK, forward_stack)

  ya.dbg(get_state(STATE.BACK_STACK), get_state(STATE.CURRENT), get_state(STATE.FORWARD_STACK))
  ya.emit("cd", { Url(current) })
end

local function jump_forward()
  local forward_stack = get_state(STATE.FORWARD_STACK) or {}

  if #forward_stack == 0 then
    error("No more entries in forward stack.")
    return
  end

  local current = get_state(STATE.CURRENT)
  local back_stack = get_state(STATE.BACK_STACK) or {}

  table.insert(back_stack, current)
  current = table.remove(forward_stack)

  set_state(STATE.BACK_STACK, back_stack)
  set_state(STATE.CURRENT, current)
  set_state(STATE.FORWARD_STACK, forward_stack)

  ya.dbg(get_state(STATE.BACK_STACK), get_state(STATE.CURRENT), get_state(STATE.FORWARD_STACK))
  ya.emit("cd", { Url(current) })
end

function M:entry(job)
  if not get_state(STATE.INITIALIZED) then
    M:setup()
  end

  local direction = job.args.direction

  if direction == "back" then
    jump_back()
  elseif direction == "forward" then
    jump_forward()
  else
    error("Invalid direction: %s. Use 'back' or 'forward'.", tostring(direction))
  end
end

return M
