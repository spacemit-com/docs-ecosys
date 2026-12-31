sidebar_position: 1

# Android Build and Flash Guide

## Revision history

| Version | Date       | Description     |
|---------|------------|-----------------|
| 001     | 2026-12-11 | Initial version |
| 002 | 2026-12-31 | Documented RISE prebuilt images, Git LFS, kernel builds, and first installation. |

This guide covers the **K3 Pico-ITX**. To install a prebuilt image, download `rise-android-17-v1.0-k3-pico-itx.tar.gz` and `SHA256SUMS` from the [RISE Android 17 v1.0 release](https://github.com/riseproject-dev/android_manifest/releases/tag/android-17-v1.0) and skip to Section 5. To build from source, start with Section 1.

## 1. Disk space

| Item | Example size |
|------|-------------|
| `.repo` Git/LFS | 325.57 GB |
| Source and prebuilt files | 107.89 GB |
| Total source workspace after sync | **433.47 GB** |
| Build output (`out`) | 100.95 GB |
| Source and build output combined | **534.42 GB** |

These measurements come from one build and are rounded independently. Allow at least 535 GB plus space for temporary files and packaging. The `--depth=1` option reduces Git history. Actual usage depends on the sync and build settings.

## 2. Build environment

### 2.1 Host requirements

Use x86-64 Linux and Bash. The [AOSP setup guide](https://source.android.com/docs/setup/start) specifies at least 64 GB of RAM and 400 GB of free disk space for a standard checkout and build. For K3, plan for the larger workspace in Section 1.

### 2.2 Install dependencies

The following example uses Ubuntu 22.04. RISE stores some prebuilt files in Git LFS. Install and initialize Git LFS before syncing the source. If your `repo` launcher lacks `--git-lfs` support, follow the AOSP setup guide to update Repo.

```shell
sudo apt-get update
sudo apt-get install -y \
  git-core gnupg flex bison build-essential zip curl zlib1g-dev \
  libc6-dev-i386 libncurses-dev x11proto-core-dev libx11-dev \
  lib32z1-dev libgl1-mesa-dev libxml2-utils xsltproc unzip \
  fontconfig python3 git-lfs repo
git lfs install
repo version
```

## 3. Download the source

Download the pinned `default.xml` for this release into a new directory. Run subsequent build and packaging commands from the `android/` source root.

```bash
mkdir -p android
cd android

curl -fL --retry 5 \
  https://github.com/riseproject-dev/android_manifest/releases/download/android-17-v1.0/default.xml \
  -o default.xml

repo init \
  -u https://github.com/riseproject-dev/android_manifest.git \
  -b refs/tags/android-17-v1.0 \
  -m default.xml --git-lfs --depth=1

repo sync -m "$PWD/default.xml" -j24
```

If a server returns HTTP 429, wait for the rate limit to expire, then retry in the same directory with fewer concurrent downloads.

```shell
repo sync -m "$PWD/default.xml" \
  -j1 -c --no-tags --optimized-fetch \
  --retry-fetches=2 --fail-fast
```

## 4. Build

### 4.1 Full build

The packaging script in this repository reads `out/target/product/k3/`, so set `OUT_DIR` to `out`. Adjust the number of parallel jobs to suit your CPU and available memory. Reduce `-j` if the build runs out of memory.

```bash
export OUT_DIR=out
source build/envsetup.sh
lunch aosp_k3_pico_itx-trunk_staging-userdebug
m -j24
```

### 4.2 Build output

These files are in `out/target/product/k3/`. Sizes vary by build.

| File | Size (bytes) | Purpose |
|------|-------------|---------|
| `boot.img` | 41,943,040 | Android kernel boot image |
| `init_boot.img` | 8,388,608 | Generic boot ramdisk |
| `vendor_boot.img` | 33,554,432 | Vendor boot image |
| `super.img` | 1,894,051,584 | Dynamic partition combo image |
| `system.img` | 1,722,486,784 | System partition image |
| `vendor.img` | 151,412,736 | Vendor partition image |
| `system_dlkm.img` | 14,352,384 | System DLKM partition |
| `vendor_dlkm.img` | 13,213,696 | Vendor DLKM partition |
| `vbmeta.img` | 65,536 | AVB metadata |
| `vbmeta_system_dlkm.img` | 65,536 | system_dlkm AVB metadata |
| `vbmeta_vendor_dlkm.img` | 65,536 | vendor_dlkm AVB metadata |
| `userdata.img` | 2,249,012 | Initial userdata image |
| `dtb.img` | 40,554 | Device tree image |
| `u-boot.itb` | 2,260,373 | U-Boot prebuilt |
| `fw_dynamic.itb` | 279,525 | Copied from the original firmware binary per build rules |
| `env.bin` | 65,536 | Boot environment |
| `flash_pico_itx.sh` | 24,120 | RISE flashing script for the K3 Pico-ITX |
| `partition_nor.json` | — | SPI NOR partition table required for packaging |
| `factory/FSBL.bin` | 470,976 | First-stage bootloader |
| `factory/bootinfo_spinor.bin` | 80 | SPI-NOR boot info |
| `factory/bootinfo_spinand.bin` | 80 | SPI-NAND boot info |
| `factory/bootinfo_block.bin` | 80 | Block device boot info |
| `factory/ec.bin` | 242,688 | EC firmware |

### 4.3 Package the images

Save [genzip.sh](https://raw.githubusercontent.com/spacemit-com/docs-ecosys/main/zh/android/genzip.sh) from this repository in the Android source root. The script uses GNU utilities. Run it on the Linux build host.

```bash
chmod +x genzip.sh
./genzip.sh pico
```

The script checks the files in Section 4.2, copies them to a temporary directory, and generates a `SHA256SUMS` file inside the package. The `pico` argument sets the package name only. It does not change the build target.

| Output | Purpose |
| --- | --- |
| `../packages/spacemit-k3-android17-pico.zip` | Images, flash script, `factory/` directory, and internal checksum file |
| `../packages/SHA256SUMS` | Checksum for the ZIP file. Repackaging overwrites this checksum file. |

To change the output directory, set `PKGDIR` to an absolute path.

```bash
PKGDIR=/path/to/output ./genzip.sh pico
```

### 4.4 Rebuild the kernel (optional)

The Android checkout includes a prebuilt kernel. To modify it, follow the [RISE kernel build instructions](https://github.com/riseproject-dev/android_manifest/blob/android-17-v1.0/README.md#rebuild-the-kernels) in a separate workspace. Export the K3 build to `device/rise/spacemit/kernel/mainline/` in the Android source tree, then repeat Sections 4.1 and 4.3.

## 5. Flash the board

> **A first installation erases data.** The command below writes SPI NOR, recreates the UFS partition table, and initializes user data. Back up the board first. Connect only the target K3 Pico-ITX and keep power connected during flashing. The script cannot select a device by serial number.

### 5.1 Prepare the flashing host

RISE documents flashing on Linux. The example below uses Ubuntu. Make sure your account can access the USB device.

```bash
sudo apt-get update
sudo apt-get install fastboot adb usbutils tar unzip coreutils e2fsprogs
export FASTBOOT="$(command -v fastboot)"
"$FASTBOOT" --version
```

### 5.2 Verify and extract the package

Place the archive and its matching `SHA256SUMS` in an empty directory. In that directory, use one of the following procedures. Continue only if the selected archive passes verification. Keep the extracted `factory/` directory intact.

**RISE prebuilt archive**

```bash
sha256sum -c SHA256SUMS --ignore-missing &&
  tar -xzf rise-android-17-v1.0-k3-pico-itx.tar.gz &&
  cd rise-android-17-v1.0-k3-pico-itx
```

**ZIP package built in Section 4.3**

```bash
sha256sum -c SHA256SUMS &&
  unzip spacemit-k3-android17-pico.zip &&
  cd spacemit-k3-android17-pico &&
  sha256sum -c SHA256SUMS
```

### 5.3 First installation

1. With power disconnected, hold `FDL`, apply power through the full-featured USB-C port or ATX connector, then release `FDL`.
2. Connect the DRD USB-C port to the host with a data cable. This port does not power the board. Check that `lsusb -d 361c:1001` and `"$FASTBOOT" devices` detect the intended board.
3. Check that the current directory contains `flash_pico_itx.sh` and its matching images. Once you have backed up the board, run the following command.

```bash
bash ./flash_pico_itx.sh --dfu --wipe
```

After a successful flash, the script requests a reboot. If the board does not restart automatically, power cycle it.

## 6. References

- Android 17 manifest release page: <https://github.com/riseproject-dev/android_manifest/releases/tag/android-17-v1.0>
- Android 17 manifest README: <https://github.com/riseproject-dev/android_manifest/blob/android-17-v1.0/README.md>
- [K3 Pico-ITX User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
