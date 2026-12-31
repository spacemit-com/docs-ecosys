sidebar_position: 1

# Overview

## Revision history

| Version | Date       | Description        |
|---------|------------|--------------------|
| 001     | 2026-05-19 | Initial version    |
| 002 | 2026-12-31 | Added Android and clarified board coverage and installation methods. |

## 1. Overview

These guides cover installing Ubuntu, openKylin, and openEuler on SpacemiT K3 boards and building and flashing Android for the K3 Pico-ITX. Check the board model, OS version, and target storage before you start. Back up the target device before flashing.

## 2. Operating systems and boards

| System | Board | Installation method |
| --- | --- | --- |
| [Ubuntu](ubuntu/1_ubuntu_flashing.md) | K3 Pico-ITX, K3 CoM260 Kit | Use the SpacemiT preinstalled image for 26.04 LTS or the official Ubuntu installer for 26.10. |
| [openKylin](openkylin/1_openkylin_flashing.md) | K3 Pico-ITX, K3 CoM260 Kit | Flash the openKylin 3.0 Embedded or Server image with TitanTools or `flashserver`. |
| [openEuler](openeuler/1_openeuler_flashing.md) | K3 CoM260 Kit | Flash the 24.03 LTS SP4 boot firmware to SPI NOR and boot from a TF card. The Pico-ITX instructions are untested and provided for reference only. |
| [Android](android/1_android_build.md) | K3 Pico-ITX | Download or build the RISE Android 17 images and flash them with the supplied fastboot script. |
