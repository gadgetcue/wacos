#!/bin/bash
# Boot the disk that the installer wrote, the way a real computer would (through its own boot loader).
B=/home/user/build
exec "$(dirname "$0")/qemu.sh" -accel tcg,thread=${TCG:-multi} -cpu ${CPU:-max} -smp 4 -m ${MEM:-4096} \
	-drive file=${DISK:-$B/install-test.qcow2},format=qcow2,if=virtio,cache=unsafe \
	-device virtio-vga,xres=${XRES:-1440},yres=${YRES:-900} -display none \
	-device virtio-keyboard-pci -device virtio-tablet-pci \
	-netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
	-qmp unix:$B/qmp.sock,server,nowait -chardev socket,id=ser,path=$B/serial.sock,server=on,wait=off,logfile=$B/serial.log -serial chardev:ser
