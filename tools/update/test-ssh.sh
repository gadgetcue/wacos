#!/bin/bash
# TEST MACHINES ONLY (never part of the image): adds remote sign-in by key so a test runner can send commands.
# usage: sudo bash test-ssh.sh "<public key line>" [user]
set -e
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
KEY="$1"; U="${2:-${SUDO_USER:-wacos}}"
[ -n "$KEY" ] || { echo "give the public key line"; exit 1; }
apt-get update -qq || true
apt-get install -y --no-install-recommends openssh-server
mkdir -p /etc/ssh/sshd_config.d
printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' > /etc/ssh/sshd_config.d/90-wacos-test.conf
H=$(getent passwd "$U" | cut -d: -f6); install -d -m700 -o "$U" -g "$U" "$H/.ssh"
grep -qxF "$KEY" "$H/.ssh/authorized_keys" 2>/dev/null || echo "$KEY" >> "$H/.ssh/authorized_keys"
chown "$U:$U" "$H/.ssh/authorized_keys"; chmod 600 "$H/.ssh/authorized_keys"
# the test runner needs root without typing a password; this file marks the machine as a test machine
echo "$U ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/91-wacos-test; chmod 440 /etc/sudoers.d/91-wacos-test
systemctl enable --now ssh
echo "ssh ready for $U (key only)"
