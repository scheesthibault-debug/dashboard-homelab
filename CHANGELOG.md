# What I changed / Ce que j'ai changé

**🇬🇧 [English](#-english) · 🇫🇷 [Français](#-français)**

## 🇬🇧 English

### 1.6.7
- Networks: the page refreshes by itself every 30 seconds, so a new network or machine shows up without reloading. The New network button is now a small button next to the server name.

### 1.6.6
- Networks: **gear button** to create an isolated network (for a LAN or DMZ behind OPNsense), change its description, note its planned range, gateway and DNS, or delete it when nothing is plugged in. Protected by the PIN; the network that carries the server can only get a new description.
- Networks: each machine outside Proxmox (like a Raspberry Pi) has its own box, with its address and Docker containers. The range shows the network address (192.168.1.0/24) and the server address on its own line.

### 1.6.5
- Networks: the range shows the network address (192.168.1.0/24), and the server address has its own line.

### 1.6.4
- New **Networks** page (read only): each Proxmox bridge and SDN virtual network, its range, gateway and network card, and the VMs and LXC on it with their VLAN, firewall and address. An address outside its network shows in red. Cards with a diagram Internet → router → Proxmox.
- **App icons** in the OS column (Vaultwarden, AdGuard, Portainer, OPNsense...), guessed from the machine name, with the system logo or text as a fallback.

### 1.6.3
- Rack screen settings (style, page change, standby, night, actions) are kept by the dashboard: the screen follows them within a few seconds, without changing its address.
- Rack screen: **live firewall blocks** (time, country, address, port) when the CrowdSec firewall log is turned on.
- Fan speed and **pending updates** (with security ones) for each machine, read only: nothing is installed.
- Run `install-agent-machine.sh` again on each machine to get these.
- Rack screen: new **Bans** page with the addresses your server banned most recently (country, attack type, how long ago) and the attack types.
- The mouse pointer is hidden on the rack screen.
- Rack screen: the **Install** button is removed, so the screen always stays on the rack view. Installing is done from the normal dashboard.
- The screen script keeps the dashboard on one screen when the device sees several.

### 1.6.2
- Update: the check and the download now try several times and use a second way to reach GitHub, so a short network problem no longer blocks them.

### 1.6.1
- **Standby**: turn the screen on or put it to sleep from Settings or by touch. A logo moves on the screen, and the PIN turns it back on. It can also sleep by itself.
- The local address of the server can be set in Settings, so the screen stays on the home network.
- **Reinstall** button next to the update, to download the same version again.
- **Hide IP addresses** now also hides the address of the rack screen.
- The screen script also works on a Proxmox server (NUC, Dell, Lenovo...) with `--proxmox`, with a memory limit to protect the VMs.

### 1.6.0
- **Rack screen**: a full-screen view for a small touchscreen on the rack, a tablet or a TV, with machines, disks, apps, security and alerts. By default it is display only.
- **Allow actions** (off by default): start, stop, restart and install apps by touch, with the PIN and an on-screen keyboard.
- The same view opens in any browser, from **Settings → Rack screen**.
- Optional script to turn a Raspberry Pi and its screen into a rack display.

### 1.5.0
- I can now choose **which computer** to install on when several Proxmox servers are in a cluster: library, new LXC or VM, restored backup, Proxmox update.
- Free memory is shown for each server, and servers that are off are blocked.
- One install agent is enough for the whole cluster. If yours is older, run `install-agent.sh` again.

### 1.4.1
- Phone: the bottom menu gives access to every page.
- Warning when there is no PIN, or when it is the old public example.
- More complete English interface and a clearer guide.

### 1.4.0
- New Settings window, with previews of the six styles.
- The PIN can be changed in Settings and is stored hashed.
- **+ Machine** adds a computer without editing `.env`: temperature, disks, CPU and memory.

### 1.3.0
- Doctor: a health score, real checks and steps, explained by a local AI.

### 1.2.1
- One-click update from Settings.
- Tree view of servers, VMs and containers.
- Raspberry Pi and other Linux machines.

## 🇫🇷 Français

### 1.6.7
- Réseaux : la page se met à jour toute seule toutes les 30 secondes, donc un nouveau réseau ou une nouvelle machine apparaît sans recharger. Le bouton Nouveau réseau est maintenant un petit bouton à côté du nom du serveur.

### 1.6.6
- Réseaux : **roue crantée** pour créer un réseau isolé (pour un LAN ou une DMZ derrière OPNsense), changer sa description, noter sa plage prévue, sa passerelle et son DNS, ou le supprimer quand rien n'y est branché. Protégé par le PIN ; le réseau qui porte le serveur ne peut changer que de description.
- Réseaux : chaque machine hors Proxmox (comme un Raspberry Pi) a sa propre case, avec son adresse et ses conteneurs Docker. La plage montre l'adresse du réseau (192.168.1.0/24), et l'adresse du serveur a sa propre ligne.

### 1.6.5
- Réseaux : la plage montre l'adresse du réseau (192.168.1.0/24), et l'adresse du serveur a sa propre ligne.

### 1.6.4
- Nouvelle page **Réseaux** (lecture seule) : chaque pont Proxmox et réseau virtuel SDN, sa plage, sa passerelle et sa carte réseau, avec les VM et LXC branchées dessus, leur VLAN, leur pare-feu et leur adresse. Une adresse hors de son réseau s'affiche en rouge. Cartes avec un schéma Internet → routeur → Proxmox.
- **Icônes d'applications** dans la colonne OS (Vaultwarden, AdGuard, Portainer, OPNsense…), devinées d'après le nom de la machine, avec le logo du système ou le texte sinon.

### 1.6.3
- Les réglages de l'écran de rack (style, changement de page, veille, nuit, actions) sont gardés par le dashboard : l'écran les suit en quelques secondes, sans changer son adresse.
- Écran de rack : **blocages du pare-feu en direct** (heure, pays, adresse, port) quand le journal du pare-feu CrowdSec est activé.
- Vitesse du ventilateur et **mises à jour en attente** (dont celles de sécurité) pour chaque machine, en lecture seule : rien n'est installé.
- Relance `install-agent-machine.sh` sur chaque machine pour les avoir.
- Écran de rack : nouvelle page **Blocages** avec les adresses que ton serveur a bannies le plus récemment (pays, type d'attaque, depuis combien de temps) et les types d'attaque.
- Le pointeur de la souris est caché sur l'écran de rack.
- Écran de rack : le bouton **Installer** est retiré, l'écran reste donc toujours sur la vue rack. On installe depuis le dashboard normal.
- Le script de l'écran garde le dashboard sur un seul écran quand l'appareil en voit plusieurs.

### 1.6.2
- Mise à jour : la vérification et le téléchargement font plusieurs essais et ont un deuxième chemin vers GitHub. Une petite coupure ne les bloque plus.

### 1.6.1
- **Veille** : allumer l'écran ou le mettre en veille depuis les Réglages ou au toucher. Un logo bouge sur l'écran, et le PIN le rallume. Il peut aussi s'endormir tout seul.
- L'adresse locale du serveur se règle dans les Réglages, pour que l'écran reste sur le réseau de la maison.
- Bouton **Réinstaller** à côté de la mise à jour, pour retélécharger la même version.
- **Masquer les adresses IP** cache aussi l'adresse de l'écran de rack.
- Le script de l'écran marche aussi sur un serveur Proxmox (NUC, Dell, Lenovo...) avec `--proxmox`, avec une limite de mémoire pour protéger les VM.

### 1.6.0
- **Écran de rack** : une vue plein écran pour un petit écran tactile sur le rack, une tablette ou une télé, avec les machines, disques, applis, sécurité et alertes. Par défaut, elle affiche seulement.
- **Autoriser les actions** (désactivé par défaut) : démarrer, arrêter, redémarrer et installer des applis au toucher, avec le PIN et un clavier à l'écran.
- La même vue s'ouvre dans n'importe quel navigateur, depuis **Réglages → Écran de rack**.
- Script optionnel pour transformer un Raspberry Pi et son écran en affichage de rack.

### 1.5.0
- Je peux maintenant choisir **sur quel ordinateur** installer quand plusieurs serveurs Proxmox sont dans un cluster : bibliothèque, nouveau LXC ou VM, sauvegarde restaurée, mise à jour de Proxmox.
- La mémoire libre de chaque serveur est affichée, et les serveurs éteints sont bloqués.
- Un seul agent d'installation suffit pour tout le cluster. Si le tien est plus ancien, relance `install-agent.sh`.

### 1.4.1
- Téléphone : le menu du bas donne accès à toutes les pages.
- Avertissement s'il n'y a pas de PIN, ou si c'est l'ancien exemple public.
- Interface anglaise plus complète et guide plus clair.

### 1.4.0
- Nouvelle fenêtre Réglages, avec un aperçu des six styles.
- Le PIN se change dans les Réglages et il est enregistré haché.
- **+ Machine** ajoute un ordinateur sans modifier le `.env` : température, disques, processeur et mémoire.

### 1.3.0
- Docteur : une note de santé, de vraies vérifications et des étapes, expliquées par une IA locale.

### 1.2.1
- Mise à jour en un clic depuis les Réglages.
- Arbre des serveurs, VM et conteneurs.
- Raspberry Pi et autres machines Linux.
