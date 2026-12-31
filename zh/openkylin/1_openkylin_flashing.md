<!--
 * Copyright 2022-2023 SPACEMIT. All rights reserved.
 * Use of this source code is governed by a BSD-style license
 * that can be found in the LICENSE file.
 * 
 * @Author: David(qiang.fu@spacemit.com)
 * @Date: 2026-05-19 19:25:12
 * @LastEditTime: 2026-05-19 19:25:20
 * @FilePath: \doc\docs-ecosys\zh\openkylin\1_openkylin_flashing.md
 * @Description: 
-->
sidebar_position: 1

# openKylin烧录启动指南

## 修订记录

| 修订版本 | 修订日期 | 修订说明 |
| --- | --- | --- |
| 001 | 2026-05-19 | 初始版本 |
| 002 | 2026-12-25 | 补充 SpacemiT K3 平台 openKylin 3.0 镜像获取、烧录、首次启动与分区扩容说明 |
| 003 | 2026-12-31 | 补充镜像校验来源、排针说明及根文件系统扩容条件 |

## 1. 概述

openKylin 社区自 3.0 版本起提供面向 SpacemiT K3（RISC-V RVA23）的专用系统镜像，包含嵌入式桌面版（Embedded）和服务器版（Server）：

| 镜像版本 | 形态说明 | 文件名 | 大小 |
| --- | --- | --- | --- |
| openKylin 3.0 Embedded | 带 UKUI 桌面环境 | `openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip` | 约 4.8 GiB |
| openKylin 3.0 Server | 无桌面服务器版本 | `openKylin-Server-V3.0-Release-spacemit-k3-riscv64.zip` | 约 962 MiB |

两种镜像均以 SpacemiT 标准 `.zip` 刷机包格式发布，内含引导固件、分区表及系统分区，可直接使用进迭时空官方烧录工具 TitanTools（图形界面）或 `flashserver`（命令行）烧录至 K3 开发板（如 K3 Pico-ITX、K3 CoM260 Kit）。

## 2. 准备工作

### 2.1 下载并校验镜像

从 [openKylin 官方下载中心](https://www.openkylin.top/downloads/index-cn.html) 选择 **RISC-V** 架构，下载对应的 SpacemiT K3 镜像包。也可从官方发布目录或高校开源镜像站直接下载：

- 官方发布目录：<https://releases.openkylin.top/3.0/>
- 国内镜像站参考（华中科技大学）：<https://mirrors.hust.edu.cn/openkylin-cdimage/3.0/>

请将下载文件的 SHA256 与官方发布目录中的 [SHA256SUMS](https://releases.openkylin.top/3.0/SHA256SUMS) 核对。下表列出 3.0 镜像的校验值。若不一致，请勿烧录。

| 文件名 | MD5 | SHA256 |
| --- | --- | --- |
| `openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip` | `aae9c0c20d4caa071bc5dd77b8b18d9e` | `b3782af13ab1e5e9b76a7d3e6058b374230c6a2755526f3cf819928eb7d787b4` |
| `openKylin-Server-V3.0-Release-spacemit-k3-riscv64.zip` | `b4704c91c1951bc9d2eb741270f81398` | `24b73001142f4731f67b9cf987256a0987c224d3e40e521d13bba4166bc01531` |

以下 Linux 和 Windows 命令以 Embedded 版为例。使用 Server 版时，请替换为表中的 Server 文件名。

**Linux**

```bash
sha256sum openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip
```

**Windows PowerShell**

```powershell
Get-FileHash openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip -Algorithm SHA256
```

### 2.2 准备工具与硬件

- **烧录工具**：在 Windows 或 Linux 上使用 TitanTools 图形界面，或按第 4.2 节获取 `flashserver`。下载和安装说明见[刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md)。
- **硬件连接**：开发板对应供电电源、一根支持数据传输的 USB Type-C 线缆。K3 烧录口仅用于数据传输、不向主板供电，烧录过程中需通过供电口保持独立供电。

## 3. 进入烧录模式

根据所用开发板型号及当前供电状态，按顺序操作进入烧录模式：

### 3.1 K3 Pico-ITX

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
  4. 用 USB Type-C 数据线将载板 USB Type-C 口连接至主机。

- **已开机状态**

  1. 将 12-pin 调试排针上的 `FC_REC`（Pin 10）与 `GND` 短接并保持。
  2. 将复位信号（8 脚，手册标为 `PMIC_RST_OUTn`）与 `GND` 短接后立即断开。
  3. 断开 `FC_REC` 与 `GND` 的短接。
  4. 用 USB Type-C 数据线将载板 USB Type-C 口连接至主机。

## 4. 烧录镜像

> 烧录会覆盖目标存储上的数据。请先备份，确认目标板和镜像版本，并在烧录过程中保持供电。以下两种方式任选其一。

### 4.1 TitanTools（图形界面，推荐）

1. 打开 TitanTools，进入 **研发工具 → 单机烧录**。
2. 点击 **扫描设备**，确认列表识别到 K3 设备的刷机序列号。
3. 点击 **选择刷机文件**，选中下载的 `.zip` 镜像包。等待解压完成，其他选项保持默认设置。
4. 点击 **开始刷机**，等待进度条达到 100% 且日志区域输出 `Successful flashing!`（Embedded 镜像烧录约需 5～6 分钟，视 USB 线缆与接口速率而定）。
5. 烧录完成后，拔掉连接主机的 USB 烧录数据线，重新给开发板上电。

### 4.2 flashserver（命令行）

适用于无图形界面环境或 macOS 主机：

1. 参考 [刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md) 下载对应平台的 `flashserver`（或通过 TitanTools 的 **设置 → 导出命令行工具** 获取）。
2. 将下载的 openKylin `.zip` 镜像包解压至本地目录，并将 `flashserver` 放入该解压目录中。
3. 开发板进入烧录模式并连接主机后，在该目录下运行 `flashserver`，按提示输入识别到的设备端口序号即可自动完成烧录。
4. 烧录完成后拔掉数据线，重新上电启动。

## 5. 首次启动与分区扩容

### 5.1 登录系统

重新上电后系统会直接进入登录界面，无首次初始化配置向导。Embedded 版本接显示器与键鼠即可进入图形桌面；Server 版本或无显示器场景可通过串口控制台登录（波特率 `115200`）。

默认登录账号如下，首次登录后建议及时修改密码：

- 用户名：`openkylin`
- 密码：`openkylin`

### 5.2 扩展根文件系统容量

部分 Embedded 镜像首次启动时，根文件系统约为 12 GB，可能尚未使用整个分区。

请先备份数据，再在开发板上检查根文件系统类型、分区大小和可用空间。

```bash
findmnt -no SOURCE,FSTYPE /
lsblk -e 7 -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
df -h /
```

以下示例仅适用于根文件系统为 **ext4** 且位于 `/dev/sda3` 的情况。若设备名、分区号或文件系统类型不同，请勿直接照抄命令。

1. 若文件系统已使用整个分区，且分区后没有需要分配的空间，无需操作。
2. 若分区已占满磁盘剩余空间，但文件系统仍较小，跳过分区调整，直接执行第 3 步。仅当第 3 分区后有连续未分配空间且需要使用该空间时，才安装 `cloud-guest-utils` 并执行 `sudo growpart /dev/sda 3`。用 `lsblk` 确认分区已扩大后再继续。
3. 执行以下命令扩展 ext4 文件系统，并核对扩容结果。

   ```bash
   sudo resize2fs /dev/sda3
   df -h /
   ```

## 6. 参考链接

- [openKylin 官方下载中心](https://www.openkylin.top/downloads/index-cn.html)
- [openKylin 官方 K3 安装文档（Gitee）](https://gitee.com/openkylin/docs/blob/master/1%E5%85%A5%E9%97%A8%E4%B8%8E%E5%8F%82%E4%B8%8E/1_3%E7%B3%BB%E7%BB%9F%E4%B8%8B%E8%BD%BD%E4%B8%8E%E5%AE%89%E8%A3%85%E6%8C%87%E5%8D%97/03_%E5%9C%A8riscv%E4%B8%8A%E5%AE%89%E8%A3%85/%E5%9C%A8SpacemiT_K3%E4%B8%8A%E5%AE%89%E8%A3%85openKylin.md)
- [刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md)
- [K3 Pico-ITX 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
- [K3 CoM260 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md)
