# Contributing to LinuxScripts

Thank you for your interest in improving LinuxScripts!

## Principles & Guidelines

1. **Standards:**
   - Every script must start with `#!/usr/bin/env bash` and `set -euo pipefail`.
   - Implement both `-h` and `--help` with a line starting with `Usage:` (and avoid literal `$(basename "$0")` inside single-quoted heredocs).
   - Quote all variables properly and handle filenames containing spaces and Unicode safely.
   - Use Bash arrays instead of word-split strings or `eval`.
   - Minimize external dependencies; prefer core POSIX / standard Linux utilities with graceful fallbacks.
   - Handle non-systemd hosts (OpenRC, minimal, containers) and root execution without assuming `sudo` is installed.

2. **Safety First:**
   - Default to read-only or dry-run modes where practical.
   - Destructive operations (process termination, package removal, cache clearing, symlink/file removal) must require explicit flags and user confirmation.
   - Never run unvalidated `rm -rf` commands.
   - Security and SSH audits must remain strictly read-only.

3. **Testing:**
   - Verify syntax: `bash -n <script>`
   - Verify ShellCheck: `shellcheck <script>`
   - Ensure executable permissions (`chmod +x <script>`).
   - Run the test suites before opening a pull request:
     ```bash
     bash tests/test_all.sh
     python3 tests/tui_pty_test.py
     ```

## Submitting Pull Requests

- Branch from `main` (do not push directly to `main`).
- Keep commits focused, descriptive, and atomic.
- Include a concise summary of changes and testing performed.
- Ensure CI checks pass across Ubuntu, Fedora, Arch, and Alpine.
