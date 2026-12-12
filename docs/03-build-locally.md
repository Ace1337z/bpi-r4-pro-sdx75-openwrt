# 3. Build locally on Linux

Use this page if you have a Linux machine and want the images on disk.

A full build takes 1 to 4 hours on a modern 8-core machine. The first build is
the slowest.

## 3.1 Host requirements

| Resource | Minimum | Recommended |
| --- | --- | --- |
| OS | Debian 11+, Ubuntu 20.04+ | Ubuntu 22.04/24.04 or Debian 12 |
| CPU | 4 cores | 8+ cores |
| RAM | 8 GB | 16 GB |
| Disk | 30 GB free | 50 GB free |

Do not build in a directory that uses a case-insensitive filesystem. On Linux
this is normally fine. On macOS use a case-sensitive disk image.

## 3.2 Install dependencies

Debian / Ubuntu:

```bash
sudo apt update
sudo apt install -y \
  build-essential ccache clang flex bison g++ gawk gettext git \
  libelf-dev libncurses-dev libssl-dev python3 python3-dev \
  python3-setuptools rsync swig time unzip wget zlib1g-dev \
  file xsltproc
```

Fedora:

```bash
sudo dnf install -y \
  @development-tools ccache clang elfutils-libelf-devel flex bison \
  gawk gettext git ncurses-devel openssl-devel python3 python3-devel \
  python3-setuptools rsync swig unzip wget zlib-devel file xsltproc
```

Arch:

```bash
sudo pacman -S --needed base-devel ccache clang elfutils flex bison \
  gawk gettext git ncurses openssl python python-setuptools rsync swig \
  unzip wget zlib file libxslt
```

After the OpenWrt source is available (section 3.3 or 3.4), check the host:

```bash
cd openwrt
make prereq
```

Fix any missing tool it reports before you continue.

## 3.3 Build with the helper script

From this repository:

```bash
# 8X board (default)
./scripts/build-local.sh 8x

# 4E board
./scripts/build-local.sh 4e
```

The script:

1. Clones `openwrt/openwrt` (shallow) into `./openwrt` if it is missing.
2. Updates and installs all feeds.
3. Copies the board config and runs `make defconfig`.
4. Copies the `files/` overlay.
5. Downloads all sources.
6. Builds with all CPU cores.

Useful environment variables:

```bash
JOBS=8 ./scripts/build-local.sh 8x
OPENWRT_DIR=/srv/openwrt ./scripts/build-local.sh 4e
```

Images end up in:

```
openwrt/bin/targets/mediatek/filogic/
```

## 3.4 Manual build

If you prefer to do every step yourself:

```bash
git clone --depth 1 https://github.com/openwrt/openwrt.git openwrt
cd openwrt

./scripts/feeds update -a
./scripts/feeds install -a

cp ../configs/bpi-r4-pro-8x-sdx75.config .config
make defconfig
```

Check that the board is selected:

```bash
grep -E "CONFIG_TARGET_mediatek_filogic=y|CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_bananapi_bpi-r4-pro-8x=y" .config
```

Copy the custom files:

```bash
mkdir -p files
cp -a ../files/. files/
```

Optional: enable `ccache` for faster rebuilds:

```bash
echo "CONFIG_CCACHE=y" >> .config
make defconfig
ccache -M 5G
```

Download sources, then build:

```bash
make download -j$(nproc)
make -j$(nproc)
```

If the parallel build fails for a package, find the real error with a serial
build of that package:

```bash
make -j1 V=s
```

## 3.5 Change the configuration interactively

```bash
cd openwrt
make menuconfig
```

Navigate to:

- **Target System**: MediaTek
- **Subtarget**: Filogic 8x (MT7988)
- **Target Profile**: Banana Pi BPI-R4 Pro 8X or 4E
- **Network > Modem**: ModemManager, MHI modules
- **LuCI > Protocols**: luci-proto-modemmanager

Save, then `make -j$(nproc)`.

## 3.6 Rebuild after a change

```bash
cd openwrt
make -j$(nproc)
```

A clean rebuild (delete all build output, keep config and downloads):

```bash
make clean
make -j$(nproc)
```

A full reset (also removes downloads):

```bash
make distclean
```

## 3.7 Flash from the build host

See [04-flash-and-first-boot.md](04-flash-and-first-boot.md). The helper script
`scripts/flash-sdcard.sh` writes an image to a microSD card with a
confirmation prompt.

## 3.8 Serial console

Install a terminal program:

```bash
sudo apt install -y picocom
```

Connect the USB-C debug port and open the console:

```bash
picocom -b 115200 /dev/ttyUSB0
```

Use `115200 8N1`. Find the port with:

```bash
dmesg | grep -i tty
```

Exit picocom with `Ctrl-A` then `Ctrl-X`.
