#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_FILE="/tmp/micdra.state"
TEXT_FILE="/tmp/micdra.state-text"
PID_FILE="/tmp/micdra-indicator.pid"
DAEMON="$SCRIPT_DIR/tray-indicator.py"

ensure_daemon() {
    if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
        return 0
    fi

    if [ -z "${DISPLAY:-}" ]; then
        return 0
    fi

    nohup python3 "$DAEMON" >/tmp/micdra-indicator.log 2>&1 &
    sleep 1
}

case "${1:-}" in
    set)
        state="${2:-}"
        text="${3:-}"
        if [ -z "$state" ]; then
            echo "Uso: $0 set <starting|ready|recording|transcribing|error|stopped> [texto]" >&2
            exit 1
        fi
        printf '%s\n' "$state" > "$STATE_FILE"
        printf '%s\n' "$text" > "$TEXT_FILE"
        ensure_daemon
        ;;
    get)
        if [ -f "$STATE_FILE" ]; then
            cat "$STATE_FILE"
        else
            echo "stopped"
        fi
        ;;
    clear)
        printf '%s\n' "stopped" > "$STATE_FILE"
        : > "$TEXT_FILE"
        ;;
    *)
        echo "Uso: $0 [set|get|clear]" >&2
        exit 1
        ;;
esac
