# Dashboard Monitoring Home Lab

Tableau de bord auto-hébergé pour superviser un home lab (Proxmox VE, LXC/VM, Docker, AdGuard Home, services divers). Écrit en **Node.js sans aucune dépendance** (serveur HTTP natif + JavaScript vanilla), déployé via [Dockge](https://github.com/louislam/dockge).

## Fonctions

- **Vue d'ensemble** des services en tuiles personnalisables (logo automatique, IP/port, masquage des IP)
- **Proxmox** : état des nœuds, VM et LXC, consoles, mise à jour de l'hôte et des invités
- **Docker** : conteneurs via un socket proxy
- **Sécurité** : intégration AdGuard Home (stats DNS, blocages) et **carte d'attaques mondiale** via CrowdSec — IP géolocalisées sur une carte du monde
- **Découverte automatique** : les conteneurs Docker et VM/LXC Proxmox apparaissent en tuiles sans configuration manuelle
- **Bibliothèque d'apps** (~750 scripts [community-scripts](https://community-scripts.org)) avec descriptions **FR / EN**, bouton *Déployer* en un clic et barre de progression
- **Ajouter aux services** après installation (détection du port + logo)
- Interface **bilingue FR / EN**, thèmes sombres, image de fond
- Assistant IA local optionnel (Ollama) avec modes prédéfinis

## Architecture

```
server.js            Serveur HTTP Node.js natif (aucune dépendance npm)
public/index.html    Interface (JavaScript vanilla)
catalog.json         Catalogue d'applications (descriptions FR/EN)
config.json          Configuration des tuiles (exemple à adapter)
gen.py               Génère compose.yaml en embarquant les fichiers ci-dessus
agent/install-agent.sh  Agent Python à installer sur l'hôte Proxmox
                        (installations + mises à jour via API token)
```

Le `compose.yaml` n'est pas versionné : il est **généré** par `gen.py`, qui embarque `server.js`, `index.html`, `config.json` et `catalog.json` dans un seul fichier Dockge.

## Déploiement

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

### Agent Proxmox (optionnel)

Pour activer les boutons *Déployer* et *Mettre à jour*, installe `agent/install-agent.sh` sur l'hôte Proxmox (service systemd `hl-agent`, port 8099, authentification par token), puis renseigne `HOST_AGENT_URL` et `HOST_AGENT_TOKEN` dans le `.env`.

## Sécurité

- Les secrets vivent uniquement dans le `.env` de Dockge, **jamais** dans le dépôt (voir `.gitignore`).
- `config.json` est livré **vide** (`"services": []`) : ajoute tes propres tuiles depuis l'interface (bouton *Ajouter*) ou en éditant ce fichier.

## Stack technique

Node.js · JavaScript vanilla · Python · Docker · Dockge · API Proxmox VE

---

Projet personnel — code publié à titre de démonstration.
