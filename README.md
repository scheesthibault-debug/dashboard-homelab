# Dashboard Monitoring Home Lab

**🇬🇧 [English](#-english) · 🇫🇷 [Français](#-français)**

A self-hosted dashboard to monitor a home lab (Proxmox VE, LXC/VM, Docker, AdGuard Home, misc. services). Written in **dependency-free Node.js** (native HTTP server + vanilla JavaScript), deployed via [Dockge](https://github.com/louislam/dockge).

---

## 🇬🇧 English

### Table of contents
- [Overview](#overview)
- [Features](#features)
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Configuration](#configuration) — Proxmox · AdGuard · CrowdSec · Agent · Docker
- [Usage tips](#usage-tips)
- [Troubleshooting](#troubleshooting)
- [Architecture](#architecture)
- [Tech stack](#tech-stack)

### Overview

![Dashboard overview](docs/overview-en.jpg)
*Screenshot with made-up data.*

I built this dashboard because I wanted to see my whole home lab in one place: my servers and their temperature, my VMs and containers, my apps, and the security of my network. From the same page I can also start, stop, install and update.

It runs on a small Node.js server with **zero npm dependencies** and a standard Docker Compose stack. I use it at home, and I keep improving it while I learn. Ideas and feedback are welcome in the [issues](https://github.com/scheesthibault-debug/dashboard-homelab/issues).

**Where to start:** [my step-by-step deployment guide](INSTALL.md) · [what changed in each version](CHANGELOG.md)

### Features

- **Overview** — services as customizable tiles (automatic logo, IP/port, optional IP masking)
- **Proxmox** — node / VM / LXC status, start · stop · restart, consoles, snapshots, backups, clone, host & guest updates
- **Docker** — containers through a locked-down socket proxy: view, start, stop, restart, pause
- **Several servers** — join them in a Proxmox cluster, then choose which computer each app goes to
- **Devices** — Raspberry Pi, mini PCs and other Linux machines next to your Proxmox nodes: CPU, RAM, temperature, disks, SSD health and Docker containers, with resources grouped per device
- **Security** — AdGuard Home (DNS stats, blocked domains) and a **world attack map** powered by CrowdSec: addresses from its block list on a zoomable map
- **App library** — ~750 [community-scripts](https://community-scripts.org) + a Docker apps tab, bilingual FR/EN descriptions, one-click *Deploy* with a progress bar
- **Doctor** — checks access, backups, exposed databases, containers and disks, gives a health score with steps, and lets your local AI explain the plan (read-only, nothing is changed)
- **Add to services** — detect a freshly installed app's port + logo and add it as a tile
- **Networks** — Proxmox bridges, SDN virtual networks, VLANs and which VM is on which network; create isolated networks (LAN, DMZ) with the PIN
- **Rack screen** — full-screen view for a rack touchscreen, a tablet or a TV; optional PIN-protected actions by touch, standby with the PIN (*Settings → Rack screen*), see [INSTALL.md](INSTALL.md)
- **Bilingual UI (FR / EN)**, dark themes, background image
- Optional local AI assistant (Ollama) with preset modes

### Requirements

- A server with **Docker** installed
- **[Dockge](https://github.com/louislam/dockge)** (recommended stack manager) — optional
- Optional, for the matching modules: **Proxmox VE**, **AdGuard Home**, **CrowdSec**

### Quick start

See **[INSTALL.md](INSTALL.md)** for the full guide. Short version:

```bash
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab
cp .env.example .env     # then set ACTION_PIN in .env
docker compose up -d
```

**Only `ACTION_PIN` is needed to start** (your own code, 8 characters or more). Everything else is optional and can be added later. After changing `.env`, run `docker compose up -d` again.

Open **`http://YOUR_SERVER_IP:7575`**. The dashboard starts **empty** — add your own tiles from the UI (**+ Add**).

### Configuration

All secrets live in the **`.env`** file (never in the repo — see `.gitignore`). Copy `.env.example` to `.env` and fill it in.

#### 1. Proxmox VE — read token (status) + admin token (actions)

The dashboard uses **two API tokens**: one read-only (to display status) and one with write rights (to start/stop/snapshot/… your VMs and LXCs).

**Create the tokens** in Proxmox → *Datacenter → Permissions → API Tokens → Add*:
- Create `root@pam!dashboard` (read) and `root@pam!dashboard-admin` (actions)

> ⚠️ **Important — Privilege Separation.** When you create a token, the **"Privilege Separation"** box is **checked by default**, which gives the token **no rights at all**. You have two options:
> - **Simple:** edit the token and **uncheck** "Privilege Separation" → it inherits the user's rights (full for `root`).
> - **Stricter:** keep it checked, then *Datacenter → Permissions → Add → API Token Permission* with **Path** `/`, your token, **Role** `PVEVMAdmin` (or `Administrator`), and **Propagate** ticked.

Fill in `.env`:
```
PVE_URL=https://YOUR_PROXMOX_IP:8006
PVE_TOKEN_ID=root@pam!dashboard
PVE_TOKEN_SECRET=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
PVE_ADMIN_TOKEN_ID=root@pam!dashboard-admin
PVE_ADMIN_TOKEN_SECRET=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

#### 2. AdGuard Home (DNS stats)

```
ADGUARD_URL=http://YOUR_ADGUARD_IP:PORT
ADGUARD_USER=your_user
ADGUARD_PASS=your_password
```

#### 3. CrowdSec (attack map)

Install CrowdSec, then register a **bouncer** key for the dashboard:
```bash
sudo cscli bouncers add dashboard     # copy the key it prints
```
Make sure CrowdSec's LAPI listens on an address your dashboard can reach (e.g. `0.0.0.0:8080` in `config.yaml` → `api.server.listen_uri`, kept in sync with `local_api_credentials.yaml`). Then:
```
CROWDSEC_URL=http://YOUR_HOST_IP:8080
CROWDSEC_KEY=the_bouncer_key
```

> If your dashboard runs in Docker and CrowdSec runs on the host, allow the Docker subnet through your firewall, e.g.:
> `sudo ufw allow from 172.16.0.0/12 to any port 8080 proto tcp`

#### 4. Host agent (optional — enables *Deploy* / *Update* buttons)

In Proxmox, click your server on the left, open **Shell** and run:
```bash
curl -fsSLO https://raw.githubusercontent.com/scheesthibault-debug/dashboard-homelab/main/agent/install-agent.sh
bash install-agent.sh
```
This agent runs installations as root on your Proxmox server: install it only if you want those buttons, and keep its token secret. It prints two lines to copy into `.env`, then run `docker compose up -d`:
```
HOST_AGENT_URL=http://YOUR_PROXMOX_IP:8099
HOST_AGENT_TOKEN=your_agent_token
```

**Several servers?** Join them in a Proxmox cluster (*Datacenter → Cluster*): they all appear in the dashboard, and every install screen asks *which computer* to use. The agent is needed on **one** server only: it reaches the others through the cluster's own SSH access. Upgrading from a version before 1.5.0: run `install-agent.sh` again (your token does not change).

You can manage everything from any device with a browser, Windows included: nothing to install on it.

#### 5. Docker API

The compose stack ships with a locked-down `docker-proxy` (`tecnativa/docker-socket-proxy`) on an internal network. It can list containers and run start / stop / restart / pause / unpause — nothing else (no images, volumes, networks, or exec).

Default:
```
DOCKER_URL=http://docker-proxy:2375
```
Override `DOCKER_URL` only if you already run another socket proxy.

#### 6. Other devices (optional — Raspberry Pi, mini PCs, servers)

**To see temperatures, every physical computer needs the read-only agent, including your Proxmox server**: the Proxmox API does not expose temperatures. VMs and containers have no sensors. Windows is not supported yet.

In the dashboard, open *Settings → Monitored machines → + Add a machine*: it gives you the command to run on the machine, then you paste back the line it prints. No restart needed.

Or by hand, on Debian, Ubuntu, Proxmox or Raspberry Pi OS (as root or with `sudo`):
```bash
bash agent/install-agent-machine.sh YOUR_DASHBOARD_SERVER_IP
```
Add the line it prints to `.env`. Separate several machines with a comma:
```
MACHINES='192.168.1.20|token1,192.168.1.21|token2'
```
Then run `docker compose up -d --force-recreate dashboard`.

The agent (port 8098) runs no remote commands and only answers the dashboard server's IP. On a Raspberry Pi running Ollama, the installer also opens Ollama to that IP only: set `OLLAMA_URL=http://YOUR_PI_IP:11434` to use it in the AI page.

### Updating

From version 1.2.0, open **Settings → Update**: a red badge appears when a new release is out. The button (protected by your PIN) downloads the release from GitHub, checks it and restarts the dashboard. Your tiles and settings are kept, and the previous version comes back by itself if the new one crashes at startup.

From an older version, or when a release note mentions `compose.yaml` changes:
```bash
git pull
docker compose up -d --force-recreate
```
To turn the button off, set `UPDATE_REPO=` (empty) in `.env`.

### Usage tips

- **Add a tile:** *+ Add* on the Services page, or use *Add to services* after deploying an app from the library.
- **PIN:** change it in *Settings → Language and access*. It is stored hashed. Forgot it? Change `ACTION_PIN` in `.env` and restart: the new value takes over.
- **Protected machines:** add a VM/LXC id to `protectedVmids` in `config.json` to require typing its name before stopping it.
- **Stop that hangs:** the ⏻ stop button forces a clean stop (it overrules a stuck shutdown task on LXCs), so a container that ignores a graceful shutdown still stops.
- **Language:** choose it in *Settings → Language and access*; the clock uses your browser's regional format automatically.

### Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| **502** on a VM/LXC action | Admin token has no rights | Uncheck *Privilege Separation* on the token (see Configuration §1) |
| **Proxmox 500** on stop | A shutdown task is stuck | The ⏻ button now forces past it; in Proxmox UI tick *Overrule active shutdown tasks* |
| **CrowdSec "aborted" / map empty** | Container can't reach CrowdSec | Allow the Docker subnet in the firewall; point `CROWDSEC_URL` at a stable host IP |
| **Docker 0/0** | Proxy unreachable or socket missing | Check `docker-proxy` is up; host needs `/var/run/docker.sock`; see Configuration §5 |
| **A service tile is red** | That service isn't answering on its URL | Start the service, or edit the tile's URL/port |

### Architecture

```
compose.yaml            Docker Compose stack
INSTALL.md              Step-by-step deployment guide (EN / FR)
CHANGELOG.md            What changed in each version
server.js               Native Node.js HTTP server (zero npm dependencies)
public/index.html       UI (vanilla JavaScript)
catalog.json            App catalog (FR/EN descriptions)
config.json             Base config (ships with an empty services list)
agent/install-agent.sh          Python agent for the Proxmox host (installs + updates)
agent/install-agent-machine.sh  Read-only agent (temperature, disks, CPU, memory)
```

### Tech stack

Node.js · vanilla JavaScript · Python · Docker · Dockge · Proxmox VE API · CrowdSec · AdGuard Home

---

## 🇫🇷 Français

### Sommaire
- [Présentation](#présentation)
- [Fonctions](#fonctions)
- [Prérequis](#prérequis)
- [Démarrage rapide](#démarrage-rapide)
- [Configuration](#configuration-1) — Proxmox · AdGuard · CrowdSec · Agent · Docker
- [Astuces d'utilisation](#astuces-dutilisation)
- [Dépannage](#dépannage)
- [Architecture](#architecture-1)
- [Stack technique](#stack-technique)

### Présentation

![Vue d'ensemble du dashboard](docs/apercu-fr.jpg)
*Capture avec des données fictives.*

J'ai fait ce dashboard parce que je voulais voir tout mon home lab au même endroit : mes serveurs et leur température, mes VM et conteneurs, mes applications et la sécurité de mon réseau. Depuis la même page, je peux aussi démarrer, arrêter, installer et mettre à jour.

Il tourne sur un petit serveur Node.js **sans aucune dépendance npm**, avec une stack Docker Compose classique. Je l'utilise chez moi, et je continue de l'améliorer en apprenant. Les idées et les commentaires sont les bienvenus dans les [issues](https://github.com/scheesthibault-debug/dashboard-homelab/issues).

**Par où commencer :** [mon guide de déploiement étape par étape](INSTALL.md) · [ce qui change à chaque version](CHANGELOG.md)

### Fonctions

- **Vue d'ensemble** — services en tuiles personnalisables (logo auto, IP/port, masquage des IP en option)
- **Proxmox** — état des nœuds / VM / LXC, démarrer · arrêter · redémarrer, consoles, snapshots, sauvegardes, clone, mises à jour hôte & invités
- **Docker** — conteneurs via un socket-proxy verrouillé : voir, démarrer, arrêter, redémarrer, mettre en pause
- **Plusieurs serveurs** — relie-les dans un cluster Proxmox, puis choisis l'ordinateur où va chaque application
- **Appareils** — Raspberry Pi, mini PC et autres machines Linux à côté de tes nœuds Proxmox : CPU, RAM, température, disques, état des SSD et conteneurs Docker, avec les ressources regroupées par appareil
- **Sécurité** — AdGuard Home (stats DNS, domaines bloqués) et une **carte d'attaques mondiale** via CrowdSec : les adresses de sa liste de blocage sur une carte avec zoom
- **Bibliothèque d'apps** — ~750 scripts [community-scripts](https://community-scripts.org) + un onglet apps Docker, descriptions bilingues FR/EN, bouton *Déployer* en un clic avec barre de progression
- **Docteur** — vérifie les accès, les sauvegardes, les bases de données exposées, les conteneurs et les disques, donne une note avec les étapes, et laisse ton IA locale expliquer le plan (lecture seule, rien n'est modifié)
- **Ajouter aux services** — détecte le port + logo d'une app fraîchement installée et l'ajoute en tuile
- **Réseaux** — ponts Proxmox, réseaux virtuels SDN, VLAN et quelle VM est sur quel réseau ; création de réseaux isolés (LAN, DMZ) avec le PIN
- **Écran de rack** — vue plein écran pour un écran tactile de rack, une tablette ou une télé ; en option, actions au toucher protégées par le PIN, veille avec le PIN (*Réglages → Écran de rack*), voir [INSTALL.md](INSTALL.md)
- Interface **bilingue FR / EN**, thèmes sombres, image de fond
- Assistant IA local optionnel (Ollama) avec modes prédéfinis

### Prérequis

- Un serveur avec **Docker** installé
- **[Dockge](https://github.com/louislam/dockge)** (gestionnaire de stacks recommandé) — optionnel
- Optionnel, pour les modules correspondants : **Proxmox VE**, **AdGuard Home**, **CrowdSec**

### Démarrage rapide

Voir **[INSTALL.md](INSTALL.md)** pour le guide complet. Version courte :

```bash
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab
cp .env.example .env     # puis mets ACTION_PIN dans .env
docker compose up -d
```

**Seul `ACTION_PIN` est nécessaire pour commencer** (ton propre code, 8 caractères ou plus). Tout le reste est facultatif et peut s'ajouter plus tard. Après avoir changé le `.env`, relance `docker compose up -d`.

Ouvre **`http://IP_DE_TON_SERVEUR:7575`**. Le dashboard démarre **vide** — ajoute tes tuiles avec **+ Ajouter**.

### Configuration

Tous les secrets vivent dans le fichier **`.env`** (jamais dans le dépôt — voir `.gitignore`). Copie `.env.example` en `.env` et remplis-le.

#### 1. Proxmox VE — token de lecture (état) + token admin (actions)

Le dashboard utilise **deux tokens API** : un en lecture seule (afficher l'état) et un avec droits d'écriture (démarrer/arrêter/snapshot/… tes VM et LXC).

**Crée les tokens** dans Proxmox → *Datacenter → Permissions → API Tokens → Add* :
- Crée `root@pam!dashboard` (lecture) et `root@pam!dashboard-admin` (actions)

> ⚠️ **Important — Privilege Separation.** À la création d'un token, la case **« Privilege Separation »** est **cochée par défaut**, ce qui donne au token **aucun droit**. Deux options :
> - **Simple :** édite le token et **décoche** « Privilege Separation » → il hérite des droits de l'utilisateur (tout pour `root`).
> - **Plus strict :** garde-la cochée, puis *Datacenter → Permissions → Add → API Token Permission* avec **Path** `/`, ton token, **Role** `PVEVMAdmin` (ou `Administrator`), et **Propagate** coché.

Remplis `.env` :
```
PVE_URL=https://IP_DE_TON_PROXMOX:8006
PVE_TOKEN_ID=root@pam!dashboard
PVE_TOKEN_SECRET=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
PVE_ADMIN_TOKEN_ID=root@pam!dashboard-admin
PVE_ADMIN_TOKEN_SECRET=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

#### 2. AdGuard Home (stats DNS)

```
ADGUARD_URL=http://IP_DE_TON_ADGUARD:PORT
ADGUARD_USER=ton_utilisateur
ADGUARD_PASS=ton_mot_de_passe
```

#### 3. CrowdSec (carte d'attaques)

Installe CrowdSec, puis enregistre une clé **bouncer** pour le dashboard :
```bash
sudo cscli bouncers add dashboard     # copie la clé affichée
```
Assure-toi que la LAPI de CrowdSec écoute sur une adresse joignable par le dashboard (ex. `0.0.0.0:8080` dans `config.yaml` → `api.server.listen_uri`, en accord avec `local_api_credentials.yaml`). Puis :
```
CROWDSEC_URL=http://IP_DE_TON_HOTE:8080
CROWDSEC_KEY=la_cle_bouncer
```

> Si ton dashboard tourne dans Docker et CrowdSec sur l'hôte, autorise le sous-réseau Docker dans ton pare-feu, ex. :
> `sudo ufw allow from 172.16.0.0/12 to any port 8080 proto tcp`

#### 4. Agent hôte (optionnel — active les boutons *Déployer* / *Mettre à jour*)

Dans Proxmox, clique sur ton serveur à gauche, ouvre **Shell** et lance :
```bash
curl -fsSLO https://raw.githubusercontent.com/scheesthibault-debug/dashboard-homelab/main/agent/install-agent.sh
bash install-agent.sh
```
Cet agent lance des installations en root sur ton serveur Proxmox : installe-le seulement si tu veux ces boutons, et garde son jeton secret. Il affiche deux lignes à copier dans le `.env`, puis relance `docker compose up -d` :
```
HOST_AGENT_URL=http://IP_DE_TON_PROXMOX:8099
HOST_AGENT_TOKEN=ton_token_agent
```

**Plusieurs serveurs ?** Relie-les dans un cluster Proxmox (*Datacenter → Cluster*) : ils apparaissent tous dans le dashboard, et chaque écran d'installation demande *sur quel ordinateur*. L'agent est nécessaire sur **un seul** serveur : il atteint les autres par l'accès SSH du cluster. Si tu viens d'une version avant la 1.5.0, relance `install-agent.sh` (ton jeton ne change pas).

Tu peux tout gérer depuis n'importe quel appareil avec un navigateur, Windows compris : rien à installer dessus.

#### 5. API Docker

La stack embarque un `docker-proxy` verrouillé (`tecnativa/docker-socket-proxy`) sur un réseau interne. Il peut lister les conteneurs et faire start / stop / restart / pause / unpause — rien d'autre (pas d'images, volumes, réseaux ni exec).

Par défaut :
```
DOCKER_URL=http://docker-proxy:2375
```
Change `DOCKER_URL` seulement si tu as déjà un autre socket proxy.

#### 6. Autres appareils (optionnel — Raspberry Pi, mini PC, serveurs)

**Pour voir les températures, chaque ordinateur physique a besoin de l'agent en lecture seule, y compris ton serveur Proxmox** : l'API de Proxmox ne donne pas les températures. Les VM et conteneurs n'ont pas de capteurs. Windows n'est pas encore pris en charge.

Dans le dashboard, ouvre *Réglages → Machines suivies → + Ajouter une machine* : il te donne la commande à lancer sur la machine, puis tu recolles la ligne qu'elle affiche. Aucun redémarrage.

Ou à la main, sur Debian, Ubuntu, Proxmox ou Raspberry Pi OS (en root ou avec `sudo`) :
```bash
bash agent/install-agent-machine.sh IP_DU_SERVEUR_DASHBOARD
```
Ajoute la ligne affichée au `.env`. Sépare plusieurs machines par une virgule :
```
MACHINES='192.168.1.20|jeton1,192.168.1.21|jeton2'
```
Puis lance `docker compose up -d --force-recreate dashboard`.

L'agent (port 8098) n'exécute aucune commande à distance et ne répond qu'à l'IP du serveur du dashboard. Sur un Raspberry Pi avec Ollama, l'installateur ouvre aussi Ollama à cette seule IP : mets `OLLAMA_URL=http://IP_DU_PI:11434` pour l'utiliser dans la page IA.

### Mise à jour

À partir de la version 1.2.0, ouvre **Réglages → Mise à jour** : une pastille rouge apparaît quand une nouvelle version est sortie. Le bouton (protégé par ton PIN) télécharge la version depuis GitHub, la vérifie et redémarre le dashboard. Tes tuiles et tes réglages sont gardés, et la version précédente revient toute seule si la nouvelle plante au démarrage.

Depuis une version plus ancienne, ou quand les notes parlent de changements dans `compose.yaml` :
```bash
git pull
docker compose up -d --force-recreate
```
Pour désactiver le bouton, mets `UPDATE_REPO=` (vide) dans le `.env`.

### Astuces d'utilisation

- **Ajouter une tuile :** *+ Ajouter* sur la page Services, ou *Ajouter aux services* après avoir déployé une app depuis la bibliothèque.
- **PIN :** change-le dans *Réglages → Langue et accès*. Il est enregistré haché. Oublié ? Change `ACTION_PIN` dans le `.env` et relance : la nouvelle valeur prend le dessus.
- **Machines protégées :** ajoute l'id d'une VM/LXC dans `protectedVmids` (`config.json`) pour exiger de taper son nom avant de l'arrêter.
- **Arrêt qui bloque :** le bouton ⏻ force un arrêt net (il débloque une tâche d'arrêt coincée sur les LXC), donc un conteneur qui ignore l'arrêt gracieux s'arrête quand même.
- **Langue :** choisis-la dans *Réglages → Langue et accès* ; l'horloge prend automatiquement le format de ta région.

### Dépannage

| Symptôme | Cause | Solution |
|---|---|---|
| **502** sur une action VM/LXC | Le token admin n'a aucun droit | Décoche *Privilege Separation* sur le token (voir Configuration §1) |
| **Proxmox 500** à l'arrêt | Une tâche d'arrêt est coincée | Le bouton ⏻ force le passage ; dans Proxmox coche *Overrule active shutdown tasks* |
| **CrowdSec « aborted » / carte vide** | Le conteneur ne joint pas CrowdSec | Autorise le sous-réseau Docker dans le pare-feu ; pointe `CROWDSEC_URL` vers une IP d'hôte stable |
| **Docker 0/0** | Proxy injoignable ou socket absent | Vérifie que `docker-proxy` tourne ; l'hôte doit avoir `/var/run/docker.sock` ; voir Configuration §5 |
| **Une tuile de service est rouge** | Ce service ne répond pas sur son URL | Démarre le service, ou édite l'URL/port de la tuile |

### Architecture

```
compose.yaml            Stack Docker Compose
INSTALL.md              Guide de déploiement étape par étape (EN / FR)
CHANGELOG.md            Ce qui change à chaque version
server.js               Serveur HTTP Node.js natif (aucune dépendance npm)
public/index.html       Interface (JavaScript vanilla)
catalog.json            Catalogue d'applications (descriptions FR/EN)
config.json             Config de base (livrée avec une liste de services vide)
agent/install-agent.sh          Agent Python pour l'hôte Proxmox (installations + mises à jour)
agent/install-agent-machine.sh  Agent en lecture seule (température, disques, processeur, mémoire)
```

### Stack technique

Node.js · JavaScript vanilla · Python · Docker · Dockge · API Proxmox VE · CrowdSec · AdGuard Home

---

## Author / Auteur

**Thibault Schees** — TS Solution Tech Acadie
GitHub : [scheesthibault-debug](https://github.com/scheesthibault-debug)

## License / Licence

© 2026 Thibault Schees. **All rights reserved / Tous droits réservés.**

**EN** — This code is published publicly as a **portfolio**: you may view, study and run it for **personal, non-commercial** use. Without the author's written permission, you may **not** modify, redistribute, host publicly, sell it, or use it for commercial purposes.

**FR** — Ce code est publié **à titre de portfolio** : tu peux le consulter, l'étudier et l'exécuter pour un usage **personnel et non commercial**. Sans autorisation écrite de l'auteur, il est **interdit** de le modifier, le redistribuer, l'héberger publiquement, le vendre ou l'utiliser à des fins commerciales.

See the [LICENSE](LICENSE) file for full terms (EN/FR).
