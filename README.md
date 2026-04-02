# Micdra

Micdra is a local push-to-talk voice drafting tool for developers. It records from your microphone, transcribes speech with `faster-whisper` on your GPU, copies the result to the clipboard, and exposes runtime state through GNOME hotkeys and a tray icon.

## Features

- Push-to-talk voice drafting
- Local transcription with `faster-whisper`
- GPU acceleration through Docker + NVIDIA runtime
- Automatic clipboard copy on transcription
- GNOME tray status for `starting`, `ready`, `recording`, and `transcribing`
- Idle model offload plus full container shutdown after long inactivity
- Max recording duration with implicit stop and automatic transcription
- Locking to prevent overlapping recordings and duplicate hotkey triggers

## Requirements

- Linux desktop environment
- Docker Engine + Docker Compose
- NVIDIA GPU with NVIDIA Container Toolkit
- `xclip`
- `notify-send`
- `arecord` (ALSA)
- GNOME-compatible tray support for the optional status icon

## Runtime files

Micdra stores its transient runtime state under `/tmp/micdra*`.

## Project files

- `transcribe.sh`: hotkey entrypoint
- `record-session.sh`: isolated recording session with timeout
- `transcribe-audio.sh`: shared audio-to-text helper
- `manage.sh`: service lifecycle management
- `idle-monitor.sh`: auto-shutdown after idle TTL
- `indicator.sh`: tray controller
- `tray-indicator.py`: GTK tray daemon
- `docker-compose.yml`: `faster-whisper-server` container definition

## Quick start

1. Install the system dependencies listed above.
2. Start the service:

```bash
./manage.sh start
```

3. Bind `transcribe.sh` to a global keyboard shortcut in your desktop environment.
4. Trigger the shortcut once to start recording.
5. Trigger it again to stop, transcribe, and copy the result to the clipboard.

## Environment variables

- `MICDRA_CONTAINER_TTL`
  Container idle timeout in seconds before full shutdown. Default: `7200`
- `MICDRA_IDLE_POLL`
  Idle monitor polling interval in seconds. Default: `60`
- `MICDRA_MAX_RECORD_SECONDS`
  Maximum recording duration before implicit stop + auto-transcription. Default: `600`

## Notes

- This repository intentionally stays generic and does not include machine-specific hotkeys, absolute home paths, or personal desktop setup notes.
- Local installation notes and host-specific rehydration steps should live outside the public repo.
