# Architecture

Micdra is a desktop-first voice drafting workflow built around a small set of cooperating scripts.

## Flow

1. A global desktop shortcut triggers `transcribe.sh`.
2. `transcribe.sh` acquires a lock to serialize all hotkey invocations.
3. If no recording is active, it ensures the transcription service is running and starts `record-session.sh`.
4. If a recording is active, it stops the session and calls `transcribe-audio.sh`.
5. `transcribe-audio.sh` sends the recorded WAV file to `faster-whisper-server`, copies the transcript to the clipboard, and updates the tray state.

## Components

- `docker-compose.yml`
  Runs `faster-whisper-server` with NVIDIA runtime.
- `manage.sh`
  Starts, stops, and monitors the transcription service.
- `idle-monitor.sh`
  Stops the full container after a long idle period.
- `transcribe.sh`
  Hotkey entrypoint and concurrency gatekeeper.
- `record-session.sh`
  Owns the microphone session and enforces the max recording duration.
- `transcribe-audio.sh`
  Shared helper for manual stop and implicit timeout stop.
- `indicator.sh`
  Small controller that updates tray state files and ensures the tray daemon is running.
- `tray-indicator.py`
  GTK tray daemon that reflects runtime state in the top bar.

## State

Micdra keeps ephemeral runtime state under `/tmp/micdra*`, including:

- current tray state
- lock file
- active recording PID
- temporary WAV recording
- idle monitor bookkeeping

## Design goals

- fast keyboard-first workflow
- local transcription
- explicit runtime state visibility
- resilience against duplicate hotkey presses
- automatic cleanup after long inactivity
