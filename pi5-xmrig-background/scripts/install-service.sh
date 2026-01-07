#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  sudo scripts/install-service.sh [--env-file PATH] [--service-name NAME]

Installs:
  - /etc/xmrig.env (copied from env file, mode 0600)
  - /etc/systemd/system/<NAME>.service (from template; no secrets inside)

Defaults:
  --env-file: .env in the repo root (recommended)
  --service-name: xmrig
EOF
}

env_file=""
service_name="xmrig"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --env-file) env_file="${2:-}"; shift 2 ;;
    --service-name) service_name="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: this script must be run as root (use sudo)." >&2
  exit 1
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root_dir="$(CDPATH= cd -- "${script_dir}/.." && pwd)"

if [[ -z "${env_file}" ]]; then
  env_file="${root_dir}/.env"
fi

if [[ ! -f "${env_file}" ]]; then
  echo "Missing env file: ${env_file}" >&2
  echo "Create one: cp config/xmrig.env.example .env" >&2
  exit 1
fi

template="${root_dir}/systemd/xmrig.service.template"
if [[ ! -f "${template}" ]]; then
  echo "Missing service template: ${template}" >&2
  exit 1
fi

install_user="${SUDO_USER:-}"
if [[ -z "${install_user}" ]]; then
  install_user="$(id -un)"
fi

dest_env="/etc/xmrig.env"
dest_unit="/etc/systemd/system/${service_name}.service"

echo "Installing env file to ${dest_env} (mode 0600)..."
install -m 600 -o root -g root "${env_file}" "${dest_env}"

echo "Installing systemd unit to ${dest_unit}..."
tmp_unit="$(mktemp)"
cp "${template}" "${tmp_unit}"

# Substitute placeholders (keep the unit secret-free; it references /etc/xmrig.env).
sed -i \
  -e "s|@PROJECT_DIR@|${root_dir}|g" \
  -e "s|@USER@|${install_user}|g" \
  "${tmp_unit}"

install -m 644 -o root -g root "${tmp_unit}" "${dest_unit}"
rm -f "${tmp_unit}"

echo "Reloading systemd and enabling service..."
systemctl daemon-reload
systemctl enable "${service_name}.service"

echo
echo "Done. Start it with:"
echo "  sudo systemctl start ${service_name}.service"
echo "Check status with:"
echo "  sudo systemctl status ${service_name}.service"
echo "View logs with:"
echo "  sudo journalctl -u ${service_name}.service -n 200 --no-pager"

