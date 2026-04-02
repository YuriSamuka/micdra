#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUDIO_FILE="${1:-/tmp/micdra.wav}"
API_URL="http://localhost:8000/v1/audio/transcriptions"
MODEL="Systran/faster-whisper-large-v3"
INDICATOR_SCRIPT="$SCRIPT_DIR/indicator.sh"
SOURCE_LABEL="${MICDRA_TRANSCRIBE_SOURCE:-manual}"

touch_activity() {
    "$SCRIPT_DIR/manage.sh" touch >/dev/null 2>&1 || true
}

if [ ! -f "$AUDIO_FILE" ] || [ ! -s "$AUDIO_FILE" ]; then
    bash "$INDICATOR_SCRIPT" set ready
    notify-send -u critical "Micdra" "No recorded audio found."
    rm -f "$AUDIO_FILE"
    exit 1
fi

bash "$INDICATOR_SCRIPT" set transcribing
notify-send -i audio-input-microphone "Micdra" "Transcribing..."

RESPONSE=$(curl -s --max-time 180 -X POST "$API_URL" \
    -F "file=@${AUDIO_FILE};type=audio/wav" \
    -F "model=$MODEL" \
    -F "response_format=json")

RESULT=$(echo "$RESPONSE" | jq -r '.text // empty')

if [ -z "$RESULT" ]; then
    bash "$INDICATOR_SCRIPT" set ready
    notify-send -u critical "Micdra" "Transcription error: $RESPONSE"
    rm -f "$AUDIO_FILE"
    exit 1
fi

touch_activity
bash "$INDICATOR_SCRIPT" set ready
printf '%s' "$RESULT" | xclip -selection clipboard

if [ "$SOURCE_LABEL" = "timeout" ]; then
    notify-send -i edit-copy "Micdra" "Maximum recording time reached; transcript copied."
else
    PREVIEW="${RESULT:0:100}"
    notify-send -i edit-copy "Micdra" "Copied: $PREVIEW"
fi

rm -f "$AUDIO_FILE"
