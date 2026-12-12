# 2. Build firmware with GitHub Actions

This page builds the image in GitHub's cloud, with no Linux PC at home.

The workflow is already in this repository:

```
.github/workflows/build-openwrt.yml
```

It builds both boards (8X and 4E) in parallel and uploads the images as
artifacts.

## 2.1 Requirements

- A GitHub account.
- A copy of this repository: fork it, or push this directory to a new
  repository.
- No secrets, tokens, or payment. GitHub-hosted runners are free for public
  repositories.

## 2.2 Step-by-step

### Step 1: Fork or create the repository

Fork this repository on GitHub, or:

```bash
git init
git add .
git commit -m "Initial guide and build workflow"
git branch -M main
git remote add origin https://github.com/<YOUR-USER>/bpi-r4-pro-sdx75-openwrt.git
git push -u origin main
```

### Step 2: Check Actions permissions

Open the repository, then **Settings > Actions > General**.

- **Actions permissions:** select *Allow all actions and reusable workflows*.
- **Workflow permissions:** *Read repository contents permission* is enough.

### Step 3: Choose board and packages

The workflow builds both configs:

| Config file | Board |
| --- | --- |
| `configs/bpi-r4-pro-8x-sdx75.config` | BPI-R4 Pro 8X |
| `configs/bpi-r4-pro-4e-sdx75.config` | BPI-R4 Pro 4E |

Edit a config to add packages. For example, add OpenVPN:

```
CONFIG_PACKAGE_openvpn-openssl=y
CONFIG_PACKAGE_luci-app-openvpn=y
```

To build only one board, edit the `matrix.include` list in the workflow and
remove the other entry. This halves the build time and carbon.

### Step 4: Push and watch

Any push to `main` starts a build. You can also start one by hand:

**Actions > Build OpenWrt for BPI-R4 Pro + SDX75 > Run workflow**.

The workflow also runs every Sunday, so the firmware stays close to the
OpenWrt snapshot.

Each board job takes roughly 1.5 to 4 hours on the first run. Later runs are
faster because the workflow caches compiled objects with `ccache`.

### Step 5: Download the images

Open the finished run and download the artifact:

- `openwrt-bpi-r4-pro-8x` or `openwrt-bpi-r4-pro-4e`

The ZIP contains the images for that board, including:

- `*-sdcard.img.gz` boot from microSD
- `*-squashfs-sysupgrade.itb` upgrade image
- `*-initramfs-recovery.itb` recovery image
- `*-emmc-*` and `*-snand-*` bootloader files
- `*.manifest` package list
- `config.buildinfo` exact build config

Artifacts expire after 30 days by default. Download them, or increase
retention in the workflow (`retention-days`).

### Step 6: Get the release

A successful build also publishes a GitHub Release, so the firmware does not
expire with the artifact:

1. Open **Releases** on the repository page.
2. Pick the newest tag, `snapshot-YYYYMMDD-<run-number>`.
3. Download the image files for your board.

The release contains the same files as the artifact, for both boards. The
`config.buildinfo` and `openwrt-mediatek-filogic.manifest` files are renamed
with the board name so they do not collide.

## 2.3 How the workflow works

1. Frees disk space and adds swap. A full OpenWrt build needs about 25 GB.
2. Installs build dependencies.
3. Clones `openwrt/openwrt` at `main` (depth 1).
4. Updates and installs all package feeds.
5. Copies the board config, runs `make defconfig`, and checks that the device
   symbol is enabled.
6. Copies the `files/` overlay into the image.
7. Downloads all sources, then builds with all CPU cores.
8. Uploads the images, and uploads the build log if the build fails.
9. Publishes a GitHub Release with the images from both boards.

## 2.4 Pinning the OpenWrt version

`main` moves every day. For a reproducible build, pin a commit:

```yaml
- name: Clone OpenWrt
  run: |
    git clone https://github.com/openwrt/openwrt.git openwrt
    cd openwrt
    git checkout <COMMIT-SHA>
```

Use a commit that is known to support the board. The board support is in
snapshot, so do not pin an old stable tag.

## 2.5 When the build fails

The failed run has an artifact named `build-log-<board>`. Download it and
search for `Error`:

```bash
grep -n -i "error" build.log | tail -40
```

Common causes:

- A package name in the config no longer exists. Remove it or fix the name.
- The OpenWrt snapshot changed and needs a newer package feed. Re-run the
  workflow.
- Out of disk. Remove the other matrix entry, or trim packages.
- Out of memory while linking. The workflow adds 8 GB of swap; increase it if
  needed.

## 2.6 Optional: build on a self-hosted runner

If you have a fast Linux machine, add a self-hosted runner to the repository
and change:

```yaml
runs-on: ubuntu-24.04
```

to:

```yaml
runs-on: self-hosted
```

The rest of the workflow stays the same. The local build script
(`scripts/build-local.sh`) does the same steps without GitHub.
