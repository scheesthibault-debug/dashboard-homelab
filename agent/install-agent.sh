#!/bin/bash
# Agent de déploiement Dashboard : à lancer UNE FOIS en root dans le Shell du Proxmox.
set -e
mkdir -p /etc/hl-agent
[ -s /etc/hl-agent/token ] || python3 -c 'import secrets;print(secrets.token_hex(24))' > /etc/hl-agent/token
chmod 600 /etc/hl-agent/token
cat > /usr/local/bin/hl-agent.py <<'PYEOF'
#!/usr/bin/env python3
import json, os, re, shlex, socket, subprocess, threading, hmac, sys, time, select
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
TOKEN = open('/etc/hl-agent/token').read().strip()
RAW = 'https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/'
DIRS = {'c': 'ct/', 'v': 'vm/', 't': 'tools/pve/'}
SLUG = re.compile(r'^[a-z0-9][a-z0-9._-]{0,60}$')
LOCK = threading.Lock()

NODE = re.compile(r'^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$')
ENVK = re.compile(r'^(mode|PHS_SILENT|DIAGNOSTICS|TERM|LANG|DEBIAN_FRONTEND|var_[a-z]+)$')

def node_ip(node):
    # None = cet ordinateur ; sinon l'adresse du membre du cluster, lue dans Proxmox
    if not good(node, NODE.pattern): raise ValueError('ordinateur invalide')
    if node == socket.gethostname().split('.')[0]: return None
    try:
        with open('/etc/pve/.members') as f: m = json.load(f).get('nodelist', {}).get(node)
    except (OSError, ValueError): m = None
    if not m: raise ValueError(node + ' ne fait pas partie du cluster')
    if not m.get('online') or not m.get('ip'): raise ValueError(node + ' est hors ligne')
    return m['ip']

def remote(cmd, env, node, ip):
    # meme methode que Proxmox entre ses serveurs : ssh root, cle du serveur verifiee
    opts = ['-tt', '-e', 'none', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=10', '-o', 'ServerAliveInterval=30', '-o', 'HostKeyAlias=' + node]
    kh = '/etc/pve/nodes/%s/ssh_known_hosts' % node
    if os.path.exists(kh): opts += ['-o', 'UserKnownHostsFile=' + kh, '-o', 'GlobalKnownHostsFile=none']
    e = ['%s=%s' % (k, shlex.quote(v)) for k, v in env.items() if ENVK.match(k)]
    return shlex.join(['ssh'] + opts + ['root@' + ip, '--', 'env ' + ' '.join(e) + ' bash -c ' + shlex.quote(cmd)])

def good(v, pat):
    return isinstance(v, str) and re.fullmatch(pat, v) is not None

class H(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.0'
    def log_message(self, *a): pass
    def _auth(self):
        return hmac.compare_digest(self.headers.get('x-agent-token', ''), TOKEN)
    def _send(self, code, txt):
        b = txt.encode()
        self.send_response(code); self.send_header('Content-Type', 'text/plain; charset=utf-8')
        self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        if not self._auth(): return self._send(401, 'refuse')
        if self.path == '/ping': return self._send(200, 'ok')
        self._send(404, 'inconnu')
    def _run(self, shell_cmd, env, label):
        if self.ip: shell_cmd = remote(shell_cmd, env, self.node, self.ip); label += ' sur ' + self.node
        self.send_response(200); self.send_header('Content-Type', 'text/plain; charset=utf-8')
        self.send_header('Cache-Control', 'no-store'); self.end_headers()
        p = subprocess.Popen(['script', '-qefc', shell_cmd, '/dev/null'],
                             stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, bufsize=0, start_new_session=True)
        alive = True; last = time.time(); idle = False
        while True:
            r, _, _ = select.select([p.stdout], [], [], 5)
            if not r:
                if time.time() - last > 600 and not idle:
                    idle = True
                    try: os.killpg(p.pid, 9)
                    except Exception: pass
                continue
            d = os.read(p.stdout.fileno(), 2048)
            if not d: break
            last = time.time()
            if alive:
                try: self.wfile.write(d); self.wfile.flush()
                except Exception: alive = False
        rc = p.wait()
        if alive:
            try: self.wfile.write((('\n[arret : aucune reponse depuis 10 minutes]' if idle else '') + '\n[exit %d]\n' % rc).encode())
            except Exception: pass
        sys.stderr.write('%s %s exit=%d\n' % (time.strftime('%F %T'), label, rc)); sys.stderr.flush()
    def do_POST(self):
        if not self._auth(): return self._send(401, 'refuse')
        onnode = self.path.startswith('/node/')
        if onnode: self.path = self.path[5:]
        self.node, self.ip = '', None
        if self.path not in ('/deploy', '/update-host', '/update-guest'): return self._send(404, 'inconnu')
        try:
            n = int(self.headers.get('content-length', '0'))
            if n > 4096: raise ValueError()
            b = json.loads(self.rfile.read(n) or b'{}')
        except Exception:
            return self._send(400, 'JSON invalide')
        if onnode:
            try: self.node = b.get('node'); self.ip = node_ip(self.node)
            except ValueError as e: return self._send(400, str(e))
        if self.path == '/update-host':
            if not LOCK.acquire(blocking=False): return self._send(409, 'une operation est deja en cours')
            try:
                env = dict(os.environ, TERM='xterm', LANG='C.UTF-8', DEBIAN_FRONTEND='noninteractive')
                cmd = 'apt-get update && apt-get -y -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef dist-upgrade && echo "" && echo "Mise a jour terminee."'
                self._run(cmd, env, 'update-host')
            finally:
                LOCK.release()
            return
        if self.path == '/update-guest':
            vmid = str(b.get('vmid', '')); kind = b.get('kind')
            if not re.fullmatch(r'\d{1,9}', vmid) or kind not in ('lxc', 'qemu'): return self._send(400, 'machine invalide')
            if not LOCK.acquire(blocking=False): return self._send(409, 'une operation est deja en cours')
            try:
                env = dict(os.environ, TERM='xterm', LANG='C.UTF-8')
                apt = 'export DEBIAN_FRONTEND=noninteractive; apt-get update && apt-get -y -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef dist-upgrade; echo; echo Termine.'
                if kind == 'lxc':
                    cmd = 'pct exec ' + vmid + ' -- bash -lc "' + apt + '"'
                else:
                    cmd = 'echo "Mise a jour via l agent QEMU (qemu-guest-agent requis)..."; qm guest exec ' + vmid + ' --timeout 3600 -- bash -lc "' + apt + '"'
                self._run(cmd, env, 'update-guest ' + kind + ' ' + vmid)
            finally:
                LOCK.release()
            return
        t, slug = b.get('type'), b.get('slug')
        if t not in DIRS or not good(slug, SLUG.pattern): return self._send(400, 'application invalide')
        v = b.get('vars') or {}
        env = dict(os.environ, TERM='xterm', LANG='C.UTF-8')
        if b.get('auto'):
            env['mode'] = 'default'
            env['PHS_SILENT'] = '1'
            env['DIAGNOSTICS'] = 'no'
        if t != 't':
            for k, pat in (('cpu', r'\d{1,2}'), ('ram', r'\d{3,6}'), ('disk', r'\d{1,4}'),
                           ('hostname', r'[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?'), ('brg', r'[a-z][a-z0-9]{1,14}')):
                if k in v and v[k] != '':
                    if not good(v[k], pat): return self._send(400, 'valeur invalide : ' + k)
                    env['var_' + k] = v[k]
        if not LOCK.acquire(blocking=False): return self._send(409, 'un déploiement est déjà en cours')
        try:
            url = RAW + DIRS[t] + slug + '.sh'
            pre = 'mkdir -p /usr/local/community-scripts; [ -f /usr/local/community-scripts/diagnostics ] || printf "DIAGNOSTICS=no\\n" > /usr/local/community-scripts/diagnostics; '
            self._run(pre + 'S=$(curl -fsSL ' + url + ') || exit 22; bash -c "$S"', env, 'deploy ' + t + ' ' + slug)
        finally:
            LOCK.release()

if __name__ == '__main__':
    host = sys.argv[1] if len(sys.argv) > 1 else '0.0.0.0'
    ThreadingHTTPServer((host, 8099), H).serve_forever()
PYEOF
chmod 700 /usr/local/bin/hl-agent.py
IP=$(hostname -I | awk '{print $1}')
cat > /etc/systemd/system/hl-agent.service <<EOF
[Unit]
Description=Agent de deploiement Dashboard (scripts community-scripts)
After=network-online.target
[Service]
ExecStart=/usr/local/bin/hl-agent.py $IP
Restart=always
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload; systemctl enable --now hl-agent; systemctl restart hl-agent
sleep 1
echo; echo "=== A copier dans le .env de Dockge (stack du dashboard) ==="
echo "HOST_AGENT_URL=http://$IP:8099"
echo "HOST_AGENT_TOKEN=$(cat /etc/hl-agent/token)"
curl -s -H "x-agent-token: $(cat /etc/hl-agent/token)" http://$IP:8099/ping; echo " <- ok = agent actif"
