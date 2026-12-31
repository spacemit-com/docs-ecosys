sidebar_position: 1

# openEuler Flashing and Boot Guide

## Revision history

| Version | Date       | Description     |
|---------|------------|-----------------|
| 001     | 2026-05-19 | Initial version |
| 002 | 2026-12-28 | Added instructions for downloading openEuler 24.03 LTS SP4 for SpacemiT K3, flashing the firmware, preparing a TF card, configuring the device tree, and booting for the first time. |
| 003 | 2026-12-31 | Clarified the tested board, archive extraction, firmware flashing, and header wiring. |

## 1. Overview

This guide uses **openEuler 24.03 LTS SP4** (RISC-V RVA23) for the K3 CoM260 Kit. The steps were tested on the K3 CoM260 Kit. The image includes `k3_pico.dtb`, but the K3 Pico-ITX steps are untested and provided for reference only. Download the boot firmware and system image separately.

| File type | Contents | Filename | Download size |
| --- | --- | --- | --- |
| Boot firmware package | FSBL, ESOS, OpenSBI, U-Boot, and the SPI NOR partition table | `bl-spacemit-k3-RVA23.tar.zst` | About 1.1 MiB |
| System image | Command-line system without a desktop. The uncompressed image is about 4.2 GB and contains the boot and root partitions. | `openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst` | About 1.1 GiB |

First, use `fastboot` to flash the boot firmware to the onboard SPI NOR flash. Then write the system image to a TF (microSD) card and insert the card into the board's TF card slot to boot.

> **Storage** — The SP4 image tested here uses 512-byte sectors. The onboard UFS uses 4 KiB sectors. Write the system image to a TF card and boot from the onboard slot. Do not write this image directly to UFS. Use a USB card reader only to prepare the card on the host.

## 2. Preparation

### 2.1 Download, verify, and extract the files

Download both the boot firmware package and the system image from either location below.

- [Official openEuler release directory](https://dl-cdn.openeuler.openatom.cn/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/)
- [ISRC mirror (China)](https://fast-mirror.isrc.ac.cn/openeuler/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/)

Compare both SHA256 checksums with the corresponding `.sha256sum` files in the release directory. The table lists the values for the files used here. Stop if either check fails.

| Filename | SHA256 |
| --- | --- |
| `bl-spacemit-k3-RVA23.tar.zst` | `dc02f1c74633801ed77da066ffbd0a425f9d488f8e70f246177541adaae08b27` |
| `openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst` | `63a6e268d1525793cf881436359199a3e01eca0903ccfcd4fa5bc59f581852a7` |

Install the tools in Section 2.2 first. On Linux, calculate the checksums.

```bash
sha256sum bl-spacemit-k3-RVA23.tar.zst openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst
```

Extract both files after verifying the checksums.

```bash
mkdir -p bl
tar -xf bl-spacemit-k3-RVA23.tar.zst -C bl
zstd -dk openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst
```

On Windows, place `zstd.exe` in the download directory and open PowerShell there. Calculate the checksums and compare them without regard to letter case.

```powershell
Get-FileHash .\bl-spacemit-k3-RVA23.tar.zst -Algorithm SHA256
Get-FileHash .\openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst -Algorithm SHA256
```

Once the checksums match, decompress with `zstd.exe` and extract the archive with `tar.exe`.

```powershell
mkdir bl -Force
.\zstd.exe -dk .\bl-spacemit-k3-RVA23.tar.zst
tar.exe -xf .\bl-spacemit-k3-RVA23.tar -C .\bl
.\zstd.exe -dk .\openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img.zst
```

After extraction, check that `bl/` contains all seven files — `bootinfo_spinor.bin`, `FSBL.bin`, `u-boot-env-default.bin`, `esos_rt24.itb`, `fw_dynamic.itb`, `u-boot.itb`, and `partition_4M.json`.

### 2.2 Tools and hardware

- **Host tools** — Install `fastboot` from [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools). Add its directory to `PATH`. You also need [zstd](https://github.com/meta/zstd/releases) to decompress the files, [Rufus](https://rufus.ie/en/) on Windows or `dd` on Linux to write the TF card, and a serial terminal such as MobaXterm on Windows or `tio` on Linux or macOS. If the K3 USB flashing driver is missing on Windows, follow the [Flashing Tool User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=tools/user_guide/flasher_user_guide.md) to install it.
- **Hardware** — Prepare a K3 board, a compatible power supply, a USB Type-C data cable, a TF card of at least 8 GB, a card reader, and a 3.3 V USB-to-TTL serial adapter (115200 baud, 8N1). Keep the board on a separate power supply during flashing because the flashing port supplies no power. For the K3 CoM260 Kit, also prepare a jumper wire or jumper cap to short `FC_REC` to `GND`.

## 3. Enter flashing mode

Follow the steps for your board and its current power state.

### 3.1 K3 Pico-ITX (support in development)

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
  4. Use a USB Type-C data cable to connect the USB Type-C port next to the Ethernet port on the carrier board to the host.

- **If the board is on**

  1. On the 12-pin debug header, short `FC_REC` (pin 10) to `GND` and keep them connected.
  2. Briefly short the reset signal (pin 8, labeled `PMIC_RST_OUTn` in the manual) to `GND`, then release it.
  3. Remove the jumper between `FC_REC` and `GND`.
  4. Use a USB Type-C data cable to connect the USB Type-C port next to the Ethernet port on the carrier board to the host.

Run `fastboot devices` on the host and confirm that only the target board is connected. In BootROM mode you should see `? fastboot`. On Linux, configure udev rules if your account lacks USB access.

## 4. Flash the firmware and prepare the boot card

### 4.1 Flash the boot firmware to onboard SPI NOR

Change to the extracted `bl/` directory. Run one stage at a time in Bash or PowerShell. This procedure overwrites the existing SPI NOR boot firmware. Keep the board powered. After each `fastboot continue`, wait for the device to reappear and check `fastboot devices` before proceeding.

```bash
# 1. Load the FSBL into memory to initialize DDR
fastboot stage FSBL.bin
fastboot continue
sleep 10
fastboot devices
```

```bash
# 2. Load a temporary U-Boot image to enter full fastboot mode
fastboot stage u-boot.itb
fastboot continue
sleep 1
fastboot devices
```

```bash
# 3. Flash the SPI NOR partition table and boot firmware components
fastboot flash mtd partition_4M.json
fastboot flash bootinfo bootinfo_spinor.bin
fastboot flash fsbl FSBL.bin
fastboot flash env u-boot-env-default.bin
fastboot flash esos esos_rt24.itb
fastboot flash opensbi fw_dynamic.itb
fastboot flash uboot u-boot.itb
```

Check the following as you flash the firmware.

- After stage 1, `fastboot devices` shows the board's serial number in place of `?`. After stage 2 loads `u-boot.itb`, the cooling fan normally runs at full speed.
- The SP4 ESOS firmware is `esos_rt24.itb`. Use all firmware components from the same release package.
- Some Platform-Tools versions first print `Fetching super ... FAILED (remote: 'unrecognized command')`. Ignore this probe message only if `Sending` and `Writing` both return `OKAY` and the command succeeds. Stop and inspect the log if a partition write fails.
- When all writes finish, disconnect the USB Type-C data cable from the host and turn off power to the board.

### 4.2 Write the system image to the TF card

- **Windows (Rufus)**

  1. Connect the TF card to the host using a card reader. Open Rufus and select the TF card under **Device**.
  2. Click **SELECT** and choose the extracted `openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img` file.
  3. Click **START** and confirm that Rufus can erase all data on the card. Wait for the progress bar to turn green and display **READY**. This takes about 3–4 minutes.
  4. If Windows prompts you to format the drive after the write completes, click **Cancel**.

- **Linux (`dd`)**

  1. Run `lsblk` to identify the **whole TF card**. In this example, `/dev/sdX` represents the card and `/dev/sdX1` represents a partition. Unmount all mounted partitions on the card.
  2. Replace `/dev/sdX` with the whole-card device path. Double-check the device name before running `dd`, which overwrites the target device.

     ```bash
     sudo dd if=openEuler-24.03-LTS-SP4-RVA23-OLK-generic.img of=/dev/sdX bs=4M status=progress conv=fsync
     sync
     ```

### 4.3 Set the device tree path (critical)

Some CoM260 variants, such as boards with the EEPROM identifier `k3_com260_ifx`, look for `spacemit/k3_com260_ifx.dtb` by default. The `boot` partition in the official SP4 image contains only two K3 device trees, `k3_com260.dtb` and `k3_pico.dtb`. If the kernel cannot find the correct device tree, serial output stops during initialization after the message `of_serial d4017000.uart: error -ENXIO: IRQ index 0 not found`.

Choose one of the following methods. For the K3 Pico-ITX, replace `k3_com260.dtb` with `k3_pico.dtb` in the examples.

- **Option 1. Edit the card on the host after writing the image (recommended)**

  1. Open the first partition on the card, the FAT16 `boot` partition, and edit `extlinux/extlinux.conf`. On Windows, if no drive letter appears, reconnect the card reader and cancel any prompt to format the ext4 partition. On Linux, mount the boot partition manually first.
  2. Replace the `fdtdir` line with an explicit `fdt` path. Keep the kernel version from your original file.

     ```text
     # Before
     fdtdir /dtb-6.6.0-159.4.10.164.oe2403sp4.riscv64/

     # After
     fdt /dtb-6.6.0-159.4.10.164.oe2403sp4.riscv64/spacemit/k3_com260.dtb
     ```

  3. Save the file and safely eject the card. On Windows, preserve LF line endings and UTF-8 encoding without a BOM. The board will boot automatically when you insert the card and power it on.

- **Option 2. Boot through U-Boot and save the setting from the running system**

  1. Insert the TF card, connect the serial adapter, and power on the board as described in Section 5.1. Press any key during the `Hit any key to stop autoboot` countdown to reach the U-Boot `=>` prompt.
  2. Run the commands below to select the device tree temporarily and scan for boot options. When `U-Boot menu` displays `Enter choice:`, type `1` and press Enter, or wait about 5 seconds for automatic boot.

     ```text
     setenv fdtfile spacemit/k3_com260.dtb
     bootflow scan -lb
     ```

  3. Log in with the default credentials in Section 5.2. To make the change permanent, edit `/boot/extlinux/extlinux.conf` as described in Option 1, then run `sync`.

## 5. First boot and verification

### 5.1 Connect the serial console and power on the board

1. With the board powered off, insert the TF card into the onboard slot. On the K3 CoM260 Kit, the slot is on the core module side. See Section 5.12 of the [K3 CoM260 User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md) for its location.
2. Connect the USB-to-TTL adapter to the debug UART. On the K3 CoM260 Kit's 12-pin header, connect adapter `GND` to pin 7, 9, or 11, `RXD` to pin 4 (`UART0_TXD`), and `TXD` to pin 3 (`UART0_RXD`). On the K3 Pico-ITX, use the `UART DEBUG` header. **Leave `VCC` disconnected.**
3. Open a serial terminal on the host and select `115200` baud, 8N1, and no flow control. Power on the board. If you see no output, turn off power, swap the TX and RX connections, and try again.
4. Wait about 45 seconds for the `openeuler-riscv64 login:` prompt. No key presses are required.

### 5.2 Log in and verify the system

The system has no first-boot setup wizard. Sign in with the default credentials below and change the password after logging in.

- Username — `root`
- Password — `openEuler12#$`

On first boot, `oerv-firstboot.service` automatically expands the root partition (`/dev/mmcblk0p2`) to use the remaining space on the TF card. No manual expansion is needed. After logging in, run the following commands to check the OS version, kernel, and disk usage.

```bash
cat /etc/os-release
uname -a
lsblk -e 7,43
df -h / /boot
```

### 5.3 Notes for this release

- **Serial console only** — By default, this image sends output only to `ttyS0`. A DisplayPort monitor remains blank. SSH starts automatically, so you can connect an Ethernet cable and log in remotely. Run `ip addr` on the serial console to find the board's IP address.
- **Restarting the board** — During testing, `reboot` sometimes stalled at `reboot: Restarting system`. For a manual restart while the system still responds, run `poweroff`, wait for shutdown to complete, then disconnect and reconnect power. The `sync` command flushes pending writes but does not shut down the system.
- **Cooling fan** — The minimal device tree in this release leaves the PWM fan control node disabled. The fan normally continues to run at full speed after boot.

## 6. References

- [Official openEuler 24.03 LTS SP4 images for CoM260](https://dl-cdn.openeuler.openatom.cn/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/)
- [openEuler 24.03 LTS SP4 mirror (ISRC)](https://fast-mirror.isrc.ac.cn/openeuler/openEuler-24.03-LTS-SP4/embedded_img/riscv64/spacemit/com260/)
- [openEuler RISC-V K3 bootloader instructions (GitHub)](https://github.com/openEuler-RISCV/bootloader-build/blob/master/spacemit/k3/README.md)
- [Flashing Tool User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=tools/user_guide/flasher_user_guide.md)
- [K3 Pico-ITX User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md)
- [K3 CoM260 User Guide](https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md)
