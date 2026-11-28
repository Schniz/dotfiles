# Rex

Rex **sessions = Herdr workspaces**, **windows = tabs**, **blocks = panes**.
The config keeps the `Ctrl-S` prefix and Herdr's Alt shortcuts. Rex's other
default shortcuts stay available.

## Load

Link this directory to `~/.config/rex` with the dotfiles' Stow setup, then run
these commands inside a Rex terminal (Rex adds its CLI to `PATH`):

```sh
rex config check
rex config reload
rex keymap
```

Or point the server's `REX_CONFIG` at this directory's `init.lua`.
App-level shortcut overrides take priority over this file.

## Lua language server

`.luarc.json` makes this directory a Lua 5.1 workspace and loads the editor-only
Rex API definitions from `.lua/rex.lua`. Schnizvim's existing `lua_ls` setup
uses it automatically for `init.lua` and `scripts/`; no Neovim changes needed.
The definitions follow the [Lua API reference](https://www.superlogical.com/rex/docs/reference/lua).
Session calls use generic argument/result tables; use `rex api describe METHOD`
for their schemas. Do not `require` the definition file from your config.

## Keys

Press `Ctrl-S`, release it, then press the listed key.

| Key after prefix | Action | Also |
| --- | --- | --- |
| `c` / `p` / `n` | New / previous / next tab | `Alt-C` / `Alt-B` / `Alt-N` |
| `1`–`9` | Select tab by position | |
| `h` / `j` / `k` / `l` | Focus left / down / up / right | `Alt-H/J/K/L` |
| `Tab` / `Shift-Tab` | Next / previous pane | `Alt-T` / `Alt-Shift-T` |
| `v` / `%` | Split right | `Alt-D` |
| `-` / `"` / `Shift-D` | Split down | `Alt-Shift-D` |
| `x` / `z` | Close / zoom pane | `Alt-W` / `Alt-;` |
| `;` / `Ctrl-;` | Select a session (workspace) with fzf | |
| `Ctrl-P` | Select a tab in the current workspace with fzf | |
| `Shift-C` / `Shift-N` | New session (workspace) | |
| `Ctrl-F` | Select files relative to the current pane's directory | |
| `Ctrl-R` | Select absolute paths from `~/Code/Schniz/research` | |
| `Shift-F` | Select absolute paths from `~/Code` | |
| `r` | Reload config | |
| `Ctrl-S` | Send literal `Ctrl-S` to the terminal | |

## File picker

Requires `fd` and `fzf`; uses `bat` and `eza` when available,
otherwise `sed` and `ls`. No Herdr or tmux dependency.

- Opens a centered floating modal inside the current Rex window, using 80% of
  its width and height. No new tab or macOS window.
- Uses the original Herdr fzf layout: prompt at the bottom, single-line results,
  and a visible preview on the right using half the width.
- `Ctrl-P` toggles the preview. File previews are limited to 200 lines.
- The picker skips Rex's macOS login wrapper; the picker and preview/filter
  subprocesses use Bash without shell startup files.
- Uses Rex's terminal ANSI palette without reading preferences or starting
  Python. Background and selection colors use palette slots, not exact theme RGB
  values. No app preferences are changed.
- Uses the original pane's foreground process directory, with shell/reported
  directory fallbacks. Search roots are fixed when the picker opens.
- `Ctrl-F` cycles **all → directories → files → all**.
- `Tab` selects multiple entries; Enter accepts; Escape cancels.
- Shows hidden files, excludes `.git`, and respects ignore files.
- Inserts paths into the **original pane**, even if focus changes. Does not
  press Enter. Paths are shell-escaped, and every selected path gets the
  absolute prefix in the two full-path modes.
- Accept or cancel returns focus to the original pane. The picker terminal closes
  when the picker exits. An error can leave it open so its message is readable.

## Workspace names

`scripts/update_session_name.lua` renames sessions (workspaces) on
`terminal.pwd_changed`, using the same rules as `set_tmux_window_name`:

- Inside Git: repository name plus the path relative to its root.
- Outside Git: current directory's basename.
- Under `~/Code/vercel/`: prefix the name with `▲/`.

The latest directory-change event in a session sets its name. Manual names
are replaced on the next directory change. Tabs and pane labels are not changed.
`~/.config/zsh/rex.zsh` reports the shell's directory via OSC 7 before each prompt,
so Rex can emit these events.

Inside Rex, `~/.config/zsh/rex.zsh` (sourced by `.zshrc`) starts a background
watcher for every session, including
future ones. A per-server file lock prevents duplicate watchers when opening
more panes. The lock is released when the watcher exits; the next zsh shell
starts it again. Scripts already running are not replaced after edits.
Watcher output and errors are saved in
`${XDG_CACHE_HOME:-~/.cache}/rex/session-names-<server checksum>.log`.

To run it manually instead:

```sh
rex do ~/.config/rex/scripts/update_session_name.lua --all
```

Keep a manual watcher running; Ctrl-C stops it. On startup, every existing
workspace is named from the focused terminal in its active tab (reported
directory, then process fallback). Empty workspaces are skipped. Later names
follow directory-change events. This script explicitly attaches to all sessions
before initialization, so it always watches every workspace.
Rex's [Lua events](https://www.superlogical.com/rex/docs/automate/lua-events)
only run in `rex do` scripts, not `init.lua`, so config reload does not start
or restart this watcher.

## Workspace picker

`Ctrl-S ;` opens fzf in a centered layer using 90% of the window's width and
80% of its height, like the Herdr workspace popup. Requires `fzf`.
It uses Rex's live session list and order, with `*` marking the current session.
The Lua action fetches and formats the list before opening fzf, without a
`rex ls` subprocess or `jq`.
Enter switches the originating app to the selected session; Escape cancels.
Both return focus to the original pane and close the picker terminal.

Switching from this subprocess requires **Remote Control** in Rex's settings.
This overrides Rex's native switcher on `Ctrl-S ;` and `Ctrl-S Ctrl-;`.
Tabs remain inside each session; `Ctrl-S 1`–`9` selects a session window,
not an app-level tab.

`Ctrl-S Ctrl-P` opens the same picker for tabs in the current workspace.
It shows tab numbers in tab order, with `*` marking the active tab, bold titles,
and cyan working directories (`~` for home). Titles and paths come from the
focused terminal, with custom window labels preserved. Reported agent/program
states and task titles from all tiled terminal panes follow as colored badges:
blue working, yellow blocked, red error, green done, and dim idle. Duplicate
status records are collapsed; tabs without reported status show no badge.
Enter focuses the selected tab; Escape returns to the original pane.

Herdr's agent picker, pluck plugin, agent sidebar/toasts, and worktree deletion
are not mapped: the documented Rex API has no direct equivalents.
