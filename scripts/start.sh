#!/bin/bash
set -euo pipefail

# Get script directory to locate .env
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_ROOT/.env"
LOG_DIR="$PROJECT_ROOT/logs"
RUN_DIR="$PROJECT_ROOT/run"
PID_FILE="$RUN_DIR/xmrig.pid"

# Check for .env file
if [ ! -f "$ENV_FILE" ]; then
    echo "Error: .env file not found at $ENV_FILE"
    echo "Please copy config/xmrig.env.example to .env and configure it."
    exit 1
fi

# Load environment variables
source "$ENV_FILE"

# Validate required variables
if [ -z "${WALLET:-}" ]; then
    echo "Error: WALLET address is not set in .env"
    exit 1
fi

if [ -z "${XMRIG_BIN:-}" ]; then
    echo "Error: XMRIG_BIN path is not set in .env"
    exit 1
fi

if [ ! -x "$XMRIG_BIN" ]; then
    echo "Error: XMRIG binary not found or not executable at $XMRIG_BIN"
    exit 1
fi

# Ensure directories exist
mkdir -p "$LOG_DIR"
mkdir -p "$RUN_DIR"

# Check if already running
if [ -f "$PID_FILE" ]; then
    if ps -p $(cat "$PID_FILE") > /dev/null 2>&1; then
        echo "XMRig is already running (PID $(cat "$PID_FILE")). Use stop.sh first."
        exit 1
    else
        # Stale PID file
        rm "$PID_FILE"
    fi
fi

# Ensure --randomx-no-numa is present if on Pi 5 (or just always for this repo)
# The prompt specifically asks to ensure this flag is used.
if [[ "${EXTRA_ARGS:-}" != *"--randomx-no-numa"* ]]; then
    echo "Warning: --randomx-no-numa not found in EXTRA_ARGS."
    echo "Adding it automatically to prevent OOM kills on Pi 5."
    EXTRA_ARGS="${EXTRA_ARGS:-} --randomx-no-numa"
fi

# Construct command
CMD="$XMRIG_BIN -o $POOL -u $WALLET -p $RIG_ID -t ${THREADS:-3} $EXTRA_ARGS"

echo "Starting XMRig..."
echo "Pool: $POOL"
echo "Threads: ${THREADS:-3}"

if [ "${1:-}" == "--foreground" ]; then
    echo "Running in foreground. Press Ctrl+C to stop."
    $CMD
else
    # Background mode
    LOG_FILE="$LOG_DIR/xmrig.log"
    echo "Running in background. Logs: $LOG_FILE"
    nohup $CMD > "$LOG_FILE" 2>&1 &
    PID=$!
    echo $PID > "$PID_FILE"
    echo "Started with PID $PID"
fi
