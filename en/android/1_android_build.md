sidebar_position: 1

# Android Build and Flash Guide

## Revision history

| Version | Date       | Description     |
|---------|------------|-----------------|
| 001     | 2026-12-11 | Initial version |

## 1. Disk space

| Item | Actual size |
|------|-------------|
| `.repo` Git/LFS | 325.57 GB |
| Source and prebuilt files | 107.89 GB |
| Total source workspace after sync | **433.47 GB** |
| Build output (`out`) | 100.95 GB |
| Source and build output combined | **534.42 GB** |

You need 535 GB or more of free space. Adding `--depth=1` significantly reduces the `.repo` footprint and is recommended when disk space is tight.

## 2. Build environment

### 2.1 Host requirements

Building Android 17 is resource-intensive. The recommended host configuration is:

| Item | Minimum | Recommended |
|------|---------|-------------|
| OS | 64-bit Linux, Ubuntu 20.04 LTS | Ubuntu 22.04 LTS |
| CPU | 8 cores | 32 cores or more (the `-j128` build flag corresponds to roughly 64+ cores) |
| RAM | 16 GB | 64 GB or more |
| Disk | 535 GB (see section 1) | SSD, 1 TB or more |
| Swap | Recommended, ≥ 16 GB | — |

> **Note**: `-j128` launches 128 parallel build jobs. On a machine with fewer cores, lower the `-j` value to avoid running out of memory (OOM).

The complete official host requirements are at: <https://source.android.com/docs/setup/start/requirements>

### 2.2 Install dependencies

Android builds require a Linux host (Ubuntu 22.04 LTS or later is recommended). The authoritative list of host packages is in the official documentation:

- Google: <https://source.android.com/docs/setup/start/initializing>
- Tsinghua TUNA mirror guide: <https://mirrors.tuna.tsinghua.edu.cn/help/AOSP/>

The packages below are a **reference** for Ubuntu 22.04. **The actual set of required packages depends on your Ubuntu version; use the official documentation as the authoritative source. This list is not guaranteed to be complete or fully applicable to your environment.**

```shell
sudo apt-get update
sudo apt-get install -y \
  git-core gnupg flex bison build-essential zip curl zlib1g-dev \
  libc6-dev-i386 libncurses-dev x11proto-core-dev libx11-dev \
  lib32z1-dev libgl1-mesa-dev libxml2-utils xsltproc unzip \
  fontconfig python3 python3-pip repo
```

Install the `repo` tool (if the system package is outdated, get the latest from Google):

```shell
mkdir -p ~/.local/bin
curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo \
  -o ~/.local/bin/repo
chmod +x ~/.local/bin/repo
export PATH="$HOME/.local/bin:$PATH"
```

If access to Google servers is restricted, follow the Tsinghua TUNA AOSP mirror documentation to speed up the source download.

## 3. Download the source

```plain
mkdir -p android
cd android

curl -fL --retry 5 \
  https://github.com/riseproject-dev/android_manifest/releases/download/android-17-v1.0/default.xml \
  -o default.xml

repo init \
  -u https://github.com/riseproject-dev/android_manifest.git \
  -b refs/tags/android-17-v1.0 \
  -m default.xml --depth=1

repo sync -m "$PWD/default.xml" -j24
```

You may hit Google's anonymous rate limit during the sync:

```yaml
platform/prebuilts/vndk/v34:
error: RPC failed; HTTP 429 curl 22 The requested URL returned error: 429
fatal: error reading section header 'shallow-info'
platform/prebuilts/vndk/v34: sleeping 4.0 seconds before retrying
error: RPC failed; HTTP 429 curl 22 The requested URL returned error: 429
fatal: expected flush after ref listing
Syncing:  84% (917/1088), done in 3h6m12.777s
================================================================================
Repo command failed due to the following `SyncFailFastError` errors:
GitCommandError: 'fetch --no-auto-gc --quiet --progress aosp ...' on platform/prebuilts/vndk/v34 failed
stdout: error: RPC failed; HTTP 429 curl 22 The requested URL returned error: 429
```

When rate-limited, resume the sync with:

```shell
GIT_CONFIG_COUNT=1 \
GIT_CONFIG_KEY_0=http.version \
GIT_CONFIG_VALUE_0=HTTP/1.1 \
repo sync -m "$PWD/default.xml" \
  -j1 -c --no-tags --optimized-fetch \
  --retry-fetches=2 --fail-fast
```

## 4. Build

### 4.1 Full build

```shell
cd android
source build/envsetup.sh
lunch aosp_k3_pico_itx-trunk_staging-userdebug
m -j128
```

`-j128` launches 128 parallel build jobs. Adjust the value to match your host's core count; a value between 1× and 1.5× the logical core count is recommended. Lower it if you run into OOM:

| Logical cores | Recommended `-j` |
|---------------|-----------------|
| 16 | `-j16` – `-j24` |
| 32 | `-j32` – `-j48` |
| 64 | `-j64` – `-j96` |
| 128 or more | `-j128` |

### 4.2 Build output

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
| `flash_pico_itx.sh` | 24,120 | Official K3 flash script — inspect only, do not run here |
| `factory/FSBL.bin` | 470,976 | First-stage bootloader |
| `factory/bootinfo_spinor.bin` | 80 | SPI-NOR boot info |
| `factory/bootinfo_spinand.bin` | 80 | SPI-NAND boot info |
| `factory/bootinfo_block.bin` | 80 | Block device boot info |
| `factory/ec.bin` | 242,688 | EC firmware |

### 4.3 Package the images

`genzip.sh` is not part of the Android source tree. Download [genzip.sh](genzip.sh) and place it in the Android source root:

```shell
chmod +x android/genzip.sh
```

It takes a product name argument (default: `pico`):

```shell
cd android
./genzip.sh pico
```

The script runs these steps in order:

1. **Verify outputs**: checks that all files to be packaged exist under `out/target/product/k3/`; exits with an error if any are missing.
2. **Copy to a staging directory**: copies the outputs to `spacemit-k3-android17-<product>/`.
3. **Generate inner SHA256SUMS**: computes SHA256 for every file in the staging directory and writes `SHA256SUMS` inside the package.
4. **Create the zip**: archives the staging directory to `../packages/spacemit-k3-android17-<product>.zip`.
5. **Generate outer SHA256SUMS**: computes SHA256 for the zip file and writes `../packages/SHA256SUMS`.

Output:

| File | Description |
|------|-------------|
| `../packages/spacemit-k3-android17-pico.zip` | Flash package containing all images and the inner checksum |
| `../packages/SHA256SUMS` | Outer checksum for verifying the zip |

You can override the output directory with the `PKGDIR` environment variable:

```shell
PKGDIR=/path/to/output ./genzip.sh pico
```

### 4.4 Build the kernel

Todo

## 5. Flash

> **Note**: Flashing Android images with the official SpacemiT Titan tools (Titantools) is not supported at this time. Use fastboot as described below.

### 5.1 Set up fastboot

**Linux (Ubuntu)**

```shell
sudo apt install fastboot
cd ~/k3
export FASTBOOT="$(command -v fastboot)"
```

**Windows (Git Bash)**

Install [Git for Windows](https://gitforwindows.org/) and extract [Windows Platform Tools](https://developer.android.com/tools/releases/platform-tools) to `C:\platform-tools`.

```bash
export PATH="/c/platform-tools:$PATH"
export FASTBOOT=/c/platform-tools/fastboot.exe
```

### 5.2 Flash the board

Extract the packaged images to the flashing computer and connect the board to that computer with a USB cable.

Hold FDL → power on → release FDL to enter flash mode.

In the extracted image directory, run:

```shell
bash ./flash_pico_itx.sh --dfu --wipe
```

## 6. References

- Android 17 manifest release page: <https://github.com/riseproject-dev/android_manifest/releases/tag/android-17-v1.0>
- Android 17 manifest README: <https://github.com/riseproject-dev/android_manifest/blob/android-17-v1.0/README.md>
