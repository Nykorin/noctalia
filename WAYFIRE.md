# Noctalia for Wayfire (`wayfire` branch)

This branch is an **unofficial fork** of [Noctalia](https://github.com/noctalia-dev/noctalia): upstream `main` plus changes for [Wayfire](https://github.com/WayfireWM/wayfire), such as minimise animations that aim at the taskbar and dock icons, and a few features that need extra Wayfire plugins. Upstream has decided not to take Wayfire-specific integration, so these changes live here instead.

Please report problems with this branch [on this fork](https://github.com/Nykorin/noctalia/issues), not to Noctalia, whose maintainers don't support it.

## What it changes

- **Minimise animations aim at the icon.** The taskbar and dock tell the compositor where each window's icon is (`zwlr_foreign_toplevel_handle_v1.set_rectangle`), so Wayfire's minimise animations, such as `squeezimize`, shrink the window into its icon instead of drifting away.
- **Grouping taskbar windows by workspace.** The taskbar's `group_by_workspace` (and `only_active_workspace`, `group_single_icon_per_app`) work on Wayfire, and workspaces show whether they have windows. Each window belongs to the workspace its centre is on, read from Wayfire's IPC.
- **Workspaces as a grid.** With the workspaces widget option `grid = true`, the bar shows workspaces in rows and columns, as Wayfire lays them out, instead of a single line.
- **A pixdecor theme template.** The "Wayfire (pixdecor)" template copies the theme's colors into the `[pixdecor]` section of Wayfire's config, for the [pixdecor](https://github.com/soreau/pixdecor) window decorations.

Everything else is upstream Noctalia, unchanged. Minimising from the taskbar and dock is part of upstream Noctalia itself: Wayfire is a compositor Noctalia doesn't recognise, and on those it minimises through `wlr-foreign-toplevel`.

## Requirements

- Wayfire 0.11 or later, with these plugins enabled in `[core] plugins`:
  - `foreign-toplevel`, which minimising and the icon positions go through.
  - `animate`, with a `minimize_animation` of your choice, for the animation.
  - For grouping by workspace: `ipc` and `ipc-rules`, and a plugin that offers `ext-workspace-v1` for the workspace list. On Wayfire 0.11 that's `ext-workspace-bridge` from [wayfire-plugins](https://github.com/Nykorin/wayfire-plugins#ext-workspace-bridge). From the Wayfire release after 0.11, Wayfire's own `ext-workspace` plugin works too; load only one of the two. Wayfire's own plugin names workspaces like `WL-1:workspace-0-0`, which Noctalia's workspaces widget shows as they are (by default only the first letter, `W`); `ext-workspace-bridge` names them `1`, `2`, `3`, … row by row.
- Grouping by workspace finds Wayfire through `WAYFIRE_SOCKET`. If you start Noctalia through systemd, make sure it reaches it.

Without the extra plugins, the other features still work, but grouping by workspace doesn't, so leave `group_by_workspace` off.

## Building and installing

Build it the same way as upstream Noctalia ([BUILDING.md](BUILDING.md)), from this branch:

```sh
git clone -b wayfire https://github.com/Nykorin/noctalia.git
cd noctalia
just configure release
just build release
sudo just install release
```

This installs to `/usr/local`, which comes before `/usr` in `PATH`, so it takes the place of a packaged Noctalia without removing it. Package updates then have no effect until you uninstall this build (`sudo just uninstall release`, run from the same folder).

If you go back to a Noctalia without this branch, turn `group_by_workspace` off first: elsewhere on Wayfire it shows empty workspaces.

## Updating

The branch is kept on top of upstream `main` by rebasing, so its history is rewritten on every update and `git pull` won't work. Update with:

```sh
git fetch origin
git reset --hard origin/wayfire
just build release
sudo just install release
```

`git reset --hard` discards local changes in the clone.

Window previews in the taskbar (`window_preview`) were taken out of this branch on 2026-11-28, as they often didn't show or went stale. The option is now ignored, apart from an "unknown setting" warning, so you can delete it from your settings; the `toplevel-capture` plugin is no longer needed.

The `wayfire-extras` branch has been folded into this one and deleted. If your clone follows it, switch with `git fetch origin && git checkout -B wayfire origin/wayfire`.

The fork is maintained for as long as its author uses Noctalia on Wayfire.
