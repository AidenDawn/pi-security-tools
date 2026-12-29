#!/bin/bash -e

install -m 644 files/blacklist-wireless.conf \
    "${ROOTFS_DIR}/etc/modprobe.d/blacklist-wireless.conf"

install -d -m 700 "${ROOTFS_DIR}/home/pi/.gnupg"
install -m 600 files/scdaemon.conf \
    "${ROOTFS_DIR}/home/pi/.gnupg/scdaemon.conf"

on_chroot << 'EOF'
chown -R pi:pi /home/pi/.gnupg
systemctl enable pcscd.service pcscd.socket
EOF
