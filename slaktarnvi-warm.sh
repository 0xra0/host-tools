#!/usr/bin/env bash
# Prepare the host pipelines of the title (after slaktarnvi-shaders; resumable).
set -euo pipefail
DESTROOT=${DESTROOT:-${WORKSPACE:-$HOME/workspace}/destdir}
ROOT=${ROOT:-$DESTROOT/slaktarnvi}
[ -n "${GAME_DIR:-}" ] || { echo "slaktarnvi: set GAME_DIR to your dump" >&2; exit 1; }
[ -x "$ROOT/linux/run-xmem.sh" ] || { echo "slaktarnvi: not installed at $ROOT" >&2; exit 1; }
[ -d "$GAME_DIR" ] || { echo "slaktarnvi: dump not found: $GAME_DIR" >&2; exit 1; }
export GAME_DIR
exec "$ROOT/linux/run-xmem.sh" warm "$@"
