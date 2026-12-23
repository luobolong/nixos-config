#!/usr/bin/env python3
"""Use click-to-focus in Umbriel stacking workspaces and restore config otherwise."""

import json
import signal
import subprocess
import sys

KEY = "input.focus.follows_mouse"


class _StopRequested(BaseException):
    pass


def set_click_to_focus() -> None:
    subprocess.run(
        ["umbriel", "config", "set", KEY, '"off"'],
        check=True,
        stdout=subprocess.DEVNULL,
    )


def restore_focus() -> None:
    subprocess.run(
        ["umbriel", "config", "unset", KEY],
        check=False,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def desired_mode(message: object) -> str | None:
    if not isinstance(message, dict) or message.get("event") != "workspaces":
        return None
    workspaces = message.get("data")
    if not isinstance(workspaces, list):
        return None
    focused = next(
        (ws for ws in workspaces if isinstance(ws, dict) and ws.get("focused")),
        None,
    )
    if focused is None:
        return None
    return "off" if focused.get("layout") == "stacking" else "default"


def main() -> int:
    def handle_stop(_signum: int, _frame: object) -> None:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        signal.signal(signal.SIGINT, signal.SIG_IGN)
        raise _StopRequested

    signal.signal(signal.SIGTERM, handle_stop)
    signal.signal(signal.SIGINT, handle_stop)

    proc = subprocess.Popen(
        ["umbriel", "subscribe", "workspaces"],
        stdout=subprocess.PIPE,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    applied: str | None = None
    override_active = False

    try:
        assert proc.stdout is not None
        for line in proc.stdout:
            line = line.strip()
            if not line:
                continue
            try:
                message = json.loads(line)
            except json.JSONDecodeError:
                continue
            desired = desired_mode(message)
            if desired is None or desired == applied:
                continue
            if desired == "off":
                override_active = True
                set_click_to_focus()
            else:
                restore_focus()
                override_active = False
            applied = desired
    except _StopRequested:
        return 0
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
        if override_active:
            restore_focus()

    return proc.returncode or 1


if __name__ == "__main__":
    sys.exit(main())
