#!/bin/bash -e

BOOT_DIR="${ROOTFS_DIR}/boot/firmware"
CMDLINE="${BOOT_DIR}/cmdline.txt"

cat >> "${BOOT_DIR}/config.txt" << 'EOF'

# --- pi-security-tools --------------------------------------------------
# Full bootloader + kernel output on the serial console, and the onboard
# Wi-Fi/Bluetooth radios switched off. Ethernet is left alone.
enable_uart=1
uart_2ndstage=1
dtoverlay=disable-bt
dtoverlay=disable-wifi
dtparam=i2c_arm=on

# Uncomment the ONE line below matching your RTC module, then reboot.
# DS3231, PCF8523 and DS1307 all answer on the same I2C address (0x68),
# so enabling the wrong one can silently read back a bogus time instead
# of failing outright. None is enabled by default for that reason.
#dtoverlay=i2c-rtc,ds3231
#dtoverlay=i2c-rtc,pcf8523
#dtoverlay=i2c-rtc,ds1307
#dtoverlay=i2c-rtc,pcf85063a
EOF

# Rebuild cmdline.txt from scratch rather than patching pi-gen's default:
# strip every existing console= token (there are usually two: serial0 and
# tty1), then set our own single serial console plus ignore_loglevel so
# early boot messages aren't suppressed by the default kernel loglevel.
# cmdline.txt must stay on a single line.
sed -i -E 's/console=[^ ]*//g; s/  +/ /g; s/^ //; s/ $//' "${CMDLINE}"
sed -i 's/^/console=ttyAMA0,115200 ignore_loglevel /' "${CMDLINE}"
