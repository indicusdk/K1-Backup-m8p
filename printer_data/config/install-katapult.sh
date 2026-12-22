#!/bin/bash
# Installer Katapult-bootloader på BTT Manta M8P V1.0 (STM32G0B1) og flash Klipper igennem den.
# Brug:  bash ~/printer_data/config/install-katapult.sh
# Erstatter BTT's SD-kort-bootloader. Bagefter kan Klipper opdateres over USB uden knapper:
#   python3 ~/katapult/scripts/flashtool.py -d <klipper-serial> -f ~/klipper/out/klipper.bin
# Rører ikke printer.cfg. Hjemmer/varmer/bevæger intet.
set -e
KSERIAL=/dev/serial/by-id/usb-Klipper_stm32g0b1xx_4C002C000C504B4633373520-if00

echo "== 1/6 Henter Katapult"
sudo apt-get install -y -qq git dfu-util python3-serial >/dev/null
[ -d ~/katapult ] || git clone https://github.com/Arksine/katapult.git ~/katapult
cd ~/katapult && git pull -q

echo "== 2/6 Bygger Katapult (STM32G0B1, 8 MHz, 8KiB app-offset, USB PA11/PA12, dobbelt-reset)"
cat > .config <<'EOF'
CONFIG_LOW_LEVEL_OPTIONS=y
CONFIG_MACH_STM32=y
CONFIG_MACH_STM32G0B1=y
CONFIG_STM32_FLASH_START_0000=y
CONFIG_STM32_CLOCK_REF_8M=y
CONFIG_STM32_USB_PA11_PA12=y
CONFIG_STM32_APP_START_2000=y
CONFIG_ENABLE_DOUBLE_RESET=y
EOF
make olddefconfig >/dev/null
grep -E 'G0B1|CLOCK_REF_8M|USB_PA11|APP_START_2000|DOUBLE_RESET|LAUNCH_APP' .config
make clean >/dev/null && make -j4 >/dev/null
ls -l out/katapult.bin

echo "== 3/6 Bygger Klipper (8KiB bootloader) så den er klar"
cd ~/klipper
cat > .config <<'EOF'
CONFIG_MACH_STM32=y
CONFIG_MACH_STM32G0B1=y
CONFIG_STM32_FLASH_START_2000=y
CONFIG_STM32_CLOCK_REF_8M=y
CONFIG_STM32_USB_PA11_PA12=y
EOF
make olddefconfig >/dev/null
make clean >/dev/null && make -j4 >/dev/null
ls -l out/klipper.bin

sudo systemctl stop klipper
trap 'sudo systemctl start klipper' EXIT

echo
echo "== 4/6 Sæt M8P i DFU-mode NU:"
echo "     hold BOOT-knappen inde, tryk RESET, slip BOOT."
read -r -p "     Tryk Enter når det er gjort... "
sleep 2
if ! lsusb | grep -qi 0483:df11; then
  echo "!! Ingen DFU-enhed (0483:df11) fundet. Prøv igen og kør scriptet forfra. Intet er ændret."
  exit 1
fi
lsusb | grep -i 0483:df11

echo "== 5/6 Flasher Katapult til 0x08000000 (sletter hele flash, inkl. Klipper)"
sudo dfu-util -d 0483:df11 -a 0 -D ~/katapult/out/katapult.bin --dfuse-address 0x08000000:mass-erase:force:leave || true
echo "   Venter på at Katapult dukker op..."
KAT=""
for i in $(seq 1 20); do
  KAT=$(ls /dev/serial/by-id/ 2>/dev/null | grep -i katapult | head -1 || true)
  [ -n "$KAT" ] && break
  sleep 1
done
if [ -z "$KAT" ]; then
  echo "!! Katapult dukkede ikke op. Tryk RESET på M8P'en én gang og tryk Enter."
  read -r
  sleep 3
  KAT=$(ls /dev/serial/by-id/ 2>/dev/null | grep -i katapult | head -1 || true)
fi
[ -n "$KAT" ] || { echo "!! Stadig ingen Katapult. Stop her og skriv til Claude (kortet er IKKE ødelagt, DFU virker altid)."; ls /dev/serial/by-id/ 2>/dev/null; exit 1; }
echo "   Fundet: /dev/serial/by-id/$KAT"

echo "== 6/6 Flasher Klipper gennem Katapult"
python3 ~/katapult/scripts/flashtool.py -d /dev/serial/by-id/$KAT -f ~/klipper/out/klipper.bin
sleep 5

echo
echo "== Serial-enheder nu:"
ls /dev/serial/by-id/
if [ -e "$KSERIAL" ]; then
  echo "OK: Klipper er tilbage på samme serial - printer.cfg skal ikke ændres."
else
  echo "BEMÆRK: Serial-navnet er ændret. Skriv det nye navn til Claude, så opdaterer jeg printer.cfg."
fi
echo "Fremover: bash ~/printer_data/config/flash-m8p.sh virker nu uden knapper."
