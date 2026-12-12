# 1. Hardware and OpenWrt support

This page explains what is supported by whom. Read it once so you know which
parts come from OpenWrt and which parts come from the board vendor.

## 1.1 The board

The BPI-R4 Pro is a MediaTek MT7988A (Filogic 880) router board from Banana Pi.

| Feature | BPI-R4 Pro 8X | BPI-R4 Pro 4E |
| --- | --- | --- |
| SoC | MT7988A, 4x Cortex-A73 @1.8 GHz | same |
| RAM | 8 GB DDR4 | 4 GB DDR4 |
| Storage | 256 MB SPI-NAND, 8 GB eMMC, microSD | same |
| WAN/LAN | 2x 10G RJ45/SFP+ combo, 4x 2.5G RJ45, 1x 1G RJ45 | port mix differs by variant; check the Banana Pi product page |

Both variants have:

- 3x M.2 B-key slots for 4G/5G modules (USB3.2, with PCIe shared to M-key)
- 2x M.2 M-key slots (PCIe 3.0 x1) for NVMe
- 2x mini-PCIe slots for Wi-Fi cards
- USB Type-C debug console
- Power from USB-C PD or a DC barrel jack

The exact slot map comes from the upstream device tree:

```
/* M.2 (11280000) 1L0 key-m SSD1 CN13 / key-b SIM1 CN15 */
/* M.2 (11290000) 1L1 key-m SSD2 CN14 / key-b SIM2 CN18 */
```

So **CN15** and **CN18** are the B-key slots. **CN13** and **CN14** are the
M-key NVMe slots. Each pair shares one PCIe lane.

## 1.2 Upstream OpenWrt support

Upstream OpenWrt supports the board in snapshot. The support was added by
[openwrt/openwrt PR #21083](https://github.com/openwrt/openwrt/pull/21083)
("mediatek: add support for BananaPi BPi-R4 Pro 8X") and follow-up patches
for the 4E variant.

Snapshot images are published for both variants:

- `openwrt-mediatek-filogic-bananapi_bpi-r4-pro-8x-*`
- `openwrt-mediatek-filogic-bananapi_bpi-r4-pro-4e-*`

Published artifacts include `sdcard.img.gz`, `squashfs-sysupgrade.itb`,
`initramfs-recovery.itb`, `emmc-gpt.bin`, `emmc-preloader.bin`,
`emmc-bl31-uboot.fip`, `snand-preloader.bin` and `snand-bl31-uboot.fip`.

The stable OpenWrt release (25.12.x at the time of writing) does **not** ship
the board. Use snapshot or build from the `main` branch. Do not mix a snapshot
kernel with release packages.

## 1.3 Vendor alternatives

If you need vendor-tuned firmware, these exist:

- `BPI-SINOVOIP/BPI-R4PRO-8X-OPENWRT-V24.10.0-Master-Devel`
- `BPI-SINOVOIP/BPI-R4PRO-4E-OPENWRT-V24.10.0-Master-Devel`
- `BPI-SINOVOIP/bpirouteros`
- `frank-w/openwrt` branch `R4Pro_PR8` (Frank Wunderlich, board DTS author)

This guide uses upstream OpenWrt because it is the cleanest base and gets
fixes directly. The vendor firmware is useful as a recovery image.

## 1.4 The SDX75 modem

SDX75 is Qualcomm's Snapdragon X75 5G modem platform. Modules built on it
(Quectel RM551E-GL, Fibocom FM190W-GL, and others) appear on the PCIe bus:

- PCI vendor/device ID: `17cb:0309` (Qualcomm)
- Kernel driver: `mhi_pci_generic` (MHI bus over PCIe)
- MHI ready timeout: `50000 ms` (the modem needs about 50 s to boot)
- Userspace: ModemManager talks to the MHI channels

The mainline kernel already contains an entry for this device. In
`drivers/bus/mhi/host/pci_generic.c`:

```c
static const struct mhi_pci_dev_info mhi_qcom_sdx75_info = {
        .name = "qcom-sdx75m",
        .fw = "qcom/sdx75m/xbl.elf",
        .edl = "qcom/sdx75m/edl.mbn",
        ...
};

{ PCI_DEVICE(PCI_VENDOR_ID_QCOM, 0x0309),
        .driver_data = (kernel_ulong_t) &mhi_qcom_sdx75_info },
```

OpenWrt provides the needed kernel modules:

- `kmod-mhi-bus` (MHI bus core)
- `kmod-mhi-pci-generic` (MHI PCI controller driver, depends on `kmod-mhi-bus`)
- `kmod-mhi-wwan-ctrl` (WWAN control ports)
- `kmod-mhi-wwan-mbim` (MBIM over MHI)
- `kmod-mhi-net` (MHI network interface)

So you do not need to patch the kernel for the modem. You only need the right
packages and the right slot overlay.

## 1.5 What you must decide

1. Board variant: 8X or 4E.
2. Which B-key slot: CN15 (PCIe2) or CN18 (PCIe3).
3. Whether you keep NVMe in the M-key slot that shares the lane, or give the
   lane to the modem.

You select the PCIe role with a device-tree overlay loaded by U-Boot
(`bootconf_extra`). Section 4 covers it.
