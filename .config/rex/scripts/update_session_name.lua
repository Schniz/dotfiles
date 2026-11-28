-- Run with: rex do ~/.config/rex/scripts/update_session_name.lua --all
local function update_session_name(ctx, ev)
  local cwd = ev.pwd
  if not cwd or cwd == "" then
    return
  end

  -- OSC 7 reports a file URL; decode escapes only after removing its authority.
  cwd = cwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
  if cwd:sub(1, 1) ~= "/" then
    return
  end
  cwd = cwd:gsub("/+$", "")
  if cwd == "" then
    cwd = "/"
  end

  local dir = cwd:match("([^/]+)$") or "/"
  local git = rex.exec({ "git", "-C", cwd, "rev-parse", "--show-toplevel" })
  if git and git.ok then
    local root = git.stdout:gsub("\n+$", "")
    if root ~= "" then
      dir = root:match("([^/]+)$") or "/"
      local prefix = root .. "/"
      if cwd:sub(1, #prefix) == prefix then
        dir = dir .. "/" .. cwd:sub(#prefix + 1)
      end
    end
  end

  local home = os.getenv("HOME")
  if home then
    local prefix = home .. "/Code/vercel/"
    if cwd:sub(1, #prefix) == prefix then
      dir = "▲/" .. dir
    end
  end

  local result, err = rex.session.set_label({
    session_id = ctx.session_id,
    label = dir,
  })
  if not result then
    error(err, 0)
  end
end

rex.on("terminal.pwd_changed", update_session_name)

local function initialize_session(session_id)
  local view, err = rex.session.view({ session_id = session_id })
  if not view then
    error(err, 0)
  end
  local active_window
  for _, window in ipairs(view.windows or {}) do
    if window.window_id == view.active_window_id then
      active_window = window
      break
    end
  end
  local block_id = active_window and active_window.focused_block_id
  if not block_id then
    return
  end

  local terminal = "com.superlogical.terminal"
  local target = { session_id = session_id, block_id = block_id }
  local reported = rex.block.call(terminal, "pwd", target)
  local cwd = reported and reported.pwd
  if not cwd or cwd == "" then
    local process = rex.block.call(terminal, "process", target)
    if process then
      cwd = (process.foreground or {}).cwd or (process.child or {}).cwd
    end
  end
  update_session_name({ session_id = session_id }, { pwd = cwd })
end

-- Register first, then initialize every existing workspace before handling events.
-- --all takes effect when the event loop starts, after this startup code.
local sessions, err = rex.call("session.attach_all", { event_scope = "all" })
if not sessions then
  error(err, 0)
end
for _, session in ipairs(sessions.sessions or {}) do
  local ok, init_err = pcall(initialize_session, session.session_id)
  if not ok then
    -- A closed or unavailable session must not prevent the watcher from starting.
    rex.log("warn", "Cannot initialize " .. session.session_id .. ": " .. tostring(init_err))
  end
end
