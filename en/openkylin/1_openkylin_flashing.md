sidebar_position: 1

# openKylin Flashing and Boot Guide

## Revision history

| Version | Date       | Description     |
|---------|------------|-----------------|
| 001     | 2026-05-19 | Initial version |
| 002 | 2026-12-25 | Added instructions for downloading and flashing openKylin 3.0 on SpacemiT K3, logging in for the first time, and expanding the root filesystem. |
| 003 | 2026-12-31 | Added checksum sources, header details, and prerequisites for expanding the root filesystem. |

## 1. Overview

Starting with version 3.0, openKylin provides two images for SpacemiT K3 (RISC-V RVA23).

| Edition | Environment | Filename | Download size |
| --- | --- | --- | --- |
| openKylin 3.0 Embedded | UKUI desktop | `openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip` | About 4.8 GiB |
| openKylin 3.0 Server | Server without a desktop environment | `openKylin-Server-V3.0-Release-spacemit-k3-riscv64.zip` | About 962 MiB |

Both editions come in a standard SpacemiT `.zip` package containing the boot firmware, partition table, and system partitions. You can flash either package to a K3 board, such as the K3 Pico-ITX or K3 CoM260 Kit, using SpacemiT's TitanTools graphical interface or the `flashserver` command-line tool.

## 2. Preparation

### 2.1 Download and verify the image

In the [openKylin Download Center](https://www.openkylin.top/downloads/index-en.html), select **RISC-V** and download the SpacemiT K3 package for your edition. You can also download it directly from either of the following sites.

- [Official release directory](https://releases.openkylin.top/3.0/)
- [Huazhong University of Science and Technology mirror (China)](https://mirrors.hust.edu.cn/openkylin-cdimage/3.0/)

Compare the downloaded file’s SHA256 checksum with the official [SHA256SUMS](https://releases.openkylin.top/3.0/SHA256SUMS). The table lists the values for version 3.0. Do not flash the image if the checksum differs.

| Filename | MD5 | SHA256 |
| --- | --- | --- |
| `openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip` | `aae9c0c20d4caa071bc5dd77b8b18d9e` | `b3782af13ab1e5e9b76a7d3e6058b374230c6a2755526f3cf819928eb7d787b4` |
| `openKylin-Server-V3.0-Release-spacemit-k3-riscv64.zip` | `b4704c91c1951bc9d2eb741270f81398` | `24b73001142f4731f67b9cf987256a0987c224d3e40e521d13bba4166bc01531` |

The Linux and Windows examples use the Embedded edition. For Server, substitute the Server filename from the table.

**Linux**

```bash
sha256sum openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip
```

**Windows PowerShell**

```powershell
Get-FileHash openKylin-Embedded-V3.0-Release-spacemit-k3-riscv64.zip -Algorithm SHA256
```

### 2.2 Tools and hardware

- **Flashing tools** — Use the TitanTools graphical interface on Windows or Linux, or obtain `flashserver` as described in Section 4.2. See the [Flashing Tool User Manual](https://www.spacemit.com/community/document/info?lang=en&nodepath=tools/user_guide/flasher_user_guide.md) for downloads and installation instructions.
- **Hardware** — Use a power supply suitable for your board and a USB Type-C cable that supports data transfer. The K3 flashing port carries data only. Keep the board connected to a separate power supply throughout the flashing process.

## 3. Enter flashing mode

Follow the steps for your board and its current power state.

### 3.1 K3 Pico-ITX

- **If the board is off**

  1. Press and hold the `FDL` button on the board.
  2. Connect power to the first full-featured USB Type-C port or the ATX power connector.
  3. Release `FDL`.
  4. Use a USB Type-C data cable to connect the second Type-C port (DRD) to the host.

- **If the board is on**

  1. Press and hold the `FDL` button on the board.
  2. Briefly press the `RST` button.
  3. Release `FDL`.
  4. Use a USB Type-C data cable to connect the second Type-C port (DRD) to the host.

### 3.2 K3 CoM260 Kit

> Pin numbers follow the 12-pin header table in Section 5.3 of the SpacemiT [K3 CoM260 User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md). Check the carrier board revision, pin 1 orientation, and signal names before wiring or shorting any pins.

- **If the board is off**

  1. On the 12-pin debug header, short `FC_REC` (`FORCE_RECOVERY`, pin 10) to `GND` (pin 9 or 11).
  2. Connect a 12 V / 5 A or 19 V / 2.37 A DC power supply and wait 2–3 seconds.
  3. Remove the jumper between `FC_REC` and `GND`.
  4. Use a USB Type-C data cable to connect the carrier board's USB Type-C port to the host.

- **If the board is on**

  1. On the 12-pin debug header, short `FC_REC` (pin 10) to `GND` and keep them connected.
  2. Briefly short the reset signal (pin 8, labeled `PMIC_RST_OUTn` in the manual) to `GND`, then release it.
  3. Remove the jumper between `FC_REC` and `GND`.
  4. Use a USB Type-C data cable to connect the carrier board's USB Type-C port to the host.

## 4. Flash the image

> Flashing overwrites the target storage. Back up your data, confirm the board and image version, and keep the board powered. Choose one of the two methods below.

### 4.1 TitanTools (graphical interface, recommended)

1. Open TitanTools and go to **Development Tools → USB Download**.
2. Click **Scan Device** and check that the K3 board's flashing serial number appears in the device list.
3. Select the downloaded `.zip` package. Wait for extraction to finish and leave the other settings at their defaults.
4. Click **Start Flashing**. Wait until the progress bar reaches 100% and the log shows `Successful flashing!`. The Embedded image takes about 5–6 minutes to flash, depending on the USB cable and port speed.
5. Disconnect the USB data cable and power cycle the board.

### 4.2 flashserver (command line)

Use `flashserver` on a macOS host or a host without a graphical interface.

1. Follow the [Flashing Tool User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=tools/user_guide/flasher_user_guide.md) to download `flashserver` for your platform. You can also export it from TitanTools under **Settings → Export Command-Line Tool**.
2. Extract the openKylin `.zip` package to a local directory and copy `flashserver` into that directory.
3. With the board in flashing mode and connected to the host, run `flashserver` from that directory. When prompted, enter the number of the port where the tool detected the board. The tool then flashes the image automatically.
4. Once flashing finishes, disconnect the data cable and power cycle the board.

## 5. First boot and filesystem expansion

### 5.1 Log in

The system boots directly to the login screen without a setup wizard. For the Embedded edition, connect a display, keyboard, and mouse to use the desktop. For the Server edition or a board without a display, log in through the serial console at `115200` baud.

Sign in with the default credentials below and change the password after your first login.

- Username — `openkylin`
- Password — `openkylin`

### 5.2 Expand the root filesystem

Check whether expansion is necessary. On some Embedded images the root filesystem initially occupies about 12 GB and may be smaller than its partition.

Back up your data. On the board, check the root filesystem type, partition size, and available space.

```bash
findmnt -no SOURCE,FSTYPE /
lsblk -e 7 -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
df -h /
```

This example applies only to an **ext4** root filesystem on `/dev/sda3`. If the device, partition number, or filesystem differs, do not run these commands unchanged.

1. If the filesystem fills its partition and you need no additional space, stop here.
2. If the partition already occupies the remaining disk space but the filesystem is smaller, go straight to step 3. Only if you want to use contiguous unallocated space immediately after partition 3, install `cloud-guest-utils` and run `sudo growpart /dev/sda 3`. Confirm the new partition size with `lsblk` before continuing.
3. Expand the ext4 filesystem and verify the result.

   ```bash
   sudo resize2fs /dev/sda3
   df -h /
   ```

## 6. References

- [openKylin Download Center](https://www.openkylin.top/downloads/index-en.html)
- [Official openKylin installation guide for K3 (Gitee, in Chinese)](https://gitee.com/openkylin/docs/blob/master/1%E5%85%A5%E9%97%A8%E4%B8%8E%E5%8F%82%E4%B8%8E/1_3%E7%B3%BB%E7%BB%9F%E4%B8%8B%E8%BD%BD%E4%B8%8E%E5%AE%89%E8%A3%85%E6%8C%87%E5%8D%97/03_%E5%9C%A8riscv%E4%B8%8A%E5%AE%89%E8%A3%85/%E5%9C%A8SpacemiT_K3%E4%B8%8A%E5%AE%89%E8%A3%85openKylin.md)
- [Flashing Tool User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=tools/user_guide/flasher_user_guide.md)
- [K3 Pico-ITX User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
- [K3 CoM260 User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md)
