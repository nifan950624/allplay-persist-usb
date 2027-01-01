#!/usr/bin/env bash
# Assemble the persistent AllPlay-only U-disk image (AMD INFOZ, 2026.26.300.12).
#
# Inputs (env):
#   ALLPLAY_DEPLOY  path to allplay-tesla-deploy.tar.gz (built by scripts/build_allplay_30012.sh)
#   OUT_DIR         output directory (default: <repo>/build)
# Output:
#   $OUT_DIR/allplay_persist_install.img.gz   (flash this to the USB drive)
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
DEPLOY=${ALLPLAY_DEPLOY:-$ROOT/build/allplay-tesla-deploy.tar.gz}
OUT=${OUT_DIR:-$ROOT/build}

[ -f "$DEPLOY" ] || { echo "missing $DEPLOY (set ALLPLAY_DEPLOY)" >&2; exit 1; }
mkdir -p "$OUT"

cd "$ROOT/usb-lvm-tool"
ALLPLAY_STANDALONE=1 \
ALLPLAY_DEPLOY="$DEPLOY" \
  python3 usb_lvm_tool.py build --platform amd

gzip -c -n out/plaidbox_install.img > "$OUT/allplay_persist_install.img.gz"

echo "== built =="
ls -l "$OUT/allplay_persist_install.img.gz"
( cd "$OUT" && { sha256sum allplay_persist_install.img.gz 2>/dev/null || shasum -a 256 allplay_persist_install.img.gz; } )
( cd "$ROOT/usb-lvm-tool" && { sha256sum out/plaidbox_install.img 2>/dev/null || shasum -a 256 out/plaidbox_install.img; } )
