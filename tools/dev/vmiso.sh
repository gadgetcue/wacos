#!/bin/bash
# Boot the built ISO in QEMU as a live system, with an empty disk to install onto.
# Test-only extras are passed on the kernel command line here, not stored on the ISO:
# a root shell on the serial port so the build can run checks inside the live system.
B=/home/user/build
ISO=${ISO:-$(ls -t $B/out/*.iso | head -1)}
DISK=${DISK:-$B/install-test.qcow2}
[ -f "$DISK" ] || qemu-img create -q -f qcow2 "$DISK" 24G
exec "$(dirname "$0")/qemu.sh" -accel tcg,thread=${TCG:-multi} -cpu ${CPU:-max} -smp 4 -m ${MEM:-6144} \
	-kernel $B/iso/casper/vmlinuz -initrd $B/iso/casper/initrd \
	-append "boot=casper quiet console=ttyS0 systemd.show_status=0 systemd.debug_shell=ttyS0 ${APPEND:-}" \
	-drive file=$ISO,media=cdrom,readonly=on \
	-drive file=$DISK,format=qcow2,if=virtio,cache=unsafe \
	-device virtio-vga,xres=${XRES:-1440},yres=${YRES:-900} -display none \
	-device virtio-keyboard-pci -device virtio-tablet-pci \
	-netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
	-virtfs local,path=/home/user/wacos,mount_tag=wacos,security_model=none,readonly=on \
	-qmp unix:$B/qmp.sock,server,nowait -chardev socket,id=ser,path=$B/serial.sock,server=on,wait=off,logfile=$B/serial.log -serial chardev:ser
