#!/bin/bash
# Boot the test image in QEMU (software emulation) with a control socket for screenshots.
B=/home/user/build
exec "$(dirname "$0")/qemu.sh" -accel tcg,thread=${TCG:-multi} -cpu ${CPU:-max} -smp 4 -m ${MEM:-4096} \
	-kernel $B/vmlinuz -initrd $B/initrd.img \
	-append "root=/dev/vda rw quiet console=ttyS0 systemd.show_status=0 ${APPEND:-}" \
	-drive file=${IMG:-$B/wacos-test.img},format=raw,if=virtio,cache=unsafe \
	-device virtio-vga,xres=${XRES:-1440},yres=${YRES:-900} -display none \
	-device virtio-keyboard-pci -device virtio-tablet-pci \
	-netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 -device virtio-net-pci,netdev=n0 \
	-virtfs local,path=/home/user/wacos,mount_tag=wacos,security_model=none,readonly=on \
	-qmp unix:$B/qmp.sock,server,nowait -chardev socket,id=ser,path=$B/serial.sock,server=on,wait=off,logfile=$B/serial.log -serial chardev:ser
