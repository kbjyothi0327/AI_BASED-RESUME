#!/bin/bash
set -euo pipefail

APP_DIR="/opt/resume-ranker"
cd "$APP_DIR"

# 1. Backend Python environment
python3 -m venv "$APP_DIR/.venv"
"$APP_DIR/.venv/bin/pip" install --upgrade pip
"$APP_DIR/.venv/bin/pip" install -r "$APP_DIR/backend/requirements.txt"

# 2. Frontend production build
cd "$APP_DIR/frontend"
npm ci
npm run build

# 3. Install Nginx & systemd unit
sudo cp "$APP_DIR/infra/ec2/nginx.conf" /etc/nginx/sites-available/resume-ranker
sudo ln -sf /etc/nginx/sites-available/resume-ranker /etc/nginx/sites-enabled/resume-ranker
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx

sudo cp "$APP_DIR/infra/ec2/resume-ranker.service" /etc/systemd/system/resume-ranker.service
sudo systemctl daemon-reload
sudo systemctl enable resume-ranker
sudo systemctl restart resume-ranker

echo "Deployment complete. Check status with: sudo systemctl status resume-ranker"
