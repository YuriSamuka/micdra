# Troubleshooting

## Nothing happens when the shortcut is pressed

Check:

- the global shortcut still points to `transcribe.sh`
- the script files are executable
- `notify-send`, `xclip`, and `arecord` are installed

## The service does not start

Run:

```bash
./manage.sh start
./manage.sh logs
```

Common causes:

- Docker not running
- NVIDIA runtime not available
- model startup taking longer than expected

## Recording gets stuck

Micdra uses a lock to prevent duplicate hotkey execution. If the workflow wedges, stop and restart the service, then remove stale runtime files under `/tmp/micdra*`.

## Long recordings

Micdra enforces a maximum recording duration. When the limit is reached, Micdra stops recording implicitly, transcribes the captured audio, and copies the transcript to the clipboard.

## Repetitive or hallucinated output

Whisper-family models can hallucinate on silence, noise, or weak speech segments. This is a known model behavior, not necessarily a Micdra-specific bug. Future mitigation can include stronger VAD, silence handling, repetition filtering, or a cleanup pipeline.
