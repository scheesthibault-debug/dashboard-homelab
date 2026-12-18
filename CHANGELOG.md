# What I changed / Ce que j'ai changé

**🇬🇧 [English](#-english) · 🇫🇷 [Français](#-français)**

## 🇬🇧 English

### 2.3.2
- The installed app (PC and phone) now picks up the new logo: the icon addresses change with each version.

### 2.3.1
- Fix: a logo name with spaces or capitals (« Open WebUI ») is now accepted and becomes « open-webui ».

### 2.3.0
- New logo (isometric terminal) for the app icon, the browser tab and the side bar.
- Start-up image while the dashboard loads (click to skip). The rack screen keeps its own standby screen.

### 2.2.0
- Services page in sections like DeltaCloud: **Cloud** (published on the Internet), **Local** (inside your network) and **Public applications** (outside websites), with counters at the top and an AUTO badge on detected apps.
- Each tile can be placed in a section by hand (Settings of the tile > Section). Edit mode still shows your groups.

### 2.1.0
- New narrow side bar with icons and short labels.
- Console tabs: each machine console opens in its own tab at the top. Several consoles stay open at once; the Home tab stays on the left; close a tab with ×.

### 2.0.0
**Dashboard Monitoring Home Lab 2.0.0** brings together everything built in the 1.x versions in one release.

**See everything in one place**
- **Home**: your Proxmox servers, VMs and LXC, and other Linux machines (Raspberry Pi, mini PC), with CPU, memory, temperature, disks, SSD health and app icons.
- **Services**: your apps as tiles with logos; IP addresses can be hidden before a screenshot.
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

**Update**: Settings → Update. The machine agents can be updated with the command in INSTALL.md.

Versions 1.0 to 1.6 were merged into 2.0.0.

## 🇫🇷 Français

### 2.3.2
- L'appli installée (PC et téléphone) prend maintenant le nouveau logo : l'adresse des icônes change à chaque version.

### 2.3.1
- Correction : un nom de logo avec des espaces ou des majuscules (« Open WebUI ») est maintenant accepté et devient « open-webui ».

### 2.3.0
- Nouveau logo (terminal isométrique) pour l'icône de l'appli, l'onglet du navigateur et la barre latérale.
- Image de démarrage pendant le chargement (un clic pour passer). L'écran du rack garde sa veille.

### 2.2.0
- Page Services en sections comme DeltaCloud : **Cloud** (publié sur Internet), **Local** (dans ton réseau) et **Applications publiques** (sites externes), avec des compteurs en haut et un badge AUTO sur les applis détectées.
- Chaque tuile peut être placée à la main dans une section (fiche de la tuile > Section). Le mode Éditer garde tes groupes.

### 2.1.0
- Nouvelle barre latérale étroite, avec des icônes et des libellés courts.
- Onglets de consoles : chaque console de machine s'ouvre dans son propre onglet en haut. Plusieurs consoles restent ouvertes en même temps ; l'onglet Accueil reste à gauche ; un onglet se ferme avec ×.

### 2.0.0
**Dashboard Monitoring Home Lab 2.0.0** regroupe tout ce qui a été construit dans les versions 1.x, en une seule version.

**Tout voir au même endroit**
- **Accueil** : tes serveurs Proxmox, tes VM et LXC, et tes autres machines Linux (Raspberry Pi, mini PC), avec processeur, mémoire, température, disques, santé des SSD et icônes des applications.
- **Services** : tes applications en tuiles avec leur logo ; les adresses IP peuvent être cachées avant une capture.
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

**Mise à jour** : Réglages → Mise à jour. Les agents des machines se mettent à jour avec la commande du guide INSTALL.md.

Les versions 1.0 à 1.6 ont été regroupées dans la 2.0.0.
