sidebar_position: 1

# 1. Android 代码下载与编译指南

## 修订记录

| 修订版本 | 修订日期   | 修订说明 |
|----------|------------|----------|
| 001      | 2026-12-11 | 初始版本 |

## 1. 空间准备

| 内容 | 实际占用 |
|------|----------|
| `.repo` Git/LFS | 325.57 GB |
| 源码和预编译文件 | 107.89 GB |
| 下载完成后的源码工作区合计 | **433.47 GB** |
| 编译额外输出 `out` | 100.95 GB |
| 源码与编译输出总计 | **534.42 GB** |

需要准备 535+ GB 空间。加 `--depth=1` 可显著减少 `.repo` 占用，建议在磁盘紧张时使用。

## 2. 编译环境准备

### 2.1 宿主机配置要求

Android 17 编译对宿主机资源要求较高，推荐配置如下：

| 项目 | 最低要求 | 推荐配置 |
|------|----------|----------|
| 操作系统 | 64 位 Linux，Ubuntu 20.04 LTS | Ubuntu 22.04 LTS |
| CPU | 8 核 | 32 核及以上（编译命令 `-j128` 对应约 64+ 核） |
| 内存 | 16 GB | 64 GB 及以上 |
| 磁盘空间 | 535 GB（见第 1 节） | SSD，1 TB 及以上 |
| 交换分区 | 建议配置，≥ 16 GB | — |

> **说明**：`m -j128` 表示同时运行 128 个并行任务。在核数不足的机器上可适当降低 `-j` 参数值，避免 OOM。

官方对宿主机的完整要求说明：<https://source.android.com/docs/setup/start/requirements>

### 2.2 依赖安装

Android 编译要求 Linux 宿主机（推荐 Ubuntu 22.04 LTS 或更高版本）。宿主机依赖包的完整列表以官方文档为准：

- Google 官方：<https://source.android.com/docs/setup/start/initializing>
- 清华大学镜像站说明：<https://mirrors.tuna.tsinghua.edu.cn/help/AOSP/>

以 Ubuntu 22.04 为例，以下为常见依赖包参考，**实际所需包以官方文档为准，或以编译机实际安装的 Ubuntu 版本为准，以下列表仅供参考，不保证完整或与当前环境完全一致**：

```shell
sudo apt-get update
sudo apt-get install -y \
  git-core gnupg flex bison build-essential zip curl zlib1g-dev \
  libc6-dev-i386 libncurses-dev x11proto-core-dev libx11-dev \
  lib32z1-dev libgl1-mesa-dev libxml2-utils xsltproc unzip \
  fontconfig python3 python3-pip repo
```

安装 `repo` 工具（如系统包版本过旧，可从 Google 获取最新版）：

```shell
mkdir -p ~/.local/bin
curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo \
  -o ~/.local/bin/repo
chmod +x ~/.local/bin/repo
export PATH="$HOME/.local/bin:$PATH"
```

如访问 Google 源受限，可参考清华镜像站文档使用 TUNA AOSP 镜像加速代码下载。

## 3. 代码下载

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

下载过程中可能遇到 Google 源码服务器匿名访问限流：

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

遇到限流时执行以下命令继续同步：

```shell
GIT_CONFIG_COUNT=1 \
GIT_CONFIG_KEY_0=http.version \
GIT_CONFIG_VALUE_0=HTTP/1.1 \
repo sync -m "$PWD/default.xml" \
  -j1 -c --no-tags --optimized-fetch \
  --retry-fetches=2 --fail-fast
```

## 3. 编译

### 3.1 完整编译

```shell
cd android
source build/envsetup.sh
lunch aosp_k3_pico_itx-trunk_staging-userdebug
m -j128
```

`-j128` 表示同时启动 128 个并行编译任务，对应宿主机约 128 个逻辑核心。实际使用时按宿主机核心数调整，推荐设为逻辑核心数的 1~1.5 倍。核心数不足时调小该值，避免内存不足（OOM）：

| 宿主机逻辑核心数 | 推荐 `-j` 值 |
|-----------------|--------------|
| 16 核 | `-j16` ~ `-j24` |
| 32 核 | `-j32` ~ `-j48` |
| 64 核 | `-j64` ~ `-j96` |
| 128 核及以上 | `-j128` |

### 3.2 编译产物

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
| `flash_pico_itx.sh` | 24,120 | 官方 K3 刷写脚本，仅检查，未执行 |
| `factory/FSBL.bin` | 470,976 | 第一阶段引导文件 |
| `factory/bootinfo_spinor.bin` | 80 | SPI-NOR 引导信息 |
| `factory/bootinfo_spinand.bin` | 80 | SPI-NAND 引导信息 |
| `factory/bootinfo_block.bin` | 80 | 块设备引导信息 |
| `factory/ec.bin` | 242,688 | EC 固件 |

### 3.3 打包镜像

`genzip.sh` 不在 Android 源码树中，点击下载 [genzip.sh](genzip.sh)，放到 Android 源码根目录后执行：

```shell
chmod +x android/genzip.sh
```

接受一个产品名参数（默认 `pico`）：

```shell
cd android
./genzip.sh pico
```

脚本依次完成以下步骤：

1. **校验产物**：检查 `out/target/product/k3/` 下所有需要打包的文件是否齐全，缺失则报错退出。
2. **复制到临时目录**：将产物复制到临时暂存目录 `spacemit-k3-android17-<产品名>/`。
3. **生成包内 SHA256SUMS**：对包内所有文件计算 SHA256，写入包内 `SHA256SUMS`（内层）。
4. **打 zip**：将暂存目录压缩为 `../packages/spacemit-k3-android17-<产品名>.zip`。
5. **生成外层 SHA256SUMS**：对 zip 文件计算 SHA256，写入 `../packages/SHA256SUMS`（外层）。

输出产物：

| 文件 | 说明 |
|------|------|
| `../packages/spacemit-k3-android17-pico.zip` | 刷机包，包含所有镜像文件和内层校验和 |
| `../packages/SHA256SUMS` | 外层校验和，用于校验 zip 完整性 |

也可以通过环境变量 `PKGDIR` 指定输出目录：

```shell
PKGDIR=/path/to/output ./genzip.sh pico
```

### 3.4 编译内核

Todo

## 4. 烧录

> **注意**：当前暂不支持使用进迭时空官方烧录工具 Titan 工具套件（Titantools）烧录 Android 镜像，请使用下方 fastboot 方式。

### 4.1 环境准备

安装 fastboot。

**Linux（Ubuntu）**

```shell
sudo apt install fastboot
cd ~/k3
export FASTBOOT="$(command -v fastboot)"
```

**Windows（Git Bash）**

安装 [Git for Windows](https://gitforwindows.org/)，将 [Windows 版 Platform-Tools](https://developer.android.com/tools/releases/platform-tools) 解压到 `C:\platform-tools`。

```bash
export PATH="/c/platform-tools:$PATH"
export FASTBOOT=/c/platform-tools/fastboot.exe
```

### 4.2 执行烧录

将打包的镜像完整解压到烧录电脑，USB 数据线连接运行烧录命令的电脑。

按住 FDL → 上电 → 松开 FDL，进入烧录模式。

在解压的镜像目录执行：

```shell
bash ./flash_pico_itx.sh --dfu --wipe
```

## 5. 参考链接

- Android 17 manifest 发布页：<https://github.com/riseproject-dev/android_manifest/releases/tag/android-17-v1.0>
- Android 17 manifest README：<https://github.com/riseproject-dev/android_manifest/blob/android-17-v1.0/README.md>
