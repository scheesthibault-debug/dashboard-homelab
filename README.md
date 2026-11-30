# Dashboard Monitoring Home Lab

**🇬🇧 [English](#-english) · 🇫🇷 [Français](#-français)**

A self-hosted dashboard to monitor a home lab (Proxmox VE, LXC/VM, Docker, AdGuard Home, misc. services). Written in **dependency-free Node.js** (native HTTP server + vanilla JavaScript), deployed via [Dockge](https://github.com/louislam/dockge).

---

## 🇬🇧 English

### Features

- **Overview** of services as customizable tiles (automatic logo, IP/port, IP masking)
- **Proxmox**: node / VM / LXC status, consoles, host & guest updates
- **Docker**: containers via a socket proxy
- **Security**: AdGuard Home integration (DNS stats, blocks) and a **world attack map** powered by CrowdSec — geolocated IPs plotted on a world map with zoom
- **Auto-discovery**: Docker containers and Proxmox VM/LXC show up as tiles with no manual config
- **App library** (~750 [community-scripts](https://community-scripts.org) + a Docker apps tab) with **FR / EN** descriptions, one-click *Deploy* and a progress bar
- **Add to services** after install (port detection + logo)
- **Bilingual UI (FR / EN)**, dark themes, background image
- Optional local AI assistant (Ollama) with preset modes

### Architecture

```
server.js               Native Node.js HTTP server (zero npm dependencies)
public/index.html       UI (vanilla JavaScript)
catalog.json            App catalog (FR/EN descriptions)
config.json             Tile configuration (ships empty)
gen.py                  Generates compose.yaml, embedding the files above
agent/install-agent.sh  Python agent to install on the Proxmox host
                        (installs + updates via API token)
```

The `compose.yaml` is **not** versioned: it is **generated** by `gen.py`, which embeds `server.js`, `index.html`, `config.json` and `catalog.json` into a single Dockge file.

### Deployment

1. Generate the compose file:
   ```bash
   python3 gen.py
   ```
2. In Dockge, create a stack and paste the contents of `compose.yaml`.
3. Copy `.env.example` → `.env` tab and fill in your values (Proxmox tokens, AdGuard…).
4. Deploy:
   ```bash
   docker compose up -d --force-recreate
   ```
5. Access: `http://YOUR_VM_IP:7575`

#### Proxmox agent (optional)

To enable the *Deploy* and *Update* buttons, install `agent/install-agent.sh` on the Proxmox host (systemd service `hl-agent`, port 8099, token auth), then set `HOST_AGENT_URL` and `HOST_AGENT_TOKEN` in `.env`.

### Security

- Secrets live **only** in Dockge's `.env`, **never** in the repo (see `.gitignore`).
- `config.json` ships **empty** (`"services": []`): add your own tiles from the UI (*Add* button) or by editing the file.

### Tech stack

Node.js · vanilla JavaScript · Python · Docker · Dockge · Proxmox VE API

---

## 🇫🇷 Français

### Fonctions

- **Vue d'ensemble** des services en tuiles personnalisables (logo automatique, IP/port, masquage des IP)
- **Proxmox** : état des nœuds, VM et LXC, consoles, mise à jour de l'hôte et des invités
- **Docker** : conteneurs via un socket proxy
- **Sécurité** : intégration AdGuard Home (stats DNS, blocages) et **carte d'attaques mondiale** via CrowdSec — IP géolocalisées sur une carte du monde avec zoom
- **Découverte automatique** : les conteneurs Docker et VM/LXC Proxmox apparaissent en tuiles sans configuration manuelle
- **Bibliothèque d'apps** (~750 scripts [community-scripts](https://community-scripts.org) + un onglet apps Docker) avec descriptions **FR / EN**, bouton *Déployer* en un clic et barre de progression
- **Ajouter aux services** après installation (détection du port + logo)
- Interface **bilingue FR / EN**, thèmes sombres, image de fond
- Assistant IA local optionnel (Ollama) avec modes prédéfinis

### Architecture

```
server.js               Serveur HTTP Node.js natif (aucune dépendance npm)
public/index.html       Interface (JavaScript vanilla)
catalog.json            Catalogue d'applications (descriptions FR/EN)
config.json             Configuration des tuiles (livré vide)
gen.py                  Génère compose.yaml en embarquant les fichiers ci-dessus
agent/install-agent.sh  Agent Python à installer sur l'hôte Proxmox
                        (installations + mises à jour via API token)
```

Le `compose.yaml` n'est pas versionné : il est **généré** par `gen.py`, qui embarque `server.js`, `index.html`, `config.json` et `catalog.json` dans un seul fichier Dockge.

### Déploiement

1. Génère le compose :
   ```bash
   python3 gen.py
   ```
2. Dans Dockge, crée une stack et colle le contenu de `compose.yaml`.
3. Copie `.env.example` → onglet `.env` et remplis les valeurs (tokens Proxmox, AdGuard…).
4. Déploie :
   ```bash
   docker compose up -d --force-recreate
   ```
5. Accès : `http://IP_DE_LA_VM:7575`

#### Agent Proxmox (optionnel)

Pour activer les boutons *Déployer* et *Mettre à jour*, installe `agent/install-agent.sh` sur l'hôte Proxmox (service systemd `hl-agent`, port 8099, authentification par token), puis renseigne `HOST_AGENT_URL` et `HOST_AGENT_TOKEN` dans le `.env`.

### Sécurité

- Les secrets vivent uniquement dans le `.env` de Dockge, **jamais** dans le dépôt (voir `.gitignore`).
- `config.json` est livré **vide** (`"services": []`) : ajoute tes propres tuiles depuis l'interface (bouton *Ajouter*) ou en éditant ce fichier.

### Stack technique

Node.js · JavaScript vanilla · Python · Docker · Dockge · API Proxmox VE

---

## Author / Auteur

**Thibault Schees** — TS Solution Tech Acadie
GitHub : [scheesthibault-debug](https://github.com/scheesthibault-debug)

## License / Licence

© 2026 Thibault Schees. **All rights reserved / Tous droits réservés.**

**EN** — This code is published publicly as a **portfolio**: you may view, study and run it for **personal, non-commercial** use. Without the author's written permission, you may **not** modify, redistribute, host publicly, sell it, or use it for commercial purposes.

**FR** — Ce code est publié **à titre de portfolio** : tu peux le consulter, l'étudier et l'exécuter pour un usage **personnel et non commercial**. Sans autorisation écrite de l'auteur, il est **interdit** de le modifier, le redistribuer, l'héberger publiquement, le vendre ou l'utiliser à des fins commerciales.

See the [LICENSE](LICENSE) file for full terms (EN/FR).
