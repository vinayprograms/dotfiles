# Keep live Omarchy customizations in sync

For any persistent Omarchy customization on this host, read `~/.local/dotfiles/AGENTS.md` and `~/.local/dotfiles/omarchy/README.md`. Use the Omarchy skill and treat the dotfiles overlay as the source of truth. Prefer editing repository sources first and deploying through the installer.

If you edit live config or use an Omarchy command first, mirror the exact intended change back to the repository in the same task: update the corresponding plugin, Hyprland source, shell patch, or installer merge. Wire new customizations into the installer. Do not leave a persistent live-only change unless the user explicitly requests one.

Preserve unrelated live preferences and existing repository edits. Never copy whole merged configs, generated builds, backups, credentials, or session state into Git. Run `~/.local/dotfiles/omarchy/install.sh --dry-run` and verify the affected live behavior before finishing. Report any remaining drift explicitly. Do not commit or push unless requested.
