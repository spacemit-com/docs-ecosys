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

## 1. 概述

openKylin 社区自 3.0 版本起提供面向 SpacemiT K3（RISC-V RVA23）的专用系统镜像，包含嵌入式桌面版（Embedded）和服务器版（Server）：

| 镜像版本 | 形态说明 | 文件名 | 大小 |
| --- | --- | --- | --- |
| openKylin 3.0 Embedded | 带 UKUI 桌面环境 | `openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip` | 约 4.8 GB |
| openKylin 3.0 Server | 无桌面服务器版本 | `openKylin-Server-V3.0-Release-spacemit-k3-riscv64.zip` | 约 962 MB |

两种镜像均以 SpacemiT 标准 `.zip` 刷机包格式发布，内含引导固件、分区表及系统分区，可直接使用进迭时空官方烧录工具 TitanTools（图形界面）或 `flashserver`（命令行）烧录至 K3 开发板（如 K3 Pico-ITX、K3 CoM260 Kit）。

## 2. 准备工作

### 2.1 下载并校验镜像

从 [openKylin 官方下载中心](https://www.openkylin.top/downloads/index-cn.html) 选择 **RISC-V** 架构，下载对应的 SpacemiT K3 镜像包。也可从官方发布目录或高校开源镜像站直接下载：

- 官方发布目录：<https://releases.openkylin.top/3.0/>
- 国内镜像站参考（华中科技大学）：<https://mirrors.hust.edu.cn/openkylin-cdimage/3.0/>

下载完成后建议核对校验值：

| 文件名 | MD5 | SHA256 |
| --- | --- | --- |
| `openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip` | `aae9c0c20d4caa071bc5dd77b8b18d9e` | `b3782af13ab1e5e9b76a7d3e6058b374230c6a2755526f3cf819928eb7d787b4` |
| `openKylin-Server-V3.0-Release-spacemit-k3-riscv64.zip` | `b4704c91c1951bc9d2eb741270f81398` | `24b73001142f4731f67b9cf987256a0987c224d3e40e521d13bba4166bc01531` |

Linux 主机可执行：

```bash
sha256sum openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip
```

Windows PowerShell 可执行：

```powershell
Get-FileHash openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip -Algorithm SHA256
```

### 2.2 准备工具与硬件

- **烧录工具**：下载并安装 TitanTools（支持 Windows 和 Linux），具体说明参见 [刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md)。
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

- **未上电状态**

  1. 将 12-pin 调试排针上的 `FC_REC`（Pin 10）与 `GND` 短接。
  2. 接入 12V/19V DC 电源上电。
  3. 断开 `FC_REC` 与 `GND` 的短接。
  4. 用 USB Type-C 数据线将载板 USB Type-C 口连接至主机。

- **已开机状态**

  1. 将 12-pin 调试排针上的 `FC_REC`（Pin 10）与 `GND` 短接并保持。
  2. 短按一次 `SYS_RST`（将 Pin 8 与 `GND` 短接后断开）。
  3. 断开 `FC_REC` 与 `GND` 的短接。
  4. 用 USB Type-C 数据线将载板 USB Type-C 口连接至主机。

## 4. 烧录镜像

### 4.1 TitanTools（图形界面，推荐）

1. 打开 TitanTools，进入 **研发工具 → 单机烧录**。
2. 点击 **扫描设备**，确认列表识别到 K3 设备的刷机序列号。
3. 点击 **选择刷机文件**，选中下载好的 `.zip` 镜像包（其余开关保持默认关闭即可）。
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

通过 TitanTools 或 `flashserver` 烧录完成后，根分区（板载 UFS 通常为 `/dev/sda3`）已占满磁盘剩余空间，但文件系统默认仍保持镜像初始大小（Embedded 版本约 12 GB），需手动在线扩容。

先通过 `lsblk -e 7` 与 `df -h /` 确认根分区设备名，然后直接执行：

```bash
sudo resize2fs /dev/sda3
```

若 `lsblk` 显示分区本身尚未占满整盘容量，可先安装 `cloud-guest-utils` 并执行 `sudo growpart /dev/sda 3`，再运行 `resize2fs`。完成后再次执行 `df -h /`，确认根分区可用空间已更新为整盘实际容量。

## 6. 参考链接

- [openKylin 官方下载中心](https://www.openkylin.top/downloads/index-cn.html)
- [openKylin 官方 K3 安装文档（Gitee）](https://gitee.com/openkylin/docs/blob/master/1%E5%85%A5%E9%97%A8%E4%B8%8E%E5%8F%82%E4%B8%8E/1_3%E7%B3%BB%E7%BB%9F%E4%B8%8B%E8%BD%BD%E4%B8%8E%E5%AE%89%E8%A3%85%E6%8C%87%E5%8D%97/03_%E5%9C%A8riscv%E4%B8%8A%E5%AE%89%E8%A3%85/%E5%9C%A8SpacemiT_K3%E4%B8%8A%E5%AE%89%E8%A3%85openKylin.md)
- [刷机工具使用手册](https://www.spacemit.com/community/document/info?lang=zh&nodepath=tools/user_guide/flasher_user_guide.md)
- [K3 Pico-ITX 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
- [K3 CoM260 用户指南](https://www.spacemit.com/community/document/info?lang=zh&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md)
