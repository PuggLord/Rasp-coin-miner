#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
RUN_DIR="$PROJECT_ROOT/run"
PID_FILE="$RUN_DIR/xmrig.pid"

if [ ! -f "$PID_FILE" ]; then
    echo "No PID file found at $PID_FILE. Is XMRig running?"
    exit 1
fi

PID=$(cat "$PID_FILE")

if ! ps -p "$PID" > /dev/null 2>&1; then
    echo "Process $PID is not running. Removing stale PID file."
    rm "$PID_FILE"
    exit 0
fi

echo "Stopping XMRig (PID $PID)..."
kill "$PID"

# Wait for it to exit
TIMEOUT=10
COUNT=0
while ps -p "$PID" > /dev/null 2>&1; do
    sleep 1
    COUNT=$((COUNT+1))
    if [ "$COUNT" -ge "$TIMEOUT" ]; then
        echo "Process did not exit gracefully. Force killing..."
        kill -9 "$PID"
        break
    fi
done

rm "$PID_FILE"
echo "Stopped."
