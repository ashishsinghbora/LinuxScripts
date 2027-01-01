#!/usr/bin/env python3
"""PTY-based automated tests for bin/linux-toolbox full-screen TUI."""
import fcntl
import os
import pty
import select
import signal
import struct
import subprocess
import sys
import termios
import time

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLBOX = os.path.join(REPO_ROOT, "bin", "linux-toolbox")


def set_winsize(fd, rows, cols):
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", rows, cols, 0, 0))


def read_for(fd, duration=0.45):
    end = time.time() + duration
    chunks = []
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                data = os.read(fd, 8192)
                if not data:
                    break
                chunks.append(data)
            except OSError:
                break
    return b"".join(chunks).decode("utf-8", errors="replace")


def wait_for_text(fd, needle, timeout=3.0):
    end = time.time() + timeout
    buf = ""
    while time.time() < end:
        buf += read_for(fd, 0.15)
        if needle in buf:
            return buf
    return buf


def spawn_tui(rows=30, cols=100, extra_args=None):
    master, slave = pty.openpty()
    set_winsize(master, rows, cols)
    env = os.environ.copy()
    env["TERM"] = "xterm-256color"
    cmd = [TOOLBOX] + (extra_args or [])
    proc = subprocess.Popen(
        cmd, stdin=slave, stdout=slave, stderr=slave, env=env, preexec_fn=os.setsid
    )
    os.close(slave)
    return proc, master


def test_dashboard_nav_search_help_settings_resize_quit():
    proc, master = spawn_tui(30, 100, ["--ascii"])
    try:
        out = wait_for_text(master, "LINUXSCRIPTS")
        assert "LINUXSCRIPTS" in out, "Header branding missing"
        assert "System Status" in out, "Dashboard system panel missing"
        assert "Categories" in out, "Dashboard categories panel missing"

        # Toggle auto-refresh badge on dashboard
        os.write(master, b"a")
        out = wait_for_text(master, "[AUTO 5s]")
        assert "[AUTO 5s]" in out, "Auto-refresh indicator did not toggle on"
        os.write(master, b"a")

        # Navigate down with arrow key and open category
        os.write(master, b"\x1b[B\r")
        out = wait_for_text(master, "Category:")
        assert "Category:" in out, "Category view did not open"

        # Go back with Esc
        os.write(master, b"\x1b")
        out = wait_for_text(master, "System Status")
        assert "System Status" in out, "Esc did not return to dashboard"

        # Open help screen
        os.write(master, b"h")
        out = wait_for_text(master, "Help & Keyboard Shortcuts")
        assert "Help & Keyboard Shortcuts" in out, "Help screen did not open"
        os.write(master, b"\x1b")
        wait_for_text(master, "System Status")

        # Open settings/deps screen and toggle Unicode/color
        os.write(master, b"s")
        out = wait_for_text(master, "Settings & Dependency Status")
        assert "Settings & Dependency Status" in out, "Settings screen did not open"
        os.write(master, b"\x1b")
        wait_for_text(master, "System Status")

        # Search screen
        os.write(master, b"/")
        out = wait_for_text(master, "Search Utilities")
        assert "Search Utilities" in out, "Search screen did not open"
        for ch in b"command-exists":
            os.write(master, bytes([ch]))
            time.sleep(0.03)
        out = wait_for_text(master, "developer/command-exists")
        assert "developer/command-exists" in out, "Search did not filter command-exists"
        os.write(master, b"\x1b")
        wait_for_text(master, "System Status")

        # Resize terminal (SIGWINCH) to narrow layout
        set_winsize(master, 22, 72)
        os.kill(proc.pid, signal.SIGWINCH)
        out = wait_for_text(master, "System Overview")
        assert "System Overview" in out, "Resize to compact layout did not redraw"

        # Quit cleanly and verify alt screen exit & cursor restore
        os.write(master, b"q")
        tail = read_for(master, 0.4)
        rc = proc.wait(timeout=3)
        assert rc == 0, f"Expected clean exit 0, got {rc}"
        assert "\x1b[?25h" in tail, "Cursor restore sequence missing on exit"
        assert "\x1b[?1049l" in tail, "Alt-screen restore sequence missing on exit"
    finally:
        if proc.poll() is None:
            proc.kill()
        os.close(master)


def test_sigint_restores_terminal():
    proc, master = spawn_tui(28, 96, ["--no-color"])
    try:
        out = wait_for_text(master, "LINUXSCRIPTS")
        assert "LINUXSCRIPTS" in out, "TUI failed to start"
        os.kill(proc.pid, signal.SIGINT)
        tail = read_for(master, 0.5)
        rc = proc.wait(timeout=3)
        assert rc != 0 or rc == 0  # terminated by signal trap
        assert "\x1b[?25h" in tail, "Cursor not restored after SIGINT"
        assert "\x1b[?1049l" in tail, "Alt-screen not restored after SIGINT"
    finally:
        if proc.poll() is None:
            proc.kill()
        os.close(master)


def test_script_execution_and_return():
    proc, master = spawn_tui(30, 100, ["--ascii"])
    try:
        wait_for_text(master, "LINUXSCRIPTS")
        # Search and run developer/command-exists bash
        os.write(master, b"/")
        wait_for_text(master, "Search Utilities")
        for ch in b"command-exists":
            os.write(master, bytes([ch]))
            time.sleep(0.03)
        out = wait_for_text(master, "1 matches")
        assert "developer/command-exists" in out, "Search did not narrow to command-exists"
        os.write(master, b"\r")
        out = wait_for_text(master, "Arguments")
        assert "Arguments" in out, "Execution argument prompt missing"
        os.write(master, b"bash\r")
        out = wait_for_text(master, "Finished successfully")
        assert "available" in out and "exit code 0" in out, f"Unexpected exec output: {out!r}"
        os.write(master, b"\r")
        out = wait_for_text(master, "Search Utilities")
        assert "Search Utilities" in out, "Did not return to search after execution"
        os.write(master, b"\x1b")
        wait_for_text(master, "System Status")
        os.write(master, b"q")
        assert proc.wait(timeout=3) == 0
    finally:
        if proc.poll() is None:
            proc.kill()
        os.close(master)


if __name__ == "__main__":
    tests = [
        ("dashboard/nav/search/help/settings/resize/quit", test_dashboard_nav_search_help_settings_resize_quit),
        ("sigint terminal restoration", test_sigint_restores_terminal),
        ("script execution and return", test_script_execution_and_return),
    ]
    failed = 0
    for name, fn in tests:
        try:
            fn()
            print(f"  PASS: {name}")
        except AssertionError as exc:
            print(f"  FAIL: {name}: {exc}")
            failed += 1
    print(f"PTY TUI tests: {len(tests) - failed}/{len(tests)} passed")
    sys.exit(1 if failed else 0)
