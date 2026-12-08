# rex

My [Rex](https://www.superlogical.com/rex) config. Clone to `~/.config/rex`, then run `rex config reload`.

- `ctrl+h/j/k/l`: move between panes.
- `cmd+h/j/k/l`: unbound so they reach the terminal (OpenCode uses them for pane focus).
- `cmd+r` / `cmd+shift+r`: name the focused tab or session from what's on screen, using `scripts/ai-rename.sh` (needs the `claude` CLI; model set with `REX_RENAME_MODEL`, default `haiku`).
