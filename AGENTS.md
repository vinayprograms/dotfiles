# Working in this repository

This is a personal dotfiles repository, not a single application. The root installer sets up Bash, Readline, Vim, Neovim, and tmux. The optional `omarchy/` installer is independent and layers Hyprland and Quickshell customizations onto an existing Omarchy installation. There is no repository-wide build, test suite, lint command, or CI workflow; validate the affected component.

## Checks from the repository root

```bash
# bash -n takes one script at a time; the extensionless helpers are Bash too.
for file in setup.sh .bash_profile .bashrc parts/.bash_* omarchy/install.sh omarchy/quickshell omarchy/hypr/rename-workspace; do
  bash -n "$file" || exit
done
for file in nvim/init.lua nvim/lua/config/*.lua omarchy/hypr/*.lua; do
  luac -p "$file" || exit
done
vim -Nu "$PWD/.vimrc" -i NONE -n -es -V1 '+qa!'
git diff --check
```

- Neovim startup: if `test "${XDG_CONFIG_HOME:-$HOME/.config}/nvim" -ef "$PWD/nvim"` succeeds, `nvim --headless -i NONE '+qa'` loads this checkout. Otherwise, a plain invocation tests a different config. Startup is not a syntax-only check: it can fetch plugins and install parsers.
- tmux parsing: use a separate server and an explicit shell to avoid both the live server and the configured Homebrew Bash path.

  ```bash
  (
    socket=dotfiles-check-$$
    trap 'tmux -L "$socket" kill-server 2>/dev/null || :' EXIT
    tmux -L "$socket" -f /dev/null new-session -d /bin/sh &&
      tmux -L "$socket" source-file -n "$PWD/.tmux.conf"
  )
  ```

- Omarchy: `./omarchy/install.sh --dry-run` checks patches against the installed shell and stages config edits without modifying live files. It requires stock Omarchy under `/usr/share/omarchy`, a user's `~/.config/hypr/hyprland.lua`, Git, and `jq`. If available, the installer also checks Lua with `luac` and parses QML with Qt's `qmlformat`. A dry run does not check compositor behavior or shell IPC in a live session.

## Shell and terminal setup

- The documented install is `~/.local/dotfiles/setup.sh`, with `entr`, `fzf`, and `bat` (or `batcat`) installed. Do not run it as a smoke test: it overwrites `~/.bash_profile` and `~/.bashrc` with source stubs, force-links the tmux/Vim/Readline configs, and changes global Git configuration. The stubs and Neovim link use the script's actual location, but the other links assume the checkout is at `~/.local/dotfiles`. Neovim uses `${XDG_CONFIG_HOME:-$HOME/.config}` and leaves an existing config alone.
- Both Bash entry points source `parts/.bash_aliases` and `.bash_paths`; only `.bash_profile` sources `.bash_completions` and installs the custom terminfo with `tic -x`. The exported `TERM` and tmux's `default-terminal` use the same `xterm-256color-italic` name. `toolsh` and the `ZETDIR`/`PRJDIR` values requested in `~/.gtdrc` are external to the repo.
- tmux's attention indicator relies on **silence**, not activity: a running Claude spinner emits output, so enabling `monitor-activity` defeats the indicator. The window-switch hook records `window_activity` in `@seen` to distinguish fresh output from previously seen output; `setw monitor-silence 0` opts a window out.

## Editors

- `.vimrc` and `nvim/init.lua` are separate entry points. For shared behavior (mappings, Markdown editing, filetype rules), check both rather than assuming a change propagates. Neovim's entry point loads the focused modules under `nvim/lua/config/`; follow their two-space indentation, single-quoted strings, and snake_case local helpers.
- Neovim uses native `vim.pack` and the checked-in `nvim/nvim-pack-lock.json`. Plugin globals and the `PackChanged` hook precede `vim.pack.add()`. Native LSP owns Go language features while `vim-go` supplies Go commands; LSP servers are only enabled when their executables are on `PATH`. Tree-sitter parser installation and update are gated on the `tree-sitter` CLI. Local Kavi and Karya plugin checkouts are optional; Karya's Markdown rules need regex syntax alongside Tree-sitter.
- `filewatch.lua` combines debounced filesystem events and `checktime` fallbacks. Clean buffers reload; dirty buffers with disk changes get a conflict diff. The idle autosave in `autocmds.lua` checks for conflicts before saving, including conflicts flagged before the diff opens. When changing this flow, exercise clean reload and dirty conflicts with a disposable file and verify autosave leaves the latter alone.

## Omarchy overlay

- Read `omarchy/README.md` for apply, rollback, and legacy migration. Unlike the root installer, the overlay supports a checkout anywhere but uses fixed paths under `~/.config` and `~/.local/state`. `--profile macbook-air` is opt-in and retained on later runs. Use `--apply` only for an intended installation: an unlocked live session can reload Hyprland and restart Quickshell. Rollback uses the printed transaction path and refuses to overwrite subsequent edits.
- Edit repository sources, not generated files or `/usr/share/omarchy`. `install.sh` checks and applies the numbered patches in order to a staged stock shell, conditionally pins bare QtQuick imports to 6.11 if the installed Qt exports the conflicting `Color` type, then switches a `current` symlink to the selected build. The installed `quickshell`/`qs` shim substitutes the build path only for the stock shell's explicit `-p`/`--path` argument, keeping shell startup and IPC on the same generation. Patch compatibility is tied to the installed Omarchy version; rerun the dry run after upgrades.
- The installer expects one exact `require("default.hypr.toggles")` anchor in `hyprland.lua` and inserts its managed loader immediately before it. It copies Lua and helper files to `hypr/dotfiles/`, installs the on-demand `vinay.workspaces` plugin, and merges owned settings into the existing bar layout instead of replacing it. Keep the plugin directory, manifest ID, QML module name, and layout selection in sync.
- The workspace submaps use Hyprland's `hl` API and Omarchy's `o.bind`, not tmux commands. The Lua bindings and QML widget order ordinary workspaces by numeric ID; visible tab numbers are positions, not necessarily workspace IDs. Preserve the non-consuming Caps Lock binding and its XKB Escape remap together: Caps alone must reach clients as Escape, while Caps then Space enters the pane/workspace submap. Smoke-test both paths after binding changes.
