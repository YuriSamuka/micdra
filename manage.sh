#!/bin/bash

set -euo pipefail

# Micdra — faster-whisper service management
# Usage: ./manage.sh [start|stop|status|logs|ensure-running|touch]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="/tmp/micdra-idle-monitor.pid"
LAST_USED_FILE="/tmp/micdra.last-used"
TIMEOUT_SECONDS="${MICDRA_CONTAINER_TTL:-7200}"
INDICATOR_SCRIPT="$SCRIPT_DIR/indicator.sh"

start_idle_monitor() {
    if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
        return 0
    fi

    if command -v setsid >/dev/null 2>&1; then
        setsid "$SCRIPT_DIR/idle-monitor.sh" </dev/null >/tmp/micdra-idle-monitor.log 2>&1 &
    else
        nohup "$SCRIPT_DIR/idle-monitor.sh" </dev/null >/tmp/micdra-idle-monitor.log 2>&1 &
    fi

    sleep 1

    if [ ! -f "$PID_FILE" ] || ! kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
        echo "Failed to start idle monitor. Check /tmp/micdra-idle-monitor.log"
        exit 1
    fi
}

stop_idle_monitor() {
    if [ -f "$PID_FILE" ]; then
        kill "$(cat "$PID_FILE")" 2>/dev/null || true
        rm -f "$PID_FILE"
    fi
}

touch_last_used() {
    touch "$LAST_USED_FILE"
}

case "${1:-}" in
    start)
        echo "Starting faster-whisper..."
        bash "$INDICATOR_SCRIPT" set starting
        cd "$SCRIPT_DIR" && docker compose up -d
        touch_last_used
        echo "Waiting for service readiness..."
        for i in $(seq 1 30); do
            if curl -s --max-time 2 http://localhost:8000/health > /dev/null 2>&1; then
                start_idle_monitor
                bash "$INDICATOR_SCRIPT" set ready
                echo "Service ready at http://localhost:8000"
                exit 0
            fi
            sleep 2
        done
        bash "$INDICATOR_SCRIPT" set error "Micdra: startup timeout"
        echo "Startup timeout. Check logs with: ./manage.sh logs"
        exit 1
        ;;
    stop)
        echo "Stopping faster-whisper..."
        stop_idle_monitor
        cd "$SCRIPT_DIR" && docker compose down
        bash "$INDICATOR_SCRIPT" clear
        ;;
    status)
        if curl -s --max-time 2 http://localhost:8000/health > /dev/null 2>&1; then
            echo "Service: RUNNING (http://localhost:8000)"
        else
            echo "Service: STOPPED"
        fi
        cd "$SCRIPT_DIR" && docker compose ps
        if [ -f "$LAST_USED_FILE" ]; then
            now="$(date +%s)"
            last_used="$(stat -c %Y "$LAST_USED_FILE" 2>/dev/null || echo "$now")"
            idle_seconds=$((now - last_used))
            remaining=$((TIMEOUT_SECONDS - idle_seconds))
            if [ "$remaining" -lt 0 ]; then
                remaining=0
            fi
            echo "Current idle: ${idle_seconds}s"
            echo "Shutdown TTL: ${TIMEOUT_SECONDS}s"
            echo "Estimated remaining time: ${remaining}s"
        fi
        ;;
    logs)
        cd "$SCRIPT_DIR" && docker compose logs -f
        ;;
    ensure-running)
        touch_last_used
        if curl -s --max-time 2 http://localhost:8000/health > /dev/null 2>&1; then
            start_idle_monitor
            bash "$INDICATOR_SCRIPT" set ready
            exit 0
        fi
        "$0" start
        ;;
    touch)
        touch_last_used
        ;;
    *)
        echo "Usage: $0 [start|stop|status|logs|ensure-running|touch]"
        exit 1
        ;;
esac
