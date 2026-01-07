#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/start.sh [--foreground] [--env-file PATH]

Defaults:
  - Loads env from .env in the repo root (or --env-file PATH)
  - Runs in background via nohup
  - Logs to logs/xmrig.log
  - Writes PID to run/xmrig.pid

Required env vars:
  POOL, WALLET

Optional env vars:
  XMRIG_BIN (default: ~/xmrig/build/xmrig)
  RIG_ID    (default: pi5)
  THREADS   (default: 3, max recommended: 4)
  EXTRA_ARGS (default includes: --randomx-no-numa)
EOF
}

foreground=0
env_file=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --foreground) foreground=1; shift ;;
    --env-file) env_file="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root_dir="$(CDPATH= cd -- "${script_dir}/.." && pwd)"

if [[ -z "${env_file}" ]]; then
  env_file="${root_dir}/.env"
fi

if [[ -f "${env_file}" ]]; then
  set -a
  # shellcheck disable=SC1090
  . "${env_file}"
  set +a
else
  echo "Missing env file: ${env_file}" >&2
  echo "Create one: cp config/xmrig.env.example .env" >&2
  exit 1
fi

XMRIG_BIN="${XMRIG_BIN:-${HOME}/xmrig/build/xmrig}"
POOL="${POOL:-}"
WALLET="${WALLET:-}"
RIG_ID="${RIG_ID:-pi5}"
THREADS="${THREADS:-3}"
EXTRA_ARGS="${EXTRA_ARGS:-}"

if [[ -z "${POOL}" ]]; then
  echo "Error: POOL is required (example: gulf.moneroocean.stream:10128)" >&2
  exit 1
fi
if [[ -z "${WALLET}" ]]; then
  echo "Error: WALLET is required (do not commit it; keep it in .env)" >&2
  exit 1
fi
if [[ ! -x "${XMRIG_BIN}" ]]; then
  echo "Error: XMRIG_BIN is not executable: ${XMRIG_BIN}" >&2
  echo "Set XMRIG_BIN in your .env (default assumed: ~/xmrig/build/xmrig)" >&2
  exit 1
fi
if ! [[ "${THREADS}" =~ ^[0-9]+$ ]]; then
  echo "Error: THREADS must be an integer (recommended: 3; optionally 4)" >&2
  exit 1
fi
if (( THREADS < 1 || THREADS > 4 )); then
  echo "Error: THREADS out of range: ${THREADS} (allowed: 1-4; default: 3)" >&2
  exit 1
fi

# Always enforce the Pi 5 OOM fix, even if EXTRA_ARGS forgets it.
if [[ "${EXTRA_ARGS}" != *"--randomx-no-numa"* ]]; then
  if [[ -n "${EXTRA_ARGS}" ]]; then
    EXTRA_ARGS="${EXTRA_ARGS} --randomx-no-numa"
  else
    EXTRA_ARGS="--randomx-no-numa"
  fi
fi

mkdir -p "${root_dir}/logs" "${root_dir}/run"
pid_file="${root_dir}/run/xmrig.pid"
log_file="${root_dir}/logs/xmrig.log"

if [[ -f "${pid_file}" ]]; then
  existing_pid="$(cat "${pid_file}" || true)"
  if [[ -n "${existing_pid}" ]] && kill -0 "${existing_pid}" 2>/dev/null; then
    echo "xmrig already running (pid ${existing_pid}). Use scripts/stop.sh first." >&2
    exit 1
  fi
  rm -f "${pid_file}"
fi

cmd=(
  "${XMRIG_BIN}"
  -o "${POOL}"
  -u "${WALLET}"
  --rig-id "${RIG_ID}"
  -t "${THREADS}"
)

# Prefer XMRig's native file logging (important for correct PID tracking).
if [[ "${EXTRA_ARGS}" != *"--log-file"* ]]; then
  cmd+=(--log-file "${log_file}")
fi

echo "Starting xmrig..."
echo "  bin: ${XMRIG_BIN}"
echo "  pool: ${POOL}"
echo "  rig: ${RIG_ID}"
echo "  threads: ${THREADS}"
echo "  log: ${log_file}"
echo "  args: ${EXTRA_ARGS}"

if (( foreground == 1 )); then
  echo "$$" > "${pid_file}"
  # shellcheck disable=SC2086
  exec "${cmd[@]}" ${EXTRA_ARGS}
else
  # shellcheck disable=SC2086
  nohup "${cmd[@]}" ${EXTRA_ARGS} >/dev/null 2>&1 &
  echo "$!" > "${pid_file}"
  echo "Started in background (pid $(cat "${pid_file}"))."
fi

