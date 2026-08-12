# Thermal Throttling, CPU Runaway & System Heat Diagnostics

## 1. Overview & Thermal Architecture

macOS thermal dynamics vary significantly between **Apple Silicon (M1/M2/M3/M4)** and **Intel x86** Macs:
- **Apple Silicon (Unified Architecture)**: Utilizes dynamic System on Chip (SoC) Thermal Management via the System Management Controller (SMC) firmware. CPU P-cores (Performance) and E-cores (Efficiency) adapt voltage and clock frequencies based on internal die temperature junction sensors (`Tdie`).
- **Intel Macs**: Use Intel Turbo Boost, Thermal Velocity Boost (TVB), and explicit PECI sensors interface managed by `machdep.xcpm.cpu_thermal_level`.

When temperatures breach ~95°C–100°C, the operating system initiates **thermal throttling**, dropping clock rates down to baseline or sub-baseline frequencies to protect silicon hardware.

---

## 2. Real-Time CLI Thermal Diagnostics

### A. System Thermal Warnings (`pmset`)
Check if macOS has recorded thermal or power performance throttling events:
```bash
pmset -g therm
```
* **Normal Output**: `Note: No thermal warning level has been recorded`
* **Throttled Output**: Thermal level > 0 or explicit performance caps logged.

### B. Apple Silicon & CPU Thermal Metrics (`sysctl` & `powermetrics`)
To inspect sysctl CPU thermal state (Intel / Rosetta):
```bash
sysctl -a | grep -i thermal
```

To run detailed low-level hardware diagnostics on power, E-core/P-core frequencies, and temperature sensors (requires `sudo`):
```bash
sudo powermetrics --samplers cpu_power,thermal -n 1 -i 1000
```
Key metrics in `powermetrics` output:
- **CPU Thermal level**: Nominal, Fair, Serious, Critical.
- **E-Cluster / P-Cluster Frequency**: If P-cores drop below baseline (e.g. 1000 MHz under heavy load), thermal throttling is actively occurring.

---

## 3. Identifying & Triage of Runaway CPU Processes

A single runaway process can keep CPU cores pinned at 100%+ (multi-threaded), driving thermal spikes.

### Find Top CPU Consumers:
```bash
ps -eo %cpu,%mem,pid,comm | sort -nr -k1 | head -n 15
```

### Common Heat & CPU Runaway culprit processes:

| Process Name | Known Cause | Immediate Fix Command |
|---|---|---|
| `Citrix Viewer` | Remote desktop H.264 video decoding / high refresh rates | Quit session or drop resolution |
| `audioanalyticsd` | Stuck macOS audio telemetry loop | `sudo killall audioanalyticsd` |
| `coreaudiod` | Audio driver deadlock / virtual audio plugin hang | `sudo killall coreaudiod` |
| `WindowServer` | Excessive display updates, display scaling, or canvas animations | Restart app with high UI update rate |
| `XprotectService` / `Xprotect` | macOS built-in anti-malware scanning large files | Wait for scan completion or kill pid |
| `mds_stores` / `mds` | Spotlight indexing large directories (e.g., node_modules) | Add folder to Spotlight Privacy list |

---

## 4. Remediation & Thermal Mitigation Checklist

1. **Terminate Runaway Daemons**: Kill runaway audio/analytics daemons without rebooting.
2. **Elevate Physical Airflow**:
   - Ensure bottom/side vents (MacBook Pro) or rear exhaust vents (Mac Studio/iMac) are unblocked.
   - Avoid soft surfaces (beds, cushions) that insulate heat.
3. **Display Scaling Adjustment**:
   - Running non-native scaled screen resolutions forces `WindowServer` to render UI at double resolution, taxing the GPU/CPU. Switch to native or default scaled resolution.
4. **SMC Reset (Intel Macs Only)**:
   - Shutdown -> Press `Shift + Control + Option + Power` for 10 seconds -> Release & Turn on.
   - *(Note: Apple Silicon resets SMC automatically on every reboot).*
