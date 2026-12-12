# 5. Bring up the SDX75 5G modem

This page assumes the board boots OpenWrt and the modem is in a B-key slot
(CN15 or CN18). See [04-flash-and-first-boot.md](04-flash-and-first-boot.md)
section 4.7 to select the right PCIe overlay.

## 5.1 Hardware checklist

1. Power off the board.
2. Insert the SDX75 module into the B-key slot at an angle, then press it
   flat and screw it down.
3. Insert the SIM card into the matching SIM slot. CN15 uses SIM1, CN18 uses
   SIM2 according to the device tree comments.
4. Connect the 5G antennas. Never power the modem without antennas.
5. Power on.

The B-key slot provides USB 3.2 plus shared PCIe. Some SDX75 modules expose
both a USB interface and a PCIe/MHI interface. The MHI path is the one this
guide uses for the modem control channel.

## 5.2 Check that PCIe sees the modem

```bash
lspci -nn
lspci -nn | grep -i 17cb
```

Expected line:

```
17cb:0309
```

If nothing appears:

- Check the overlay selection (CN15/CN18). The default overlay enables the
  M-key slot, not the B-key slot.
- Reseat the module.
- Check the modem's power. The B-key slot must be powered.
- Try the other B-key slot.

## 5.3 Check the MHI driver

```bash
dmesg | grep -i -E "mhi|sdx75"
ls /sys/bus/mhi/devices/
ls /dev/mhi* 2>/dev/null
```

A healthy start looks like MHI registering a controller and enumerating
channels. The modem can take about 50 seconds to become ready (`ready_timeout`
is 50000 ms). Errors such as `MHI ready timeout` usually mean the modem is not
powered, not seated, or has no firmware running.

Watch the log live:

```bash
logread -f | grep -i -E "mhi|modemmanager|qmi"
```

## 5.4 Check ModemManager

```bash
mmcli -L
```

Expected output lists a modem, for example:

```
/org/freedesktop/ModemManager1/Modem/0 [Quectel] RM551E-GL
```

Inspect it:

```bash
mmcli -m 0
```

Useful fields: `state`, `power state`, `signal quality`, `manufacturer`,
`model`, `own numbers`, `primary port`.

If the modem is listed but disabled:

```bash
mmcli -m 0 --enable
```

If the SIM is locked, unlock it:

```bash
mmcli -m 0 --sim 0 --pin=<PIN>
```

Check signal:

```bash
mmcli -m 0 --signal-get
```

## 5.5 Connect with mmcli (quick test)

Set the APN for your carrier, then connect:

```bash
mmcli -m 0 --simple-connect="apn=internet"
```

Replace `internet` with your carrier APN. For an APN with user and password:

```bash
mmcli -m 0 --simple-connect="apn=internet,user=user,password=pass"
```

Check the bearer:

```bash
mmcli -m 0
mmcli -b 0
ip addr show
ip route
ping -c 3 1.1.1.1
```

Disconnect:

```bash
mmcli -m 0 --simple-disconnect
```

## 5.6 Connect with UCI (permanent)

Create a WAN interface that uses the ModemManager protocol:

```bash
uci set network.wwan=interface
uci set network.wwan.proto='modemmanager'
uci set network.wwan.device='0'
uci set network.wwan.apn='internet'
uci set network.wwan.iptype='ipv4v6'
uci set network.wwan.metric='10'
uci commit network
ifup wwan
```

Notes:

- `device` is the ModemManager modem number from `mmcli -L` (for example
  `0`), not a `/dev` node.
- `apn` must match your carrier.
- Optional options: `username`, `password`, `allowedauth`, `pincode`,
  `allow_roaming`, `lowpower`, `timeout`. See
  `/lib/netifd/proto/modemmanager.sh` on the device.
- If the interface has no IPv6, set `iptype='ipv4'`.

Check:

```bash
ifstatus wwan
logread | grep -i -E "wwan|modemmanager" | tail -50
```

In LuCI, the menu is **Network > Interfaces > Add new interface**, protocol
**ModemManager**.

## 5.7 USB fallback (QMI or MBIM)

Some SDX75 modules also expose a USB interface. If the MHI path does not
produce a modem, check:

```bash
lsusb
dmesg | grep -i -E "usb|qmi|mbim|option"
```

Install the fallback tools. OpenWrt 24.10 and older use `opkg`; newer
snapshots may use `apk`:

```bash
# opkg
opkg update
opkg install uqmi umbim kmod-usb-net-qmi-wwan kmod-usb-net-cdc-mbim \
  kmod-usb-serial-option usbutils

# apk (snapshot)
apk update
apk add uqmi umbim kmod-usb-net-qmi-wwan kmod-usb-net-cdc-mbim \
  kmod-usb-serial-option usbutils
```

QMI:

```bash
uqmi -d /dev/cdc-wdm0 --get-data-status
uqmi -d /dev/cdc-wdm0 --set-data-format 802.3
uqmi -d /dev/cdc-wdm0 --start-network internet --autoconnect
```

MBIM:

```bash
umbim -d /dev/cdc-wdm0 config
umbim -d /dev/cdc-wdm0 connect 'apn=internet'
```

Do not run two connection managers on the same modem. Stop ModemManager first
if you drive QMI/MBIM by hand:

```bash
/etc/init.d/modemmanager stop
```

Start it again when done:

```bash
/etc/init.d/modemmanager start
```

## 5.8 AT commands

In USB serial mode the modem exposes AT ports such as `/dev/ttyUSB2`:

```bash
picocom -b 115200 /dev/ttyUSB2
```

Common commands:

```
ATI
AT+CGSN
AT+QENG="servingcell"
```

In pure PCIe/MHI mode there may be no AT port. Use `mmcli` instead.

## 5.9 What the kernel driver already handles

The mainline kernel has an entry for the SDX75 in
`drivers/bus/mhi/host/pci_generic.c`:

```c
static const struct mhi_pci_dev_info mhi_qcom_sdx75_info = {
        .name = "qcom-sdx75m",
        ...
};
```

OpenWrt packages the needed modules:

- `kmod-mhi-bus`
- `kmod-mhi-pci-generic`
- `kmod-mhi-wwan-ctrl`
- `kmod-mhi-wwan-mbim`
- `kmod-mhi-net`

You do not need to patch the kernel for the modem. You need the right slot
overlay, the modules, and ModemManager.

## 5.10 Next steps

- Fix problems: [06-troubleshooting.md](06-troubleshooting.md)
- Slot and board details: [01-hardware-and-support.md](01-hardware-and-support.md)
