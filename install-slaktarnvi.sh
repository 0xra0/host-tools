#!/usr/bin/env bash
# Build and install SlaktarnVI ("Valhalla") on a local host, in a workspace
# layout shared by the other installers here:
#
#   source + build : $WORKSPACE/SlaktarnVI
#   build work     : $WORKSPACE/build/valhalla-*
#   DESTDIR        : $DESTROOT/slaktarnvi  (the live install; hard-linked to the
#                    build tree, so updates are cheap)
#   launchers      : this folder's slaktarnvi-{play,shaders,warm}
#   game dump      : $GAME_DIR (supplied by the user; never in the repo)
#
# Privilege model: everything runs as the invoking user; nothing is installed
# system-wide and no root is used at all.
#
# Steps:
#   --preflight  check tools, the dump and the card
#   --dlls       fetch the Windows DLLs (setup-dlls.sh)
#   --driver     build the patched Mesa RADV (setup-driver.sh, 5-15 min)
#   --program    build victory.exe (setup-build.sh; needs cargo-xwin)
#   --stage      refresh DESTDIR from the build tree (hard links)
#   --proton     build proton-patched (setup-proton.sh; needs Steam's Proton
#                Experimental)
#   --all        everything except --proton (default)
set -euo pipefail

PROG=${0##*/}
WORKSPACE=${WORKSPACE:-$HOME/workspace}
SRC=${SRC:-$WORKSPACE/SlaktarnVI}
WORK=${WORK:-$WORKSPACE/build}
DESTROOT=${DESTROOT:-$WORKSPACE/destdir}
DEST="$DESTROOT/slaktarnvi"
REPO=${REPO:-https://github.com/Slaktarn700/SlaktarnVI}

die() { printf '%s: error: %s\n' "$PROG" "$*" >&2; exit 1; }
info() { printf '%s: %s\n' "$PROG" "$*"; }

mode=${1:---all}
case $mode in
  --preflight|--dlls|--driver|--program|--stage|--proton|--all) ;;
  *) printf 'Usage: %s [--preflight|--dlls|--driver|--program|--stage|--proton|--all]\n' "$PROG" >&2; exit 2 ;;
esac

if (( EUID == 0 )); then die "run as your normal user; nothing here needs root"; fi
[ -n "${GAME_DIR:-}" ] || die "set GAME_DIR to your dump"
[ -d "$GAME_DIR" ] || die "dump not found: $GAME_DIR"

# Rust may live at a non-standard prefix; resolve the pinned toolchain from the
# source tree (rust-toolchain.toml is read from the current directory).
if [ -f "$HOME/.cargo/env" ]; then source "$HOME/.cargo/env"; fi
if [ -n "${RUST_ENV:-}" ] && [ -f "$RUST_ENV" ]; then source "$RUST_ENV"; fi
[ -d "$SRC" ] || { mkdir -p "$(dirname "$SRC")"; git clone -q "$REPO" "$SRC"; }
if rustc_bin=$(cd "$SRC" && rustup which rustc 2>/dev/null); then
  export PATH="$(dirname "$rustc_bin"):$PATH"
fi
unset LDFLAGS   # an inherited -fuse-ld=mold is invalid for the PE cross tools

preflight() {
  info "preflight"
  local missing=()
  for t in git curl unzip tar python3 pkg-config ninja glslangValidator make flex bison \
           clang-cl lld-link llvm-lib x86_64-w64-mingw32-gcc cargo rustup sha256sum; do
    command -v "$t" >/dev/null 2>&1 || missing+=("$t")
  done
  [ ${#missing[@]} -eq 0 ] || die "missing tools: ${missing[*]}"
  # The card and its resizable BAR, as setup-driver.sh will check it.
  local total seen card=${CARD:-/sys/class/drm/card0/device}
  total=$(cat "$card/mem_info_vram_total")
  seen=$(cat "$card/mem_info_vis_vram_total")
  [ "$seen" -ge "$total" ] || die "resizable BAR is off ($((seen>>20)) of $((total>>20)) MB visible): BIOS 'Above 4G Decoding' + 'Re-Size BAR'"
  info "preflight OK: $((total>>20)) MB card, BAR on; dump: $GAME_DIR"
}

dlls()      { info "dlls"; SETUP_WORK="$WORK/valhalla-dlls" bash "$SRC/linux/setup-dlls.sh"; }
driver()    { info "driver (5-15 min)"; SETUP_WORK="$WORK/valhalla-driver-build" bash "$SRC/linux/setup-driver.sh"; }
program()   {
  info "program"
  export XWIN_ACCEPT_LICENSE=1
  command -v cargo-xwin >/dev/null 2>&1 || cargo install --locked cargo-xwin
  SETUP_WORK="$WORK/valhalla-build" bash "$SRC/linux/setup-build.sh"
}
proton()    {
  info "proton-patched (5-20 min; needs Steam's Proton Experimental)"
  PROTON="${PROTON:-$HOME/.local/share/Steam/steamapps/common/Proton - Experimental}" \
    SETUP_WORK="$WORK/valhalla-proton-build" bash "$SRC/linux/setup-proton.sh"
}
stage() {
  info "staging $DEST (hard links; the build tree stays the source of truth)"
  mkdir -p "$DESTROOT"
  # Refresh what changes between builds; keep proton-patched if it is there.
  for item in linux target patches; do
    rm -rf "$DEST/$item"
    cp -al "$SRC/$item" "$DEST/$item"
  done
  touch "$DEST/.victory-root"
  for f in linux/run-xmem.sh linux/run-victory.sh linux/keep/ms-d3d/d3dcompiler_47.dll \
           linux/keep/ms-d3d/dxil.dll linux/driver/share/vulkan/icd.d/radeon_icd.x86_64.json \
           linux/driver/lib/libvulkan_radeon.so target/x86_64-pc-windows-msvc/release/victory.exe \
           patches/mesa.patch .victory-root; do
    [ -e "$DEST/$f" ] || die "staged item missing: $f"
  done
  # The launchers of this folder point here already; make sure they are current.
  for s in slaktarnvi-play.sh slaktarnvi-shaders.sh slaktarnvi-warm.sh; do
    [ -x "$(dirname "$0")/$s" ] || die "launcher missing: $(dirname "$0")/$s"
  done
  info "staged: $DEST"
}

case $mode in
  --preflight) preflight ;;
  --dlls)      preflight; dlls ;;
  --driver)    preflight; driver ;;
  --program)   preflight; program ;;
  --stage)     stage ;;
  --proton)    preflight; proton; stage ;;
  --all)       preflight; dlls; driver; program; stage ;;
esac
info "done ($mode)"
