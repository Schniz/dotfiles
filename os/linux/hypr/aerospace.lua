-- Aerospace's keybindings (os/darwin/aerospace/aerospace.toml) on Hyprland.
--
-- Aerospace's "ctrl-cmd-alt" is Hyper. keyd (system/linux/etc/keyd/default.conf)
-- makes the right Super/Alt key emit CTRL+ALT+SUPER while held, like Karabiner
-- does on the Mac, so the same physical combos work here.
--
-- Omarchy binds a few SUPER+CTRL+ALT keys itself (comma, R, W, B, Z). Hyper
-- wins on those: they are replaced with o.rebind below.

local HYPER = "SUPER + CTRL + ALT"
local HYPER_SHIFT = HYPER .. " + SHIFT"

local dirs = {
  { keys = { "H", "LEFT" }, dir = "l" },
  { keys = { "J", "DOWN" }, dir = "d" },
  { keys = { "K", "UP" }, dir = "u" },
  { keys = { "L", "RIGHT" }, dir = "r" },
}

-- focus <dir>, move <dir>
for _, d in ipairs(dirs) do
  for _, key in ipairs(d.keys) do
    o.rebind(HYPER .. " + " .. key, "Focus " .. d.dir, hl.dsp.focus({ direction = d.dir }))
    o.rebind(HYPER_SHIFT .. " + " .. key, "Move window " .. d.dir, hl.dsp.window.swap({ direction = d.dir }))
  end
end

-- workspace 1-10 (0 is 10), move-node-to-workspace
for n = 1, 10 do
  local key = tostring(n % 10)
  o.rebind(HYPER .. " + " .. key, "Switch to workspace " .. n, o.workspaces.focus(n))
  o.rebind(HYPER_SHIFT .. " + " .. key, "Move window to workspace " .. n, o.workspaces.move_window(n, false))
end

-- Named workspaces: W (work), P (personal), B
for _, name in ipairs({ "W", "P", "B" }) do
  o.rebind(HYPER .. " + " .. name, "Switch to workspace " .. name, hl.dsp.focus({ workspace = "name:" .. name }))
end
for _, name in ipairs({ "W", "P" }) do
  o.rebind(
    HYPER_SHIFT .. " + " .. name,
    "Move window to workspace " .. name,
    hl.dsp.window.move({ workspace = "name:" .. name, follow = false })
  )
end

-- maximize, floating, layouts
-- Maximize (Omarchy's "Full width"), not fullscreen: the bar stays visible and
-- apps like Chrome keep their address bar.
o.rebind(HYPER .. " + BACKSLASH", "Maximize window", hl.dsp.window.fullscreen({ mode = "maximized" }))
o.rebind(HYPER .. " + Z", "Toggle window floating/tiling", hl.dsp.window.float({ action = "toggle" }))
o.rebind(HYPER .. " + SLASH", "Toggle window split", hl.dsp.layout("togglesplit"))
o.rebind(HYPER .. " + COMMA", "Cycle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

-- resize smart +/-50
o.rebind(HYPER .. " + MINUS", "Shrink window", hl.dsp.window.resize({ x = -50, y = -50, relative = true }))
o.rebind(HYPER .. " + EQUAL", "Grow window", hl.dsp.window.resize({ x = 50, y = 50, relative = true }))

-- mode resize: hyper-r, then arrows, Enter/Esc to leave
o.rebind(HYPER .. " + R", "Resize mode", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
  hl.bind("left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
  hl.bind("right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
  hl.bind("up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
  hl.bind("down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })
  hl.bind("return", hl.dsp.submap("reset"))
  hl.bind("escape", hl.dsp.submap("reset"))
end)

-- mode service: hyper-semicolon, then Esc reloads, F floats, hyper-hjkl joins into a group
o.rebind(HYPER .. " + SEMICOLON", "Service mode", hl.dsp.submap("service"))
hl.define_submap("service", function()
  hl.bind("escape", function()
    hl.dispatch(hl.dsp.submap("reset"))
    hl.dispatch(hl.dsp.exec_cmd("hyprctl reload"))
  end)
  hl.bind("f", function()
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    hl.dispatch(hl.dsp.submap("reset"))
  end)
  for _, d in ipairs(dirs) do
    for _, key in ipairs(d.keys) do
      hl.bind(HYPER .. " + " .. key, function()
        hl.dispatch(hl.dsp.window.move({ into_group = d.dir }))
        hl.dispatch(hl.dsp.submap("reset"))
      end)
    end
  end
end)

-- on-window-detected: send apps to their workspace.
-- Mac bundle ids become Linux window classes (check with `hyprctl clients`).
local function to_workspace(match, name)
  o.window(match, { workspace = "name:" .. name .. " silent" })
end

to_workspace({ class = "^[Ss]lack$" }, "W")
to_workspace({ class = "^[Ll]inear" }, "W")
to_workspace({ class = "^org\\.telegram\\.desktop$" }, "P")
to_workspace({ class = "^[Ww]hats[Aa]pp" }, "P")
-- Browser profiles are told apart by window title, as on the Mac.
to_workspace({ class = "^(google-chrome|chromium)", title = "^Vercel — |- Gal \\(Vercel\\)$" }, "W")
to_workspace({ class = "^(google-chrome|chromium)", title = " - Gal$" }, "P")
