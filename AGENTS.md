# Repository preferences

- This repository is public. Keep household-only details in the private checkout and credentials in SOPS or runtime secret storage. Nix store paths are locally readable.
- Prefer declarative infrastructure. Use the private household flake for production NUC changes. The operator switches physical hosts. Report the exact activation command and verify live behavior after the switch. Use the application's supported interface and record recovery steps for state it owns.
- Leave lock files and persistent build roots alone during routine verification. Keep state-version pins unless migrating persistent state.
- Use shared Beads for task ownership, agent friction, and temporary-fix review. Check for overlap across all outstanding work before editing or broadening scope. Checkpoint the shared database after completed work. [Beads recovery](docs/beads.md) · [Temporary fixes](docs/temporary-fixes.md)
- Use one owner, worktree, and branch per task. Keep task worktrees under `.worktrees/` as `<task-id>-<slug>` on `feat/<task-id>-<slug>` branches. Integrate into `main` with the shared lock and a fast-forward. Publish when requested. [Integration contract](docs/worktrees.md)
- Test desktop experiments in isolated guests and visually inspect Hyprland changes. Use the installed launcher’s scoped approval where required. [Lab boundaries](docs/nixos-lab.md)
