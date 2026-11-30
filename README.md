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
- [Configuration](#configuration) — Proxmox · AdGuard · CrowdSec · Agent · Shared network
- [Usage tips](#usage-tips)
- [Troubleshooting](#troubleshooting)
- [Architecture](#architecture)
- [Tech stack](#tech-stack)

### Overview

This dashboard gives you a single pane of glass over a home lab: your services as clickable tiles, the live state of your Proxmox nodes/VMs/LXCs, your Docker containers, and a security page with AdGuard DNS stats and a **geolocated CrowdSec attack map**. Everything is driven by a tiny Node.js server with **zero npm dependencies** — the whole app (server, UI, catalog) is embedded into a single `compose.yaml` file.

### Features

- **Overview** — services as customizable tiles (automatic logo, IP/port, optional IP masking)
- **Proxmox** — node / VM / LXC status, start · stop · restart, consoles, snapshots, backups, clone, host & guest updates
- **Docker** — containers via a read-only socket proxy
- **Security** — AdGuard Home (DNS stats, blocked domains) and a **world attack map** powered by CrowdSec: geolocated attacker IPs on a zoomable map
- **App library** — ~750 [community-scripts](https://community-scripts.org) + a Docker apps tab, bilingual FR/EN descriptions, one-click *Deploy* with a progress bar
- **Add to services** — detect a freshly installed app's port + logo and add it as a tile
- **Bilingual UI (FR / EN)**, dark themes, background image
- Optional local AI assistant (Ollama) with preset modes

### Requirements

- A server with **Docker** installed
- **[Dockge](https://github.com/louislam/dockge)** (recommended stack manager) — optional
- **Python 3** (to generate the compose file)
- Optional, for the matching modules: **Proxmox VE**, **AdGuard Home**, **CrowdSec**

### Quick start

```bash
# 1. Get the code
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab

# 2. Generate the all-in-one compose file
python3 gen.py

# 3. Create your .env from the example and fill in your values
cp .env.example .env     # then edit .env

# 4. Deploy (in Dockge: paste compose.yaml into a new stack, or:)
docker compose up -d --force-recreate
```

Then open **`http://YOUR_SERVER_IP:7575`**. The dashboard starts **empty** — add your own tiles from the UI (**+ Add**).

> `compose.yaml` is **generated**, not versioned (it embeds `server.js`, `index.html`, `config.json` and `catalog.json`). Re-run `python3 gen.py` after any update.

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

Install `agent/install-agent.sh` on the Proxmox host (systemd service `hl-agent`, port 8099, token auth), then:
```
HOST_AGENT_URL=http://YOUR_PROXMOX_IP:8099
HOST_AGENT_TOKEN=your_agent_token
```

#### 5. Advanced — share an existing Docker network

If your Docker socket-proxy (or other services) lives on a **specific Docker network**, generate the compose so the dashboard joins that same network — so it can reach `docker-proxy` by name and keep a stable gateway:
```bash
EXTERNAL_NET=my-proxy-network python3 gen.py
```
Leave `EXTERNAL_NET` unset for a standard default-network deployment.

### Usage tips

- **Add a tile:** *+ Add* on the Services page, or use *Add to services* after deploying an app from the library.
- **Protected machines:** add a VM/LXC id to `protectedVmids` in `config.json` to require typing its name before stopping it.
- **Stop that hangs:** the ⏻ stop button forces a clean stop (it overrules a stuck shutdown task on LXCs), so a container that ignores a graceful shutdown still stops.
- **Language:** toggle FR/EN from the top bar; the clock uses your browser's regional format automatically.

### Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| **502** on a VM/LXC action | Admin token has no rights | Uncheck *Privilege Separation* on the token (see Configuration §1) |
| **Proxmox 500** on stop | A shutdown task is stuck | The ⏻ button now forces past it; in Proxmox UI tick *Overrule active shutdown tasks* |
| **CrowdSec "aborted" / map empty** | Container can't reach CrowdSec | Allow the Docker subnet in the firewall; point `CROWDSEC_URL` at a stable host IP |
| **Docker 0/0 after redeploy** | Container landed on a new network | Deploy with `EXTERNAL_NET=<your docker-proxy network>` (see Configuration §5) |
| **A service tile is red** | That service isn't answering on its URL | Start the service, or edit the tile's URL/port |

### Architecture

```
server.js               Native Node.js HTTP server (zero npm dependencies)
public/index.html       UI (vanilla JavaScript)
catalog.json            App catalog (FR/EN descriptions)
config.json             Base config (ships with an empty services list)
gen.py                  Generates compose.yaml, embedding the files above
agent/install-agent.sh  Python agent for the Proxmox host (installs + updates)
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
- [Configuration](#configuration-1) — Proxmox · AdGuard · CrowdSec · Agent · Réseau partagé
- [Astuces d'utilisation](#astuces-dutilisation)
- [Dépannage](#dépannage)
- [Architecture](#architecture-1)
- [Stack technique](#stack-technique)

### Présentation

Ce dashboard offre une vue unique sur ton home lab : tes services en tuiles cliquables, l'état en direct de tes nœuds/VM/LXC Proxmox, tes conteneurs Docker, et une page sécurité avec les stats DNS d'AdGuard et une **carte d'attaques CrowdSec géolocalisée**. Le tout repose sur un petit serveur Node.js **sans aucune dépendance npm** — toute l'app (serveur, interface, catalogue) est embarquée dans un seul `compose.yaml`.

### Fonctions

- **Vue d'ensemble** — services en tuiles personnalisables (logo auto, IP/port, masquage des IP en option)
- **Proxmox** — état des nœuds / VM / LXC, démarrer · arrêter · redémarrer, consoles, snapshots, sauvegardes, clone, mises à jour hôte & invités
- **Docker** — conteneurs via un socket-proxy en lecture seule
- **Sécurité** — AdGuard Home (stats DNS, domaines bloqués) et une **carte d'attaques mondiale** via CrowdSec : IP des attaquants géolocalisées sur une carte avec zoom
- **Bibliothèque d'apps** — ~750 scripts [community-scripts](https://community-scripts.org) + un onglet apps Docker, descriptions bilingues FR/EN, bouton *Déployer* en un clic avec barre de progression
- **Ajouter aux services** — détecte le port + logo d'une app fraîchement installée et l'ajoute en tuile
- Interface **bilingue FR / EN**, thèmes sombres, image de fond
- Assistant IA local optionnel (Ollama) avec modes prédéfinis

### Prérequis

- Un serveur avec **Docker** installé
- **[Dockge](https://github.com/louislam/dockge)** (gestionnaire de stacks recommandé) — optionnel
- **Python 3** (pour générer le compose)
- Optionnel, pour les modules correspondants : **Proxmox VE**, **AdGuard Home**, **CrowdSec**

### Démarrage rapide

```bash
# 1. Récupérer le code
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab

# 2. Générer le compose tout-en-un
python3 gen.py

# 3. Créer ton .env à partir de l'exemple et remplir tes valeurs
cp .env.example .env     # puis édite .env

# 4. Déployer (dans Dockge : colle compose.yaml dans une nouvelle stack, ou :)
docker compose up -d --force-recreate
```

Puis ouvre **`http://IP_DE_TON_SERVEUR:7575`**. Le dashboard démarre **vide** — ajoute tes propres tuiles depuis l'interface (**+ Ajouter**).

> `compose.yaml` est **généré**, pas versionné (il embarque `server.js`, `index.html`, `config.json` et `catalog.json`). Relance `python3 gen.py` après chaque mise à jour.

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

Installe `agent/install-agent.sh` sur l'hôte Proxmox (service systemd `hl-agent`, port 8099, authentification par token), puis :
```
HOST_AGENT_URL=http://IP_DE_TON_PROXMOX:8099
HOST_AGENT_TOKEN=ton_token_agent
```

#### 5. Avancé — partager un réseau Docker existant

Si ton socket-proxy Docker (ou d'autres services) vit sur un **réseau Docker spécifique**, génère le compose pour que le dashboard rejoigne ce même réseau — ainsi il joint `docker-proxy` par son nom et garde une passerelle stable :
```bash
EXTERNAL_NET=mon-reseau-proxy python3 gen.py
```
Laisse `EXTERNAL_NET` vide pour un déploiement standard (réseau par défaut).

### Astuces d'utilisation

- **Ajouter une tuile :** *+ Ajouter* sur la page Services, ou *Ajouter aux services* après avoir déployé une app depuis la bibliothèque.
- **Machines protégées :** ajoute l'id d'une VM/LXC dans `protectedVmids` (`config.json`) pour exiger de taper son nom avant de l'arrêter.
- **Arrêt qui bloque :** le bouton ⏻ force un arrêt net (il débloque une tâche d'arrêt coincée sur les LXC), donc un conteneur qui ignore l'arrêt gracieux s'arrête quand même.
- **Langue :** bascule FR/EN depuis la barre du haut ; l'horloge prend automatiquement le format de ta région.

### Dépannage

| Symptôme | Cause | Solution |
|---|---|---|
| **502** sur une action VM/LXC | Le token admin n'a aucun droit | Décoche *Privilege Separation* sur le token (voir Configuration §1) |
| **Proxmox 500** à l'arrêt | Une tâche d'arrêt est coincée | Le bouton ⏻ force le passage ; dans Proxmox coche *Overrule active shutdown tasks* |
| **CrowdSec « aborted » / carte vide** | Le conteneur ne joint pas CrowdSec | Autorise le sous-réseau Docker dans le pare-feu ; pointe `CROWDSEC_URL` vers une IP d'hôte stable |
| **Docker 0/0 après un redéploiement** | Le conteneur a changé de réseau | Déploie avec `EXTERNAL_NET=<réseau de ton docker-proxy>` (voir Configuration §5) |
| **Une tuile de service est rouge** | Ce service ne répond pas sur son URL | Démarre le service, ou édite l'URL/port de la tuile |

### Architecture

```
server.js               Serveur HTTP Node.js natif (aucune dépendance npm)
public/index.html       Interface (JavaScript vanilla)
catalog.json            Catalogue d'applications (descriptions FR/EN)
config.json             Config de base (livrée avec une liste de services vide)
gen.py                  Génère compose.yaml en embarquant les fichiers ci-dessus
agent/install-agent.sh  Agent Python pour l'hôte Proxmox (installations + mises à jour)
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
