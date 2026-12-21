#!/bin/bash
# Installer tilføjelsesprogrammer på CM4'en (K1 -> M8P-ombygning)
# Brug:  bash ~/printer_data/config/install-addons.sh
# Spørger j/n før hvert program. Kan køres igen; allerede installerede springes over.
# Rører ikke printer.cfg.

cd ~
MOON=~/printer_data/config/moonraker.conf

ask() { read -r -p "$1 [j/n] " a; [[ "$a" =~ ^[jJyY] ]]; }
hdr() { echo; echo "================================================================"; echo "== $1"; echo "================================================================"; }

sudo apt-get update -qq
sudo apt-get install -y -qq git unzip curl >/dev/null

# ---------------------------------------------------------------- Mobileraker
hdr "1/5 Mobileraker Companion (push-beskeder til Mobileraker-appen)"
if [ -d ~/mobileraker_companion ]; then echo "Allerede installeret - springer over."
elif ask "Installer Mobileraker Companion?"; then
  git clone https://github.com/Clon1998/mobileraker_companion.git ~/mobileraker_companion
  ~/mobileraker_companion/scripts/install.sh
fi

# ---------------------------------------------------------------- OctoEverywhere
hdr "2/5 OctoEverywhere (fjernadgang + AI-fejlfinding)"
echo "BEMÆRK: Til sidst viser den et link/QR-kode. Åbn det og log ind på din OctoEverywhere-konto"
echo "for at koble printeren på (din gamle K1-forbindelse kan du slette bagefter på octoeverywhere.com)."
if [ -d ~/octoeverywhere ]; then echo "Allerede installeret - springer over."
elif ask "Installer OctoEverywhere?"; then
  git clone https://github.com/QuinnDamerell/OctoPrint-OctoEverywhere.git ~/octoeverywhere
  ~/octoeverywhere/install.sh
fi

# ---------------------------------------------------------------- Spoolman
hdr "3/5 Spoolman (styr på filamentruller, port 7912)"
if [ -d ~/Spoolman ]; then echo "Allerede installeret - springer over."
elif ask "Installer Spoolman?"; then
  mkdir -p ~/Spoolman && cd ~/Spoolman
  curl -fL -o spoolman.zip https://github.com/Donkie/Spoolman/releases/latest/download/spoolman.zip
  unzip -q spoolman.zip && rm spoolman.zip
  cp -n .env.example .env 2>/dev/null
  bash ./scripts/install.sh
  cd ~
  if ! grep -q '^\[spoolman\]' "$MOON"; then
    printf '\n[spoolman]\nserver: http://127.0.0.1:7912\nsync_rate: 5\n' >> "$MOON"
    echo "Tilføjede [spoolman] til moonraker.conf"
  fi
fi

# ---------------------------------------------------------------- Shake&Tune
hdr "4/5 Klippain Shake&Tune (input shaper / rem-analyse, bruger ADXL)"
echo "BEMÆRK: [shaketune] tilføjes først i printer.cfg, når motorer og ADXL er sat op."
if [ -d ~/klippain_shaketune ]; then echo "Allerede installeret - springer over."
elif ask "Installer Shake&Tune?"; then
  curl -fsSL https://raw.githubusercontent.com/Frix-x/klippain-shaketune/main/install.sh | bash
fi

# ---------------------------------------------------------------- Klipper-Backup
hdr "5/5 Klipper-Backup (automatisk backup af config til GitHub)"
echo "KRÆVER: et PRIVAT GitHub-repo (fx k1-m8p-config) og et GitHub-token med adgang til det."
echo "Lav dem på github.com FØR du svarer ja. Scriptet spørger efter token, brugernavn og repo."
if [ -d ~/klipper-backup ]; then echo "Allerede installeret - springer over."
elif ask "Installer Klipper-Backup nu?"; then
  git clone https://github.com/Staubgeborener/klipper-backup.git ~/klipper-backup
  ~/klipper-backup/install.sh
fi

# ---------------------------------------------------------------- Afslut
hdr "Genstarter Moonraker"
sudo systemctl restart moonraker
echo
echo "Færdig. Skriv i Claude-chatten at scriptet er kørt, så tjekker jeg at alt kører."
