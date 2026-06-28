#!/usr/bin/env bash
# Run ON VM2 to prepare it as the deploy target (Ubuntu 24.04).
# Creates the app dir + a systemd service so Jenkins can scp app.py and restart.
# Usage:  ssh ubuntu@<VM2_PUBLIC_IP> 'APP_PORT=8000 bash -s' < scripts/setup-vm2.sh
set -euo pipefail

APP_DIR=/opt/labcicd-app
APP_PORT="${APP_PORT:-8000}"
SERVICE=labcicd-app

echo ">> Creating $APP_DIR (owned by $USER)..."
sudo mkdir -p "$APP_DIR"
sudo chown "$USER:$USER" "$APP_DIR"

# Placeholder app so the service starts before the first Jenkins deploy.
if [ ! -f "$APP_DIR/app.py" ]; then
  cat >"$APP_DIR/app.py" <<'PY'
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        body = b"ok" if self.path == "/health" else b"waiting for first deploy"
        self.send_response(200)
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a):
        pass

ThreadingHTTPServer(("0.0.0.0", int(os.environ.get("PORT", "8000"))), H).serve_forever()
PY
fi

echo ">> Installing systemd unit /etc/systemd/system/$SERVICE.service..."
sudo tee /etc/systemd/system/$SERVICE.service >/dev/null <<EOF
[Unit]
Description=labcicd demo app
After=network.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$APP_DIR
EnvironmentFile=-$APP_DIR/app.env
Environment=PORT=$APP_PORT
ExecStart=/usr/bin/python3 $APP_DIR/app.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now $SERVICE

echo
echo "VM2 ready: '$SERVICE' running on port $APP_PORT."
echo "Health check: curl http://localhost:$APP_PORT/health"
