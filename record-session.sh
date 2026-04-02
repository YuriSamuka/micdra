#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="/tmp/micdra.pid"
AUDIO_FILE="/tmp/micdra.wav"
MAX_RECORD_SECONDS="${MICDRA_MAX_RECORD_SECONDS:-600}"
TRANSCRIBE_AUDIO_SCRIPT="$SCRIPT_DIR/transcribe-audio.sh"

recorder_pid=""
stop_requested=0

touch_activity() {
    "$SCRIPT_DIR/manage.sh" touch >/dev/null 2>&1 || true
}

cleanup() {
    if [ -n "$recorder_pid" ] && kill -0 "$recorder_pid" 2>/dev/null; then
        kill "$recorder_pid" 2>/dev/null || true
        wait "$recorder_pid" 2>/dev/null || true
    fi

    if [ -f "$PID_FILE" ] && [ "$(cat "$PID_FILE" 2>/dev/null)" = "$$" ]; then
        rm -f "$PID_FILE"
    fi
}

handle_stop() {
    stop_requested=1
    cleanup
    bash "$SCRIPT_DIR/indicator.sh" set ready
    exit 0
}

trap handle_stop INT TERM
trap cleanup EXIT

rm -f "$AUDIO_FILE"
echo $$ > "$PID_FILE"
touch_activity
bash "$SCRIPT_DIR/indicator.sh" set recording

timeout --foreground --signal=TERM --kill-after=2 "$MAX_RECORD_SECONDS" \
    arecord -f S16_LE -r 16000 -c 1 -q "$AUDIO_FILE" &
recorder_pid=$!

set +e
wait "$recorder_pid"
status=$?
set -e

rm -f "$PID_FILE"
touch_activity

if [ "$stop_requested" -eq 1 ]; then
    bash "$SCRIPT_DIR/indicator.sh" set ready
    exit 0
fi

if [ "$status" -eq 124 ]; then
    notify-send -u normal -i media-record "Micdra" "Maximum recording time reached; transcribing automatically."
    MICDRA_TRANSCRIBE_SOURCE=timeout bash "$TRANSCRIBE_AUDIO_SCRIPT" "$AUDIO_FILE"
    exit 0
fi

if [ "$status" -ne 0 ] && [ "$status" -ne 143 ]; then
    bash "$SCRIPT_DIR/indicator.sh" set error "Micdra: recording error"
    notify-send -u critical "Micdra" "Recording error."
    exit 1
fi

bash "$SCRIPT_DIR/indicator.sh" set ready
