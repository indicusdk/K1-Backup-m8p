#!/bin/bash
# Flash Klipper-firmware til BTT Manta M8P V1.0 (STM32G0B1, 8KiB bootloader, 8MHz, USB)
# Brug:  bash ~/printer_data/config/flash-m8p.sh        (prøver over USB-serial)
#        bash ~/printer_data/config/flash-m8p.sh dfu    (når kortet er i DFU: hold BOOT, tryk RESET, slip BOOT)
# Rører ikke printer.cfg. Hjemmer/varmer/bevæger intet.
set -e
SERIAL=/dev/serial/by-id/usb-Klipper_stm32g0b1xx_4C002C000C504B4633373520-if00

cd ~/klipper
echo "== Klipper-version: $(git describe --tags --always)"

cat > .config <<'EOF'
CONFIG_MACH_STM32=y
CONFIG_MACH_STM32G0B1=y
CONFIG_STM32_FLASH_START_2000=y
CONFIG_STM32_CLOCK_REF_8M=y
CONFIG_STM32_USB_PA11_PA12=y
EOF
make olddefconfig >/dev/null
echo "== .config:"
grep -E 'CONFIG_MACH_STM32G0B1|FLASH_START|CLOCK_REF|USB_PA11|USBSERIAL' .config

make clean >/dev/null
make -j4 >/dev/null
ls -l out/klipper.bin

command -v dfu-util >/dev/null || sudo apt-get install -y dfu-util

sudo systemctl stop klipper
trap 'sudo systemctl start klipper' EXIT

if [ "$1" = "dfu" ]; then
  echo "== Leder efter DFU-enhed 0483:df11"
  lsusb | grep -i 0483:df11 || { echo "Ingen DFU-enhed. Hold BOOT, tryk RESET, slip BOOT og kør igen."; exit 1; }
  make flash FLASH_DEVICE=0483:df11 || true
  echo "== Tryk RESET på M8P'en nu (hvis den ikke selv genstarter). Venter 15 sek..."
  sleep 15
else
  echo "== Prøver flash over USB-serial"
  if ! make flash FLASH_DEVICE=$SERIAL; then
    cp out/klipper.bin ~/printer_data/config/firmware.bin
    echo
    echo "!! Serial-flash virkede ikke (kortet har nok ikke Katapult)."
    echo "!! Sæt M8P i DFU: hold BOOT, tryk RESET, slip BOOT. Kør så:"
    echo "!!   bash ~/printer_data/config/flash-m8p.sh dfu"
    echo "!! (Alternativ: firmware.bin ligger i ~/printer_data/config til M8P'ens microSD.)"
    exit 1
  fi
  sleep 5
fi

echo "== Serial-enheder:"
ls /dev/serial/by-id/
echo "== Færdig. Klipper startes igen."
