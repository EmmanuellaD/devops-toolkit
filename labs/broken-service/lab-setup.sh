#!/bin/bash
set -e
[ "$EUID" -eq 0 ] || { echo "Run with: sudo bash lab-setup.sh"; exit 1; }
APPUSER="${SUDO_USER:?Run with sudo from your normal user}"

mkdir -p /opt/hello-app /etc/hello-app /var/log/hello-app

cat > /opt/hello-app/app.py <<'EOF'
import http.server, json, sys, datetime
CONFIG = "/etc/hello-app/config"
LOG = "/var/log/hello-app/app.log"

def log(msg):
    with open(LOG, "a") as f:
        f.write(f"{datetime.datetime.now().isoformat()} {msg}\n")

try:
    with open(CONFIG) as f:
        cfg = dict(l.strip().split("=", 1) for l in f if "=" in l)
except Exception as e:
    print(f"ERROR reading config: {e}", file=sys.stderr)
    sys.exit(1)

port = int(cfg.get("PORT", "8080"))

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            body = json.dumps({"status": "ok", "app": "hello-app"}).encode()
        else:
            body = b"Hello from hello-app\n"
        self.send_response(200)
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, fmt, *args):
        log(fmt % args)

try:
    server = http.server.HTTPServer(("0.0.0.0", port), Handler)
except OSError as e:
    log(f"ERROR cannot bind port {port}: {e}")
    print("Failed to start. Check the log.", file=sys.stderr)
    sys.exit(1)

log(f"started on port {port}")
server.serve_forever()
EOF

cat > /opt/hello-app/start.sh <<'EOF'
#!/bin/bash
cd /opt/hello-app
exec python3 app.py
EOF

chmod 644 /opt/hello-app/start.sh
echo "PORT=8080" > /etc/hello-app/config
chown root:root /etc/hello-app/config
chmod 600 /etc/hello-app/config
chown "$APPUSER":"$APPUSER" /var/log/hello-app
nohup python3 -m http.server 8080 --directory /tmp >/dev/null 2>&1 &

echo "Lab ready. Start the app with: /opt/hello-app/start.sh"
echo "Goal: curl localhost:8080/health returns {\"status\": \"ok\", \"app\": \"hello-app\"}"