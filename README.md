# pi-security-tools

A Raspberry Pi OS Lite (64-bit, Debian trixie) image for offline PKI and
YubiKey work over a serial console, built with [pi-gen](https://github.com/RPi-Distro/pi-gen)
plus one extra stage (`stage-security`) on top of the stock Lite image.

Runs unmodified on both the **Raspberry Pi 3B+** and the **Raspberry Pi 4**.

## What the extra stage does

- Installs `cryptsetup`, `yubikey-manager`, `pcscd`, `scdaemon`, `gnupg`,
  `i2c-tools`, `util-linux-extra`.
- Removes SSH, NetworkManager, wpasupplicant, Bluetooth, Raspberry Pi
  Connect, Avahi and time-sync packages, and masks `systemd-networkd` so
  nothing can bring an interface up automatically.
  **Ethernet itself is left enabled** — the interface exists, but nothing
  requests an address for it or runs a service on it.
- Disables the onboard Wi-Fi and Bluetooth radios (`dtoverlay=disable-bt`,
  `dtoverlay=disable-wifi`, plus a modprobe blacklist).
- Forces the serial console onto the full PL011 UART (`ttyAMA0` at
  115200 8N1) instead of the mini-UART/HDMI, and enables bootloader and
  kernel debug output on that port (`uart_2ndstage=1`, `ignore_loglevel`).
- Leaves four RTC device-tree overlays commented out in `config.txt` for
  you to pick from (see below).
- Points `scdaemon` at `disable-ccid` so GnuPG goes through `pcscd`
  rather than fighting `ykman` for the YubiKey's USB interface directly.

Default login is `pi` / `raspberry` (the standard Raspberry Pi OS
default, kept deliberately to avoid confusion). `sudo` still asks for
that password. This device has no network access by design, so the main
protection against someone misusing that account is physical security —
change it if that assumption doesn't hold for where the device lives.

## Building

Builds run in CI only (`.github/workflows/build.yml`), on GitHub's free
`ubuntu-24.04-arm` runner so pi-gen runs natively with no QEMU emulation.
Push to `main`, or run the workflow manually from the Actions tab.

Each run uploads two artifacts:

- `pi-security-tools-image` — the compressed `.img.xz`.
- `pi-security-tools-packages` — every package and version actually
  installed in that image, for a record of what shipped.

There is no supported local build path for this project; build on a
machine with Docker/QEMU arm64 support if you need one, but it isn't
tested here.

## Flashing

Use [Raspberry Pi Imager](https://www.raspberrypi.com/software/) with
"Use custom" pointed at the downloaded `.img.xz`, or:

```sh
xz -dc pi-security-tools-*.img.xz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

Do **not** use Imager's OS customisation screen (the gear icon) — it
would re-add a network/SSH configuration this image deliberately
doesn't have.

## First boot

1. Connect a USB-serial adapter to GPIO14/15 (pins 8/10, with a common
   ground), 115200 8N1.
2. Power on. You should see bootloader output, then kernel messages,
   then a login prompt.
3. Log in as `pi` / `raspberry`.

## Setting up the RTC (no network means no NTP)

1. Identify the chip on your RTC module, or run `i2cdetect -y 1` once
   the device is wired up — address `0x68` means DS3231, PCF8523 or
   DS1307; address `0x51` means PCF85063.
2. Edit `config.txt` on the boot partition (mount the SD card on another
   computer, or edit it live under `/boot/firmware/config.txt`) and
   uncomment the one `dtoverlay=i2c-rtc,...` line matching your chip.
   Leave the other three commented out.
3. Reboot.
4. Set the clock once, in UTC:
   ```sh
   sudo date -u -s "YYYY-MM-DD HH:MM:SS"
   sudo hwclock -w -u
   ```
5. From then on the kernel reads the time from the RTC automatically at
   every boot. The time is never written back to the RTC automatically,
   so a wrong system time can't silently overwrite a good RTC.

## Hardware checklist

Run through this on real hardware after flashing, on both boards if you
have both:

1. Serial shows bootloader output, then kernel messages, then the login
   prompt at 115200 8N1. Log in as `pi` / `raspberry`.
2. `ip addr` shows the Ethernet interface present but `DOWN` with no IP
   address, and no Wi-Fi interface at all.
3. `ykman info` and `gpg --card-status` both see a connected YubiKey.
4. `sudo cryptsetup luksOpen /dev/sdX1 test` works against a LUKS USB
   drive.
5. After enabling the matching RTC overlay and setting the time once,
   the clock survives a power cycle.
