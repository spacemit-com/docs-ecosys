sidebar_position: 1

# 1. Ubuntu烧录启动指南

## 修订记录

| 修订版本 | 修订日期   | 修订说明                                                     |
|----------|------------|--------------------------------------------------------------|
| 001      | 2026-05-19 | 初始版本                                                     |
| 002      | 2026-12-02 | 补充 Ubuntu 在 K3 上的支持现状、镜像获取与制作、烧录与安装方式，以及固件与系统的后续演进方向 |

## 1. 概述

Ubuntu 在 K3 平台上的支持分成两个阶段：

| Ubuntu 版本   | 支持状态      | 镜像来源 | 说明 |
|---------------|---------------|----------|------|
| 26.04 LTS     | SpacemiT 维护 | [K3-Ubuntu-Images](https://github.com/spacemit-com/K3-Ubuntu-Images) | Ubuntu 官方当前尚未支持该版本。镜像使用 SpacemiT 维护的厂商内核（vendor kernel，即 SpacemiT 自行维护的内核，不是 Ubuntu 官方内核），由 SpacemiT 提供镜像、制作方式和后续支持。 |
| 26.10 及之后 | Ubuntu 官方支持 | Ubuntu 官方发布 | 从 Ubuntu 26.10 开始，K3 进入 Ubuntu 官方支持列表，安装方式以 Ubuntu 官方文档为准。 |

需要说明两点：

- Ubuntu 官方文档表示，26.04 LTS 可能在后续某个时间点获得官方支持。在官方支持之前，26.04 镜像由 SpacemiT 提供和维护。
- SpacemiT 提供的一体化镜像使用厂商内核，Canonical 不为这类镜像提供支持。

## 2. Ubuntu 26.04 LTS（SpacemiT 提供）

### 2.1 镜像下载

预构建镜像发布在 [K3-Ubuntu-Images Releases](https://github.com/spacemit-com/K3-Ubuntu-Images/releases) 页面，提供两种格式：

| 文件 | 用途 |
|------|------|
| `ubuntu-26.04-preinstalled-desktop-riscv64.img.zst` | 用于 fastboot 烧录 |
| `ubuntu-26.04-preinstalled-desktop-riscv64.tar.gz` | 用于 Titantools 烧录 |

镜像内包含固件分区、EFI 系统分区、cloud-init 使用的 CIDATA 分区，以及 ext4 格式的 writable 根文件系统。系统已经预装 Ubuntu 桌面和 Chromium 浏览器。

### 2.2 自行制作镜像

制作镜像需要一台 Ubuntu 26.04 主机：

```bash
sudo apt-get update
sudo apt-get install git snapd qemu-user-static ubuntu-dev-tools \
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

`make image-debug` 会先清理再执行一次调试构建。

### 2.3 烧录镜像

#### 方式一：Titantools（图形界面，支持 Windows 和 Linux）

1. 安装 Titantools。
2. 按住开发板上的 FDL/Download 按键，然后上电，让开发板进入烧录模式，再用 USB 线把开发板连接到主机。
3. 打开 **Dev Tools → USB Download**。
4. 点击 **Scan Device**，选择识别到的开发板。
5. 选择 `.tar.gz` 压缩包，或者选择解压后的目录。
6. 点击 **Start Flashing** 开始烧录。

#### 方式二：fastboot（需要 Ubuntu 22.04 或更高版本的主机）

```bash
sudo apt-get install git ubuntu-dev-tools fastboot
git clone https://github.com/spacemit-com/K3-Ubuntu-Images.git gadget
cd gadget

make IMG=/path/to/ubuntu-26.04-preinstalled-desktop-riscv64.img.zst all
```

烧录过程中使用的 `u-boot.itb` 只会被加载到内存，作为临时的 fastboot 服务运行，不会写入开发板存储。

### 2.4 首次启动

默认用户名为 `ubuntu`，默认密码也是 `ubuntu`。首次登录后必须修改密码。版本相关的已知问题和烧录后的补充步骤，请查看仓库的 Release Notes。

## 3. Ubuntu 26.10 及之后（Ubuntu 官方支持）

从 Ubuntu 26.10 开始，Ubuntu 官方支持 SpacemiT K3。完整的安装步骤以 Ubuntu 官方文档为准：

<https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>

主要流程如下。

### 3.1 下载官方镜像

Ubuntu 26.10 的 riscv64 镜像发布在 cdimage 的 release 目录：

<https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>

该目录里与 K3 相关的是下面几个文件：

| 文件 | 说明 |
|------|------|
| `ubuntu-26.10-desktop-riscv64.iso` | 桌面版安装镜像 |
| `ubuntu-26.10-live-server-riscv64.iso` | 服务器版安装镜像 |
| `SHA256SUMS`、`SHA256SUMS.gpg` | 校验和文件及其签名 |

下载后先校验镜像完整性，再写入 U 盘：

```bash
sha256sum -c SHA256SUMS --ignore-missing
```

Ubuntu 官方的 K3 文档只说明要下载预览镜像并用 U 盘安装，没有直接给出下载链接。上面这个目录是 Ubuntu 26.10 正式发布目录，riscv64 的桌面和服务器安装镜像都在里面。

### 3.2 让开发板进入烧录模式

| 开发板 | 操作 |
|--------|------|
| K3 Pico-ITX | 断电，按住 FDL Flashing 按键，给第一个 USB-C 口接上电源，松开按键，然后用 USB-C 线把第二个 USB-C 口连接到主机。 |
| K3 CoM260 | 断电，短接 12-pin 调试排针上的 FORCE_RECOVERY/FC_REC 与 GND，通过 12V DC 接口上电，松开短接，然后用 USB-C 线把载板上的 USB-C 口连接到主机。该 USB-C 口不负责给开发板供电。 |

### 3.3 在主机上刷新 K3 固件

开发板保持在烧录模式并连接主机，在主机终端执行：

```bash
curl https://raw.githubusercontent.com/canonical/spacemit-k3-flash-firmware/refs/heads/main/flash-k3-firmware.sh | bash
```

脚本会从 Ubuntu 软件源下载固件包，解出固件内容，然后调用 SpacemiT 的烧录工具写入开发板。Ubuntu 官方目前把这个主机端固件烧写脚本标记为实验性。

### 3.4 删除残留的 cloud-init 分区（按需）

如果开发板之前安装过 SpacemiT 提供的一体化镜像，需要先登录系统（`ubuntu` / `ubuntu`），用 `sudo fdisk /dev/sda` 找到那个 64 MB 的 cloud-init 分区并删除，然后写回分区表。没有安装过则跳过这一步。

### 3.5 从 U 盘启动并安装 Ubuntu

1. 把 3.1 节下载的镜像写入 U 盘。
2. 连接显示器（或串口控制台）和键盘鼠标。
3. 重启开发板，按 **F2** 进入 Boot Manager，选择 U 盘启动。
4. 按安装程序提示，把系统安装到板载 UFS 或 NVMe。UFS 在系统中通常显示为 `sda`。
5. 安装完成后重启，进入新系统。

串口控制台的波特率是 115200。Pico-ITX 的串口在 "UART DEBUG" 排针上，CoM260 的串口在 12-pin 调试排针上。桌面安装通常需要 3 到 5 分钟才能进入图形界面。

### 3.6 安装后更新固件

K3 目前还不支持 fwupd，固件需要通过 `spacemit-firmware` 包更新：

```bash
sudo add-apt-repository ppa:ubuntu-risc-v-team/k3
sudo apt update
sudo apt install spacemit-firmware
```

这个包的安装脚本会直接在开发板上重新烧写并校验固件。

## 4. 后续趋势

SpacemiT 后续会统一固件和系统更新的方式，方向如下：

- **统一固件包**：SpacemiT 统一提供一份 K3 固件包，所有操作系统共用这一份固件。固件改由 SpacemiT 统一发布，不再随各个操作系统的镜像一起发布。
- **fwupd 更新机制**：固件更新改用 fwupd 完成。这时用户在系统里执行 `fwupdmgr update` 就能升级固件，不再需要手动执行 `add-apt-repository` 和安装 `spacemit-firmware` 脚本包。
- **系统由对应厂商维护**：操作系统交给各自的维护方负责，例如 Ubuntu 由 Canonical 维护，openKylin 由 openKylin 社区维护。SpacemiT 只负责固件和硬件适配，不再单独维护各个操作系统的镜像。

上述内容目前是规划方向，具体发布时间和版本以 SpacemiT 后续的正式公告为准。上文的操作步骤适用于当前已经发布的镜像。

## 5. 参考链接

- SpacemiT K3 Ubuntu 镜像仓库：<https://github.com/spacemit-com/K3-Ubuntu-Images>
- Ubuntu 26.10 riscv64 官方镜像下载目录：<https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>
- Ubuntu 官方 K3 支持文档：<https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>
- K3 Pico-ITX 用户指南：<https://www.spacemit.com/community/document/info?lang=en&nodepath=hardware/eco/k3_pico/pico_user_guide.md>
- K3 CoM260 用户指南：<https://www.spacemit.com/community/document/info?lang=en&nodepath=hardware/eco/k3_com260/com260_user_guide.md>
