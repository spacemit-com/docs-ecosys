sidebar_position: 1

# Ubuntu Flashing and Boot Guide

## Revision history

| Version | Date       | Description |
|---------|------------|-------------|
| 001     | 2026-05-19 | Initial version |
| 002     | 2026-12-02 | Added the support status of Ubuntu on K3, image download and build instructions, flashing and installation steps, and the future direction of firmware and OS maintenance |
| 003 | 2026-12-31 | Updated board links, distinguished the two installation paths, and added partition checks. |

## 1. Overview

Choose one installation path for your K3 board. Follow Section 2 for Ubuntu 26.04 LTS or Section 3 for Ubuntu 26.10. Back up the target storage before flashing.

| Ubuntu version | Support | Image source | Description |
|----------------|---------|--------------|-------------|
| 26.04 LTS | Maintained by SpacemiT | [K3-Ubuntu-Images](https://github.com/spacemit-com/K3-Ubuntu-Images) | This preinstalled image uses a SpacemiT vendor kernel. Report image issues to SpacemiT. |
| 26.10 | Supported by Canonical | Ubuntu releases | Official K3 support starts with this release. Update the EDK2 firmware, then install from a USB drive. |

## 2. Ubuntu 26.04 LTS (provided by SpacemiT)

### 2.1 Download the images

Prebuilt images are published on the [K3-Ubuntu-Images releases](https://github.com/spacemit-com/K3-Ubuntu-Images/releases) page in two formats:

| File | Purpose |
|------|---------|
| `ubuntu-26.04-preinstalled-desktop-riscv64.img.zst` | Flashing with fastboot |
| `ubuntu-26.04-preinstalled-desktop-riscv64.tar.gz` | Flashing with TitanTools |

The image contains a firmware partition, an EFI system partition, a CIDATA partition used by cloud-init, and an ext4 root filesystem marked writable. The Ubuntu desktop and the Chromium browser are preinstalled.

### 2.2 Build the image yourself

Use an Ubuntu 26.04 host to build the image. If you downloaded a prebuilt image, skip to Section 2.3.

Both `make image` and `make image-debug` clear `workdir/`. Move any images you want to keep out of this directory before rebuilding.

```bash
sudo apt-get update
sudo apt-get install git make zstd snapd qemu-user-static ubuntu-dev-tools \
                     python3-yaml fastboot
sudo snap install --classic ubuntu-image

git clone https://github.com/spacemit-com/K3-Ubuntu-Images.git gadget
cd gadget
make image
```

The build uses `ubuntu-image` together with the `image-definition.yaml` file in the repository. The firmware packages come from SpacemiT's K3 PPA. When the build finishes, the image is in:

```text
workdir/ubuntu-26.04-preinstalled-desktop-riscv64.img
```

### 2.3 Flash the image

Enter flashing mode using the instructions for your board in Section 3.2, then use TitanTools for a `.tar.gz` package or fastboot for a `.img.zst` or `.img` file. The 26.04 preinstalled image does not require the firmware procedure in Section 3.3.

#### Option 1: TitanTools (graphical tool for Windows and Linux)

1. Install TitanTools as described in the [Flashing Tool User Manual](https://www.spacemit.com/community/document/info?lang=en&nodepath=tools/user_guide/flasher_user_guide.md).
2. Check that the board is in flashing mode and connected to the host with a USB data cable.
3. Open **Development Tools → USB Download**.
4. Click **Scan Device** and select the target board.
5. Select the `.tar.gz` archive, or select the directory you extracted it into.
6. Click **Start Flashing** and wait for the operation to finish.

#### Option 2: fastboot (requires an Ubuntu 22.04 or later host)

For the prebuilt image from Section 2.1, replace `/path/to/` with the actual directory. If you built the image in Section 2.2, skip this block and use the local build command below.

```bash
sudo apt-get update
sudo apt-get install git make ubuntu-dev-tools fastboot python3-yaml zstd
git clone https://github.com/spacemit-com/K3-Ubuntu-Images.git gadget
cd gadget

make IMG=/path/to/ubuntu-26.04-preinstalled-desktop-riscv64.img.zst all
```

For an image built in Section 2.2, run the following command from the existing `gadget/` directory.

```bash
make IMG=workdir/ubuntu-26.04-preinstalled-desktop-riscv64.img all
```

The `u-boot.itb` used during flashing is only loaded into RAM and runs as a temporary fastboot server. It is not written to the board's storage.

### 2.4 First boot

The default user name is `ubuntu` and the default password is also `ubuntu`. You must change the password after the first login. For known issues and any post-flashing steps that depend on the version, see the release notes of the repository.

## 3. Ubuntu 26.10 (supported by Canonical)

Starting with Ubuntu 26.10, Ubuntu officially supports SpacemiT K3. Follow the official Ubuntu documentation for the complete installation steps:

<https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>

### 3.1 Download the official image

The riscv64 images for Ubuntu 26.10 are published in the cdimage release directory:

<https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>

The files relevant to K3 are:

| File | Description |
|------|-------------|
| `ubuntu-26.10-desktop-riscv64.iso` | Desktop installer image |
| `ubuntu-26.10-live-server-riscv64.iso` | Server installer image |
| `SHA256SUMS`, `SHA256SUMS.gpg` | Checksum file and its signature |

Place the selected ISO and `SHA256SUMS` in the same directory and run the following command there.

```bash
sha256sum -c SHA256SUMS --ignore-missing
```

Check that the selected ISO is listed as `OK`. This command compares file checksums only. It does not verify the `SHA256SUMS.gpg` signature.

### 3.2 Put the board into flash mode

| Board | Steps |
|-------|-------|
| K3 Pico-ITX | Power off the board. Hold the FDL Flashing button, connect USB-C power to the first USB-C connector, then release the button. Connect a USB-C cable from the host to the second USB-C connector. |
| K3 CoM260 Kit | Power off the board and check the orientation of the 12-pin debug header in the carrier board manual. Short `FC_REC` to `GND`, connect the specified DC supply, then remove the short. Connect the carrier board to the host with a USB-C data cable. Keep the DC supply connected. |

### 3.3 Flash the K3 firmware from the host

Canonical marks this script as **experimental**. With the board in flashing mode, download and review the script on the Ubuntu host.

```bash
curl -fL https://raw.githubusercontent.com/canonical/spacemit-k3-flash-firmware/refs/heads/main/flash-k3-firmware.sh -o flash-k3-firmware.sh
less flash-k3-firmware.sh
```

After checking the target board and the script, run the following command. The script checks dependencies, downloads firmware from the Ubuntu RISC-V team’s K3 PPA, and uses SpacemiT tools to write SPI NOR. Keep the board powered throughout the operation.

```bash
bash flash-k3-firmware.sh
```

### 3.4 Remove the leftover cloud-init partition (only if needed)

Skip to Section 3.5 unless the onboard UFS still contains the `CIDATA` partition from a SpacemiT preinstalled image. This partition can interfere with the Ubuntu installer.

1. Boot the existing system, sign in with your current account, and back up important data.
2. Run `lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,PARTLABEL,MOUNTPOINTS` to check the UFS device, labels, and mount points. Canonical's example shows a 64 MiB partition at `/dev/sda2`. Size and partition number alone cannot identify it.
3. Once you have identified the unmounted, stale `CIDATA` partition, follow Canonical's guide linked in Section 3. Use `sudo fdisk /dev/sda` only if the UFS disk is `/dev/sda`. Inspect the table with `p`, then use `d` and select the confirmed partition. Check again with `p`. Write with `w` only if the intended partition is the sole removal. If unsure, quit with `q` without saving.

### 3.5 Boot from a USB drive and install Ubuntu

1. Write the verified ISO to a USB drive as a disk image. This erases the USB drive.
2. For Desktop, connect a display, keyboard, and mouse. For Server, use a display and keyboard or a serial console.
3. Reboot the board, press **F2** to enter the Boot Manager, and select the USB drive.
4. Follow the installer and install the system to the onboard UFS or NVMe. UFS usually shows up as `sda`.
5. Reboot after the installation finishes and boot into the new system.

The serial console runs at 115200 baud. On the Pico-ITX the serial port is on the "UART DEBUG" header, and on the CoM260 it is on the 12-pin debug header. Check the header orientation and signal names in the board manual before wiring. The Desktop installer may take 3 to 5 minutes to display its graphical interface.

### 3.6 Update the firmware after installation

On the board running Ubuntu 26.10, follow Canonical’s K3 instructions to update firmware with `spacemit-firmware`. The guide does not currently provide a `fwupd` procedure.

```bash
sudo add-apt-repository ppa:ubuntu-risc-v-team/k3
sudo apt update
sudo apt install spacemit-firmware
```

The installation script of this package reflashes and verifies the firmware directly on the board.

## 4. References

- SpacemiT K3 Ubuntu image repository: <https://github.com/spacemit-com/K3-Ubuntu-Images>
- Official Ubuntu 26.10 riscv64 image directory: <https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>
- Ubuntu documentation for K3: <https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>
- K3 Pico-ITX user guide: <https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_pico/pico_user_guide.md>
- K3 CoM260 user guide: <https://www.spacemit.com/community/document/info?lang=en&nodepath=ecohardware/k3_series/k3_com260/com260_user_guide.md>
