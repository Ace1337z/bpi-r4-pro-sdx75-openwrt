#!/usr/bin/env bash
# Write an OpenWrt SD-card image to a microSD card.
#
# Usage:
#   ./scripts/flash-sdcard.sh <image.img|image.img.gz> <block-device>
#
# Example:
#   ./scripts/flash-sdcard.sh ./openwrt-...-sdcard.img.gz /dev/sdX
#
# THIS ERASES THE TARGET DEVICE.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <image.img|image.img.gz> <block-device>" >&2
  exit 1
fi

IMG="$1"
DEV="$2"

[ -f "${IMG}" ] || { echo "ERROR: image not found: ${IMG}" >&2; exit 1; }
[ -b "${DEV}" ] || { echo "ERROR: not a block device: ${DEV}" >&2; exit 1; }

if [ "$(id -u)" -eq 0 ]; then
  SUDO=""
else
  SUDO="sudo"
fi

# Refuse to write to a mounted device or one with mounted partitions.
if findmnt -rn -S "${DEV}" -o TARGET >/dev/null 2>&1; then
  echo "ERROR: ${DEV} is mounted. Unmount it first." >&2
  exit 1
fi
if lsblk -rno NAME,MOUNTPOINT "${DEV}" 2>/dev/null | awk '$2 != "" { found=1 } END { exit !found }'; then
  echo "ERROR: a partition of ${DEV} is mounted. Unmount it first." >&2
  lsblk "${DEV}"
  exit 1
fi

echo "== Target device:"
lsblk "${DEV}"
echo
echo "== Image: ${IMG}"
echo "== Device size: $(lsblk -bdno SIZE "${DEV}" | numfmt --to=iec 2>/dev/null || lsblk -bdno SIZE "${DEV}")"
echo
echo "This will ERASE ${DEV} completely."
read -r -p "Type ERASE to continue: " ANSWER
[ "${ANSWER}" = "ERASE" ] || { echo "Aborted."; exit 1; }

if [[ "${IMG}" == *.gz ]]; then
  gzip -dc "${IMG}" | ${SUDO} dd of="${DEV}" bs=4M status=progress conv=fsync
else
  ${SUDO} dd if="${IMG}" of="${DEV}" bs=4M status=progress conv=fsync
fi
sync

echo
echo "== Done. Remove the card safely:"
${SUDO} eject "${DEV}" 2>/dev/null || true
