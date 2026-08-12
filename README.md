# Complete Advanced macOS Troubleshooting & Performance Diagnostics Guide

[![macOS Diagnostics](https://img.shields.io/badge/macOS-Diagnostics%20%26%20Triage-blue.svg)](https://github.com/shapovalovdev/macos-advanced-troubleshooting-guide)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

An exhaustive, battle-tested diagnostic suite and guide for identifying and fixing macOS overheating, thermal throttling, runaway background daemons (`audioanalyticsd`, `coreaudiod`, `WindowServer`), memory pressure, disk I/O bottlenecks, and remote desktop / virtualization resource drain (`Citrix Viewer`, `Docker`).

---

## 🛠️ Automated CLI Diagnostic & Triage Script (`macos-diag.sh`)

We provide an automated CLI utility that immediately inspects thermal states, runaway processes, memory compression, swap usage, and system daemons:

```bash
# Clone the repository
git clone https://github.com/shapovalovdev/macos-advanced-troubleshooting-guide.git
cd macos-advanced-troubleshooting-guide

# Make script executable & run basic triage
chmod +x scripts/macos-diag.sh
./scripts/macos-diag.sh

# Run interactive remediation mode (daemon reset, purge memory cache)
./scripts/macos-diag.sh --interactive
```

---

## 📚 Deep-Dive Troubleshooting Guides

| Guide | Description | Key Tools & Commands |
|---|---|---|
| [**01. Thermal Throttling & CPU Runaway**](docs/01-thermal-cpu-throttling.md) | Diagnosis of Apple Silicon/Intel thermals, SMC performance limits, and runaway CPU processes. | `pmset -g therm`, `powermetrics`, `ps -eo %cpu` |
| [**02. Unified Memory & Swap Bottlenecks**](docs/02-memory-and-swap.md) | Deep dive into Apple Unified Memory Architecture (UMA), swap pressure, memory leaks, and page compression. | `vm_stat`, `sysctl vm.swapusage`, `sudo purge` |
| [**03. Daemons & Audio Subsystem Triage**](docs/03-mac-daemons-and-audio.md) | Troubleshooting runaway system daemons (`audioanalyticsd`, `coreaudiod`, `WindowServer`, `mds_stores`). | `sudo killall audioanalyticsd coreaudiod` |
| [**04. Virtualization & Citrix Overhead**](docs/04-virtualization-and-citrix.md) | Performance tuning for Citrix Viewer remote desktops, Docker Desktop VirtioFS, and display scaling GPU load. | Resolution scaling, Docker settings |
| [**05. Storage, APFS & Disk I/O**](docs/05-disk-io-and-apfs.md) | APFS snapshot thinning, disk read/write throughput analysis, and SSD health. | `iostat`, `tmutil listlocalsnapshots` |

---

## ⚡ Quick Emergency Fixes

If your Mac is hot and slow **right now**, run these quick targeted shell commands:

### 1. Reset Runaway macOS Audio Daemons
```bash
sudo killall -9 audioanalyticsd coreaudiod
```

### 2. Flush Inactive RAM Cache
```bash
sudo purge
```

### 3. Check Top Heat-Generating Processes
```bash
ps -eo %cpu,%mem,pid,comm | sort -nr -k1 | head -n 10
```

---

## 🤝 Contributing & Issue Tracking
Contributions, pull requests, and diagnostic additions are welcome! Please check the GitHub Issues list for open tickets and feature enhancements.

Licensed under the [MIT License](LICENSE).
