#!/bin/bash
# À lancer sur chaque machine Linux à suivre (Raspberry Pi, mini PC, serveur Proxmox...) :
#   sudo bash install-agent-machine.sh 192.168.1.10
# (l'adresse est celle du serveur qui fait tourner le dashboard)
# Installe un agent en lecture seule, accessible uniquement depuis cette adresse.
# Sur le Raspberry Pi, ouvre aussi Ollama à cette adresse seulement.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lance-le avec sudo."; exit 1; }
DASH="${1:-}"
[[ "$DASH" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || { echo "Donne l'adresse du serveur du dashboard : sudo bash $0 192.168.1.10"; exit 1; }
command -v apt-get >/dev/null || { echo "Ce script est pour Debian, Ubuntu, Proxmox ou Raspberry Pi OS."; exit 1; }
PI=0; PORTS="8098"
if grep -qai raspberry /proc/device-tree/model 2>/dev/null && command -v ollama >/dev/null; then PI=1; PORTS="11434, 8098"; fi
command -v python3 >/dev/null && command -v curl >/dev/null || { apt-get update; apt-get install -y python3 curl; }
command -v nft >/dev/null || { apt-get update; apt-get install -y nftables; }

echo "==> Pare-feu : port(s) $PORTS réservés à $DASH"
# Le dashboard tourne sur CETTE machine, dans Docker : ses requêtes arrivent depuis le réseau Docker, pas depuis $DASH
LOCALDOCKER=""
if ip -4 -o addr show 2>/dev/null | grep -qw "inet $DASH"; then
  LOCALDOCKER="    tcp dport 8098 ip saddr 172.16.0.0/12 accept"$'\n'
  echo "    (le dashboard est sur cette machine : réseau Docker autorisé aussi)"
fi
mkdir -p /etc/ia-pi
cat > /etc/ia-pi/acces.nft <<EOF
table inet ia_pi
delete table inet ia_pi
table inet ia_pi {
  chain entree {
    type filter hook input priority -10; policy accept;
    iif "lo" accept
    tcp dport { $PORTS } ip saddr $DASH accept
$LOCALDOCKER    tcp dport { $PORTS } drop
  }
}
EOF
cat > /etc/systemd/system/ia-pi-acces.service <<EOF
[Unit]
Description=Acces reserve a Ollama et a l'agent
Before=ollama.service rpi-agent.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=$(command -v nft) -f /etc/ia-pi/acces.nft
ExecReload=$(command -v nft) -f /etc/ia-pi/acces.nft
[Install]
WantedBy=multi-user.target
EOF

echo "==> Agent de lecture"
mkdir -p /etc/rpi-agent
[ -s /etc/rpi-agent/token ] || ( umask 077; python3 -c 'import secrets;print(secrets.token_hex(24))' > /etc/rpi-agent/token )
chmod 600 /etc/rpi-agent/token
cat > /usr/local/bin/rpi-agent.py <<'PYEOF'
#!/usr/bin/env python3
import glob, hmac, json, os, socket, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
D = os.environ.get('CREDENTIALS_DIRECTORY', '/etc/rpi-agent')
TOKEN = open(os.path.join(D, 'token')).read().strip()
PORT = int(os.environ.get('RPI_AGENT_PORT', '8098'))
CPU = {'pct': 0.0}

def rd(p, d=''):
    try:
        with open(p) as f: return f.read().strip('\x00\n ')
    except OSError: return d

def cpu_loop():
    def snap():
        v = [int(x) for x in rd('/proc/stat').split('\n')[0].split()[1:9]]
        return sum(v), v[3] + v[4]
    a = snap()
    while True:
        time.sleep(3)
        b = snap(); t = b[0] - a[0]
        if t > 0: CPU['pct'] = round(100.0 * (1 - (b[1] - a[1]) / t), 1)
        a = b

def mem():
    m = {}
    for l in rd('/proc/meminfo').split('\n'):
        k, _, v = l.partition(':')
        if v: m[k] = int(v.split()[0]) * 1024
    return m.get('MemTotal', 0), m.get('MemTotal', 0) - m.get('MemAvailable', 0)

def disks():
    out, seen = [], set()
    for l in rd('/proc/mounts').split('\n'):
        p = l.split()
        if len(p) < 3 or not p[0].startswith('/dev/') or p[0] in seen: continue
        if p[1].startswith(('/boot', '/snap')) or p[2] in ('squashfs', 'iso9660'): continue
        try: s = os.statvfs(p[1])
        except OSError: continue
        if not s.f_blocks: continue
        seen.add(p[0])
        used = (s.f_blocks - s.f_bfree) * s.f_frsize
        out.append({'dev': p[0][5:], 'mount': p[1], 'used': used, 'total': used + s.f_bavail * s.f_frsize})
    return out

def drives():
    r = []
    for d in sorted(glob.glob('/sys/block/nvme*n*') + glob.glob('/sys/block/mmcblk[0-9]') + glob.glob('/sys/block/sd[a-z]')):
        n = os.path.basename(d); c = n.split('n1')[0] if n.startswith('nvme') else ''
        t = [rd(x) for x in glob.glob('/sys/class/nvme/%s/hwmon*/temp1_input' % c)] if c else []
        st = rd('/sys/class/nvme/%s/state' % c) if c else 'live'
        size = int(rd(d + '/size', '0') or 0) * 512
        r.append({'dev': n, 'model': rd(d + '/device/model') or rd(d + '/device/name'), 'size': size,
                  'temp': round(int(t[0]) / 1000) if t and t[0].lstrip('-').isdigit() else None,
                  'ok': st in ('live', '') and (size > 0 or not c)})
    return [x for x in r if x['size'] or not x['ok']]

def cpu_temp():
    for n in glob.glob('/sys/class/hwmon/hwmon*/name'):
        if rd(n) in ('coretemp', 'k10temp', 'zenpower', 'cpu_thermal'):
            v = rd(n[:-4] + 'temp1_input')
            if v.lstrip('-').isdigit(): return round(int(v) / 1000, 1)
    v = rd('/sys/class/thermal/thermal_zone0/temp')
    return round(int(v) / 1000, 1) if v.lstrip('-').isdigit() else None

def containers():
    try:
        with open('/run/rpi-docker/etat.json') as f: t = f.read()
        if time.time() - os.stat('/run/rpi-docker/etat.json').st_mtime > 90: return []
    except OSError: return []
    out = []
    for l in t.split('\n'):
        try: c = json.loads(l)
        except ValueError: continue
        out.append({'name': c.get('Names', ''), 'image': c.get('Image', ''), 'state': c.get('State', ''), 'status': c.get('Status', '')})
    return out[:100]

def etat(nom):
    p = '/run/rpi-docker/' + nom
    try: return open(p).read(), os.stat(p).st_mtime
    except OSError: return None, 0

def firewall():  # paquets bloqués par le pare-feu CrowdSec (si son journal est activé)
    t, mt = etat('blocs.txt')
    if t is None or time.time() - mt > 120: return None
    out = []
    for l in t.split('\n'):
        p = l.split(' ', 1)
        if len(p) < 2: continue
        kv = dict(x.split('=', 1) for x in p[1].split() if '=' in x)
        if not kv.get('SRC'): continue
        try: out.append({'t': int(float(p[0])), 'src': kv['SRC'][:45], 'dpt': int(kv['DPT']) if kv.get('DPT', '').isdigit() else None, 'proto': kv.get('PROTO', '')[:8]})
        except ValueError: pass
    return {'n15': len(out), 'last': out[-40:][::-1]}

def updates():  # mises à jour en attente, vérifiées toutes les heures, sans rien installer
    t, mt = etat('maj.txt')
    if t is None: return None
    l = [x for x in t.split('\n') if x.startswith('Inst ')]
    return {'n': len(l), 'sec': sum(1 for x in l if 'ecurity' in x), 'at': int(mt)}

def fans():
    r = []
    for f in sorted(glob.glob('/sys/class/hwmon/hwmon*/fan*_input')):
        v = rd(f)
        if v.isdigit(): r.append({'name': rd(os.path.dirname(f) + '/name'), 'rpm': int(v)})
    if not r:
        for c in glob.glob('/sys/class/thermal/cooling_device*'):
            if 'fan' in rd(c + '/type'):
                a, b = rd(c + '/cur_state'), rd(c + '/max_state')
                if a.isdigit() and b.isdigit() and int(b): r.append({'name': rd(c + '/type'), 'pct': round(100 * int(a) / int(b))})
    return r

def os_info():
    i = dict(l.split('=', 1) for l in rd('/etc/os-release').split('\n') if '=' in l)
    return i.get('ID', '').strip('"'), i.get('PRETTY_NAME', '').strip('"')

def metrics():
    t, u = mem(); oid, oname = os_info()
    return {'name': socket.gethostname(), 'model': rd('/proc/device-tree/model') or rd('/sys/class/dmi/id/product_name'), 'os': oid, 'osName': oname,
            'cpuPct': CPU['pct'], 'cpus': os.cpu_count(), 'mem': u, 'maxmem': t,
            'temp': cpu_temp(),
            'uptime': int(float(rd('/proc/uptime', '0').split()[0])), 'disks': disks(), 'drives': drives(), 'containers': containers(),
            'fans': fans(), 'updates': updates(), 'fw': firewall()}

class H(BaseHTTPRequestHandler):
    timeout = 10
    def log_message(self, *a): pass
    def do_GET(self):
        if not hmac.compare_digest(self.headers.get('x-agent-token', '').encode(), TOKEN.encode()): code, o = 401, {'error': 'refuse'}
        elif self.path == '/metrics': code, o = 200, metrics()
        else: code, o = 404, {'error': 'inconnu'}
        b = json.dumps(o).encode()
        self.send_response(code); self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)

threading.Thread(target=cpu_loop, daemon=True).start()
ThreadingHTTPServer(('0.0.0.0', PORT), H).serve_forever()
PYEOF
chmod 755 /usr/local/bin/rpi-agent.py
cat > /etc/systemd/system/rpi-agent.service <<'EOF'
[Unit]
Description=Agent de lecture Dashboard (Raspberry Pi)
After=network-online.target
Wants=network-online.target
[Service]
ExecStart=/usr/bin/python3 /usr/local/bin/rpi-agent.py
LoadCredential=token:/etc/rpi-agent/token
DynamicUser=yes
ProtectSystem=strict
NoNewPrivileges=yes
Restart=always
RestartSec=5
[Install]
WantedBy=multi-user.target
EOF

echo "==> Liste des conteneurs (lecture seule)"
cat > /usr/local/bin/rpi-docker-etat.sh <<'EOF'
#!/bin/bash
# Ecrit l'etat des conteneurs, les blocages du pare-feu et les mises a jour en attente ; l'agent lit ces fichiers et n'a jamais acces a Docker ni a apt.
while true; do
  if command -v docker >/dev/null && timeout 10 docker ps -a --format '{{json .}}' > /run/rpi-docker/etat.tmp 2>/dev/null; then
    chmod 644 /run/rpi-docker/etat.tmp; mv /run/rpi-docker/etat.tmp /run/rpi-docker/etat.json
  fi
  # journal du pare-feu CrowdSec (si deny_log est activé), 15 dernières minutes
  if grep -qsE '^[[:space:]]*deny_log:[[:space:]]*true' /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml; then
  journalctl -k -q --since -15min -o short-unix --no-pager 2>/dev/null | grep -i 'crowdsec' | tail -n 300 > /run/rpi-docker/blocs.tmp && chmod 644 /run/rpi-docker/blocs.tmp && mv /run/rpi-docker/blocs.tmp /run/rpi-docker/blocs.txt
  else rm -f /run/rpi-docker/blocs.txt; fi
  # mises à jour en attente, une fois par heure (simulation seulement, rien n'est installé)
  if [ $(( ${N:=0} % 240 )) = 0 ] && command -v apt-get >/dev/null; then
    nice -n 19 apt-get -s -o Debug::NoLocking=1 dist-upgrade 2>/dev/null | grep '^Inst ' > /run/rpi-docker/maj.tmp; chmod 644 /run/rpi-docker/maj.tmp; mv /run/rpi-docker/maj.tmp /run/rpi-docker/maj.txt
  fi
  N=$((N + 1))
  sleep 15
done
EOF
chmod 755 /usr/local/bin/rpi-docker-etat.sh
cat > /etc/systemd/system/rpi-docker-etat.service <<'EOF'
[Unit]
Description=Etat des conteneurs pour le Dashboard
After=docker.service
[Service]
ExecStart=/usr/local/bin/rpi-docker-etat.sh
RuntimeDirectory=rpi-docker
RuntimeDirectoryMode=0755
Restart=always
RestartSec=10
[Install]
WantedBy=multi-user.target
EOF

if [ $PI = 1 ]; then
echo "==> Ollama"
mkdir -p /etc/systemd/system/ollama.service.d
cat > /etc/systemd/system/ollama.service.d/reseau.conf <<'EOF'
[Unit]
Requires=ia-pi-acces.service
After=ia-pi-acces.service
[Service]
Environment="OLLAMA_HOST=0.0.0.0:11434"
EOF
fi
systemctl daemon-reload
systemctl enable ia-pi-acces rpi-agent rpi-docker-etat
systemctl restart ia-pi-acces
systemctl restart rpi-agent rpi-docker-etat
if [ $PI = 1 ]; then
systemctl restart ollama
for _ in $(seq 20); do curl -fs http://127.0.0.1:11434/api/version >/dev/null && break; sleep 1; done
curl -fs http://127.0.0.1:11434/api/version >/dev/null || { echo "Ollama ne répond pas : journalctl -u ollama -n 30"; exit 1; }
fi
sleep 2
T=$(cat /etc/rpi-agent/token)
curl -fs -H "x-agent-token: $T" http://127.0.0.1:8098/metrics >/dev/null || { echo "L'agent ne répond pas : journalctl -u rpi-agent -n 30"; exit 1; }
IP=$(ip route get "$DASH" 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1 || true)
echo
echo "TOUT EST BON sur $(hostname)."
echo "Copie cette ligne en entier et garde-la secrete / Copy this whole line and keep it secret :"
echo
echo "MACHINES='${IP:-ADRESSE_DE_CETTE_MACHINE}|$T'"
echo
echo "Colle-la dans le dashboard : Instances > + Machine / Paste it in the dashboard: Instances > + Machine"
