# Installation — Dashboard Homelab

**🇬🇧 English** · **🇫🇷 Français**

---

## 🇬🇧 English

### What you need

- A Linux server that stays on, with Docker and Docker Compose ([official install guide](https://docs.docker.com/engine/install/))
- Optional: [Dockge](https://github.com/louislam/dockge)
- Optional integrations: Proxmox VE, AdGuard Home, CrowdSec

### Install

```bash
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab

cp .env.example .env
# Edit .env: set ACTION_PIN to your own code (8+ characters). The rest is optional.

docker compose up -d
```

Open: **`http://YOUR_SERVER_IP:7575`**

The dashboard starts empty. Add tiles from the UI with **+ Add**.

### Dockge

1. Clone (or copy) this folder on the host.
2. Create a stack that points to that folder.
3. Put the same values as `.env.example` in Dockge’s **.env** tab.
4. Deploy the stack.

### Files that must stay together

```
dashboard-homelab/
  compose.yaml
  server.js
  config.json
  catalog.json
  public/
  .env
```

### Docker

The stack includes its own `docker-proxy` (`tecnativa/docker-socket-proxy`) on an internal network.  
No external network (like a shared n8n network) is required.

Optional: set `DOCKER_URL` in `.env` if you prefer another proxy.

### Update

The easy way: **Settings → Update** in the dashboard. By hand:

```bash
cd dashboard-homelab
git pull
docker compose up -d --force-recreate
```

More detail (tokens, CrowdSec, agent): see [README.md](README.md).

---

## 🇫🇷 Français

### Prérequis

- Un serveur Linux qui reste allumé, avec Docker et Docker Compose ([guide d'installation officiel](https://docs.docker.com/engine/install/))
- Optionnel : [Dockge](https://github.com/louislam/dockge)
- Optionnel : Proxmox VE, AdGuard Home, CrowdSec

### Installation

```bash
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab

cp .env.example .env
# Dans .env : mets ton propre code dans ACTION_PIN (8 caractères ou plus). Le reste est facultatif.

docker compose up -d
```

Accès : **`http://IP_DU_SERVEUR:7575`**

Le dashboard démarre vide. Ajoute tes tuiles avec **+ Ajouter**.

### Dockge

1. Clone (ou copie) ce dossier sur l’hôte.
2. Crée une stack qui pointe vers ce dossier.
3. Mets les valeurs de `.env.example` dans l’onglet **.env** de Dockge.
4. Déploie.

### Fichiers à garder ensemble

```
dashboard-homelab/
  compose.yaml
  server.js
  config.json
  catalog.json
  public/
  .env
```

### Docker

La stack inclut son propre `docker-proxy` (`tecnativa/docker-socket-proxy`) sur un réseau interne.  
Aucun réseau externe (ex. réseau n8n partagé) n’est requis.

Optionnel : définis `DOCKER_URL` dans `.env` si tu veux un autre proxy.

### Mise à jour

Le plus simple : **Réglages → Mise à jour** dans le dashboard. À la main :

```bash
cd dashboard-homelab
git pull
docker compose up -d --force-recreate
```

Détails (tokens, CrowdSec, agent) : voir [README.md](README.md).
