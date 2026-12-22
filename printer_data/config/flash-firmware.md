# Flash M8P V1.0 firmware

Mål: M8P (nu v0.11.0) skal matche Klipper på CM4 (v0.14.0). Svar på dansk. Rør ikke printer.cfg. Hjem, varm og bevæg intet.

1. Kør `bash ~/printer_data/config/flash-m8p.sh` og vis output.
   (Bygger firmware: STM32G0B1, 8KiB bootloader, 8 MHz crystal, USB PA11/PA12, og prøver flash over USB-serial.)
2. Fejler serial-flash: bed Morten sætte M8P i DFU (hold BOOT, tryk RESET, slip BOOT), og kør så
   `bash ~/printer_data/config/flash-m8p.sh dfu`. Bed ham trykke RESET bagefter hvis kortet ikke dukker op.
3. Til sidst: vis `ls /dev/serial/by-id/` og MCU-versionen fra ~/printer_data/logs/klippy.log (skal være v0.14.0).
   Hvis serial-id'et er ændret, så sig det (printer.cfg skal så opdateres).
