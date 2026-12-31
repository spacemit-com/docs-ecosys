sidebar_position: 1

# Android 编译与烧录指南

## 修订记录

| 修订版本 | 修订日期   | 修订说明 |
|----------|------------|----------|
| 001      | 2026-12-11 | 初始版本 |
| 002 | 2026-12-31 | 补充 RISE 预编译包、Git LFS、内核构建和首次烧录说明 |

本文适用于 **K3 Pico-ITX**。只需安装系统时，从 [RISE Android 17 v1.0 发布页](https://github.com/riseproject-dev/android_manifest/releases/tag/android-17-v1.0) 下载 `rise-android-17-v1.0-k3-pico-itx.tar.gz` 和 `SHA256SUMS`，直接按第 5 节操作。自行编译时，请从第 1 节开始。

## 1. 空间准备

| 内容 | 示例占用 |
|------|----------|
| `.repo` Git/LFS | 325.57 GB |
| 源码和预编译文件 | 107.89 GB |
| 下载完成后的源码工作区合计 | **433.47 GB** |
| 编译额外输出 `out` | 100.95 GB |
| 源码与编译输出总计 | **534.42 GB** |

以上为一次构建的测量值，各项分别四舍五入。建议至少预留 535 GB，并为临时文件和打包留出额外空间。`--depth=1` 可减少 Git 历史记录占用的空间，实际用量取决于同步方式和构建配置。

## 2. 编译环境准备

### 2.1 宿主机配置要求

使用 x86-64 Linux 和 Bash。根据 [AOSP 环境要求](https://source.android.com/docs/setup/start?hl=zh-cn)，内存至少为 64 GB，通用检出和编译过程至少需要 400 GB 可用磁盘空间。K3 构建请按第 1 节的实际用量规划。

### 2.2 依赖安装

以下命令以 Ubuntu 22.04 为例。RISE 仓库使用 Git LFS 存储部分预编译文件，请在同步源码前安装并初始化 Git LFS。若系统提供的 `repo` 不支持 `--git-lfs`，请按 AOSP 环境要求中的说明更新 Repo。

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

## 3. 代码下载

在新目录中下载该版本使用的 `default.xml`，后续命令均从 `android/` 源码根目录执行。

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

如果同步时遇到 HTTP 429 限流，先等待服务端解除限流，再在同一个目录中降低并发重试。

```shell
repo sync -m "$PWD/default.xml" \
  -j1 -c --no-tags --optimized-fetch \
  --retry-fetches=2 --fail-fast
```

## 4. 编译

### 4.1 完整编译

本仓库的打包脚本读取 `out/target/product/k3/`，因此这里将 `OUT_DIR` 设为 `out`。并行任务数应根据可用内存和 CPU 调整，出现内存不足时请降低 `-j` 的值。

```bash
export OUT_DIR=out
source build/envsetup.sh
lunch aosp_k3_pico_itx-trunk_staging-userdebug
m -j24
```

### 4.2 编译产物

以下文件位于 `out/target/product/k3/`，大小仅供参考。

| 文件 | 大小（字节） | 用途 |
|------|-------------|------|
| `boot.img` | 41,943,040 | Android 内核启动镜像 |
| `init_boot.img` | 8,388,608 | 通用启动 ramdisk |
| `vendor_boot.img` | 33,554,432 | 厂商启动镜像 |
| `super.img` | 1,894,051,584 | 动态分区组合镜像 |
| `system.img` | 1,722,486,784 | system 分区镜像 |
| `vendor.img` | 151,412,736 | vendor 分区镜像 |
| `system_dlkm.img` | 14,352,384 | 系统内核模块分区 |
| `vendor_dlkm.img` | 13,213,696 | 厂商内核模块分区 |
| `vbmeta.img` | 65,536 | AVB 元数据 |
| `vbmeta_system_dlkm.img` | 65,536 | system_dlkm AVB 元数据 |
| `vbmeta_vendor_dlkm.img` | 65,536 | vendor_dlkm AVB 元数据 |
| `userdata.img` | 2,249,012 | userdata 初始化镜像 |
| `dtb.img` | 40,554 | 设备树镜像 |
| `u-boot.itb` | 2,260,373 | U-Boot 预编译产物 |
| `fw_dynamic.itb` | 279,525 | 按构建规则从原始固件二进制复制的文件 |
| `env.bin` | 65,536 | 引导环境 |
| `flash_pico_itx.sh` | 24,120 | RISE 提供的 K3 Pico-ITX 烧录脚本 |
| `partition_nor.json` | — | 打包所需的 SPI NOR 分区表 |
| `factory/FSBL.bin` | 470,976 | 第一阶段引导文件 |
| `factory/bootinfo_spinor.bin` | 80 | SPI-NOR 引导信息 |
| `factory/bootinfo_spinand.bin` | 80 | SPI-NAND 引导信息 |
| `factory/bootinfo_block.bin` | 80 | 块设备引导信息 |
| `factory/ec.bin` | 242,688 | EC 固件 |

### 4.3 打包镜像

将本仓库的 [genzip.sh](https://raw.githubusercontent.com/spacemit-com/docs-ecosys/main/zh/android/genzip.sh) 保存到 Android 源码根目录。脚本依赖 GNU 命令行工具，请在 Linux 编译主机上运行。

```bash
chmod +x genzip.sh
./genzip.sh pico
```

脚本检查第 4.2 节列出的文件，复制到临时目录并生成包内 `SHA256SUMS`。参数 `pico` 只用于命名，不会切换编译目标。

| 输出文件 | 用途 |
| --- | --- |
| `../packages/spacemit-k3-android17-pico.zip` | 包含镜像、烧录脚本、`factory/` 目录及包内校验文件 |
| `../packages/SHA256SUMS` | 校验 ZIP 文件，重新打包会覆盖此校验文件 |

如需指定输出目录，请将 `PKGDIR` 设为绝对路径。

```bash
PKGDIR=/path/to/output ./genzip.sh pico
```

### 4.4 重新编译内核（可选）

Android 源码已包含预编译内核。需要修改内核时，按 [RISE 内核构建说明](https://github.com/riseproject-dev/android_manifest/blob/android-17-v1.0/README.md#rebuild-the-kernels) 在独立目录中构建 K3 内核，将产物导出到 Android 源码树的 `device/rise/spacemit/kernel/mainline/`，然后重新执行第 4.1 和 4.3 节。

## 5. 烧录

> **首次安装会清除数据。** 下方命令将写入 SPI NOR、重建 UFS 分区表并初始化用户数据。请先备份，仅连接目标 K3 Pico-ITX，烧录期间保持供电。脚本不支持按序列号选择设备。

### 5.1 准备烧录主机

RISE 的烧录说明使用 Linux。以下以 Ubuntu 为例，请确保当前用户有 USB 设备访问权限。

```bash
sudo apt-get update
sudo apt-get install fastboot adb usbutils tar unzip coreutils e2fsprogs
export FASTBOOT="$(command -v fastboot)"
"$FASTBOOT" --version
```

### 5.2 校验并解压

将镜像包和对应的 `SHA256SUMS` 放入同一空目录，在该目录中选择以下一种方式。确认目标文件的校验结果为 `OK` 后再继续，保留解压后的 `factory/` 目录。

**RISE 预编译包**

```bash
sha256sum -c SHA256SUMS --ignore-missing &&
  tar -xzf rise-android-17-v1.0-k3-pico-itx.tar.gz &&
  cd rise-android-17-v1.0-k3-pico-itx
```

**第 4.3 节生成的 ZIP 包**

```bash
sha256sum -c SHA256SUMS &&
  unzip spacemit-k3-android17-pico.zip &&
  cd spacemit-k3-android17-pico &&
  sha256sum -c SHA256SUMS
```

### 5.3 首次烧录

1. 开发板断电时按住 `FDL`，通过全功能 USB-C 口或 ATX 接口上电，然后松开 `FDL`。
2. 用数据线将不供电的 DRD USB-C 口连接到主机。用 `lsusb -d 361c:1001` 和 `"$FASTBOOT" devices` 确认识别到目标板。
3. 确认当前目录包含 `flash_pico_itx.sh` 和同一版本的镜像，备份完成后执行以下命令。

```bash
bash ./flash_pico_itx.sh --dfu --wipe
```

烧录成功后，脚本会请求重启。如果未自动重启，请断电后重新上电。

## 6. 参考链接

- Android 17 manifest 发布页：<https://github.com/riseproject-dev/android_manifest/releases/tag/android-17-v1.0>
- Android 17 manifest README：<https://github.com/riseproject-dev/android_manifest/blob/android-17-v1.0/README.md>
- [K3 Pico-ITX 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
