# OpenWrt on Banana Pi BPI-R4 Pro with an SDX75 5G modem

A complete, step-by-step build and install guide for:

- **Board:** Banana Pi BPI-R4 Pro 8X or 4E (MediaTek MT7988A / Filogic 880)
- **Modem:** Qualcomm SDX75 5G module in an M.2 B-key slot
  (Quectel RM551E-GL, Fibocom FM190W-GL, and other SDX75 modems)
- **Firmware:** upstream OpenWrt, built either locally or on GitHub Actions

The board and the modem are supported by separate parts of OpenWrt, so this
guide combines both. It also ships a ready-to-run GitHub Actions workflow so
you can build the firmware in the cloud.

> **Reality check.** The board runs OpenWrt snapshot (`bananapi_bpi-r4-pro-8x`
> or `bananapi_bpi-r4-pro-4e`). The SDX75 is a PCIe/MHI modem: the kernel sees
> it as PCI ID `17cb:0309` and the `mhi_pci_generic` driver binds it. ModemManager
> then controls it. No vendor firmware is required for the modem side.

## Start here

| I want to... | Read |
| --- | --- |
| Understand what hardware/support exists | [docs/01-hardware-and-support.md](docs/01-hardware-and-support.md) |
| Build firmware in GitHub (no local PC) | [docs/02-build-on-github.md](docs/02-build-on-github.md) |
| Build locally on Linux | [docs/03-build-locally.md](docs/03-build-locally.md) |
| Flash and first boot | [docs/04-flash-and-first-boot.md](docs/04-flash-and-first-boot.md) |
| Bring up the SDX75 modem | [docs/05-sdx75-modem.md](docs/05-sdx75-modem.md) |
| Fix problems | [docs/06-troubleshooting.md](docs/06-troubleshooting.md) |

## Quick start (GitHub build)

1. Create a repository from this template (or fork it).
2. Pick your board config in `configs/` (`bpi-r4-pro-8x-sdx75.config` or
   `bpi-r4-pro-4e-sdx75.config`) and add any extra packages.
3. Push. The workflow `.github/workflows/build-openwrt.yml` builds both boards.
4. Download the images from the workflow artifacts or the GitHub Release.
5. Flash the SD card image, then install to eMMC/NVMe as described in
   [docs/04-flash-and-first-boot.md](docs/04-flash-and-first-boot.md).

## What is in this repository

```
configs/                      OpenWrt build configs (one per board)
files/etc/uci-defaults/        first-boot modem setup script
.github/workflows/            GitHub Actions build
scripts/                      helper scripts (build, flash, modem check)
docs/                         the step-by-step guide
```

## Key facts used by this guide

- Board target: `mediatek` / `filogic`, device
  `bananapi_bpi-r4-pro-8x` or `bananapi_bpi-r4-pro-4e`.
- SDX75 PCI ID: `17cb:0309`, MHI driver `mhi_pci_generic`, ready timeout
  `50000 ms`.
- B-key slots (CN15 on PCIe2, CN18 on PCIe3) share the PCIe lane with the
  M-key NVMe slots (CN13, CN14). You choose which one is active with a
  device-tree overlay at boot.
- Modem packages: `kmod-mhi-pci-generic`, `kmod-mhi-wwan-ctrl`,
  `kmod-mhi-wwan-mbim`, `modemmanager`, `luci-proto-modemmanager`,
  `pciutils`, `usbutils`.

## Warning

Flashing a bootloader or a wrong image can brick the board. Read
[docs/04-flash-and-first-boot.md](docs/04-flash-and-first-boot.md) fully before
you write anything to eMMC or SPI-NAND. Keep the serial console and the vendor
recovery image available.
