#!/usr/bin/env python3

import os
import signal
from pathlib import Path

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk


STATE_FILE = Path("/tmp/micdra.state")
TEXT_FILE = Path("/tmp/micdra.state-text")
PID_FILE = Path("/tmp/micdra-indicator.pid")

STATE_CONFIG = {
    "starting": ("dialog-warning", "Micdra: starting..."),
    "ready": ("emblem-default", "Micdra: ready"),
    "recording": ("media-record", "Micdra: recording"),
    "transcribing": ("system-run", "Micdra: transcribing"),
    "error": ("dialog-error", "Micdra: error"),
    "stopped": ("", ""),
}


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8").strip()
    except FileNotFoundError:
        return ""


def write_pid() -> None:
    PID_FILE.write_text(str(os.getpid()), encoding="utf-8")


def cleanup(*_args) -> None:
    try:
        if PID_FILE.exists() and PID_FILE.read_text(encoding="utf-8").strip() == str(os.getpid()):
            PID_FILE.unlink()
    except FileNotFoundError:
        pass
    Gtk.main_quit()


class TrayIndicator:
    def __init__(self) -> None:
        self.icon = Gtk.StatusIcon()
        self.icon.set_title("Micdra")
        self.icon.set_visible(False)
        self.last_state = None
        self.last_text = None

    def update(self) -> bool:
        state = read_text(STATE_FILE) or "stopped"
        extra_text = read_text(TEXT_FILE)
        icon_name, default_text = STATE_CONFIG.get(state, STATE_CONFIG["error"])
        tooltip = extra_text or default_text

        if state == self.last_state and tooltip == self.last_text:
            return True

        self.last_state = state
        self.last_text = tooltip

        if state == "stopped":
            self.icon.set_visible(False)
            return True

        self.icon.set_from_icon_name(icon_name)
        self.icon.set_tooltip_text(tooltip)
        self.icon.set_visible(True)
        return True


def main() -> None:
    write_pid()
    signal.signal(signal.SIGTERM, cleanup)
    signal.signal(signal.SIGINT, cleanup)

    indicator = TrayIndicator()
    indicator.update()
    GLib.timeout_add(400, indicator.update)
    Gtk.main()


if __name__ == "__main__":
    main()
