#!/bin/bash
# Affiche le dashboard en plein écran au démarrage, sur un Raspberry Pi ou un mini PC relié à un écran tactile.
#   sudo bash install-rack-screen.sh 'http://192.168.1.10:7575/#rack?theme=verre&lang=fr&rot=15&kiosk=1'
# L'adresse se copie dans Réglages > Écran de rack (garde les guillemets).
# Pour l'enlever : sudo bash install-rack-screen.sh --remove
# Pour Raspberry Pi OS ou Debian. Sans bureau, le navigateur tourne avec un compte sans droits (rackecran).
# Sur un serveur Proxmox (NUC, Dell, Lenovo...), ajoute --proxmox à la fin : l'écran HDMI affiche alors le dashboard
# au lieu de la console de Proxmox, et la mémoire du navigateur est limitée pour protéger les VM.
# Avec un bureau, ajoute --sans-bureau : le dashboard prend la place du bureau au démarrage (--remove remet le bureau).
# ou --avec-bureau : les deux restent ouverts, et on passe de l'un à l'autre (Ctrl+Alt+F1 = dashboard, Ctrl+Alt+F7 = bureau).
# Au clavier ou en SSH, la commande « ecran » change aussi la vue : sudo ecran dashboard | bureau | console
# Si plusieurs écrans sont branchés, le dashboard prend le plus petit. Pour en choisir un autre : --ecran=HDMI-A-1
# Sans ces options, il s'ouvre en plein écran par-dessus, seulement quand la session s'ouvre.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lance-le avec sudo."; exit 1; }
U=rackecran; AUTO=/etc/xdg/autostart/rack-ecran.desktop; SVC=/etc/systemd/system/rack-ecran.service; BIN=/usr/local/bin/rack-ecran; MARQUE=/etc/rack-ecran.bureau; VUE=/usr/local/bin/ecran; CHX=/usr/local/bin/rack-ecran-choix

if [ "${1:-}" = "--remove" ]; then
  systemctl disable --now rack-ecran.service 2>/dev/null || true
  rm -f "$SVC" "$BIN" "$AUTO" "$VUE" "$CHX"; systemctl daemon-reload
  systemctl start getty@tty1.service 2>/dev/null || true
  if [ -f "$MARQUE" ]; then rm -f "$MARQUE"; systemctl set-default graphical.target; systemctl start display-manager.service 2>/dev/null || true; echo "Le bureau est remis."; fi
  if id "$U" >/dev/null 2>&1; then rm -rf "/etc/systemd/system/user-$(id -u "$U").slice.d/rack-ecran.conf"; rmdir "/etc/systemd/system/user-$(id -u "$U").slice.d" 2>/dev/null || true; systemctl daemon-reload; userdel -r "$U" 2>/dev/null || echo "Le compte $U est resté : sudo userdel -r $U"; fi
  echo "Écran de rack enlevé."; exit 0
fi

URL="${1:-}"; OPTS=" ${*:2} "; CHOIX=""
for o in "${@:2}"; do case "$o" in
  --proxmox|--avec-bureau|--sans-bureau) ;;
  --ecran=*) CHOIX="${o#--ecran=}"; [[ "$CHOIX" =~ ^[A-Za-z0-9-]+$ ]] || { echo "Nom d'écran invalide. Exemple : --ecran=HDMI-A-2"; exit 1; };;
  *) echo "Option inconnue : $o"; exit 1;;
esac; done
[[ "$URL" =~ ^https?://[A-Za-z0-9.:-]+/\#rack(\?[A-Za-z0-9=\&]*)?$ ]] || { echo "Donne l'adresse affichée dans Réglages > Écran de rack, entre guillemets."; exit 1; }
command -v apt-get >/dev/null || { echo "Ce script est pour Raspberry Pi OS Lite ou Debian."; exit 1; }
PVE=0; [ ! -d /etc/pve ] || PVE=1
if [ "$PVE" = 1 ] && [[ "$OPTS" != *" --proxmox "* ]]; then
  echo "C'est un serveur Proxmox. Le navigateur y utilisera environ 500 Mo de mémoire, et l'écran HDMI n'affichera plus la console."
  echo "Pour continuer quand même, relance la même commande avec --proxmox à la fin."; exit 1
fi
if [ "$PVE" = 1 ]; then
  LIBRE=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
  # MemAvailable compte déjà la mémoire tampon comme libre, mais pas le cache ZFS : on l'ajoute
  ARC=/proc/spl/kstat/zfs/arcstats
  if [ -r "$ARC" ]; then LIBRE=$((LIBRE + $(awk '$1=="size"{s=$3} $1=="c_min"{m=$3} END{d=s-m; print (d>0)?int(d/1048576):0}' "$ARC"))); fi
  echo "Mémoire disponible, tampon compris : $LIBRE Mo"
  [ "$LIBRE" -ge 1000 ] || { echo "Il reste seulement $LIBRE Mo de mémoire libre sur ce serveur : c'est trop juste, les VM pourraient en souffrir."; exit 1; }
fi
BUREAU=0
if systemctl is-enabled display-manager.service >/dev/null 2>&1 || systemctl is-active display-manager.service >/dev/null 2>&1; then BUREAU=1; fi
SANS=0; if [ "$BUREAU" = 1 ] && [[ "$OPTS" = *" --sans-bureau "* ]]; then SANS=1; BUREAU=0; fi
AVEC=0; if [ "$BUREAU" = 1 ] && [[ "$OPTS" = *" --avec-bureau "* ]]; then AVEC=1; BUREAU=0; fi
. /etc/os-release
[ "${ID:-}" != "ubuntu" ] || { echo "Ubuntu fournit Chromium autrement : prends Raspberry Pi OS Lite ou Debian."; exit 1; }

echo "==> Installation de l'affichage et du navigateur"
apt-get update || echo "Certaines sources ne répondent pas, je continue."
PAQ=(curl fonts-dejavu-core); OPT=()
[ "$BUREAU" = 1 ] || PAQ+=(cage dbus libpam-systemd kbd)
if apt-cache show chromium >/dev/null 2>&1; then PAQ+=(chromium); else PAQ+=(chromium-browser); fi
if [ "$PVE" = 1 ]; then
  PAQ+=(chromium-sandbox libgl1-mesa-dri); OPT=(--no-install-recommends)
  if apt-get -s install "${OPT[@]}" "${PAQ[@]}" | grep -q '^Remv'; then echo "L'installation retirerait des paquets de Proxmox : j'arrête, rien n'a été changé."; exit 1; fi
fi
apt-get install -y "${OPT[@]}" "${PAQ[@]}"
CH="$(command -v chromium || command -v chromium-browser)"

if [ "$BUREAU" = 0 ]; then
id "$U" >/dev/null 2>&1 || useradd -m -s /usr/sbin/nologin "$U"
for g in video render input; do if getent group "$g" >/dev/null; then usermod -aG "$g" "$U"; fi; done
fi

WL=""; [ "$BUREAU" = 1 ] || WL="--ozone-platform=wayland " # cage est un affichage Wayland
cat > "$BIN" <<EOF
#!/bin/bash
# attend que le dashboard réponde, sinon le navigateur resterait sur une page d'erreur
until curl -fsS -m 5 -o /dev/null '${URL%%#*}'; do sleep 5; done
exec '$CH' --kiosk $WL--no-first-run --noerrdialogs --disable-infobars --disable-session-crashed-bubble --password-store=basic --overscroll-history-navigation=0 --disable-pinch --disable-features=Translate,TranslateUI '$URL'
EOF
chmod 755 "$BIN"

if [ "$BUREAU" = 1 ]; then
  mkdir -p "$(dirname "$AUTO")"
  cat > "$AUTO" <<EOF
[Desktop Entry]
Type=Application
Name=Dashboard du rack
Exec=$BIN
EOF
  echo "Terminé. Redémarre la machine : le dashboard s'ouvrira en plein écran quand la session du bureau s'ouvre."
  echo "Si un mot de passe est demandé au démarrage, relance plutôt la même commande avec --avec-bureau ou --sans-bureau à la fin."
  exit 0
fi

LIMITE=""; [ "$PVE" = 0 ] || LIMITE='OOMScoreAdjust=900' # si la mémoire manque, c'est le navigateur qui s'arrête, pas une VM
AVANT=""; [ "$AVEC" = 0 ] || AVANT="ExecStartPre=+/bin/sh -c 'sleep 6; chvt 1'" # laisse le bureau s'ouvrir, puis montre le dashboard
# plusieurs écrans branchés : un seul reste actif, sinon le dashboard s'étale sur tous
cat > "$CHX" <<EOF
#!/bin/bash
CHOIX='$CHOIX'
EOF
cat >> "$CHX" <<'EOF'
for d in /sys/class/drm/card*-*; do [ ! -w "$d/status" ] || echo detect > "$d/status" 2>/dev/null; done # on repart de l'état réel
[ "${1:-}" != stop ] || exit 0
sleep 1; best=""; min=0; noms=()
for d in /sys/class/drm/card*-*; do
  [ "$(cat "$d/status" 2>/dev/null)" = connected ] || continue
  n="${d##*/card}"; n="${n#*-}"; noms+=("$d"); t="$(head -n 1 "$d/modes")"
  if [[ "$t" =~ ^([0-9]+)x([0-9]+) ]]; then t=$((BASH_REMATCH[1] * BASH_REMATCH[2])); else t=99999999; fi
  if [ "$n" = "$CHOIX" ]; then best="$d"; min=-1; elif [ -z "$best" ] || [ "$t" -lt "$min" ]; then best="$d"; min="$t"; fi
done
[ -n "$best" ] || { echo "Aucun écran détecté."; exit 0; }
for d in "${noms[@]}"; do [ "$d" = "$best" ] || { echo off > "$d/status" && echo "Écran ignoré : ${d##*/}"; }; done
echo "Dashboard sur ${best##*/} ($(head -n 1 "$best/modes"))"; exit 0
EOF
chmod 755 "$CHX"
VT=""; case "$(cage -h 2>&1 || true)" in *"Allow VT"*) VT="-s ";; esac # Ctrl+Alt+F2 redonne une console

cat > "$SVC" <<EOF
[Unit]
Description=Dashboard sur l'ecran du rack
After=systemd-user-sessions.service network-online.target
Wants=network-online.target systemd-logind.service
Conflicts=getty@tty1.service
After=getty@tty1.service display-manager.service
[Service]
User=$U
PAMName=login
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
TTYVTDisallocate=yes
StandardInput=tty-fail
StandardOutput=journal
StandardError=journal
UtmpIdentifier=tty1
UtmpMode=user
ExecStart=$(command -v cage) $VT-- $BIN
ExecStartPre=+$CHX
ExecStopPost=+$CHX stop
$AVANT
$LIMITE
Restart=always
RestartSec=5
[Install]
WantedBy=multi-user.target
EOF
if [ "$PVE" = 1 ]; then
  # la session du compte sort du service : la limite de mémoire se met donc sur le compte
  TR="user-$(id -u "$U").slice"; mkdir -p "/etc/systemd/system/$TR.d"
  printf '[Slice]\nMemoryMax=900M\n' > "/etc/systemd/system/$TR.d/rack-ecran.conf"
fi
cat > "$VUE" <<'EOF'
#!/bin/bash
# change ce que montre l'écran branché sur cette machine
[ "$(id -u)" -eq 0 ] || { echo "Lance-le avec sudo : sudo ecran dashboard | bureau | console"; exit 1; }
case "${1:-}" in
  dashboard) chvt 1;;
  console) chvt 2;;
  bureau)
    for s in $(loginctl list-sessions --no-legend | awk '{print $1}'); do
      t=$(loginctl show-session "$s" -p Type --value); u=$(loginctl show-session "$s" -p Name --value); v=$(loginctl show-session "$s" -p VTNr --value)
      if [ "$u" != rackecran ] && [ "${v:-0}" -gt 0 ] && { [ "$t" = wayland ] || [ "$t" = x11 ]; }; then chvt "$v"; echo "Bureau affiché (Ctrl+Alt+F$v)"; exit 0; fi
    done
    echo "Aucun bureau ouvert sur cette machine."; exit 1;;
  *) echo "Utilise : sudo ecran dashboard | bureau | console"; exit 1;;
esac
EOF
chmod 755 "$VUE"
rm -f "$AUTO"
if [ "$AVEC" = 1 ] && [ -f "$MARQUE" ]; then rm -f "$MARQUE"; systemctl set-default graphical.target; systemctl start display-manager.service || true; fi
if [ "$SANS" = 1 ]; then
  echo "==> Le dashboard prend la place du bureau (le bureau reste installé)"
  touch "$MARQUE"; systemctl set-default multi-user.target; systemctl stop display-manager.service || true; sleep 2
fi
systemctl daemon-reload
systemctl enable rack-ecran.service
chvt 1 2>/dev/null || true
systemctl restart rack-ecran.service
echo "==> Démarrage de l'affichage (jusqu'à 40 secondes)"
OK=0; for _ in $(seq 20); do sleep 2; if pgrep -u "$U" -f -- --kiosk >/dev/null 2>&1; then OK=1; break; fi; done
if [ "$OK" = 1 ] && ! grep -qsx connected /sys/class/drm/card*-*/status; then
  echo "Le dashboard tourne, mais aucun écran n'est détecté sur CETTE machine ($(hostname))."
  echo "Vérifie que l'écran est bien branché ici en HDMI et qu'il est alimenté. S'il est sur une autre machine : enlève d'ici avec --remove, puis lance le script là-bas."
elif [ "$OK" = 1 ]; then echo "Terminé : le dashboard s'affiche sur l'écran, et reviendra à chaque démarrage."
  echo "Pour changer de vue : sudo ecran dashboard | bureau | console"
elif systemctl is-active --quiet rack-ecran.service; then echo "L'affichage tourne, mais le navigateur attend le dashboard. Vérifie que cette adresse répond : ${URL%%#*}"
else echo "L'affichage n'a pas démarré. Voir : journalctl -u rack-ecran -n 40 --no-pager"; exit 1; fi
