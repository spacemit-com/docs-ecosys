sidebar_position: 1

# 1. Ubuntu Flashing and Boot Guide

## Revision history

| Version | Date       | Description |
|---------|------------|-------------|
| 001     | 2026-05-19 | Initial version |
| 002     | 2026-12-02 | Added the support status of Ubuntu on K3, image download and build instructions, flashing and installation steps, and the future direction of firmware and OS maintenance |

## 1. Overview

Ubuntu support on K3 falls into two phases:

| Ubuntu version | Support | Image source | Description |
|----------------|---------|--------------|-------------|
| 26.04 LTS | Maintained by SpacemiT | [K3-Ubuntu-Images](https://github.com/spacemit-com/K3-Ubuntu-Images) | Canonical does not support this version yet. The images use the vendor kernel that SpacemiT maintains, not the upstream Ubuntu kernel, and SpacemiT provides the images, the build instructions and the support for them. |
| 26.10 and later | Supported by Canonical | Released by Ubuntu | Starting with Ubuntu 26.10, K3 is on the list of boards that Ubuntu officially supports. Follow the Ubuntu documentation for installation. |

There are two points worth stating explicitly:

- The Ubuntu documentation says that Ubuntu 26.04 LTS might get official support at a later point in time. Until then, SpacemiT provides and maintains the 26.04 images.
- The all-in-one images that SpacemiT provides use a vendor kernel, so Canonical does not support these images.

## 2. Ubuntu 26.04 LTS (provided by SpacemiT)

### 2.1 Download the images

Prebuilt images are published on the [K3-Ubuntu-Images releases](https://github.com/spacemit-com/K3-Ubuntu-Images/releases) page in two formats:

| File | Purpose |
|------|---------|
| `ubuntu-26.04-preinstalled-desktop-riscv64.img.zst` | Flashing with fastboot |
| `ubuntu-26.04-preinstalled-desktop-riscv64.tar.gz` | Flashing with Titantools |

The image contains a firmware partition, an EFI system partition, a CIDATA partition used by cloud-init, and an ext4 root filesystem marked writable. The Ubuntu desktop and the Chromium browser are preinstalled.

### 2.2 Build the image yourself

Building the image requires an Ubuntu 26.04 host:

```bash
sudo apt-get update
sudo apt-get install git snapd qemu-user-static ubuntu-dev-tools \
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

`make image-debug` cleans the work directory first and then runs a debug build.

### 2.3 Flash the image

#### Option 1: Titantools (graphical tool for Windows and Linux)

1. Install Titantools.
2. Hold the FDL/Download button on the board, power the board on to enter flash mode, then connect the board to the host with a USB cable.
3. Open **Dev Tools → USB Download**.
4. Click **Scan Device** and select the board that is detected.
5. Select the `.tar.gz` archive, or select the directory you extracted it into.
6. Click **Start Flashing**.

#### Option 2: fastboot (requires an Ubuntu 22.04 or later host)

```bash
sudo apt-get install git ubuntu-dev-tools fastboot
git clone https://github.com/spacemit-com/K3-Ubuntu-Images.git gadget
cd gadget

make IMG=/path/to/ubuntu-26.04-preinstalled-desktop-riscv64.img.zst all
```

The `u-boot.itb` used during flashing is only loaded into RAM and runs as a temporary fastboot server. It is not written to the board's storage.

### 2.4 First boot

The default user name is `ubuntu` and the default password is also `ubuntu`. You must change the password after the first login. For known issues and any post-flashing steps that depend on the version, see the release notes of the repository.

## 3. Ubuntu 26.10 and later (supported by Canonical)

Starting with Ubuntu 26.10, Ubuntu officially supports SpacemiT K3. Follow the official Ubuntu documentation for the complete installation steps:

<https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>

The main steps are as follows.

### 3.1 Download the official image

The riscv64 images for Ubuntu 26.10 are published in the cdimage release directory:

<https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>

The files relevant to K3 are:

| File | Description |
|------|-------------|
| `ubuntu-26.10-desktop-riscv64.iso` | Desktop installer image |
| `ubuntu-26.10-live-server-riscv64.iso` | Server installer image |
| `SHA256SUMS`, `SHA256SUMS.gpg` | Checksum file and its signature |

Verify the image before writing it to the USB drive:

```bash
sha256sum -c SHA256SUMS --ignore-missing
```

The Ubuntu documentation for K3 only says to download a preview image and install it from a USB drive; it does not give a download link. The directory above is the official release directory for Ubuntu 26.10, and it holds the riscv64 desktop and server installer images.

### 3.2 Put the board into flash mode

| Board | Steps |
|-------|-------|
| K3 Pico-ITX | Power off the board. Hold the FDL Flashing button, connect USB-C power to the first USB-C connector, then release the button. Connect a USB-C cable from the host to the second USB-C connector. |
| K3 CoM260 | Power off the board. Short FORCE_RECOVERY/FC_REC to GND on the 12-pin debug header, power the board through the 12V DC jack, then release the short. Connect a USB-C cable from the host to the USB-C port on the carrier board. This port does not power the board. |

### 3.3 Flash the K3 firmware from the host

Keep the board in flash mode and connected to the host, then run this command in a terminal on the host:

```bash
curl https://raw.githubusercontent.com/canonical/spacemit-k3-flash-firmware/refs/heads/main/flash-k3-firmware.sh | bash
```

The script downloads the firmware packages from the Ubuntu repositories, extracts their payloads, and calls SpacemiT's flashing tools to write them to the board. The Ubuntu documentation currently marks this host-side firmware flashing script as experimental.

### 3.4 Remove the leftover cloud-init partition (only if needed)

If the board previously ran an all-in-one image from SpacemiT, log in first (`ubuntu` / `ubuntu`), then run `sudo fdisk /dev/sda`, find the 64 MB cloud-init partition and delete it, and write the partition table back. Skip this step if you have not installed such an image.

### 3.5 Boot from a USB drive and install Ubuntu

1. Write the image downloaded in section 3.1 to a USB drive.
2. Connect a display, a keyboard and a mouse, or a serial console.
3. Reboot the board, press **F2** to enter the Boot Manager, and select the USB drive.
4. Follow the installer and install the system to the onboard UFS or NVMe. UFS usually shows up as `sda`.
5. Reboot after the installation finishes and boot into the new system.

The serial console runs at 115200 baud. On the Pico-ITX the serial port is on the "UART DEBUG" header, and on the CoM260 it is on the 12-pin debug header. A desktop installation usually takes 3 to 5 minutes to reach the graphical interface.

### 3.6 Update the firmware after installation

K3 does not support fwupd yet, so firmware is updated through the `spacemit-firmware` package:

```bash
sudo add-apt-repository ppa:ubuntu-risc-v-team/k3
sudo apt update
sudo apt install spacemit-firmware
```

The installation script of this package reflashes and verifies the firmware directly on the board.

## 4. Future direction

SpacemiT plans to unify how firmware and systems are updated:

- **One firmware package**: SpacemiT will provide a single firmware package for K3 that every operating system uses. SpacemiT will release the firmware itself, instead of shipping it with each operating system's image.
- **fwupd**: Firmware updates will go through fwupd. Users will run `fwupdmgr update` inside the system instead of running `add-apt-repository` and installing the `spacemit-firmware` script package by hand.
- **Each vendor maintains its own system**: the OS becomes the responsibility of the corresponding vendor. For example, Canonical maintains Ubuntu and the openKylin community maintains openKylin. SpacemiT keeps the firmware and the hardware enablement, and stops maintaining per-system images.

These are plans, not released processes. For release dates and versions, refer to SpacemiT's official announcements. The steps above apply to the images that are available today.

## 5. References

- SpacemiT K3 Ubuntu image repository: <https://github.com/spacemit-com/K3-Ubuntu-Images>
- Official Ubuntu 26.10 riscv64 image directory: <https://cdimage.ubuntu.com/ubuntu/releases/stonking/release/>
- Ubuntu documentation for K3: <https://ubuntu.com/hardware/docs/boards/how-to/ubuntu_supported/spacemit-k3/>
- K3 Pico-ITX user guide: <https://www.spacemit.com/community/document/info?lang=en&nodepath=hardware/eco/k3_pico/pico_user_guide.md>
- K3 CoM260 user guide: <https://www.spacemit.com/community/document/info?lang=en&nodepath=hardware/eco/k3_com260/com260_user_guide.md>
