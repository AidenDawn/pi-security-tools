#!/bin/bash -e

# Remove anything that brings networking or remote access up by default.
# Ethernet drivers themselves are left in the kernel and are allowed to
# bring eth0/end0 up at the link layer, but nothing here will request an
# address for it or run a service on it.
on_chroot << 'EOF'
PACKAGES_TO_REMOVE="
openssh-server
openssh-client
network-manager
wpasupplicant
bluez
bluez-firmware
pi-bluetooth
rpi-connect-lite
avahi-daemon
dhcpcd5
isc-dhcp-client
systemd-timesyncd
fake-hwclock
"

for pkg in ${PACKAGES_TO_REMOVE}; do
    if dpkg -s "${pkg}" >/dev/null 2>&1; then
        apt-get purge -y --auto-remove "${pkg}"
    fi
done

apt-get autoremove -y
apt-get clean

# systemd-networkd ships as part of systemd and can't be removed, but it
# isn't enabled by default on Raspberry Pi OS anyway. Mask it so nothing
# can start it later and bring an interface up automatically.
systemctl mask systemd-networkd.service systemd-networkd.socket \
    systemd-networkd-wait-online.service 2>/dev/null || true
EOF
