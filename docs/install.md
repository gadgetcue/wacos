# Installing WacOS

WacOS is experimental. Trying it from a USB stick does not touch your drives. Installing it to a disk can erase data.

## What you need

- A 64-bit Intel or AMD PC. 8 GB of RAM or more is a sensible choice.
- A USB stick of 8 GB or more. It will be erased.
- About 8 GB of free space to download and join the files.

## 1. Download

From the [Releases page](https://github.com/gadgetcue/wacos/releases), download every file of the newest release into one folder:

- `wacos-0.7-amd64.iso.part1` and `wacos-0.7-amd64.iso.part2`
- `join-windows.bat` (Windows) or `join.sh` (Linux and macOS)

GitHub limits the size of one file, so the image comes in two parts.

## 2. Join and check

- Windows: double-click `join-windows.bat`.
- Linux or macOS: run `sh join.sh` in that folder.

The script makes `wacos-0.7-amd64.iso` and prints its SHA-256 number next to the expected one. They must be the same. If they differ, download the parts again.

## 3. Write the USB stick

Use [Rufus](https://rufus.ie) or [balenaEtcher](https://etcher.balena.io). Pick the ISO and your stick. If Rufus asks, choose **Write in DD Image mode**.

## 4. Prepare the PC

- On a Windows PC, **save your BitLocker recovery key first** (https://account.microsoft.com/devices/recoverykey). Changing Secure Boot can make Windows ask for it.
- In the BIOS setup (often F2 or Del at power on), turn **Secure Boot off**. WacOS has no Microsoft-signed boot loader.

## 5. Start it

1. Open the boot menu (often F12, F9 or Esc) and pick the stick.
2. Choose **WacOS 0.7 (try or install)**. If the screen stays black, restart and choose **safe graphics**.
3. The first start can take a few minutes. If it asks for a password, the user is `wacos` and the password is `wacos`.

To stop trying it, shut down, remove the stick and turn Secure Boot back on.

## 6. Install to a disk (optional, risky)

The installer has only been tested in a virtual machine, on an empty disk. Dual boot and disk encryption have not been tested. Back up everything first, and prefer a spare disk or a virtual machine.

Open **Install WacOS**, choose the disk carefully, and create your own account.

## Virtual machine

In VirtualBox or similar, attach the ISO as the optical drive. Give it at least 4 CPUs, 6 GB of RAM and 3D acceleration.

## Support the project

Made by GadgetCue. Follow to show your support: [YouTube](https://www.youtube.com/@gadgetcue) and [Instagram](https://www.instagram.com/gadgetcue).
