#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/stop.sh [--env-file PATH]

Stops only the xmrig process started by this repo (tracked via run/xmrig.pid).
EOF
}

env_file=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --env-file) env_file="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root_dir="$(CDPATH= cd -- "${script_dir}/.." && pwd)"

# Optional: load env so we can verify executable path.
if [[ -z "${env_file}" ]]; then
  env_file="${root_dir}/.env"
fi
if [[ -f "${env_file}" ]]; then
  set -a
  # shellcheck disable=SC1090
  . "${env_file}"
  set +a
fi

XMRIG_BIN="${XMRIG_BIN:-}"
pid_file="${root_dir}/run/xmrig.pid"

if [[ ! -f "${pid_file}" ]]; then
  echo "No PID file found (${pid_file}). Nothing to stop."
  exit 0
fi

pid="$(cat "${pid_file}" || true)"
if [[ -z "${pid}" ]]; then
  echo "PID file is empty. Removing it."
  rm -f "${pid_file}"
  exit 0
fi

if ! kill -0 "${pid}" 2>/dev/null; then
  echo "Process ${pid} is not running. Removing stale PID file."
  rm -f "${pid_file}"
  exit 0
fi

# Verify it's xmrig (and ideally the configured path) before killing.
exe_path=""
if [[ -r "/proc/${pid}/exe" ]]; then
  exe_path="$(readlink -f "/proc/${pid}/exe" 2>/dev/null || true)"
fi
comm=""
if [[ -r "/proc/${pid}/comm" ]]; then
  comm="$(cat "/proc/${pid}/comm" 2>/dev/null || true)"
fi

if [[ -n "${XMRIG_BIN}" ]]; then
  resolved_configured="$(readlink -f "${XMRIG_BIN}" 2>/dev/null || true)"
  if [[ -n "${exe_path}" && -n "${resolved_configured}" && "${exe_path}" != "${resolved_configured}" ]]; then
    echo "Refusing to stop PID ${pid}: exe mismatch" >&2
    echo "  pid exe: ${exe_path}" >&2
    echo "  XMRIG_BIN: ${resolved_configured}" >&2
    echo "If you are sure, remove ${pid_file} and stop the process manually." >&2
    exit 1
  fi
else
  if [[ "${comm}" != "xmrig" && "${comm}" != "xmrig.exe" ]]; then
    echo "Refusing to stop PID ${pid}: not xmrig (comm=${comm:-unknown})." >&2
    echo "If you are sure, remove ${pid_file} and stop the process manually." >&2
    exit 1
  fi
fi

echo "Stopping xmrig (pid ${pid})..."
kill -TERM "${pid}"

for _ in $(seq 1 30); do
  if ! kill -0 "${pid}" 2>/dev/null; then
    rm -f "${pid_file}"
    echo "Stopped."
    exit 0
  fi
  sleep 1
done

echo "Still running after 30s; sending SIGKILL..."
kill -KILL "${pid}" 2>/dev/null || true
rm -f "${pid_file}"
echo "Stopped (forced)."

