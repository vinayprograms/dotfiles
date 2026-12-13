# Omarchy overlay

Install stock Omarchy and log in once. Clone this repository anywhere, then run from its root:

```sh
./omarchy/install.sh --dry-run
./omarchy/install.sh --apply
```

Add `--profile macbook-air` to opt into the internal display scale and notch calibration, GTK scale, and touchpad settings. Subsequent runs retain the selected profile. The installer uses Bash and stock Omarchy tools (including Git and jq); it needs neither Python nor `sudo`. Applying in an unlocked Hyprland session reloads Hyprland and restarts the shell; otherwise the changes take effect at the next login.

- `hypr/` contains user Lua modules and the rename helper. The installer adds one managed loader to the existing `hyprland.lua`, after user modules and before Omarchy toggles.
- `plugins/` contains the named, on-demand workspace widget and the compact battery widget. The installer selects them in the existing bar layout, shows the battery percentage by default, enables bar transparency, and adjusts only the owned bar settings.
- `patches/` contains the shell changes for the floating bar, compact menu, and notification ticker. The installer applies them to a private build of the currently installed shell. It adapts QtQuick imports only if Qt exports the conflicting Color type. The wrapper routes the desktop shell and its IPC calls to the generated build; package files remain untouched.

After an Omarchy update or a change in this directory, rerun the dry run and apply commands. Builds are validated before switching; a patch mismatch stops the install and names the patch to review. Edit the sources here, not the generated files under `~/.config/omarchy/dotfiles-shell/`. If an existing installation predates this overlay, use `--profile macbook-air --migrate-legacy` on its first migration; it only adopts the exact known legacy files or stock equivalents and leaves `monitors.lua` untouched.

If `~/.local/bin/toolsh/restore-omarchy` is executable, the Hyprland overlay starts it at login. Install `toolsh` at that path on each host to enable it. Snapshots stay local to each host.

To undo a transaction, use the backup path printed by the installer:

```sh
./omarchy/install.sh --rollback "$HOME/.local/state/dotfiles-omarchy/transaction-EXAMPLE"
```

Rollback refuses to overwrite subsequent edits. Generated builds are kept locally so prior transactions can be restored. Wallpapers, credentials, backups, and session state stay outside Git. The main repository setup script remains independent of this overlay.
