# 6. Troubleshooting

Ordered by where the problem happens.

## 6.1 Build problems

### `make defconfig` drops the board

Symptom: the build produces a generic image, or the workflow check fails.

Check the target symbols:

```bash
grep -E "CONFIG_TARGET_mediatek|CONFIG_TARGET_MULTI_PROFILE|bananapi_bpi-r4-pro" .config
```

Expected:

```
CONFIG_TARGET_mediatek=y
CONFIG_TARGET_mediatek_filogic=y
CONFIG_TARGET_MULTI_PROFILE=y
CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_bananapi_bpi-r4-pro-8x=y
```

If they are missing, the config does not match the current OpenWrt tree.
Select the board with `make menuconfig`, save, then copy `.config` back into
`configs/`.

### Package not found

```
warning: config symbol CONFIG_PACKAGE_foo is not defined
```

The package name changed or the package is not in any feed. Remove the line,
or find the current name:

```bash
./scripts/feeds search foo
```

### Build stops in the middle

Find the first real error:

```bash
make -j1 V=s 2>&1 | tee build.log
grep -n -i "error" build.log | head -20
```

A parallel build often hides the first failure. The serial build shows it.

### Out of disk

```
No space left on device
```

A full build needs about 25 to 30 GB. Free space, or move the build to a
larger disk:

```bash
df -h .
du -sh openwrt/build_dir openwrt/dl
make clean      # keep downloads and config
```

`make dirclean` removes more; `make distclean` removes everything.

### Out of memory while linking

Reduce parallelism:

```bash
make -j4
```

Or add swap on the host.

## 6.2 Board does not boot

### No serial output

- Check the USB-C cable: it must carry data, not only power.
- Check the port: `dmesg | grep tty`.
- Check the terminal: **115200 8N1**, no flow control.
- Try the other USB-C port if the board has more than one.

### Serial output but no boot

Watch the U-Boot output for the failing read:

- `Bad magic` or `Wrong image`: bad image file.
- `mmc read` errors: bad or missing microSD.
- `ubi` errors: damaged SPI-NAND.

Boot from microSD and reinstall:

1. Write `sdcard.img.gz` to the card again.
2. Boot from the card.
3. Reinstall to NAND from the U-Boot menu.

### Boots to the U-Boot prompt only

The environment may be broken. At the `=>` prompt:

```
setenv bootconf_extra mt7988a-bananapi-bpi-r4-pro-cn13#mt7988a-bananapi-bpi-r4-pro-cn14#mt7988a-bananapi-bpi-r4-pro-8x-lan-sfp#mt7988a-bananapi-bpi-r4-pro-8x-wan-sfp
saveenv
reset
```

For the 4E use:

```
setenv bootconf_extra mt7988a-bananapi-bpi-r4-pro-cn13#mt7988a-bananapi-bpi-r4-pro-cn14#mt7988a-bananapi-bpi-r4-pro-4e-wan-sfp
saveenv
reset
```

### Reset to factory U-Boot settings

From the U-Boot menu choose **Reset all settings to factory defaults**, or
from the prompt:

```
run reset_factory
reset
```

## 6.3 Modem is not detected

### `lspci` shows nothing for `17cb`

1. Confirm the B-key overlay is active:

```bash
fw_printenv bootconf_extra
```

It must contain `...-cn15` (CN15) or `...-cn18` (CN18), not `...-cn13` or
`...-cn14`.
2. Reseat the module.
3. Check antennas and SIM.
4. Try the other B-key slot.
5. Check the kernel log:

```bash
dmesg | grep -i -E "pcie|mhi|17cb"
```

### PCIe sees `17cb:0309`, but no MHI device

```bash
dmesg | grep -i mhi
lsmod | grep mhi
```

Load the modules:

```bash
modprobe mhi_pci_generic
ls /sys/bus/mhi/devices/
```

If `MHI ready timeout` appears, the modem did not finish booting. Power cycle
the board, wait 60 seconds, and check again.

### MHI is up, but `mmcli -L` shows nothing

```bash
/etc/init.d/modemmanager restart
sleep 20
mmcli -L
logread | grep -i modemmanager | tail -50
```

Run ModemManager in debug mode:

```bash
/etc/init.d/modemmanager stop
/usr/sbin/ModemManager --debug 2>&1 | tee /tmp/mm.log
```

Watch `/tmp/mm.log` while you power the modem. Look for the port probing
result.

### Modem listed, but no SIM

```bash
mmcli -m 0
mmcli -m 0 --sim 0
```

- Check SIM orientation and seating.
- Try the other SIM slot.
- Check that the SIM is not PIN-locked.
- Some modules need a power cycle after inserting the SIM.

### Modem listed, but registration fails

```bash
mmcli -m 0 --3gpp-register-home
mmcli -m 0 --signal-get
```

- Check antennas.
- Check the band support of the module against your carrier.
- Check that the SIM has service.
- Try a manual network selection in LuCI, or check `mmcli --help` for the
  modem mode options.

### Connection fails

```bash
mmcli -m 0 --simple-connect="apn=internet"
logread | grep -i -E "mm|bearer|qmi" | tail -50
```

- APN wrong: many carriers need a specific APN, user, and password.
- IPv6-only APN: try `ip-type=ipv4v6`.
- Roaming: set `allow_roaming` or the carrier profile.
- Modem in low-power state: `mmcli -m 0 --set-power-state-on`.

## 6.4 Recovery and brick prevention

Keep these ready before you flash anything:

- Serial console working.
- The vendor recovery image for your board.
- The OpenWrt `initramfs-recovery.itb` for your board.
- A TFTP server on `192.168.1.254` if you need the U-Boot TFTP path.

The board's reset button at power-on starts the TFTP recovery path. The board
uses `192.168.1.1`; the TFTP server must use `192.168.1.254`.

If the bootloader is dead, use the MT7988 UART boot ROM recovery
(`mtk_uartboot`) with the vendor instructions. This is a last resort and easy
to get wrong.

## 6.5 Getting help

When you ask for help, include:

- Board variant (8X or 4E)
- OpenWrt version or commit
- Output of `lspci -nn`
- Output of `dmesg | grep -i -E "mhi|pcie|17cb"`
- Output of `mmcli -L` and `mmcli -m 0`
- `fw_printenv bootconf_extra`
- The exact APN settings, with secrets removed
