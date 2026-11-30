# Dashboard Monitoring Home Lab
# Copyright (c) 2026 Thibault Schees — TS Solution Tech Acadie. Tous droits réservés.
# Usage personnel non commercial uniquement. Interdit de modifier, redistribuer
# ou vendre sans autorisation écrite. Voir le fichier LICENSE.
import json, os
def blk(name, path):
    t=open(path,encoding='utf-8').read().replace('$','$$')
    ind='\n'.join(('        '+l if l.strip() else '') for l in t.split('\n'))
    return f"  {name}:\n    content: |\n{ind}\n"
head='''# Dashboard Monitoring Home Lab (Dockge)
# Genere par gen.py — ne pas editer compose.yaml a la main.
# Mets les secrets dans le .env de Dockge (voir .env.example), jamais ici.
services:
  dashboard:
    container_name: dashboard-homelab
    image: node:22-alpine
    restart: unless-stopped
    working_dir: /app
    command: ["node", "/app/server.js"]
    ports:
      - "7575:7575"
    environment:
      - PORT=7575
      - DOCKER_URL=http://docker-proxy:2375
      - PVE_URL=${PVE_URL:-}
      - PVE_TOKEN_ID=${PVE_TOKEN_ID:-}
      - PVE_TOKEN_SECRET=${PVE_TOKEN_SECRET:-}
      - OLLAMA_URL=${OLLAMA_URL:-}
      - SEARXNG_URL=${SEARXNG_URL:-}
      - ACTION_PIN=${ACTION_PIN:-}
      - PVE_ADMIN_TOKEN_ID=${PVE_ADMIN_TOKEN_ID:-}
      - PVE_ADMIN_TOKEN_SECRET=${PVE_ADMIN_TOKEN_SECRET:-}
      - PVE_UI_USER=${PVE_UI_USER:-}
      - PVE_UI_PASS=${PVE_UI_PASS:-}
      - HOST_AGENT_URL=${HOST_AGENT_URL:-}
      - HOST_AGENT_TOKEN=${HOST_AGENT_TOKEN:-}
      - ADGUARD_URL=${ADGUARD_URL:-}
      - ADGUARD_USER=${ADGUARD_USER:-}
      - ADGUARD_PASS=${ADGUARD_PASS:-}
      - CROWDSEC_URL=${CROWDSEC_URL:-}
      - CROWDSEC_KEY=${CROWDSEC_KEY:-}
      - NODE_TLS_REJECT_UNAUTHORIZED=0
      - DATA_DIR=/data
    volumes:
      - dashboard-data:/data
    configs:
      - source: server_js
        target: /app/server.js
        mode: 0444
      - source: config_json
        target: /app/config.json
        mode: 0444
      - source: index_html
        target: /app/public/index.html
        mode: 0444
      - source: catalog_json
        target: /app/catalog.json
        mode: 0444
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL

volumes:
  dashboard-data:

configs:
'''
# Reseau Docker externe optionnel : EXTERNAL_NET=nom_du_reseau python3 gen.py
# (utile pour partager le reseau d'un socket-proxy Docker deja existant)
net=os.environ.get('EXTERNAL_NET','').strip()
if net:
    head=head.replace('    cap_drop:\n      - ALL\n','    cap_drop:\n      - ALL\n    networks:\n      - '+net+'\n')
    head=head.replace('\nconfigs:\n','\nnetworks:\n  '+net+':\n    external: true\n\nconfigs:\n')
out=head+blk('server_js','server.js')+blk('config_json','config.json')+blk('index_html','public/index.html')+blk('catalog_json','catalog.json')
open('compose.yaml','w',encoding='utf-8').write(out)
open('.env.example','w').write('''# Copie ces lignes dans l'onglet .env de Dockge, puis remplis les valeurs.
# NE PAS committer le vrai .env (voir .gitignore).

ACTION_PIN=choisis-un-pin-long

# Proxmox VE (lecture)
PVE_URL=https://TON_IP_PROXMOX:8006
PVE_TOKEN_ID=root@pam!mon-token
PVE_TOKEN_SECRET=

# Gestion des VM/LXC (jeton d'ecriture, optionnel)
PVE_ADMIN_TOKEN_ID=root@pam!mon-token-admin
PVE_ADMIN_TOKEN_SECRET=

# Page Securite / connexion UI Proxmox
PVE_UI_USER=
PVE_UI_PASS=

# Agent de deploiement (install-agent.sh sur l'hote Proxmox)
HOST_AGENT_URL=
HOST_AGENT_TOKEN=

# AdGuard Home
ADGUARD_URL=http://TON_IP_DOCKER:8081
ADGUARD_USER=
ADGUARD_PASS=

# CrowdSec (carte d'attaques) : LAPI + cle bouncer (cscli bouncers add dashboard)
CROWDSEC_URL=http://TON_IP:8080
CROWDSEC_KEY=

# Optionnel (IA locale)
OLLAMA_URL=
SEARXNG_URL=
''')
