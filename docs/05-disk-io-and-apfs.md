# Storage, APFS & Disk I/O Diagnostics

## 1. Overview: Disk Bottlenecks & Thermal Impact

High SSD read/write I/O creates physical NAND flash heat and forces CPU wait states (`iowait`), causing system slowdowns that mimic CPU throttling.

---

## 2. APFS (Apple File System) Health & Snapshots

APFS uses Copy-on-Write architecture. Local Time Machine snapshots, fragmented container structures, or low disk space (< 15% free) severely degrade APFS lookup speeds.

### Check Disk Space & Volume Health:
```bash
df -h /
```
Ensure at least **15–20 GB of free space** is available for swap files and APFS dynamic reallocation.

### List Local Time Machine APFS Snapshots:
```bash
tmutil listlocalsnapshots /
```
Delete thin snapshots if disk space is low:
```bash
tmutil thinlocalsnapshots / 10000000000 4
```

---

## 3. Measuring Disk I/O & IOPS (`iostat`)

Inspect active disk reads and writes per second:
```bash
iostat -w 1 -c 5
```
Look at `KB/t`, `tps`, and `MB/s` fields under `disk0`. Persistent High TPS (> 1000 tps) indicates heavy disk thrashing (often caused by swap or indexing).

---

## 4. APFS First Aid Verification (CLI)

Run filesystem verification on main system container:
```bash
sudo fsck_apfs -n /dev/rdisk1s1
```
*(Replace `/dev/rdisk1s1` with your active APFS disk identifier from `diskutil list`).*
