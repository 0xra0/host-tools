# Host tools

Reusable scripts for building, staging and launching a SlaktarnVI ("Valhalla")
setup on a Linux host with an AMD Radeon card. Paths are environment-overridable
so others can reuse the layout; nothing here contains game files, binaries, or
host-specific secrets.

Everything runs as the invoking user. Root is used only where a privileged copy
is unavoidable (one `pkexec` call in the installers), and the project's own
`setup.sh` when it asks for dependencies.

## Layout

The scripts assume this workspace layout, all overridable by environment
variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `WORKSPACE` | `$HOME/workspace` | Parent of source, build, destdir and scripts |
| `SRC` | `$WORKSPACE/SlaktarnVI` | SlaktarnVI source checkout |
| `WORK` | `$WORKSPACE/build` | Build work directories |
| `DESTROOT` | `$WORKSPACE/destdir` | Staging root |
| `GAME_DIR` | *(unset; must be supplied)* | Directory holding your own legally obtained dump |
| `REPO` | `https://github.com/Slaktarn700/SlaktarnVI.git` | Source repository |

The dump is never stored in the repo. Point `GAME_DIR` at your own copy.

## Scripts

- `install-slaktarnvi.sh` — build the Mesa driver, the Windows program and the
  patched Proton; stage everything into `$DESTROOT/slaktarnvi`.
- `slaktarnvi-play.sh` / `slaktarnvi-shaders.sh` / `slaktarnvi-warm.sh` — launch the
  staged install, precompile shaders, or warm the host pipelines.

## Legal

No game files, code or assets are included. You must supply your own legally
obtained copy of any title. This project is not affiliated with or endorsed by
any game developer, publisher, or platform holder.
