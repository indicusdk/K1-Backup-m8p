#!/bin/bash
# Opsætter makro-knappen BACKUP_TIL_GITHUB i Mainsail.
# Brug:  bash ~/printer_data/config/setup-backup-knap.sh
set -e
EXTRA=~/klipper/klippy/extras/gcode_shell_command.py
CFG=~/printer_data/config/printer.cfg

echo "== 1/4 Installerer gcode_shell_command (samme fil som KIAUH bruger)"
curl -fsSL -o "$EXTRA" https://raw.githubusercontent.com/dw-0/kiauh/master/kiauh/extensions/gcode_shell_cmd/assets/gcode_shell_command.py
# så Mainsails update manager ikke kalder Klipper "dirty"
grep -qx 'klippy/extras/gcode_shell_command.py' ~/klipper/.git/info/exclude 2>/dev/null || echo 'klippy/extras/gcode_shell_command.py' >> ~/klipper/.git/info/exclude
ls -l "$EXTRA"

echo "== 2/4 Tjekker Klipper-Backup"
[ -x ~/klipper-backup/script.sh ] || chmod +x ~/klipper-backup/script.sh
grep -q 'printer_data/config/\*' ~/klipper-backup/.env && echo "OK: hele config-mappen tages med (også .theme)"

echo "== 3/4 Tilføjer [include backup.cfg] i printer.cfg"
if ! grep -q '^\[include backup.cfg\]' "$CFG"; then
  cp "$CFG" "$CFG.foer-backup-knap"
  sed -i '/^\[include mainsail.cfg\]/a [include backup.cfg]' "$CFG"
  grep -q '^\[include backup.cfg\]' "$CFG" || echo '[include backup.cfg]' >> "$CFG"
fi
grep -n 'include' "$CFG"

echo "== 4/4 Genstarter Klipper"
sudo systemctl restart klipper
sleep 8
tail -n 5 ~/printer_data/logs/klippy.log
echo
echo "Færdig. Knappen hedder BACKUP_TIL_GITHUB under Makroer i Mainsail."
echo "Kør den evt. nu for at teste."
