# dotfiles

macOS and Linux (Omarchy) share one repo.

- `.config/` is shared and stowed into `~/.config` on every OS.
- `os/darwin/` and `os/linux/` are overlays stowed on top, for what only one OS has
  (Aerospace and Karabiner on macOS, Hyprland and Omarchy on Linux).
- `system/linux/` holds files for `/etc` (keyd).
- `packages/arch.txt` is the Linux package list; `bootstrap/installations` is macOS's.

Run `./setup` (add `--dry-run` on Linux to preview). Existing configs in the way are
moved to `~/.local/state/dotfiles/backup/<timestamp>/`.
