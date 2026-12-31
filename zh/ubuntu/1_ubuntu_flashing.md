sidebar_position: 1

# Ubuntu烧录启动指南

## 修订记录

| 修订版本 | 修订日期   | 修订说明                                                     |
|----------|------------|--------------------------------------------------------------|
| 001      | 2026-05-19 | 初始版本                                                     |
| 002      | 2026-12-02 | 补充 Ubuntu 在 K3 上的支持现状、镜像获取与制作、烧录与安装方式，以及固件与系统的后续演进方向 |
| 003 | 2026-12-31 | 修正硬件手册链接，区分预装镜像和官方安装流程，补充分区核对步骤 |

## 1. 概述

根据 K3 开发板所用的 Ubuntu 版本选择安装方式。第 2 节和第 3 节是两条独立的安装路径。烧录前请备份目标存储上的数据。

| Ubuntu 版本   | 支持状态      | 镜像来源 | 说明 |
|---------------|---------------|----------|------|
| 26.04 LTS | SpacemiT 维护 | [K3-Ubuntu-Images](https://github.com/spacemit-com/K3-Ubuntu-Images) | 预装镜像采用 SpacemiT 厂商内核。镜像相关问题请向 SpacemiT 反馈。 |
| 26.10 | Ubuntu 官方支持 | Ubuntu 官方发布 | K3 从此版本开始获得 Ubuntu 官方支持。先更新 EDK2 固件，再从 U 盘安装。 |

## 2. Ubuntu 26.04 LTS（SpacemiT 提供）

### 2.1 镜像下载

预构建镜像发布在 [K3-Ubuntu-Images Releases](https://github.com/spacemit-com/K3-Ubuntu-Images/releases) 页面，提供两种格式：

| 文件 | 用途 |
|------|------|
| `ubuntu-26.04-preinstalled-desktop-riscv64.img.zst` | 用于 fastboot 烧录 |
| `ubuntu-26.04-preinstalled-desktop-riscv64.tar.gz` | 用于 TitanTools 烧录 |

镜像内包含固件分区、EFI 系统分区、cloud-init 使用的 CIDATA 分区，以及 ext4 格式的 writable 根文件系统。系统已经预装 Ubuntu 桌面和 Chromium 浏览器。

### 2.2 自行制作镜像

自行制作镜像需要一台 Ubuntu 26.04 主机。使用预构建镜像时，可跳到第 2.3 节。

`make image` 和 `make image-debug` 都会清空 `workdir/`。如需保留已有镜像，请先将其移出该目录。

```bash
sudo apt-get update
sudo apt-get install git make zstd snapd qemu-user-static ubuntu-dev-tools \
                     python3-yaml fastboot
sudo snap install --classic ubuntu-image

git clone https://github.com/spacemit-com/K3-Ubuntu-Images.git gadget
cd gadget
make image
```

构建使用 `ubuntu-image` 和仓库中的 `image-definition.yaml`，固件包来自 SpacemiT 的 K3 PPA。构建完成后，镜像位于：

```text
workdir/ubuntu-26.04-preinstalled-desktop-riscv64.img
```

### 2.3 烧录镜像

先按第 3.2 节对应板型的步骤进入烧录模式。使用 `.tar.gz` 包时选择 TitanTools，使用 `.img.zst` 或 `.img` 文件时选择 fastboot。烧录 26.04 预装镜像无需执行第 3.3 节的固件更新。

#### 方式一：TitanTools（图形界面，支持 Windows 和 Linux）

1. 参考[刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md)安装 TitanTools。
2. 确认开发板已进入烧录模式并通过 USB 数据线连接到主机。
3. 打开 **研发工具 → 单机烧录**。
4. 点击 **扫描设备**，选择目标开发板。
5. 选择 `.tar.gz` 压缩包，或者选择解压后的目录。
6. 点击 **开始刷机**，等待烧录完成。

#### 方式二：fastboot（需要 Ubuntu 22.04 或更高版本的主机）

若使用第 2.1 节的预构建镜像，将下方的 `/path/to/` 替换为实际路径。如果已完成第 2.2 节，请跳过本段命令，使用后面的本地构建命令。

```bash
sudo apt-get update
sudo apt-get install git make ubuntu-dev-tools fastboot python3-yaml zstd
git clone https://github.com/spacemit-com/K3-Ubuntu-Images.git gadget
cd gadget

make IMG=/path/to/ubuntu-26.04-preinstalled-desktop-riscv64.img.zst all
```

若使用第 2.2 节生成的镜像，请在已有的 `gadget/` 目录执行以下命令。

```bash
make IMG=workdir/ubuntu-26.04-preinstalled-desktop-riscv64.img all
```

烧录过程中使用的 `u-boot.itb` 只会被加载到内存，作为临时的 fastboot 服务运行，不会写入开发板存储。

### 2.4 首次启动

默认用户名为 `ubuntu`，默认密码也是 `ubuntu`。首次登录后必须修改密码。版本相关的已知问题和烧录后的补充步骤，请查看仓库的 Release Notes。

## 3. Ubuntu 26.10（Ubuntu 官方支持）

从 Ubuntu 26.10 开始，Ubuntu 官方支持 SpacemiT K3。完整的安装步骤以 Ubuntu 官方文档为准：

<https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>

### 3.1 下载官方镜像

Ubuntu 26.10 的 riscv64 镜像发布在 cdimage 的 release 目录：

<https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>

该目录里与 K3 相关的是下面几个文件：

| 文件 | 说明 |
|------|------|
| `ubuntu-26.10-desktop-riscv64.iso` | 桌面版安装镜像 |
| `ubuntu-26.10-live-server-riscv64.iso` | 服务器版安装镜像 |
| `SHA256SUMS`、`SHA256SUMS.gpg` | 校验和文件及其签名 |

将所选 ISO 和 `SHA256SUMS` 放在同一目录，在该目录中执行以下命令。

```bash
sha256sum -c SHA256SUMS --ignore-missing
```

确认所选 ISO 的校验结果为 `OK`。该命令只比对文件校验值，不验证 `SHA256SUMS.gpg` 签名。

### 3.2 让开发板进入烧录模式

| 开发板 | 操作 |
|--------|------|
| K3 Pico-ITX | 断电，按住 FDL Flashing 按键，给第一个 USB-C 口接上电源，松开按键，然后用 USB-C 线把第二个 USB-C 口连接到主机。 |
| K3 CoM260 Kit | 断电，按载板手册确认 12 针调试排针的方向。短接 `FC_REC` 和 `GND`，接入配套直流电源后断开短接。用 USB-C 数据线将载板连接至主机，保持独立供电。 |

### 3.3 在主机上刷新 K3 固件

Canonical 将此脚本标为**实验性**。开发板进入烧录模式后，在 Ubuntu 主机上下载脚本并检查内容。

```bash
curl -fL https://raw.githubusercontent.com/canonical/spacemit-k3-flash-firmware/refs/heads/main/flash-k3-firmware.sh -o flash-k3-firmware.sh
less flash-k3-firmware.sh
```

确认目标板和脚本内容后，再执行以下命令。脚本会检查依赖，从 Ubuntu RISC-V 团队的 K3 PPA 下载固件，并调用 SpacemiT 工具写入 SPI NOR。写入期间请勿断电。

```bash
bash flash-k3-firmware.sh
```

### 3.4 删除残留的 cloud-init 分区（按需）

仅当板载 UFS 上残留 SpacemiT 预装镜像的 `CIDATA` 分区时才需要此步骤。它可能干扰 Ubuntu 安装程序。若不存在该分区，请跳到第 3.5 节。

1. 重新启动到原有系统，使用当前账号登录，备份重要数据。
2. 执行 `lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,PARTLABEL,MOUNTPOINTS`，核对 UFS 设备、卷标和挂载点。Canonical 示例中的 `/dev/sda2` 为 64 MiB，仅凭大小或分区号不能确定目标。
3. 确认目标为已卸载的旧 `CIDATA` 分区后，按照第 3 节链接中的 Canonical 指南操作。仅在整盘为 `/dev/sda` 时使用 `sudo fdisk /dev/sda`。用 `p` 核对分区表，再用 `d` 选择已确认的分区。再次用 `p` 检查，确认只有目标分区被删除后才用 `w` 写入。如有疑问，用 `q` 退出且不保存。

### 3.5 从 U 盘启动并安装 Ubuntu

1. 将校验通过的 ISO 作为磁盘镜像写入 U 盘。此操作会清空 U 盘。
2. 桌面版需要显示器、键盘和鼠标。服务器版可使用显示器和键盘，也可使用串口控制台。
3. 重启开发板，按 **F2** 进入 Boot Manager，选择 U 盘启动。
4. 按安装程序提示，把系统安装到板载 UFS 或 NVMe。UFS 在系统中通常显示为 `sda`。
5. 安装完成后重启，进入新系统。

串口控制台的波特率是 115200。Pico-ITX 的串口在 "UART DEBUG" 排针上，CoM260 的串口在 12-pin 调试排针上。接线时请根据载板手册确认排针方向和信号名。桌面版安装程序可能需要 3 到 5 分钟才能显示图形界面。

### 3.6 安装后更新固件

按 Canonical 的 K3 指南，在已安装 Ubuntu 26.10 的开发板上执行以下命令，通过 `spacemit-firmware` 更新固件。该指南暂未提供 `fwupd` 更新流程。

```bash
sudo add-apt-repository ppa:ubuntu-risc-v-team/k3
sudo apt update
sudo apt install spacemit-firmware
```

这个包的安装脚本会直接在开发板上重新烧写并校验固件。

## 4. 参考链接

- SpacemiT K3 Ubuntu 镜像仓库：<https://github.com/spacemit-com/K3-Ubuntu-Images>
- Ubuntu 26.10 riscv64 官方镜像下载目录：<https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>
- Ubuntu 官方 K3 支持文档：<https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>
- K3 Pico-ITX 用户指南：<https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md>
- K3 CoM260 用户指南：<https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md>
