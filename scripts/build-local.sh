#!/usr/bin/env bash
# Build OpenWrt for the BPI-R4 Pro with SDX75 modem support.
#
# Usage:
#   ./scripts/build-local.sh [8x|4e]
#
# Environment:
#   JOBS          parallel build jobs (default: nproc)
#   OPENWRT_DIR   OpenWrt source tree (default: <repo>/openwrt)
set -euo pipefail

BOARD="${1:-8x}"
case "${BOARD,,}" in
  8x) CONFIG="bpi-r4-pro-8x-sdx75.config" ;;
  4e) CONFIG="bpi-r4-pro-4e-sdx75.config" ;;
  *)
    echo "Usage: $0 [8x|4e]" >&2
    exit 1
    ;;
esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${OPENWRT_DIR:-${ROOT}/openwrt}"
JOBS="${JOBS:-$(nproc)}"

echo "== Board:     ${BOARD}"
echo "== Config:    ${CONFIG}"
echo "== Source:    ${SRC}"
echo "== Jobs:      ${JOBS}"

if [ ! -d "${SRC}/.git" ]; then
  echo "== Cloning OpenWrt"
  git clone --depth 1 https://github.com/openwrt/openwrt.git "${SRC}"
fi

cd "${SRC}"

echo "== Updating feeds"
./scripts/feeds update -a
./scripts/feeds install -a

echo "== Applying config"
cp "${ROOT}/configs/${CONFIG}" .config
make defconfig

PROFILE="bananapi_bpi-r4-pro-${BOARD}"
if ! grep -q "CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_${PROFILE}=y" .config; then
  echo "ERROR: ${PROFILE} is not enabled in .config" >&2
  echo "Run 'make menuconfig' and select the board, then retry." >&2
  exit 1
fi

echo "== Adding custom files"
mkdir -p files
cp -a "${ROOT}/files/." files/

echo "== Downloading sources"
make download -j"${JOBS}" || make download -j1 V=s

echo "== Building"
make -j"${JOBS}"

echo
echo "== Done. Images:"
ls -lh bin/targets/mediatek/filogic/
