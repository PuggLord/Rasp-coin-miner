#!/bin/bash
set -euo pipefail

# This script installs the systemd service
# It requires sudo privileges

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root (sudo)."
  exit 1
fi

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_ROOT/.env"
SERVICE_TEMPLATE="$PROJECT_ROOT/systemd/xmrig.service.template"
DEST_SERVICE="/etc/systemd/system/xmrig.service"
DEST_ENV="/etc/xmrig.env"

if [ ! -f "$ENV_FILE" ]; then
    echo "Error: .env file not found. Please configure it first."
    exit 1
fi

echo "Installing configuration to $DEST_ENV..."
# Copy env file to /etc, ensuring permissions are restricted
cp "$ENV_FILE" "$DEST_ENV"
chmod 600 "$DEST_ENV"

echo "Installing service to $DEST_SERVICE..."
cp "$SERVICE_TEMPLATE" "$DEST_SERVICE"

# Reload systemd
echo "Reloading systemd daemon..."
systemctl daemon-reload

echo "Enabling xmrig service..."
systemctl enable xmrig.service

echo "Done! You can now start the service with:"
echo "  sudo systemctl start xmrig"
echo "Check status with:"
echo "  sudo systemctl status xmrig"
