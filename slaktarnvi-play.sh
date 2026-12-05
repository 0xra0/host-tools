#!/usr/bin/env bash
# SlaktarnVI ("Valhalla") launcher for a local host.
#
# Install root : $DESTROOT/slaktarnvi (staged by install-slaktarnvi.sh)
# Game dump    : $GAME_DIR (must be supplied)
# Log          : $XDG_DATA_HOME/valhalla-xmem/xmem.log
#
# Usage: slaktarnvi-play [VAR=value ...]          play (default)
#        RT=1 slaktarnvi-play                     the title's ray tracing (off by default)
#        OUT=2560x1440 slaktarnvi-play            another picture size
#        CONSOLE=series-s slaktarnvi-play         the lighter console profile
#        SECS=120 slaktarnvi-play                 stop after that long (tests)
#
# Any variable run-xmem.sh understands passes through; what is set here is only
# the default when you give none.
set -euo pipefail

DESTROOT=${DESTROOT:-${WORKSPACE:-$HOME/workspace}/destdir}
ROOT=${ROOT:-$DESTROOT/slaktarnvi}

[ -n "${GAME_DIR:-}" ] || { echo "slaktarnvi: set GAME_DIR to your dump" >&2; exit 1; }
[ -x "$ROOT/linux/run-xmem.sh" ] || { echo "slaktarnvi: not installed at $ROOT (see install-slaktarnvi.sh)" >&2; exit 1; }
[ -d "$GAME_DIR" ] || { echo "slaktarnvi: dump not found: $GAME_DIR" >&2; exit 1; }

export GAME_DIR
# This screen is 1920x1080; run-xmem.sh would otherwise fit 2560x1440 into it.
export OUT="${OUT:-1920x1080}"
# Series S by default: the lighter profile, more fps on this card, and its
# native output is 1920x1080 - this screen. Override with CONSOLE=series-x.
export CONSOLE="${CONSOLE:-series-s}"
# Keyboard and mouse through the title's menus without a pad (VICTORY_KEYS of run-xmem.sh's
# SKIP_INTRO handles the opening screens with SKIP_INTRO=1).
export SKIP_INTRO="${SKIP_INTRO:-1}"

exec "$ROOT/linux/run-xmem.sh" play "$@"
