# 4. Flash and first boot

Read this whole page before you write anything to the board. A wrong image or
a wrong bootloader write can brick the board. The serial console and the
vendor recovery image are your safety net.

## 4.1 What you need

- BPI-R4 Pro 8X or 4E
- microSD card, 8 GB or larger
- USB-C cable for the debug console
- Serial terminal at **115200 8N1**
- Power supply: USB-C PD (20 V) or the DC barrel jack
- The images for your board, from one of these sources:
  - OpenWrt snapshot: `https://downloads.openwrt.org/snapshots/targets/mediatek/filogic/`
  - Your own build: `openwrt/bin/targets/mediatek/filogic/` or the GitHub
    Actions artifact

File names below use `<board>` for `bananapi_bpi-r4-pro-8x` or
`bananapi_bpi-r4-pro-4e`. Pick the files for your board. Never flash an 8X
image on a 4E board, or the reverse.

## 4.2 Connect the serial console

1. Connect the USB-C debug port to your PC.
2. Open the port:

```bash
picocom -b 115200 /dev/ttyUSB0
```

3. Power the board. U-Boot output appears immediately.

If you see garbage, the baud rate or the port is wrong. If you see nothing,
check the cable (some USB-C cables are power-only) and the port name
(`dmesg | grep tty`).

## 4.3 Write the image to microSD

Download `...-sdcard.img.gz`, then write it.

With the helper script:

```bash
./scripts/flash-sdcard.sh /path/to/openwrt-...-sdcard.img.gz /dev/sdX
```

Or with `dd`:

```bash
gunzip -c openwrt-...-sdcard.img.gz | \
  sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

`/dev/sdX` must be the whole card, not a partition such as `/dev/sdX1`.
Double-check with `lsblk` first. This erases the card.

Insert the card into the board.

## 4.4 First boot from microSD

Power on and watch the serial console. The OpenWrt U-Boot menu appears:

```
( ( ( OpenWrt ) ) )  [SD card]
0. Initialize environment.
1. Boot system via TFTP.
2. Boot production system from SD card.
3. Boot recovery system from SD card.
4. Load production system via TFTP then write to SD card.
5. Load recovery system via TFTP then write to SD card.
6. Install bootloader, recovery and production to NAND.
7. Reboot.
8. Reset all settings to factory defaults.
```

Menu numbers can change between snapshots. Select by label, not by number.

Choose **Boot production system from SD card** to test the system first.

The default OpenWrt address is `192.168.1.1`. Connect a LAN port and open
`http://192.168.1.1` in a browser. The first login has no password; set one
immediately.

## 4.5 Install to SPI-NAND (recommended)

SPI-NAND holds the bootloader plus a recovery and a production system. This is
the board's main rescue path.

1. Boot from microSD.
2. In the U-Boot menu, choose
   **Install bootloader, recovery and production to NAND**.
3. Wait for the writes to finish. Do not remove power.
4. Power off, remove the microSD card, power on.

The board now boots from SPI-NAND. The menu title says `[SPI-NAND]` and offers
production, recovery, and the eMMC install entry.

If NAND is not detected, the menu prints `NAND not detected`. Check that the
board variant and image match.

## 4.6 Install to eMMC (optional)

Use this only after the SPI-NAND install works. The NAND U-Boot menu stages
the eMMC install data.

1. Boot from SPI-NAND.
2. In the U-Boot menu, choose
   **Install bootloader, recovery and production to eMMC**.
3. Wait. The menu writes the BL2 preloader, the BL31+U-Boot FIP, the recovery
   image, and the production image to eMMC.
4. Reboot.

If the board still boots from NAND, that is not a failure: NAND keeps a full
rescue system. The eMMC menu entries (TFTP write) are available when the eMMC
U-Boot is running.

Do not power off during the eMMC write. A half-written bootloader needs serial
recovery.

## 4.7 Choose the B-key slot for the modem (PCIe overlay)

The B-key modem slots share PCIe lanes with the M-key NVMe slots:

| PCIe controller | Default overlay | Alternative overlay | Slot |
| --- | --- | --- | --- |
| PCIe2 | `...-cn13` | `...-cn15` | CN15 = M.2 B-key |
| PCIe3 | `...-cn14` | `...-cn18` | CN18 = M.2 B-key |

U-Boot loads a list of device-tree overlays from `bootconf_extra`. The default
is:

```
mt7988a-bananapi-bpi-r4-pro-cn13#mt7988a-bananapi-bpi-r4-pro-cn14#mt7988a-bananapi-bpi-r4-pro-8x-lan-sfp#mt7988a-bananapi-bpi-r4-pro-8x-wan-sfp
```

For the 4E board:

```
mt7988a-bananapi-bpi-r4-pro-cn13#mt7988a-bananapi-bpi-r4-pro-cn14#mt7988a-bananapi-bpi-r4-pro-4e-wan-sfp
```

To put the modem in **CN15**, replace `...-cn13` with `...-cn15`. To put it in
**CN18**, replace `...-cn14` with `...-cn18`. Keep the rest of the list.

Example for CN15 on the 8X:

```
fw_setenv bootconf_extra mt7988a-bananapi-bpi-r4-pro-cn15#mt7988a-bananapi-bpi-r4-pro-cn14#mt7988a-bananapi-bpi-r4-pro-8x-lan-sfp#mt7988a-bananapi-bpi-r4-pro-8x-wan-sfp
```

This uses `uboot-envtools`, which is included in the provided configs. It
works when OpenWrt runs from SPI-NAND or eMMC. When you boot from microSD, the
environment may not be readable: use the U-Boot console instead.

From the U-Boot console the same change is:

```
setenv bootconf_extra <new list>
saveenv
reset
```

The overlay also sets the PCIe mux GPIO:

- PCIe2 GPIO79: `0` = B-key CN15, `1` = M-key CN13
- PCIe3 GPIO63: `0` = B-key CN18, `1` = M-key CN14

You cannot use the NVMe drive and the B-key modem on the same lane at the same
time.

## 4.8 Recover from a bad U-Boot setting

If the board stops booting after an environment change:

1. Connect the serial console and power on.
2. Stop autoboot and reach the `=>` prompt.
3. Restore the default list:

```
setenv bootconf_extra mt7988a-bananapi-bpi-r4-pro-cn13#mt7988a-bananapi-bpi-r4-pro-cn14#mt7988a-bananapi-bpi-r4-pro-8x-lan-sfp#mt7988a-bananapi-bpi-r4-pro-8x-wan-sfp
saveenv
reset
```

For the 4E, use the 4E list from section 4.7.

If the bootloader itself is broken:

- The reset button at power-on starts the TFTP recovery path
  (`192.168.1.1` on the board, TFTP server `192.168.1.254`).
- The vendor firmware from
  `https://github.com/BPI-SINOVOIP/BPI-R4PRO-8X-OPENWRT-V24.10.0-Master-Devel`
  or the 4E repository contains the vendor recovery images.
- As a last resort, the MT7988 boot ROM can be driven over UART with
  `mtk_uartboot`. Follow the board vendor's instructions exactly.

## 4.9 Upgrades

Once OpenWrt runs, upgrade with the sysupgrade image:

```bash
sysupgrade -n /tmp/openwrt-...-squashfs-sysupgrade.itb
```

- `-n` does not keep the configuration. Omit it to keep `/etc/config`.
- Do not use the `sdcard.img.gz` for an upgrade.
- Do not flash an image built for a different board.

LuCI does the same: **System > Backup / Flash Firmware**.
