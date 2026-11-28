-- Herdr/tmux muscle memory. Rex sessions are workspaces; windows are tabs.
local function bind(keys, action, args)
  for _, key in ipairs(keys) do
    rex.bind(key, action, args)
  end
end

rex.action({
  name = "reload_config",
  title = "Reload Rex Configuration",
  run = function()
    local result, err = rex.call("server.config_reload", {})
    if not result then
      error(err, 0)
    end
    return result
  end,
})

rex.action({
  name = "select_tab",
  title = "Select Tab by Number",
  args = { index = "integer" },
  run = function(_, args)
    local view, err = rex.session.view({})
    if not view then
      error(err, 0)
    end
    local window = (view.windows or {})[args.index]
    if not window then
      return
    end
    local result, focus_err = rex.session.focus_window({ window_id = window.window_id })
    if not result then
      error(focus_err, 0)
    end
  end,
})

rex.action({
  name = "select_file",
  title = "Select Files and Insert Paths",
  description = "Pick files or directories in a floating modal; insert into the original pane without Enter.",
  args = { cwd = "string?", full_path = "boolean?" },
  run = function(ctx, args)
    if not ctx.block_id then
      error("Select a terminal first", 0)
    end

    local cwd = args.cwd
    if not cwd then
      local process, err = rex.block.call("com.superlogical.terminal", "process", {})
      if not process then
        error(err, 0)
      end
      cwd = (process.foreground or {}).cwd or (process.child or {}).cwd
      if not cwd then
        local reported = rex.block.call("com.superlogical.terminal", "pwd", {})
        cwd = reported and reported.pwd
        if cwd and cwd:match("^file://") then
          cwd = cwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
            return string.char(tonumber(hex, 16))
          end)
        end
      end
    end
    if not cwd or cwd == "" then
      error("Cannot determine the terminal's working directory", 0)
    end

    -- Resolve beside this config, including when REX_CONFIG points at the checkout.
    local source = debug.getinfo(1, "S").source:gsub("^@", "")
    local directory = source:match("^(.*)/[^/]+$") or "."
    local command = {
      "/bin/bash",
      "--noprofile",
      "--norc",
      directory .. "/commands/select-file",
      "--cwd",
      cwd,
      "--block",
      ctx.block_id,
      "--session",
      ctx.session_id,
      "--return-focus",
    }
    if args.full_path then
      table.insert(command, "--full-path")
    end

    local result, err = rex.session.new_layer({
      bounds = { 0.1, 0.1, 0.8, 0.8 },
      focus = true,
      layout = rex.layout.block({
        flavor = "com.superlogical.terminal.shell",
        options = {
          command = command,
          shell = nil,
          login = false,
          cwd = cwd,
        },
      }),
    })
    if not result then
      error(err, 0)
    end
    return result
  end,
})

local function tab_picker_label(session_id, window, index)
  -- Program-provided text is plain text; only our formatting may emit ANSI.
  local function text(value)
    return (tostring(value or "")
      :gsub("\27%][^\7\27]*\7", "")
      :gsub("\27%][^\7\27]*\27\\", "")
      :gsub("\27%[[0-?]*[ -/]*[@-~]", "")
      :gsub("%c", " ")
      :gsub("^%s+", "")
      :gsub("%s+$", ""))
  end
  local function style(code, value)
    return "\27[" .. code .. "m" .. value .. "\27[0m"
  end
  local terminal = "com.superlogical.terminal"
  local terminals, focused = {}, nil
  for _, layer in ipairs(window.layers or {}) do
    -- Do not describe a transient picker instead of the tab's own panes.
    if layer.kind ~= "floating" then
      for _, block in ipairs(layer.blocks or {}) do
        if block.creator_name == terminal then
          terminals[#terminals + 1] = block
          if block.block_id == window.focused_block_id then
            focused = block
          end
        end
      end
    end
  end
  focused = focused or terminals[1]
  local function call(block, method)
    return rex.block.call(terminal, method, { session_id = session_id, block_id = block.block_id }) or {}
  end
  local title, cwd = "", ""
  if focused then
    local process = call(focused, "process")
    local foreground = process.foreground or process.child or {}
    title = text(call(focused, "title").title)
    if title == "" then
      title = text(foreground.name)
    end
    cwd = foreground.cwd or (process.child or {}).cwd
    if not cwd or cwd == "" then
      cwd = call(focused, "pwd").pwd or ""
      if cwd:match("^file://") then
        cwd = cwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
          return string.char(tonumber(hex, 16))
        end)
      end
    end
    local home = process.home
    if home and home ~= "" and (cwd == home or cwd:sub(1, #home + 1) == home .. "/") then
      cwd = "~" .. cwd:sub(#home + 1)
    end
    cwd = text(cwd)
  end
  local label = text(window.label)
  if label ~= "" and label:lower() ~= "window" and not label:match("^Window %x+$") then
    title = label .. (title ~= "" and title ~= label and " — " .. title or "")
  end
  local columns = {
    style("1;34", string.format("%2d", index)),
    style("1", title ~= "" and title or "Untitled tab"),
    style("36", cwd ~= "" and cwd or "path unavailable"),
  }
  local colors = { working = "1;34", blocked = "1;33", error = "1;31", done = "1;32", idle = "2;37" }
  local seen = {}
  for _, block in ipairs(terminals) do
    for _, record in ipairs(call(block, "program_status").records or {}) do
      local state = colors[record.state] and record.state or "idle"
      local app = text(record.effective_app or record.app)
      local task = text(record.title)
      local detail = state == "blocked" and text(record.kind) or ""
      local key = table.concat({ app, state, detail, task }, "\t")
      -- Root and named records can describe the same agent task.
      if not seen[key] then
        seen[key] = true
        local badge = state .. (detail ~= "" and ":" .. detail or "")
        columns[#columns + 1] = style("1;35", app ~= "" and app or "agent")
          .. " " .. style(colors[state], "[" .. badge .. "]")
          .. (task ~= "" and " " .. style("1", task) or "")
      end
    end
  end
  return table.concat(columns, "  " .. style("2;37", "│") .. "  ")
end

local function select_session_item(ctx, kind)
  if not ctx.session_id or not ctx.block_id or not ctx.client_id then
    error("Select a terminal first", 0)
  end

  -- Fetch before opening the picker; avoid another CLI connection and jq.
  local snapshot, list_err
  if kind == "tab" then
    snapshot, list_err = rex.session.view({})
  else
    snapshot, list_err = rex.call("session.list", {})
  end
  if not snapshot then
    error(list_err, 0)
  end
  local function tsv(value)
    return (value:gsub("[\\\t\r\n]", {
      ["\\"] = "\\\\",
      ["\t"] = "\\t",
      ["\r"] = "\\r",
      ["\n"] = "\\n",
    }))
  end
  local rows = {}
  local items = kind == "tab" and snapshot.windows or snapshot.sessions
  local current = kind == "tab" and snapshot.active_window_id or ctx.session_id
  for index, item in ipairs(items or {}) do
    local id = kind == "tab" and item.window_id or item.session_id
    local label = item.label or id
    if kind == "tab" then
      label = tab_picker_label(ctx.session_id, item, index)
    end
    rows[#rows + 1] = table.concat({
      tsv(id),
      id == current and "*" or " ",
      tsv(label),
    }, "\t")
  end

  local source = debug.getinfo(1, "S").source:gsub("^@", "")
  local directory = source:match("^(.*)/[^/]+$") or "."
  local result, err = rex.session.new_layer({
    bounds = { 0.05, 0.1, 0.9, 0.8 },
    focus = true,
    layout = rex.layout.block({
      flavor = "com.superlogical.terminal.shell",
      options = {
        command = {
          "/bin/bash",
          "--noprofile",
          "--norc",
          directory .. "/commands/select-workspace",
          ctx.session_id,
          ctx.block_id,
          ctx.client_id,
          table.concat(rows, "\n"),
          kind,
        },
        shell = nil,
        login = false,
      },
    }),
  })
  if not result then
    error(err, 0)
  end
  return result
end

rex.action({
  name = "select_workspace",
  title = "Select Workspace with fzf",
  description = "Pick a Rex session in a floating terminal layer.",
  run = function(ctx)
    return select_session_item(ctx, "workspace")
  end,
})

rex.action({
  name = "select_tab_picker",
  title = "Select Tab with fzf",
  description = "Pick a tab in the current workspace in a floating terminal layer.",
  run = function(ctx)
    return select_session_item(ctx, "tab")
  end,
})

bind({ "ctrl+s>r" }, "reload_config")
bind({ "ctrl+s>ctrl+s" }, "pane.send_key", { key = "ctrl+s" })

bind({ "ctrl+s>c", "alt+c" }, "client.tab.new")
bind({ "ctrl+s>p", "alt+b" }, "client.tab.previous")
bind({ "ctrl+s>n", "alt+n" }, "client.tab.next")
for index = 1, 9 do
  rex.bind("ctrl+s>" .. index, "select_tab", { index = index })
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  bind({ "ctrl+s>" .. key, "alt+" .. key }, "pane.focus", { direction = direction })
end
bind({ "ctrl+s>tab", "alt+t" }, "pane.focus_next")
bind({ "ctrl+s>shift+tab", "alt+shift+t" }, "pane.focus_previous")
bind({ "ctrl+s>v", "ctrl+s>shift+5", "alt+d" }, "pane.split", { direction = "right" })
bind(
  { "ctrl+s>-", "ctrl+s>shift+'", "ctrl+s>shift+d", "alt+shift+d" },
  "pane.split",
  { direction = "down" }
)
bind({ "ctrl+s>x", "alt+w" }, "pane.close")
bind({ "ctrl+s>z", "alt+;" }, "pane.zoom")

bind({ "ctrl+s>;", "ctrl+s>ctrl+;" }, "select_workspace")
bind({ "ctrl+s>ctrl+p" }, "select_tab_picker")
bind({ "ctrl+s>shift+c", "ctrl+s>shift+n" }, "session.new")
bind({ "ctrl+s>ctrl+f" }, "select_file")
bind({ "ctrl+s>ctrl+r" }, "select_file", {
  cwd = os.getenv("HOME") .. "/Code/Schniz/research",
  full_path = true,
})
bind({ "ctrl+s>shift+f" }, "select_file", {
  cwd = os.getenv("HOME") .. "/Code",
  full_path = true,
})
