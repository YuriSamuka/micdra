#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="/tmp/micdra.pid"
AUDIO_FILE="/tmp/micdra.wav"
LOCK_FILE="/tmp/micdra.lock"
INDICATOR_SCRIPT="$SCRIPT_DIR/indicator.sh"
RECORD_LOG="/tmp/micdra-record.log"
TRANSCRIBE_AUDIO_SCRIPT="$SCRIPT_DIR/transcribe-audio.sh"

touch_activity() {
    "$SCRIPT_DIR/manage.sh" touch >/dev/null 2>&1 || true
}

notify_busy_state() {
    local state
    state="$(bash "$INDICATOR_SCRIPT" get 2>/dev/null || echo "stopped")"
    case "$state" in
        starting)
            notify-send -u normal "Micdra" "Starting the transcriber... please wait."
            ;;
        transcribing)
            notify-send -u normal "Micdra" "Transcription in progress... please wait."
            ;;
        recording)
            notify-send -u normal "Micdra" "A recording is already in progress."
            ;;
        *)
            notify-send -u normal "Micdra" "Action in progress... please wait."
            ;;
    esac
}

wait_for_recording_stop() {
    local pid="$1"
    for _ in $(seq 1 30); do
        if ! kill -0 "$pid" 2>/dev/null; then
            break
        fi
        sleep 0.1
    done
}

is_recording_active() {
    [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE" 2>/dev/null)" 2>/dev/null
}

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    notify_busy_state
    exit 0
fi

if is_recording_active; then
    # Segunda pressão: para gravação e transcreve
    recording_pid="$(cat "$PID_FILE")"
    kill "$recording_pid" 2>/dev/null || true
    wait_for_recording_stop "$recording_pid"
    touch_activity

    flock -u 9
    exec 9>&-
    MICDRA_TRANSCRIBE_SOURCE=manual bash "$TRANSCRIBE_AUDIO_SCRIPT" "$AUDIO_FILE"
else
    # Primeira pressão: inicia gravação
    bash "$INDICATOR_SCRIPT" set starting
    "$SCRIPT_DIR/manage.sh" ensure-running >/dev/null
    touch_activity
    if is_recording_active; then
        notify-send -u normal "Micdra" "A recording is already in progress."
        exit 0
    fi
    (
        flock -u 9
        exec "$SCRIPT_DIR/record-session.sh" >"$RECORD_LOG" 2>&1
    ) &
    notify-send -i audio-input-microphone "Micdra" "Recording... trigger the shortcut again to stop."
fi
