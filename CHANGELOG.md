# What I changed / Ce que j'ai changé

**🇬🇧 [English](#-english) · 🇫🇷 [Français](#-français)**

## 🇬🇧 English

### 2.3.2
**Dashboard Monitoring Home Lab 2.3.2** brings together everything built so far (versions 1.0 to 2.3.1) in one release.

**New look**
- Narrow side bar with icons and short labels, and the new logo (isometric terminal) for the app icon, the browser tab and the side bar.
- Start-up image while the dashboard loads (click to skip).
- Console tabs: each machine console opens in its own tab at the top, several stay open at once, the Home tab stays on the left, close with ×.

**See everything in one place**
- **Home**: your Proxmox servers, VMs and LXC, and other Linux machines (Raspberry Pi, mini PC), with CPU, memory, temperature, disks, SSD health and app icons.
- **Services**: your apps as tiles with logos, in three sections like DeltaCloud: **Cloud** (published on the Internet), **Local** (inside your network) and **Public applications** (outside websites), with counters and an AUTO badge on detected apps. IP addresses can be hidden before a screenshot.
- **Docker**: start, stop, restart and pause containers, and read their logs, through a locked-down proxy.
- **Proxmox**: start, stop, consoles, snapshots, backups, clones, updates, and choosing which server an app goes to when you have several.

**Networks**
- Every Proxmox bridge and SDN virtual network, its range, gateway and network card, and the machines on it with their address, VLAN and firewall.
- Gear button: create an isolated network (LAN or DMZ for OPNsense), describe it, note its range, gateway and DNS, or delete it when nothing is plugged in. The network that carries the server is protected.
- The page refreshes by itself.

**Security**
- World map of dangerous addresses from CrowdSec, AdGuard statistics, and live firewall blocks when the firewall log is turned on.
- Pending updates for each machine, read only.
- **Doctor**: checks your setup and gives a score with steps; your local AI can explain them.

**Rack screen**
- A full-screen view for a touchscreen, a tablet or a TV: machines, disks, apps, security, bans and alerts.
- Standby with a moving logo and the PIN to turn it back on; actions by touch with the PIN (optional).
- Its style and options are set in Settings, and the screen follows them.
- Script for a Raspberry Pi, a mini PC or a Proxmox server, with the desktop kept or not.

**Also**
- App library with about 750 apps and a Docker tab, one-click install.
- French and English, six styles, background image, works on phones.
- PIN for every action, update button with several tries.
- The installed app (PC and phone) picks up the new logo after an update.
- Logo names with spaces or capitals (« Open WebUI ») are accepted.

**Update**: Settings → Update. The machine agents can be updated with the command in INSTALL.md.

*Versions 1.0 to 2.3.1 were merged into 2.3.2.*

## 🇫🇷 Français

### 2.3.2
**Dashboard Monitoring Home Lab 2.3.2** regroupe tout ce qui a été construit jusqu'ici (versions 1.0 à 2.3.1), en une seule version.

**Nouveau look**
- Barre latérale étroite avec des icônes et des libellés courts, et le nouveau logo (terminal isométrique) pour l'icône de l'appli, l'onglet du navigateur et la barre.
- Image de démarrage pendant le chargement (un clic pour passer).
- Onglets de consoles : chaque console de machine s'ouvre dans son propre onglet en haut, plusieurs restent ouvertes en même temps, l'onglet Accueil reste à gauche, un onglet se ferme avec ×.

**Tout voir au même endroit**
- **Accueil** : tes serveurs Proxmox, tes VM et LXC, et tes autres machines Linux (Raspberry Pi, mini PC), avec processeur, mémoire, température, disques, santé des SSD et icônes des applications.
- **Services** : tes applications en tuiles avec leur logo, en trois sections comme DeltaCloud : **Cloud** (publié sur Internet), **Local** (dans ton réseau) et **Applications publiques** (sites externes), avec des compteurs et un badge AUTO sur les applis détectées. Les adresses IP peuvent être cachées avant une capture.
- **Docker** : démarrer, arrêter, redémarrer et mettre en pause les conteneurs, et lire leurs journaux, par un proxy verrouillé.
- **Proxmox** : démarrer, arrêter, consoles, snapshots, sauvegardes, clones, mises à jour, et choix du serveur où installer une application quand on en a plusieurs.

**Réseaux**
- Chaque pont Proxmox et réseau virtuel SDN, sa plage, sa passerelle et sa carte réseau, et les machines branchées avec leur adresse, leur VLAN et leur pare-feu.
- Roue crantée : créer un réseau isolé (LAN ou DMZ pour OPNsense), le décrire, noter sa plage, sa passerelle et son DNS, ou le supprimer quand rien n'y est branché. Le réseau qui porte le serveur est protégé.
- La page se met à jour toute seule.

**Sécurité**
- Carte du monde des adresses dangereuses de CrowdSec, statistiques AdGuard, et blocages du pare-feu en direct quand son journal est activé.
- Mises à jour en attente pour chaque machine, en lecture seule.
- **Docteur** : vérifie ton installation et donne une note avec les étapes à suivre ; ton IA locale peut les expliquer.

**Écran de rack**
- Une vue plein écran pour un écran tactile, une tablette ou une télé : machines, disques, applis, sécurité, blocages et alertes.
- Veille avec un logo qui bouge et le PIN pour rallumer ; actions au toucher avec le PIN (en option).
- Son style et ses options se règlent dans les Réglages, et l'écran les suit.
- Script pour un Raspberry Pi, un mini PC ou un serveur Proxmox, avec ou sans le bureau.

**Aussi**
- Bibliothèque d'environ 750 applications et un onglet Docker, installation en un clic.
- Français et anglais, six styles, image de fond, marche sur téléphone.
- PIN pour chaque action, bouton de mise à jour avec plusieurs essais.
- L'appli installée (PC et téléphone) prend le nouveau logo après une mise à jour.
- Les noms de logo avec des espaces ou des majuscules (« Open WebUI ») sont acceptés.

**Mise à jour** : Réglages → Mise à jour. Les agents des machines se mettent à jour avec la commande du guide INSTALL.md.

*Les versions 1.0 à 2.3.1 sont regroupées dans la 2.3.2.*
