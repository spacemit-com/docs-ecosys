sidebar_position: 1

# openEuler烧录启动指南

## 修订记录

| 修订版本 | 修订日期 | 修订说明 |
| --- | --- | --- |
| 001 | 2026-05-19 | 初始版本 |
| 002 | 2026-12-28 | 补充 SpacemiT K3 平台 openEuler 24.03 LTS SP4 镜像获取、固件烧录、TF 卡制作、设备树配置与首次启动说明 |
| 003 | 2026-12-31 | 明确验证板型，更新解压、固件刷写和排针接线说明 |

## 1. 概述

本指南使用 openEuler 社区为 K3 CoM260 Kit 发布的 **openEuler 24.03 LTS SP4**（RISC-V RVA23）。操作步骤已在 K3 CoM260 Kit 上验证。镜像包含 `k3_pico.dtb`，但本文未在 K3 Pico-ITX 上验证，相关步骤仅供参考。引导固件和系统镜像需分别下载。

| 文件类型 | 说明 | 文件名 | 大小 |
| --- | --- | --- | --- |
| 引导固件包 | 包含 FSBL、ESOS、OpenSBI、U-Boot 及 SPI NOR 分区表 | `bl-spacemit-k3-RVA23.tar.zst` | 约 1.1 MiB |
| 系统镜像 | 纯命令行无桌面版本，解压后约 4.2 GB（含 boot 与 root 分区） | `openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst` | 约 1.1 GiB |

部署需分两步完成：先通过 `fastboot` 将引导固件写入板载 SPI NOR Flash，再将系统镜像写入 TF 卡并插入板载 TF 卡槽启动。

> **存储介质**　本文验证的 SP4 镜像采用 512 字节扇区布局，板载 UFS 使用 4 KiB 扇区。请将系统镜像写入 TF 卡，从板载 TF 卡槽启动。不要将此镜像直接写入 UFS。USB 读卡器仅用于主机写卡。

## 2. 准备工作

### 2.1 下载、校验并解压文件

从 openEuler 官方发布目录或国内镜像站下载引导固件包与系统镜像：

- 官方发布目录：<https://dl-cdn.openeuler.openatom.cn/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/>
- 国内镜像站参考（ISRC）：<https://fast-mirror.isrc.ac.cn/openeuler/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/>

下载后，请将两个文件的 SHA256 与发布目录中对应的 `.sha256sum` 文件核对。以下为本文所用版本的校验值。校验失败时请停止操作。

| 文件名 | SHA256 |
| --- | --- |
| `bl-spacemit-k3-RVA23.tar.zst` | `dc02f1c74633801ed77da066ffbd0a425f9d488f8e70f246177541adaae08b27` |
| `openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst` | `63a6e268d1525793cf881436359199a3e01eca0903ccfcd4fa5bc59f581852a7` |

请先按第 2.2 节准备工具。在 Linux 上，先计算校验值。

```bash
sha256sum bl-spacemit-k3-RVA23.tar.zst openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst
```

确认校验值一致后再解压。

```bash
mkdir -p bl
tar -xf bl-spacemit-k3-RVA23.tar.zst -C bl
zstd -dk openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst
```

在 Windows 上，将 `zstd.exe` 放入下载目录，在该目录打开 PowerShell。先计算校验值，比较时忽略字母大小写。

```powershell
Get-FileHash .\bl-spacemit-k3-RVA23.tar.zst -Algorithm SHA256
Get-FileHash .\openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst -Algorithm SHA256
```

确认校验值一致后，用 `zstd.exe` 解压，再用 `tar.exe` 解包。

```powershell
mkdir bl -Force
.\zstd.exe -dk .\bl-spacemit-k3-RVA23.tar.zst
tar.exe -xf .\bl-spacemit-k3-RVA23.tar -C .\bl
.\zstd.exe -dk .\openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst
```

解压完成后，`bl/` 目录应包含以下 7 个文件：`bootinfo_spinor.bin`、`FSBL.bin`、`u-boot-env-default.bin`、`esos_rt24.itb`、`fw_dynamic.itb`、`u-boot.itb`、`partition_4M.json`。

### 2.2 准备工具与硬件

- **主机工具**：`fastboot`（[Android Platform-Tools](https://developer.android.google.cn/tools/releases/platform-tools)，请将工具目录加入 `PATH`）、[zstd](https://github.com/meta/zstd/releases) 解压工具、TF 卡写盘工具（Windows 推荐 [Rufus](https://rufus.ie/zh/)，Linux 可直接使用 `dd`）以及串口终端（Windows 如 MobaXterm，Linux/macOS 如 `tio`）。Windows 主机若尚未安装 K3 USB 烧录驱动，可先参考 [刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md) 完成驱动配置。
- **硬件准备**：K3 开发板及对应供电电源、支持数据传输的 USB Type-C 线缆（烧录口不向主板供电，烧录过程中需保持独立供电）、容量 ≥ 8 GB 的 TF 卡及读卡器、USB 转 TTL（3.3V）串口模块（115200 8N1）；若使用 K3 CoM260 Kit，还需准备杜邦线或跳线帽用于短接 `FC_REC` 与 `GND`。

## 3. 进入烧录模式

根据所用开发板型号及当前供电状态，按顺序操作进入烧录模式：

### 3.1 K3 Pico-ITX（适配中）

- **未上电状态**

  1. 按住主板上的 `FDL` 按键不松开。
  2. 给供电口（第一个全功能 Type-C 口或 ATX 电源口）上电。
  3. 松开 `FDL` 按键。
  4. 用 USB Type-C 数据线将第二个 DRD Type-C 口连接至主机。

- **已开机状态**

  1. 按住主板上的 `FDL` 按键不松开。
  2. 短按一次 `RST` 复位键。
  3. 松开 `FDL` 按键。
  4. 用 USB Type-C 数据线将第二个 DRD Type-C 口连接至主机。

### 3.2 K3 CoM260 Kit

> 下文引脚编号以进迭时空 [K3 CoM260 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md) 第 5.3 节的 12 针排针表为准。短接或接线前，请核对载板版本、1 脚方向及信号名。

- **未上电状态**

  1. 将 12 针调试排针上的 `FC_REC`（`FORCE_RECOVERY`，10 脚）与 `GND`（9 脚或 11 脚）短接。
  2. 接入 12 V / 5 A 或 19 V / 2.37 A 直流电源，等待 2～3 秒。
  3. 断开 `FC_REC` 与 `GND` 的短接。
  4. 用 USB Type-C 数据线将载板网口旁的 USB Type-C 口连接至主机。

- **已开机状态**

  1. 将 12-pin 调试排针上的 `FC_REC`（Pin 10）与 `GND` 短接并保持。
  2. 将复位信号（8 脚，手册标为 `PMIC_RST_OUTn`）与 `GND` 短接后立即断开。
  3. 断开 `FC_REC` 与 `GND` 的短接。
  4. 用 USB Type-C 数据线将载板网口旁的 USB Type-C 口连接至主机。

在主机上执行 `fastboot devices`，确认只连接了目标开发板。BootROM 模式下通常显示 `? fastboot`。Linux 用户如无 USB 访问权限，请先配置 udev 规则。

## 4. 烧录固件与制作启动卡

### 4.1 刷写板载 SPI NOR 引导固件

进入解压后的 `bl/` 目录，在 Bash 或 PowerShell 中逐阶段执行以下命令。刷写会覆盖板载 SPI NOR 中原有的引导固件，期间请保持供电。每次执行 `fastboot continue` 后，等待设备重新出现，确认 `fastboot devices` 能识别目标板再进入下一阶段。

```bash
# 1. 加载 FSBL 至内存初始化 DDR
fastboot stage FSBL.bin
fastboot continue
sleep 10
fastboot devices
```

```bash
# 2. 加载临时 U-Boot 进入完整 fastboot 模式
fastboot stage u-boot.itb
fastboot continue
sleep 1
fastboot devices
```

```bash
# 3. 写入 SPI NOR 分区表与各段引导固件
fastboot flash mtd partition_4M.json
fastboot flash bootinfo bootinfo_spinor.bin
fastboot flash fsbl FSBL.bin
fastboot flash env u-boot-env-default.bin
fastboot flash esos esos_rt24.itb
fastboot flash opensbi fw_dynamic.itb
fastboot flash uboot u-boot.itb
```

关键说明：

- 步骤 1 完成后，`fastboot devices` 会由 `?` 变为板卡实际序列号；步骤 2 加载 `u-boot.itb` 后散热风扇开始全速运转属正常现象。
- SP4 引导包中的 ESOS 固件文件名为 `esos_rt24.itb`。请使用同一发布包中的全部固件。
- 部分 Platform-Tools 版本会先输出 `Fetching super ... FAILED (remote: 'unrecognized command')`。仅当后续 `Sending` 和 `Writing` 均返回 `OKAY` 且命令成功结束时，才可忽略此探测提示。任何分区写入失败时，请停止并检查日志。
- 刷写全部完成后，拔掉连接主机的 USB Type-C 数据线并断开电源。

### 4.2 将系统镜像写入 TF 卡

- **Windows 主机（Rufus）**

  1. 将 TF 卡通过读卡器接入电脑，打开 Rufus，在 **设备** 中选中目标 TF 卡。
  2. 点击 **选择**，选中解压后的 `openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img`。
  3. 点击 **开始** 并确认清空卡内原有数据，等待进度条变为绿色 **准备就绪**（约 3～4 分钟）。
  4. 写盘完成后若 Windows 提示「需要格式化驱动器」，直接点击 **取消**。

- **Linux 主机（`dd`）**

  1. 执行 `lsblk` 确认 TF 卡整盘设备路径（以下以 `/dev/sdX` 为例，切勿填成 `/dev/sdX1`），并先卸载该卡所有已挂载分区。
  2. 将 `/dev/sdX` 替换为 TF 卡整盘设备路径。`dd` 会覆盖目标设备上的数据，请再次核对设备名后执行。

     ```bash
     sudo dd if=openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img of=/dev/sdX bs=4M status=progress conv=fsync
     sync
     ```

### 4.3 配置设备树路径（关键）

部分 CoM260 硬件变体（如 EEPROM 标识为 `k3_com260_ifx`）默认查找 `spacemit/k3_com260_ifx.dtb`，而官方 SP4 镜像 `boot` 分区中 K3 相关的设备树仅内置 `k3_com260.dtb` 与 `k3_pico.dtb`。若未命中设备树，内核启动至串口初始化阶段会报错 `of_serial d4017000.uart: error -ENXIO: IRQ index 0 not found` 并中断输出。

根据当前操作阶段，任选以下方式完成配置（K3 Pico-ITX 请将示例中的 `k3_com260.dtb` 替换为 `k3_pico.dtb`）：

- **方式一：写盘后在主机端直接修改（推荐）**

  1. 在主机打开 TF 卡的第一个分区（FAT16 格式的 `boot` 分区；Windows 若写盘后未显示盘符，重新拔插读卡器并在再次弹出 ext4 格式化提示时点取消即可，Linux 需先手动挂载该分区），编辑其中的 `extlinux/extlinux.conf`。
  2. 将 `fdtdir` 行替换为显式 `fdt` 路径（目录中的内核版本号以原文件实际内容为准）：

     ```text
     # 修改前：
     fdtdir /dtb-6.6.0-159.4.10.164.oe2403sp4.riscv64/

     # 修改后：
     fdt /dtb-6.6.0-159.4.10.164.oe2403sp4.riscv64/spacemit/k3_com260.dtb
     ```

  3. 保存文件（Windows 下请保留 LF 换行符与无 BOM 的 UTF-8 编码）并安全弹出 TF 卡，后续插卡上电即可自动启动。

- **方式二：已上电后通过 U-Boot 引导再固化**

  1. 插入 TF 卡并接好串口上电（插卡与串口接线参见第 5.1 节），出现 `Hit any key to stop autoboot` 倒计时时按任意键进入 U-Boot `=>` 命令行。
  2. 临时指定设备树并扫描启动，出现 `U-Boot menu` / `Enter choice:` 提示时输入 `1` 并回车（或等待约 5 秒自动启动）：

     ```text
     setenv fdtfile spacemit/k3_com260.dtb
     bootflow scan -lb
     ```

  3. 使用默认账号登录系统后（账密见第 5.2 节），按方式一修改 `/boot/extlinux/extlinux.conf`，并执行 `sync` 落盘固化。

## 5. 首次启动与验证

### 5.1 连接串口并开机

1. 保持开发板断电，将 TF 卡插入板载 TF 卡槽（K3 CoM260 Kit 位于核心模组侧，位置参见 [K3 CoM260 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md) 第 5.12 节）。
2. 使用 USB 转 TTL 模块连接调试串口（K3 CoM260 Kit 为 12-pin 排针：`GND` 接 Pin 7/9/11、模块 `RXD` 接 Pin 4 `UART0_TXD`、模块 `TXD` 接 Pin 3 `UART0_RXD`；K3 Pico-ITX 为 `UART DEBUG` 排针），**`VCC` 悬空不接**。
3. 在主机打开串口终端（波特率 `115200`，8N1，无流控），接入电源上电。若上电后无任何输出，断电互换 TX/RX 接线后重试。
4. 无需按键干预，约 45 秒后串口将自动出现 `openeuler-riscv64 login:` 提示符。

### 5.2 登录系统与状态核验

系统无首次初始化配置向导，默认账号如下（登录后建议及时修改密码）：

- 用户名：`root`
- 密码：`openEuler12#$`

首次启动期间，`oerv-firstboot.service` 会自动将根分区（`/dev/mmcblk0p2`）扩展至整张 TF 卡容量，无需手动扩容。登录后可执行以下命令确认系统版本与磁盘状态：

```bash
cat /etc/os-release
uname -a
lsblk -e 7,43
df -h / /boot
```

### 5.3 当前版本使用说明

- **无图形界面输出**：该镜像默认仅通过串口 `ttyS0` 输出，DP 显示器无画面；接入网线后可通过默认启动的 SSH 服务远程登录（可在串口执行 `ip addr` 查看板卡 IP）。
- **重启注意事项**：测试中曾出现 `reboot` 停在 `reboot: Restarting system` 的情况。如需手动重启，建议在系统仍可操作时先执行 `poweroff`，等待关机完成，再断电并重新上电。`sync` 只能刷新待写入的数据，不能代替关机。
- **散热风扇状态**：当前精简设备树未启用 PWM 风扇温控节点，进系统后风扇保持默认全速运转属正常现象。

## 6. 参考链接

- [openEuler 24.03 LTS SP4 官方镜像目录（CoM260）](https://dl-cdn.openeuler.openatom.cn/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/)
- [openEuler 24.03 LTS SP4 国内镜像站（ISRC）](https://fast-mirror.isrc.ac.cn/openeuler/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/)
- [openEuler RISC-V K3 Bootloader 说明（GitHub）](https://github.com/openEuler-RISCV/bootloader-build/blob/master/spacemit/k3/README.md)
- [刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md)
- [K3 Pico-ITX 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
- [K3 CoM260 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md)
