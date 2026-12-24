#!/usr/bin/env bash
set -euo pipefail
umask 077

APP_DIR="/var/www/codex.xedoc.ru"
PORT="${PORT:-8797}"
TOKEN_FILE="/root/codex-xedoc.token"
ENV_FILE="/etc/codex-xedoc.env"
SERVICE_FILE="/etc/systemd/system/codex-xedoc.service"

if ! id -u wz-codex-web >/dev/null 2>&1; then
  useradd --system --user-group --no-create-home --home-dir /var/lib/wz-codex-web --shell /usr/sbin/nologin wz-codex-web
fi

if [ ! -f "$TOKEN_FILE" ]; then
  openssl rand -hex 32 > "$TOKEN_FILE"
  chmod 600 "$TOKEN_FILE"
fi

TOKEN="$(cat "$TOKEN_FILE")"

cat > "$ENV_FILE" <<EOF
PORT=$PORT
CODEX_XEDOC_TOKEN=$TOKEN
EOF
chmod 600 "$ENV_FILE"

cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=Codex Xedoc web client
After=network.target

[Service]
Type=simple
WorkingDirectory=$APP_DIR
Environment=NODE_ENV=production
EnvironmentFile=$ENV_FILE
StateDirectory=wz-codex-web
StateDirectoryMode=0700
Environment=HOME=/var/lib/wz-codex-web
Environment=CODEX_WORKSPACE=/var/lib/wz-codex-web/workspace
ExecStartPre=/usr/bin/mkdir -p /var/lib/wz-codex-web/workspace
ExecStart=/usr/bin/node server/index.js
Restart=always
RestartSec=3
User=wz-codex-web
Group=wz-codex-web
NoNewPrivileges=yes
CapabilityBoundingSet=
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
PrivateDevices=yes
ProtectProc=invisible
ProtectKernelModules=yes
ProtectKernelTunables=yes
ProtectControlGroups=yes
RestrictSUIDSGID=yes
RestrictNamespaces=yes
InaccessiblePaths=-/run/docker.sock
UMask=0077

[Install]
WantedBy=multi-user.target
EOF

chmod 644 "$SERVICE_FILE"
systemctl daemon-reload
systemctl enable --now codex-xedoc.service
systemctl restart codex-xedoc.service
systemctl --no-pager --full status codex-xedoc.service
