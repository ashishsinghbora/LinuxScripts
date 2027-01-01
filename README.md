# LinuxScripts

A practical, safe, and modular Bash administration toolkit for Linux systems administrators, developers, and power users — complete with a full-screen pure-Bash TUI dashboard and a direct CLI launcher.

> Small scripts. Useful results. Zero unnecessary bloat.

---

## Features

- **Full-Screen TUI Dashboard (`bin/linux-toolbox`)** — Pure Bash + ANSI terminal interface with live CPU/RAM/disk progress bars, network status, init/package manager detection, responsive wide/compact layouts, `SIGWINCH` resize handling, live search, help screen, dependency inspector, and Unicode/ASCII fallbacks.
- **96 Standalone Utilities Across 10 Categories** — System, Storage, Network, Processes, Security, Packages, Hardware, SSH, Developer, and Maintenance.
- **Shared Discovery & Execution Engine** — Both the TUI and CLI read the same `scripts/` layout dynamically.
- **Safety-First Defaults** — Read-only inspection by default; destructive actions require explicit flags (`--delete`, `--force`), dry-run previews (`-n` / `--dry-run`), or interactive confirmation.
- **Multi-Distro Compatible** — Works across Arch Linux, Manjaro, Debian, Ubuntu, Linux Mint, Fedora, RHEL/Alma/Rocky, openSUSE, and Alpine Linux, with graceful handling of OpenRC and minimal/container environments.
- **Zero Mandatory UI Dependencies** — No Python, Go, `gum`, `dialog`, or `whiptail` required to run the toolkit.
- **Tested & Verified** — Syntax checks, ShellCheck linting, strict `--help`/`-h` checks, isolated behavioral & edge-case tests, PTY-based TUI tests, and a multi-distro GitHub Actions matrix (Ubuntu, Fedora, Arch, Alpine).

---

## TUI Dashboard Preview

```text
╭────────────────────────────────────────────────────────────────────────────────────────────────╮
│ LINUXSCRIPTS v2.0.0  |  workstation (Manjaro Linux)                           updated 21:03:06 │
╰────────────────────────────────────────────────────────────────────────────────────────────────╯
╭─ System Status ──────────────────────────────╮ ╭─ Categories (1-10) ──────────────────────────╮
│ User    : admin                              │ │ ▸ [1] System              13 tools           │
│ Kernel  : 6.x Linux                          │ │   [2] Storage             14 tools           │
│ Uptime  : 3 hours, 56 minutes                │ │   [3] Network             15 tools           │
│ Load    : 0.46 0.87 0.81                     │ │   [4] Processes            7 tools           │
│ Init/PM : systemd / pacman                   │ │   [5] Security             7 tools           │
├──────────────────────────────────────────────┤ │   [6] Packages             6 tools           │
│ CPU  [████░░░░░░░░░░░░░░░░░░]  18%           │ │   [7] Hardware             7 tools           │
│ RAM  [███████████░░░░░░░░░░░]  54%           │ │   [8] SSH                  4 tools           │
│       6.0 GiB / 11.0 GiB                     │ │   [9] Developer           12 tools           │
│ DISK [██████░░░░░░░░░░░░░░░░]  28%           │ │   [0] Maintenance         11 tools           │
│       / : 129G used of 465G                  │ │                                              │
├──────────────────────────────────────────────┤ │                                              │
│ Net     : ● UP (wlan0 via 192.168.1.1)       │ │                                              │
│ Tools   : 96 utilities in 10 groups          │ │                                              │
╰──────────────────────────────────────────────╯ ╰──────────────────────────────────────────────╯
 Arrows/j/k: Move  Enter: Open  /: Search  1-9: Jump  r: Refresh  s: Deps  h: Help  q: Quit
```

---

## Installation & Quick Start

Clone the repository and launch:

```bash
git clone https://github.com/ashishsinghbora/LinuxScripts.git
cd LinuxScripts
chmod +x bin/linux-toolbox
./bin/linux-toolbox
```

### Optional PATH Installation (Reversible)

Install a symlink into `~/.local/bin` (or specify `--prefix`):

```bash
# Preview changes without modifying anything
./install.sh --dry-run

# Install symlink to ~/.local/bin/linux-toolbox
./install.sh

# Uninstall later
./install.sh --uninstall
```

---

## CLI Usage

```bash
# Open full-screen interactive TUI dashboard
./bin/linux-toolbox

# Launch in ASCII or monochrome mode
./bin/linux-toolbox --ascii
./bin/linux-toolbox --no-color

# List all categories and utilities with descriptions
./bin/linux-toolbox list

# Search utilities by name, category, or description
./bin/linux-toolbox search ssh

# Show environment info and optional dependency status
./bin/linux-toolbox deps

# Run utilities directly
./bin/linux-toolbox system/system-info
./bin/linux-toolbox network/network-info
./bin/linux-toolbox developer/command-exists bash
./bin/linux-toolbox storage/find-large-files -s 50M -d /var/log -n 10
./bin/linux-toolbox maintenance/file-organizer --dry-run -d ~/Downloads
```

### TUI Keyboard Shortcuts

| Key | Action |
|---|---|
| `↑` / `↓` or `k` / `j` | Move selection |
| `Enter` / `→` / `l` | Open category or run selected utility |
| `Esc` / `←` / `b` / `Backspace` | Go back |
| `/` | Live search across all utilities |
| `1`–`9`, `0` | Quick jump to category |
| `r` | Refresh dashboard metrics |
| `s` | Open Settings & Dependencies screen (`u` Unicode/ASCII, `c` color) |
| `h` or `?` | Help screen |
| `q` | Quit cleanly and restore terminal |

---

## Directory Structure

```text
LinuxScripts/
├── bin/
│   └── linux-toolbox                 # Full-screen pure-Bash TUI dashboard & CLI dispatcher
├── lib/
│   └── common.sh                     # Shared distro/init/pm/safety helpers
├── install.sh                        # Reversible symlink installer/uninstaller
├── scripts/
│   ├── system/                       # 13 host, health, resource, service, journal, cron tools
│   ├── storage/                      # 14 disk, IO, duplicate, inode, mount, permission tools
│   ├── network/                      # 15 network, DNS, route, Wi-Fi, bandwidth, port tools
│   ├── process/                      # 7 process monitor, tree, zombie, owner, kill tools
│   ├── security/                     # 7 read-only permissions, SUID, firewall, audit tools
│   ├── packages/                     # 6 cross-distro package tools (root-safe)
│   ├── hardware/                     # 7 CPU, GPU, memory, USB, PCI, battery tools
│   ├── ssh/                          # 4 SSH key, config, host, hardening audit tools
│   ├── developer/                    # 12 git, docker, runtime, deps, port conflict tools
│   └── maintenance/                  # 11 cleanup, backup, verify, extract, log tools
├── tests/
│   ├── test_all.sh                   # Static, ShellCheck, strict --help/-h & suite runner
│   ├── functional_test.sh            # 53 isolated behavioral & security assertions
│   ├── test_common_install.sh        # 15 lib/common.sh & install.sh checks
│   ├── test_edge_cases.sh            # 16 edge-case & regression checks
│   └── tui_pty_test.py               # 3 PTY-based full-screen TUI tests
├── .github/workflows/shellcheck.yml  # CI: ShellCheck, PTY TUI, Ubuntu/Fedora/Arch/Alpine
├── CONTRIBUTING.md
├── SECURITY.md
└── LICENSE
```

---

## Complete Utility Catalogue (96 Scripts)

### System (`scripts/system/` — 13)
| Script | Purpose | Mode |
|---|---|---|
| `system-info.sh` | OS, hostname, kernel, arch, uptime, CPU, RAM, root disk summary | Read-only |
| `system-health.sh` | Load average, memory, root disk, top CPU/RAM processes | Read-only |
| `kernel-info.sh` | Kernel version, loaded modules, `/proc/config.gz` preview | Read-only |
| `boot-info.sh` | Boot timing (`systemd-analyze`) and recent boot logs | Read-only |
| `failed-services.sh` | Failed systemd units or crashed OpenRC services | Read-only |
| `resource-monitor.sh` | Snapshot/interval CPU, RAM, swap, disk, and top process monitor | Read-only |
| `env-inspector.sh` | Env inspector (masks secret/token/password values by default) & `--path` | Read-only |
| `user-group-info.sh` | User/group details, UID >= 1000 accounts, privileged groups | Read-only |
| `service-manager.sh` | systemd/OpenRC service status (actions require confirmation/`--dry-run`) | Read-only default |
| `journal-viewer.sh` | `journalctl` viewer with unit/priority/boot filters & `/var/log` fallback | Read-only |
| `boot-troubleshoot.sh` | Kernel taint, failed units, slow units, and boot errors | Read-only |
| `config-summary.sh` | Hostname, OS, locale, timezone, key sysctls, ulimits, DNS | Read-only |
| `cron-inspector.sh` | User crontabs, `/etc/crontab`, `/etc/cron.*`, systemd timers | Read-only |

### Storage (`scripts/storage/` — 14)
| Script | Purpose | Mode |
|---|---|---|
| `disk-usage.sh` | Human-readable filesystem usage (BusyBox `df` fallback) | Read-only |
| `find-large-files.sh` | Finds files larger than `-s SIZE` with optional `-n` limit | Read-only |
| `directory-size.sh` | Directory disk usage (`-d / --dir`) | Read-only |
| `inode-usage.sh` | Inode utilization with >=90% warnings (handles `-` safely) | Read-only |
| `mount-info.sh` | Mount points and options (`findmnt` / `/proc/mounts`) | Read-only |
| `filesystem-info.sh` | Filesystem types, mounts, and optional `tune2fs` ext* stats | Read-only |
| `disk-health.sh` | S.M.A.R.T. health check via `smartctl` | Read-only |
| `duplicate-finder.sh` | Size + SHA-256 duplicate finder (null-delimited, spaces/Unicode safe) | Read-only |
| `disk-io-monitor.sh` | Block device I/O via `iostat` or `/proc/diskstats` delta | Read-only |
| `partition-overview.sh` | Block devices, partitions, fstypes, labels, UUIDs | Read-only |
| `storage-cleanup-analyzer.sh` | Size report for caches, trash, journal, logs, pkg caches | Read-only |
| `dir-permissions-analyzer.sh` | Directory modes/owners, flags world-writable dirs missing sticky bit | Read-only |
| `deleted-open-files.sh` | Deleted-but-open files (`lsof +L1` / `/proc/*/fd`) | Read-only |
| `mount-troubleshoot.sh` | `fstab` check, read-only mounts, >=90% disk usage warnings | Read-only |

### Network (`scripts/network/` — 15)
| Script | Purpose | Mode |
|---|---|---|
| `network-info.sh` | Interfaces, IP addresses, default gateway, DNS | Read-only |
| `ping-test.sh` | ICMP ping check with count validation | Read-only |
| `dns-test.sh` | DNS lookup (`dig` / `nslookup` / `getent`) | Read-only |
| `port-check.sh` | TCP port test (`nc` or Bash `/dev/tcp` fallback) | Read-only |
| `route-info.sh` | Kernel IP routing table (`ip route` / `netstat -r`) | Read-only |
| `internet-test.sh` | HTTP/HTTPS reachability check (`curl` / `wget`) | Read-only |
| `listening-ports.sh` | Listening TCP/UDP sockets with exact `-p` port filtering | Read-only |
| `network-diagnostics.sh` | Multi-check diagnostics with `[PASS]`/`[FAIL]`/`[UNKNOWN]`/`[SKIPPED]` | Read-only |
| `interface-monitor.sh` | Interface state, MTU, RX/TX byte and error counters | Read-only |
| `traceroute-diag.sh` | Path tracing (`traceroute` / `tracepath` / `mtr`) | Read-only |
| `arp-inspector.sh` | Neighbour/ARP table (`ip neigh` / `arp -n` / `/proc/net/arp`) | Read-only |
| `wifi-info.sh` | Wi-Fi status (`nmcli` / `iw` / `iwconfig` / `/proc/net/wireless`) | Read-only |
| `interface-config.sh` | IP, MAC, MTU, speed, and driver details per interface | Read-only |
| `bandwidth-monitor.sh` | Live RX/TX throughput (KiB/s) from `/sys/class/net` | Read-only |
| `dns-config-inspector.sh` | `/etc/resolv.conf`, `nsswitch.conf`, `/etc/hosts`, `resolvectl` | Read-only |

### Processes (`scripts/process/` — 7)
| Script | Purpose | Mode |
|---|---|---|
| `process-info.sh` | Inspect PID, search by name, filter by user, top CPU/RAM | Read-only |
| `kill-process.sh` | Signal termination guarding PID 0, PID 1, `$$`, `$PPID` | Confirmation required |
| `process-monitor.sh` | Snapshot/interval monitor sorted by CPU or memory | Read-only |
| `process-tree.sh` | Process tree (`pstree` / `ps --forest` / fallback) | Read-only |
| `zombie-detector.sh` | Detects defunct processes and reports parent PID | Read-only |
| `resource-hogs.sh` | Top CPU, memory, and open FD consumers | Read-only |
| `process-owner-inspector.sh` | Process count, CPU%, and MEM% grouped by owner | Read-only |

### Security (`scripts/security/` — 7)
| Script | Purpose | Mode |
|---|---|---|
| `permissions-audit.sh` | Checks modes on sensitive system paths and `~/.ssh` | Read-only |
| `suid-sgid-finder.sh` | Lists SUID/SGID binaries in a target directory | Read-only |
| `firewall-status.sh` | Inspects `ufw`, `firewalld`, `nftables`, `iptables` | Read-only |
| `listening-services-audit.sh` | Separates externally exposed listeners from loopback-only | Read-only |
| `world-writable-finder.sh` | World-writable files and dirs lacking the sticky bit | Read-only |
| `auth-log-analyzer.sh` | Summarizes recent logins, failed auth attempts, sudo entries | Read-only |
| `security-updates-status.sh` | Read-only pending updates check across package managers | Read-only |

### Packages (`scripts/packages/` — 6)
| Script | Purpose | Mode |
|---|---|---|
| `package-manager-info.sh` | Identifies active package manager and version | Read-only |
| `search-package.sh` | Searches repositories across pacman/apt/dnf/zypper/apk | Read-only |
| `package-info.sh` | Displays package details and metadata | Read-only |
| `install-package.sh` | Array-safe package install with `--dry-run` and confirmation | Prompts / root-safe |
| `remove-package.sh` | Array-safe package removal with `--dry-run` and confirmation | Prompts / root-safe |
| `update-system.sh` | Cross-distro system upgrade with `--dry-run` | Prompts / root-safe |

### Hardware (`scripts/hardware/` — 7)
| Script | Purpose | Mode |
|---|---|---|
| `hardware-summary.sh` | Aggregates CPU, GPU, memory, USB, PCI, and battery checks | Read-only |
| `cpu-info.sh` | CPU info via `lscpu` and `/proc/cpuinfo` | Read-only |
| `gpu-info.sh` | PCI graphics adapters and renderer details | Read-only |
| `memory-info.sh` | Detailed RAM metrics and `/proc/meminfo` | Read-only |
| `usb-devices.sh` | Attached USB devices (`lsusb` / sysfs) | Read-only |
| `pci-devices.sh` | Detected PCI devices (`lspci`) | Read-only |
| `battery-info.sh` | Battery capacity/status (`upower` / sysfs) | Read-only |

### SSH (`scripts/ssh/` — 4)
| Script | Purpose | Mode |
|---|---|---|
| `ssh-key-setup.sh` | Ed25519/RSA-4096 keygen with timestamped backups and strict modes | Confirmation required |
| `ssh-config-check.sh` | Validates `~/.ssh/config` syntax | Read-only |
| `ssh-host-info.sh` | Queries remote host fingerprints or summarizes `known_hosts` | Read-only |
| `ssh-hardening-check.sh` | Read-only `sshd_config` audit with isolated `-c` support | Read-only |

### Developer (`scripts/developer/` — 12)
| Script | Purpose | Mode |
|---|---|---|
| `dev-environment-info.sh` | Overview of installed compilers, runtimes, and tools | Read-only |
| `git-info.sh` | Git version, config, and working tree overview | Read-only |
| `docker-info.sh` | Docker daemon status, containers, and images | Read-only |
| `python-info.sh` | Python 3 version, venv, and pip packages | Read-only |
| `node-info.sh` | Node.js, npm, and global packages | Read-only |
| `command-exists.sh` | Verifies whether a command exists in `$PATH` | Read-only |
| `git-repo-health.sh` | Branch, detached HEAD, dirty/untracked/stash counts, upstream | Read-only |
| `git-untracked-analyzer.sh` | Lists untracked and ignored files in a Git repo | Read-only |
| `docker-cleanup-analyzer.sh` | Reports reclaimable Docker space, exited containers, dangling assets | Read-only |
| `dev-deps-checker.sh` | Checks versions of compilers, runtimes, linters, container tools | Read-only |
| `project-disk-usage.sh` | Subdir sizes and heavy artifacts (`node_modules`, `target`, `.venv`, etc.) | Read-only |
| `port-conflict-detector.sh` | Checks if custom or common dev ports are already bound | Read-only |

### Maintenance (`scripts/maintenance/` — 11)
| Script | Purpose | Mode |
|---|---|---|
| `cleanup-cache.sh` | User thumbnail/trash cleanup with confirmation + pkg cache report | Confirmation / dry-run |
| `backup.sh` | Compressed `.tar.gz` backup with recursion exclusion & cleanup trap | Safe write / dry-run |
| `extract.sh` | Archive unpacker with traversal (`../`) and absolute-path blocking | Safe write |
| `file-organizer.sh` | Sorts files by extension (skips hidden, symlinks, collisions) | Dry-run available |
| `log-inspect.sh` | Tails and filters logs safely (handles dash-prefixed patterns) | Read-only |
| `old-logs-analyzer.sh` | Reports rotated, compressed, and aged log files | Read-only |
| `temp-files-analyzer.sh` | Analyzes `/tmp`, `/var/tmp`, and `~/.cache` size and age | Read-only |
| `backup-verify.sh` | Verifies tar/zip integrity and optional SHA-256 checksum | Read-only |
| `broken-symlinks.sh` | Finds broken symlinks (`--delete` requires confirm / `--dry-run`) | Read-only default |
| `large-file-cleanup.sh` | Large file review; `--delete` prompts per file and refuses `/` | Read-only default |
| `package-cache-analyzer.sh` | Reports pkg cache sizes and cleanup commands | Read-only |

Root-level compatibility wrappers (`cleanup-cache.sh`, `disk-usage.sh`, `network-info.sh`, `system-info.sh`, `update-system.sh`) forward directly to the hardened scripts under `scripts/`.

---

## Supported Distributions & Dependencies

Detected automatically (via `/etc/os-release` and `command -v`):
- **Arch Linux / Manjaro** (`pacman`)
- **Debian / Ubuntu / Linux Mint** (`apt` / `apt-get`)
- **Fedora / RHEL / AlmaLinux / Rocky** (`dnf`)
- **openSUSE** (`zypper`)
- **Alpine Linux** (`apk`)

Supports `systemd`, `OpenRC`, `runit`, and minimal/container environments gracefully.

- **Required:** `bash` (>= 4.0), POSIX/core utilities (`awk`, `sed`, `grep`, `find`, `cut`, `sort`, `wc`).
- **Optional (auto-detected with fallbacks):** `shellcheck`, `iproute2`, `ss`/`netstat`, `dig`/`nslookup`, `nc`, `curl`/`wget`, `traceroute`/`tracepath`/`mtr`, `iostat`, `lsof`, `lsblk`, `smartctl`, `openssh-client`, `systemd`, `docker`, `git`, `python3`, `node`.

Run `./bin/linux-toolbox deps` at any time to see what is installed on your host.

---

## Safety Model

- Read-only inspection is the default across auditing, diagnostic, and analyzer tools.
- Destructive operations require explicit flags (`--delete`, `--force`), dry-run previews (`-n` / `--dry-run`), or interactive confirmation.
- `extract.sh` blocks Zip Slip / path traversal (`../`) and absolute paths.
- `backup.sh` excludes its own destination directory when nested inside the source directory.
- `kill-process.sh` refuses to signal PID 0, PID 1, itself (`$$`), or its parent (`$PPID`).
- `large-file-cleanup.sh` refuses `--delete` on `/`.
- `env-inspector.sh` redacts secret/token/password variables unless `--show-secrets` is passed.
- Package scripts use Bash arrays (no `eval`) and work both as root and with `sudo`.
- No script modifies firewall rules, SSH daemon configuration, or system permissions automatically.

---

## Testing

```bash
# Static checks (bash -n, ShellCheck, executable bits, strict --help/-h) + functional suites
bash tests/test_all.sh

# Isolated behavioral & security assertions
bash tests/functional_test.sh

# Edge-case regression checks
bash tests/test_edge_cases.sh

# Shared library & installer checks
bash tests/test_common_install.sh

# PTY-based full-screen TUI tests
python3 tests/tui_pty_test.py
```

---

## Real-World Examples

```bash
# Quick server triage
./bin/linux-toolbox system/resource-monitor -n 3 -i 2
./bin/linux-toolbox system/boot-troubleshoot
./bin/linux-toolbox security/listening-services-audit

# Track down missing disk space
./bin/linux-toolbox storage/deleted-open-files
./bin/linux-toolbox storage/find-large-files -s 100M -d /var -n 15
./bin/linux-toolbox maintenance/package-cache-analyzer

# Safe backup + verification
./bin/linux-toolbox maintenance/backup -d ~/projects -o ~/backups
./bin/linux-toolbox maintenance/backup-verify ~/backups/projects_backup_*.tar.gz

# Find duplicate downloads or dev port conflicts
./bin/linux-toolbox storage/duplicate-finder -d ~/Downloads
./bin/linux-toolbox developer/port-conflict-detector 3000 5173 5432 8080

# Audit SSH daemon config without touching it
./bin/linux-toolbox ssh/ssh-hardening-check
```

---

## Troubleshooting

- **Box-drawing characters look garbled:** run `./bin/linux-toolbox --ascii` or ensure a UTF-8 locale (`LANG=en_US.UTF-8`).
- **Colors look wrong or unwanted:** run `./bin/linux-toolbox --no-color` or set `NO_COLOR=1`.
- **Permission denied on logs/SMART/firewall:** those utilities are read-only and print clear notices when root privileges are needed; run with `sudo` only when inspecting privileged resources.
- **Terminal state after unexpected crash:** run `reset` or `stty sane` (the TUI traps `EXIT`, `INT`, and `TERM` to restore state automatically).

---

## Roadmap

- Optional JSON output flag for core diagnostic scripts to simplify automation.
- Live refresh interval toggle in the TUI dashboard.
- Extended OpenRC and runit service tests in CI.

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). All contributions should follow the strict Bash, safety, and testing conventions enforced by CI.

## Security

See [SECURITY.md](SECURITY.md) for responsible disclosure instructions.

## License

MIT License — see [LICENSE](LICENSE).
