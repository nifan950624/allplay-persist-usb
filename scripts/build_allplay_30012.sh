#!/usr/bin/env bash
# Build allplay-tesla for Tesla CN 2026.26.300.12 and pack the deploy tarball.
# Run this on a Linux x86_64 host (e.g. GitHub Actions ubuntu-24.04) with:
#   QT4_INCLUDE=/path/to/qt4-headers  ./scripts/build_allplay_30012.sh
# On Docker-capable hosts see upstream DEVELOPMENT.md for the container path.
#
# Env:
#   ALLPLAY_SRC      existing checkout of https://github.com/XiaoMiku01/allplay-tesla
#                    (if unset, a shallow clone is made under ./allplay-tesla-src)
#   QT4_INCLUDE      dir containing QtCore/QObject from Qt 4.8.7 headers (required)
#   OUT              output dir (default: <repo>/build)
# Output:
#   $OUT/allplay-tesla-deploy.tar.gz   (contains allplay-tesla/ ready for /tmp)
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
OUT=${OUT:-$ROOT/build}
QT4_INCLUDE=${QT4_INCLUDE:-}
[ -n "$QT4_INCLUDE" ] && [ -f "$QT4_INCLUDE/QtCore/QObject" ] || {
  echo "QT4_INCLUDE must point to Qt 4.8.7 headers (containing QtCore/QObject)" >&2; exit 2; }
[ "$(uname -s)" = "Linux" ] && [ "$(uname -m)" = "x86_64" ] || {
  echo "run on Linux x86_64 (or use the GitHub Actions workflow)" >&2; exit 2; }

SRC=${ALLPLAY_SRC:-$ROOT/allplay-tesla-src}
if [ ! -d "$SRC/.git" ]; then
  git clone --depth 1 https://github.com/XiaoMiku01/allplay-tesla.git "$SRC"
fi
cd "$SRC"

./scripts/build-ffmpeg.sh --native --jobs "$(nproc)"
QT4_INCLUDE="$QT4_INCLUDE" ./scripts/build.sh --native --jobs "$(nproc)" \
  -DALLPLAY_QTCAR_PROFILE=2026.26.300.12

mkdir -p "$OUT"
rm -rf dist
cmake --install build/release --prefix dist/allplay-tesla
tar -C dist -czf "$OUT/allplay-tesla-deploy.tar.gz" allplay-tesla
sha256sum "$OUT/allplay-tesla-deploy.tar.gz"
