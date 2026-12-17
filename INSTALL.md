# Installation — Dashboard Monitoring Home Lab

**🇬🇧 [English](#-english) · 🇫🇷 [Français](#-français)**

---

## 🇬🇧 English

This is how I deploy my dashboard, step by step. **Steps 1 to 3 are enough to get started.** The rest is optional: add it when you need it.

- [1. What you need](#1-what-you-need)
- [2. Install the dashboard](#2-install-the-dashboard)
- [3. First start](#3-first-start)
- [4. Connect Proxmox](#4-connect-proxmox)
- [5. See temperatures](#5-see-temperatures)
- [6. Install apps from the dashboard](#6-install-apps-from-the-dashboard)
- [7. Add more computers (cluster)](#7-add-more-computers-cluster)
- [8. Security: AdGuard and CrowdSec](#8-security-adguard-and-crowdsec)
- [9. Use it from your phone or away from home](#9-use-it-from-your-phone-or-away-from-home)
- [10. Update, back up, remove](#10-update-back-up-remove)
- [11. Put it on a rack touchscreen (optional)](#11-put-it-on-a-rack-touchscreen-optional)

### 1. What you need

- A **Linux server that stays on**, with Docker and Docker Compose ([official guide](https://docs.docker.com/engine/install/)) and `git`. Mine is an Ubuntu VM on Proxmox, on a small NUC.
- Any device with a browser to use it: Windows, Mac, phone. **There is nothing to install on it.**
- Optional: [Dockge](https://github.com/louislam/dockge), Proxmox VE, AdGuard Home, CrowdSec, Ollama.

### 2. Install the dashboard

On the server:

```bash
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab
cp .env.example .env
nano .env
```

In `.env`, fill in **one line only**: your own PIN, 8 characters or more. It protects every action (start, stop, delete, install).

```
ACTION_PIN=your-own-code
```

Then start it:

```bash
docker compose up -d
```

**With Dockge:** clone the project into your stacks folder, put the content of `.env.example` in the **.env** tab, fill in the PIN and deploy.

### 3. First start

1. Open `http://YOUR_SERVER_IP:7575`.
2. The dashboard starts empty, which is normal. In **Services**, use **+ Add** to create your tiles.
3. In **Settings**, choose the language, one of the six styles and a background image.
4. In **AI → Doctor**, run the check: it lists what to protect and how.

Page not opening? Run `docker compose logs dashboard`.

### 4. Connect Proxmox

I use two API tokens: one to read, one to act. In Proxmox, **Datacenter → Permissions → API Tokens → Add**, create `root@pam!dashboard` and `root@pam!dashboard-admin`.

> ⚠️ The **Privilege Separation** box is checked by default, and the token then has **no rights**. This one cost me time. The simple way is to uncheck it. The stricter way is in the [README](README.md#1-proxmox-ve--read-token-status--admin-token-actions).

```
PVE_URL=https://YOUR_PROXMOX_IP:8006
PVE_TOKEN_ID=root@pam!dashboard
PVE_TOKEN_SECRET=...
PVE_ADMIN_TOKEN_ID=root@pam!dashboard-admin
PVE_ADMIN_TOKEN_SECRET=...
```

After each change in `.env`, run `docker compose up -d` again.

### 5. See temperatures

Proxmox does not give temperatures through its API, and a VM cannot read the sensors. So I added a small **read-only agent**. It goes on each **physical** computer, including the Proxmox server itself.

1. In the dashboard: **Instances → + Machine** (or **Settings → Monitored machines**).
2. Choose **Proxmox** or **Other Linux**, enter the address of the dashboard server and copy the command.
3. Run it on the machine. In Proxmox: click the server on the left, then **Shell**.
4. Copy the whole `MACHINES=...` line it prints, paste it in the dashboard, then **Test and add**.

That line holds a secret code: keep it out of screenshots. The agent runs no remote commands and only answers the dashboard's address.

### 6. Install apps from the dashboard

The library can install containers on Proxmox in one click, with the [community-scripts](https://community-scripts.org). This needs a second agent. In the Proxmox **Shell**:

```bash
curl -fsSLO https://raw.githubusercontent.com/scheesthibault-debug/dashboard-homelab/main/agent/install-agent.sh
bash install-agent.sh
```

Copy the two lines it prints into `.env`, then `docker compose up -d`.

> ⚠️ This agent works as **root** on your Proxmox server. Install it only if you want these buttons, and never share its token.

Docker apps from the library are different: you copy the compose file into Dockge.

### 7. Add more computers (cluster)

![Choosing the computer](docs/choose-computer-en.jpg)
*Made-up data.*

| Computer | How to connect it | What you get |
|---|---|---|
| Server that runs apps | Install Proxmox, join the cluster | Everything: VMs, LXCs, start, stop, install |
| NAS, Raspberry Pi, plain Linux | **+ Machine** (step 5) | Temperature, disks, memory, containers |
| Windows PC, phone, Mac | Just a browser | You manage everything from it |

**Create the cluster**

1. Back up your current VMs and containers first.
2. Install Proxmox on the new computer: **this erases its disk**. Use the same major version, a unique name and a fixed IP address.
3. On the first server: **Datacenter → Cluster → Create Cluster**, then **Join Information** and copy the text.
4. On the new one: **Datacenter → Cluster → Join Cluster** and paste it. It must not contain any VM or container yet.
5. If you installed the agent of step 6 before version 1.5.0, run its two commands again on the same server. One server is enough: it reaches the others through the cluster.

The new computer appears in the dashboard by itself. Every install screen then asks **which computer** to use, shows the free memory of each one and blocks those that are off.

**Good to know**
- More than half of the servers must stay on, otherwise Proxmox blocks changes. Aim for three, or add a [QDevice](https://pve.proxmox.com/wiki/Cluster_Manager) (a Raspberry Pi can do it) when you have two.
- A cluster does not copy your data. Keep backups.
- So far I have tested this choice on a simulated cluster, not on several real servers. Start with a small app, and tell me if something goes wrong.

### 8. Security: AdGuard and CrowdSec

**AdGuard Home** shows blocked ads and dangerous sites. Fill in `ADGUARD_URL`, `ADGUARD_USER` and `ADGUARD_PASS`. If the counter stays at 0, your devices are not using AdGuard as their DNS.

**CrowdSec** fills the world map. The dots are addresses on the CrowdSec list. They are not all people who tried to get into your home.

```bash
sudo cscli bouncers add dashboard     # copy the key
```
```
CROWDSEC_URL=http://YOUR_SERVER_IP:8080
CROWDSEC_KEY=the_key
```

> ⚠️ **The map shows, it does not block.** To block, you need the CrowdSec *firewall bouncer*. Mine was installed but did nothing: CrowdSec was on another port. Check with:
> ```bash
> sudo cscli bouncers list
> ```
> If the **Last API pull** column is empty for `cs-firewall-bouncer`, fix `api_url` in `/etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml` (same port as CrowdSec), then run `sudo systemctl restart crowdsec-firewall-bouncer`.

### 9. Use it from your phone or away from home

The dashboard works in the browser of your phone. **Do not open port 7575 on your router.** From outside, use a VPN such as Tailscale, or a reverse proxy with HTTPS and a login in front (Cloudflare Access, Authentik).

### 10. Update, back up, remove

**Update:** **Settings → Update**. The button downloads the new version, checks it and restarts. If it crashes at startup, the previous one comes back by itself. By hand:

```bash
git pull
docker compose up -d --force-recreate
```

**Back up:** keep a copy of `.env` in a safe place (it holds your secrets) and of the Docker volume `dashboard-data`, which holds your tiles and settings.

**Remove:** `docker compose down` stops the dashboard and keeps your data. Adding `-v` also deletes the data. To stop the agents:

```bash
sudo systemctl disable --now rpi-agent rpi-docker-etat   # temperature agent
systemctl disable --now hl-agent                         # install agent, on Proxmox
```

More detail and troubleshooting: [README.md](README.md). What changed in each version: [CHANGELOG.md](CHANGELOG.md).

### 11. Put it on a rack touchscreen (optional)

![Rack screen](docs/rack-screen-en.jpg)

**In a browser, on any screen:** **Settings → Rack screen → Open**. Pick the style and the time between pages there, then open the address it gives you on the tablet or TV. Tap to change page.

**Actions by touch:** they are off by default. Turn on **Allow actions** to start, stop and restart apps from the screen. The PIN is asked for with an on-screen keyboard and is not kept. After 3 minutes without a touch, the screen goes back to the rack view. Anyone in front of the screen can read your machine names, so think about where you put it.

**Keep it local:** if you open the dashboard through a domain name, type the local address of your server (for example `http://192.168.1.10:7575`) under **Local address of the server** and save. The address for the screen then uses it.

**Standby:** the **Standby** button, in Settings or on the screen, shows a moving logo instead of your machines. The PIN is needed to turn it back on. **Automatic standby** does it after the time you choose. It hides the view, but it does not cut the power of the screen, and it does not replace a login on your network.

**No Raspberry Pi?** You do not need one. A tablet, an old phone, a laptop or a smart TV with a browser is enough: open the address on it. A mini PC with Debian also works with the script below. Nothing more has to be installed on the main server.

**Plug in the screen:** it needs two cables, HDMI for the picture and USB for touch. Plug both into a Raspberry Pi or a mini PC. Some screens also need their own power supply.

**Start by itself at boot:** on that Raspberry Pi or mini PC (Raspberry Pi OS or Debian):

```bash
curl -fsSLO https://raw.githubusercontent.com/scheesthibault-debug/dashboard-homelab/main/agent/install-rack-screen.sh
sudo bash install-rack-screen.sh 'PASTE THE ADDRESS FROM SETTINGS HERE'
```

Keep the quotes, and use the local address of the dashboard (`http://192.168.1.10:7575/#rack?...`), not one behind a login page. To remove it: `sudo bash install-rack-screen.sh --remove`.

**If the device has a desktop:** add `--sans-bureau` at the end. The dashboard then takes the place of the desktop at startup, which also frees memory. The desktop stays installed, and `--remove` brings it back. To **keep both open**, use `--avec-bureau` instead: with a keyboard, Ctrl+Alt+F1 shows the dashboard and Ctrl+Alt+F7 the desktop. Over SSH: `sudo ecran dashboard`, `sudo ecran bureau` (desktop) or `sudo ecran console`.

**Several screens plugged in?** The dashboard goes to the smallest one, and the others go black while it is shown. To choose another, add for example `--ecran=HDMI-A-1`.

**Live firewall blocks (optional):** on the machine where `crowdsec-firewall-bouncer` runs, set `deny_log: true` in `/etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml`, restart the bouncer, and install the machine agent there. Each blocked packet is then written to the system log, which uses a little more disk.

**On a Proxmox server (NUC, Dell, Lenovo...):** plug the screen into that server, run the same command in its shell without `sudo`, and add `--proxmox` at the end. The HDMI screen then shows the dashboard instead of the Proxmox text console. The Proxmox web page (port 8006) does not change. With a keyboard, Ctrl+Alt+F2 gives you the console back, and Ctrl+Alt+F1 returns to the dashboard. The browser is limited to 900 MB so your VMs keep their memory. A separate device stays the safest choice. Do not use it if the graphics card is passed to a VM.

> I have not tested this script on a real touchscreen yet. I checked the view at 1280×400, 1920×480, 1024×600 and 800×480.

---

## 🇫🇷 Français

Voici comment je déploie mon dashboard, étape par étape. **Les étapes 1 à 3 suffisent pour commencer.** Le reste est facultatif : ajoute-le quand tu en as besoin.

- [1. Ce qu'il te faut](#1-ce-quil-te-faut)
- [2. Installer le dashboard](#2-installer-le-dashboard)
- [3. Premier démarrage](#3-premier-démarrage)
- [4. Connecter Proxmox](#4-connecter-proxmox)
- [5. Voir les températures](#5-voir-les-températures)
- [6. Installer des applications depuis le dashboard](#6-installer-des-applications-depuis-le-dashboard)
- [7. Ajouter d'autres ordinateurs (cluster)](#7-ajouter-dautres-ordinateurs-cluster)
- [8. Sécurité : AdGuard et CrowdSec](#8-sécurité--adguard-et-crowdsec)
- [9. L'utiliser sur téléphone ou hors de la maison](#9-lutiliser-sur-téléphone-ou-hors-de-la-maison)
- [10. Mettre à jour, sauvegarder, enlever](#10-mettre-à-jour-sauvegarder-enlever)
- [11. Le mettre sur un écran tactile de rack (optionnel)](#11-le-mettre-sur-un-écran-tactile-de-rack-optionnel)

### 1. Ce qu'il te faut

- Un **serveur Linux qui reste allumé**, avec Docker et Docker Compose ([guide officiel](https://docs.docker.com/engine/install/)) et `git`. Le mien est une VM Ubuntu sur Proxmox, dans un petit NUC.
- N'importe quel appareil avec un navigateur pour l'utiliser : Windows, Mac, téléphone. **Il n'y a rien à installer dessus.**
- Facultatif : [Dockge](https://github.com/louislam/dockge), Proxmox VE, AdGuard Home, CrowdSec, Ollama.

### 2. Installer le dashboard

Sur le serveur :

```bash
git clone https://github.com/scheesthibault-debug/dashboard-homelab.git
cd dashboard-homelab
cp .env.example .env
nano .env
```

Dans `.env`, remplis **une seule ligne** : ton propre PIN, 8 caractères ou plus. Il protège toutes les actions (démarrer, arrêter, supprimer, installer).

```
ACTION_PIN=ton-propre-code
```

Puis démarre :

```bash
docker compose up -d
```

**Avec Dockge :** clone le projet dans ton dossier de stacks, mets le contenu de `.env.example` dans l'onglet **.env**, remplis le PIN et déploie.

### 3. Premier démarrage

1. Ouvre `http://IP_DE_TON_SERVEUR:7575`.
2. Le dashboard démarre vide, c'est normal. Dans **Services**, crée tes tuiles avec **+ Ajouter**.
3. Dans **Réglages**, choisis la langue, un des six styles et une image de fond.
4. Dans **IA → Docteur**, lance l'analyse : elle te dit quoi protéger et comment.

La page ne s'ouvre pas ? Lance `docker compose logs dashboard`.

### 4. Connecter Proxmox

J'utilise deux jetons API : un pour lire, un pour agir. Dans Proxmox, **Datacenter → Permissions → API Tokens → Add**, crée `root@pam!dashboard` et `root@pam!dashboard-admin`.

> ⚠️ La case **Privilege Separation** est cochée par défaut, et le jeton n'a alors **aucun droit**. Ce piège m'a fait perdre du temps. Le plus simple est de la décocher. La méthode plus stricte est dans le [README](README.md#1-proxmox-ve--token-de-lecture-état--token-admin-actions).

```
PVE_URL=https://IP_DE_TON_PROXMOX:8006
PVE_TOKEN_ID=root@pam!dashboard
PVE_TOKEN_SECRET=...
PVE_ADMIN_TOKEN_ID=root@pam!dashboard-admin
PVE_ADMIN_TOKEN_SECRET=...
```

Après chaque changement dans `.env`, relance `docker compose up -d`.

### 5. Voir les températures

Proxmox ne donne pas les températures par son API, et une VM ne peut pas lire les capteurs. J'ai donc ajouté un petit **agent en lecture seule**. Il s'installe sur chaque ordinateur **physique**, y compris le serveur Proxmox lui-même.

1. Dans le dashboard : **Instances → + Machine** (ou **Réglages → Machines suivies**).
2. Choisis **Proxmox** ou **Autre Linux**, mets l'adresse du serveur du dashboard et copie la commande.
3. Lance-la sur la machine. Dans Proxmox : clique sur le serveur à gauche, puis **Shell**.
4. Copie toute la ligne `MACHINES=...` affichée, colle-la dans le dashboard, puis **Tester et ajouter**.

Cette ligne contient un code secret : ne la mets pas dans une capture. L'agent n'exécute aucune commande à distance et ne répond qu'à l'adresse du dashboard.

### 6. Installer des applications depuis le dashboard

La bibliothèque peut installer des conteneurs sur Proxmox en un clic, avec les [community-scripts](https://community-scripts.org). Il faut un deuxième agent. Dans le **Shell** de Proxmox :

```bash
curl -fsSLO https://raw.githubusercontent.com/scheesthibault-debug/dashboard-homelab/main/agent/install-agent.sh
bash install-agent.sh
```

Copie les deux lignes affichées dans `.env`, puis `docker compose up -d`.

> ⚠️ Cet agent travaille en **root** sur ton serveur Proxmox. Installe-le seulement si tu veux ces boutons, et ne partage jamais son jeton.

Les applications Docker de la bibliothèque sont différentes : tu copies le fichier compose dans Dockge.

### 7. Ajouter d'autres ordinateurs (cluster)

![Choix de l'ordinateur](docs/choix-ordinateur-fr.jpg)
*Données fictives.*

| Ordinateur | Comment le relier | Ce que tu obtiens |
|---|---|---|
| Serveur qui fait tourner des applications | Installer Proxmox, rejoindre le cluster | Tout : VM, LXC, démarrer, arrêter, installer |
| NAS, Raspberry Pi, simple Linux | **+ Machine** (étape 5) | Température, disques, mémoire, conteneurs |
| PC Windows, téléphone, Mac | Juste un navigateur | Tu gères tout depuis cet appareil |

**Créer le cluster**

1. Sauvegarde d'abord tes VM et conteneurs actuels.
2. Installe Proxmox sur le nouvel ordinateur : **ça efface son disque**. Prends la même version majeure, un nom unique et une adresse IP fixe.
3. Sur le premier serveur : **Datacenter → Cluster → Create Cluster**, puis **Join Information** et copie le texte.
4. Sur le nouveau : **Datacenter → Cluster → Join Cluster** et colle-le. Il ne doit contenir aucune VM ni aucun conteneur.
5. Si tu as installé l'agent de l'étape 6 avant la version 1.5.0, relance ses deux commandes sur le même serveur. Un seul serveur suffit : il atteint les autres par le cluster.

Le nouvel ordinateur apparaît tout seul dans le dashboard. Chaque écran d'installation demande alors **sur quel ordinateur** installer, montre la mémoire libre de chacun et bloque ceux qui sont éteints.

**Bon à savoir**
- Plus de la moitié des serveurs doivent rester allumés, sinon Proxmox bloque les changements. Vise trois serveurs, ou ajoute un [QDevice](https://pve.proxmox.com/wiki/Cluster_Manager) (un Raspberry Pi peut le faire) si tu en as deux.
- Un cluster ne copie pas tes données. Garde des sauvegardes.
- Pour l'instant, j'ai testé ce choix sur un cluster simulé, pas sur plusieurs vrais serveurs. Commence par une petite application, et dis-moi si quelque chose ne va pas.

### 8. Sécurité : AdGuard et CrowdSec

**AdGuard Home** montre les publicités et les sites dangereux bloqués. Remplis `ADGUARD_URL`, `ADGUARD_USER` et `ADGUARD_PASS`. Si le compteur reste à 0, tes appareils n'utilisent pas AdGuard comme DNS.

**CrowdSec** remplit la carte du monde. Les points sont des adresses de la liste de CrowdSec. Ce ne sont pas toutes des personnes qui ont essayé d'entrer chez toi.

```bash
sudo cscli bouncers add dashboard     # copie la clé
```
```
CROWDSEC_URL=http://IP_DE_TON_SERVEUR:8080
CROWDSEC_KEY=la_cle
```

> ⚠️ **La carte montre, elle ne bloque pas.** Pour bloquer, il faut le *firewall bouncer* de CrowdSec. Le mien était installé mais ne faisait rien : CrowdSec était sur un autre port. Vérifie avec :
> ```bash
> sudo cscli bouncers list
> ```
> Si la colonne **Last API pull** est vide pour `cs-firewall-bouncer`, corrige `api_url` dans `/etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml` (le même port que CrowdSec), puis lance `sudo systemctl restart crowdsec-firewall-bouncer`.

### 9. L'utiliser sur téléphone ou hors de la maison

Le dashboard marche dans le navigateur du téléphone. **N'ouvre pas le port 7575 sur ton routeur.** De l'extérieur, passe par un VPN comme Tailscale, ou par un reverse proxy en HTTPS avec une connexion devant (Cloudflare Access, Authentik).

### 10. Mettre à jour, sauvegarder, enlever

**Mettre à jour :** **Réglages → Mise à jour**. Le bouton télécharge la nouvelle version, la vérifie et redémarre. Si elle plante au démarrage, la précédente revient toute seule. À la main :

```bash
git pull
docker compose up -d --force-recreate
```

**Sauvegarder :** garde une copie de `.env` dans un endroit sûr (il contient tes secrets) et du volume Docker `dashboard-data`, qui contient tes tuiles et tes réglages.

**Enlever :** `docker compose down` arrête le dashboard et garde tes données. Ajouter `-v` efface aussi les données. Pour arrêter les agents :

```bash
sudo systemctl disable --now rpi-agent rpi-docker-etat   # agent de température
systemctl disable --now hl-agent                         # agent d'installation, sur Proxmox
```

Plus de détails et dépannage : [README.md](README.md). Ce qui change à chaque version : [CHANGELOG.md](CHANGELOG.md).

### 11. Le mettre sur un écran tactile de rack (optionnel)

![Écran de rack](docs/ecran-rack-fr.jpg)

**Dans un navigateur, sur n'importe quel écran :** **Réglages → Écran de rack → Ouvrir**. Choisis-y le style et le temps entre les pages, puis ouvre l'adresse affichée sur la tablette ou la télé. Touche pour changer de page.

**Actions au toucher :** elles sont désactivées par défaut. Active **Autoriser les actions** pour démarrer, arrêter et redémarrer des applis depuis l'écran. Le PIN est demandé avec un clavier à l'écran et il n'est pas gardé. Après 3 minutes sans toucher, l'écran revient à la vue rack. Toute personne devant l'écran peut lire le nom de tes machines, alors réfléchis à l'endroit où tu le mets.

**Le garder en local :** si tu ouvres le dashboard par un nom de domaine, écris l'adresse locale de ton serveur (par exemple `http://192.168.1.10:7575`) dans **Adresse locale du serveur**, puis enregistre. L'adresse pour l'écran l'utilisera.

**Veille :** le bouton **Veille**, dans les Réglages ou sur l'écran, affiche un logo qui bouge à la place de tes machines. Il faut le PIN pour rallumer. La **veille automatique** le fait après le temps choisi. Elle cache la vue, mais elle ne coupe pas le courant de l'écran et elle ne remplace pas une connexion sur ton réseau.

**Pas de Raspberry Pi ?** Tu n'en as pas besoin. Une tablette, un vieux téléphone, un portable ou une télé avec un navigateur suffit : ouvre l'adresse dessus. Un mini PC sous Debian marche aussi avec le script plus bas. Rien de plus à installer sur le serveur principal.

**Brancher l'écran :** il faut deux câbles, HDMI pour l'image et USB pour le tactile. Branche les deux sur un Raspberry Pi ou un mini PC. Certains écrans ont aussi besoin de leur propre alimentation.

**Le démarrer tout seul à l'allumage :** sur ce Raspberry Pi ou ce mini PC (Raspberry Pi OS ou Debian) :

```bash
curl -fsSLO https://raw.githubusercontent.com/scheesthibault-debug/dashboard-homelab/main/agent/install-rack-screen.sh
sudo bash install-rack-screen.sh 'COLLE ICI L ADRESSE DES RÉGLAGES'
```

Garde les guillemets, et utilise l'adresse locale du dashboard (`http://192.168.1.10:7575/#rack?...`), pas une adresse derrière une page de connexion. Pour l'enlever : `sudo bash install-rack-screen.sh --remove`.

**Si l'appareil a un bureau :** ajoute `--sans-bureau` à la fin. Le dashboard prend alors la place du bureau au démarrage, ce qui libère aussi de la mémoire. Le bureau reste installé, et `--remove` le remet. Pour **garder les deux ouverts**, utilise plutôt `--avec-bureau` : au clavier, Ctrl+Alt+F1 montre le dashboard et Ctrl+Alt+F7 le bureau. En SSH : `sudo ecran dashboard`, `sudo ecran bureau` ou `sudo ecran console`.

**Plusieurs écrans branchés ?** Le dashboard va sur le plus petit, et les autres restent noirs pendant qu'il est affiché. Pour en choisir un autre, ajoute par exemple `--ecran=HDMI-A-1`.

**Blocages du pare-feu en direct (optionnel) :** sur la machine où tourne `crowdsec-firewall-bouncer`, mets `deny_log: true` dans `/etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml`, redémarre le bouncer, et installe l'agent machine dessus. Chaque paquet bloqué est alors écrit dans le journal du système, ce qui utilise un peu plus de disque.

**Sur un serveur Proxmox (NUC, Dell, Lenovo...) :** branche l'écran sur ce serveur, lance la même commande dans son shell sans `sudo`, et ajoute `--proxmox` à la fin. L'écran HDMI affiche alors le dashboard au lieu de la console texte de Proxmox. La page web de Proxmox (port 8006) ne change pas. Avec un clavier, Ctrl+Alt+F2 redonne la console, et Ctrl+Alt+F1 revient au dashboard. Le navigateur est limité à 900 Mo pour que tes VM gardent leur mémoire. Un appareil à part reste le choix le plus sûr. Ne le fais pas si la carte graphique est donnée à une VM.

> Je n'ai pas encore testé ce script sur un vrai écran tactile. J'ai vérifié la vue en 1280×400, 1920×480, 1024×600 et 800×480.
