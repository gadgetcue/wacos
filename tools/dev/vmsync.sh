#!/bin/bash
# Bring a running test VM up to date with the repo without rebuilding the image:
# mounts the repo share, copies the overlay files in and points the shell at the live copy.
cd "$(dirname "$0")/../.."
python3 tools/dev/vmrun.py 'mountpoint -q /mnt/wacos || { modprobe 9p 9pnet_virtio; mkdir -p /mnt/wacos; mount -t 9p -o trans=virtio,version=9p2000.L,ro wacos /mnt/wacos; }; cp -a /mnt/wacos/rootfs-overlay/. /; chmod 440 /etc/sudoers.d/90-wacos-live; [ -L /usr/share/wacos/shell ] || { rm -rf /usr/share/wacos/shell; ln -s /mnt/wacos/shell /usr/share/wacos/shell; }; echo synced' 60
