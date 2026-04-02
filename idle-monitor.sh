#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="/tmp/micdra-idle-monitor.pid"
LAST_USED_FILE="/tmp/micdra.last-used"
TIMEOUT_SECONDS="${MICDRA_CONTAINER_TTL:-7200}"
POLL_INTERVAL_SECONDS="${MICDRA_IDLE_POLL:-60}"
INDICATOR_SCRIPT="$SCRIPT_DIR/indicator.sh"

cleanup() {
    if [ "${1:-}" = "stop-container" ]; then
        cd "$SCRIPT_DIR" && docker compose down >/dev/null 2>&1 || true
        bash "$INDICATOR_SCRIPT" clear
    fi
    if [ -f "$PID_FILE" ] && [ "$(cat "$PID_FILE" 2>/dev/null)" = "$$" ]; then
        rm -f "$PID_FILE"
    fi
}

trap 'cleanup' EXIT
trap 'cleanup stop-container; exit 0' INT TERM

echo $$ > "$PID_FILE"
touch "$LAST_USED_FILE"

while true; do
    if [ ! -f "$PID_FILE" ] || [ "$(cat "$PID_FILE" 2>/dev/null)" != "$$" ]; then
        exit 0
    fi

    if ! cd "$SCRIPT_DIR" || ! docker compose ps -q faster-whisper >/dev/null 2>&1; then
        exit 0
    fi

    now="$(date +%s)"
    last_used="$(stat -c %Y "$LAST_USED_FILE" 2>/dev/null || echo "$now")"
    idle_seconds=$((now - last_used))

    if [ "$idle_seconds" -ge "$TIMEOUT_SECONDS" ]; then
        echo "Micdra idle for ${idle_seconds}s; stopping container..."
        cleanup stop-container
        exit 0
    fi

    sleep "$POLL_INTERVAL_SECONDS"
done
