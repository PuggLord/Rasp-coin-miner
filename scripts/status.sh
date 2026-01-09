#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
LOG_FILE="$PROJECT_ROOT/logs/xmrig.log"
RUN_DIR="$PROJECT_ROOT/run"
PID_FILE="$RUN_DIR/xmrig.pid"

echo "=== Status ==="
if [ -f "$PID_FILE" ] && ps -p $(cat "$PID_FILE") > /dev/null 2>&1; then
    PID=$(cat "$PID_FILE")
    echo "Status: RUNNING (PID $PID)"
    
    # Try to find hashrate in logs if available
    if [ -f "$LOG_FILE" ]; then
        echo ""
        echo "=== Last 5 Log Lines ==="
        tail -n 5 "$LOG_FILE"
        
        echo ""
        echo "=== Recent Hashrate (from logs) ==="
        grep "speed" "$LOG_FILE" | tail -n 1 || echo "No hashrate data yet."
    else
        echo "Log file not found at $LOG_FILE"
    fi
else
    echo "Status: STOPPED"
    if [ -f "$PID_FILE" ]; then
        echo "(Stale PID file exists at $PID_FILE)"
    fi
fi
