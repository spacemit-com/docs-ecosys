<!--
 * Copyright 2022-2023 SPACEMIT. All rights reserved.
 * Use of this source code is governed by a BSD-style license
 * that can be found in the LICENSE file.
 * 
 * @Author: David(qiang.fu@spacemit.com)
 * @Date: 2026-05-19 19:13:30
 * @LastEditTime: 2026-05-19 19:19:57
 * @FilePath: \doc\docs-ecosys\zh\root_overview.md
 * @Description: 
-->
sidebar_position: 1

# 简介

## 修订记录

| 修订版本 | 修订日期   | 修订说明   |
|----------|------------|----------|
| 001      | 2026-05-19 | 初始版本  |
| 002 | 2026-12-31 | 补充 Android 入口，区分各系统的适用板型和安装方式 |

## 1. 概述

本节介绍如何在 SpacemiT K3 开发板上安装 Ubuntu、openKylin 和 openEuler，以及如何为 K3 Pico-ITX 编译和烧录 Android。请先核对板型、系统版本和目标存储介质。烧录前请备份目标设备上的数据。

## 2. 系统与开发板

| 系统 | 适用板型 | 安装方式 |
| --- | --- | --- |
| [Ubuntu](ubuntu/1_ubuntu_flashing.md) | K3 Pico-ITX、K3 CoM260 Kit | 26.04 LTS 使用 SpacemiT 预装镜像。26.10 使用 Ubuntu 官方安装镜像。 |
| [openKylin](openkylin/1_openkylin_flashing.md) | K3 Pico-ITX、K3 CoM260 Kit | 使用 TitanTools 或 `flashserver` 烧录 openKylin 3.0 Embedded 或 Server 镜像。 |
| [openEuler](openeuler/1_openeuler_flashing.md) | K3 CoM260 Kit | 将 24.03 LTS SP4 引导固件写入 SPI NOR，从 TF 卡启动系统。Pico-ITX 步骤仅供参考，未经实机验证。 |
| [Android](android/1_android_build.md) | K3 Pico-ITX | 下载或编译 RISE Android 17 镜像，使用随附脚本通过 fastboot 烧录。 |
