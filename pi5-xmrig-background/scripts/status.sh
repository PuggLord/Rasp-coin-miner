#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/status.sh [--env-file PATH]

Shows:
  - Whether xmrig started by this repo is running (PID file)
  - Last log lines
  - Recent hashrate/speed lines (best-effort)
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

if [[ -z "${env_file}" ]]; then
  env_file="${root_dir}/.env"
fi

if [[ -f "${env_file}" ]]; then
  set -a
  # shellcheck disable=SC1090
  . "${env_file}"
  set +a
fi

pid_file="${root_dir}/run/xmrig.pid"
log_file="${root_dir}/logs/xmrig.log"

echo "PID file: ${pid_file}"
if [[ -f "${pid_file}" ]]; then
  pid="$(cat "${pid_file}" || true)"
  if [[ -n "${pid}" ]] && kill -0 "${pid}" 2>/dev/null; then
    echo "Status: RUNNING (pid ${pid})"
    if [[ -r "/proc/${pid}/cmdline" ]]; then
      echo "Command:"
      tr '\0' ' ' < "/proc/${pid}/cmdline" | sed 's/^/  /'
    fi
  else
    echo "Status: NOT RUNNING (stale PID file)"
  fi
else
  echo "Status: NOT RUNNING"
fi

echo
echo "Log file: ${log_file}"
if [[ -f "${log_file}" ]]; then
  echo "--- last 30 lines ---"
  tail -n 30 "${log_file}" || true
  echo
  echo "--- recent hashrate/speed lines (best-effort) ---"
  # Don't fail if grep finds nothing.
  tail -n 400 "${log_file}" 2>/dev/null | grep -E "(speed|hashrate|H/s)" | tail -n 30 || true
else
  echo "No log file yet."
fi

