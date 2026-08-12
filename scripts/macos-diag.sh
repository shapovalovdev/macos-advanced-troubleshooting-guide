#!/usr/bin/env bash
# ==============================================================================
# macOS Advanced Diagnostic & Triage CLI Toolkit (macos-diag)
# ==============================================================================
# Author: shapovalovdev
# Description: Automated diagnostic script for macOS thermal throttling, runaway
#              CPU processes, memory pressure, disk health, audio daemons, and
#              virtualization overhead.
# ==============================================================================

set -uo pipefail

# Visual formatting
BOLD="\033[1m"
GREEN="\033[32m"
YELLOW="\033[33m"
RED="\033[31m"
BLUE="\033[34m"
CYAN="\033[36m"
RESET="\033[0m"

log_header() {
    echo -e "\n${BOLD}${BLUE}======================================================================${RESET}"
    echo -e "${BOLD}${CYAN}  $1${RESET}"
    echo -e "${BOLD}${BLUE}======================================================================${RESET}"
}

log_info() {
    echo -e "${BOLD}${GREEN}[INFO]${RESET} $1"
}

log_warn() {
    echo -e "${BOLD}${YELLOW}[WARNING]${RESET} $1"
}

log_alert() {
    echo -e "${BOLD}${RED}[ALERT]${RESET} $1"
}

# 1. System Overview
check_system_overview() {
    log_header "1. SYSTEM OVERVIEW & HARDWARE"
    
    local os_version hardware_model chip_type uptime_str
    os_version=$(sw_vers -productVersion)
    hardware_model=$(sysctl -n hw.model)
    chip_type=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo "Apple Silicon / ARM64")
    uptime_str=$(uptime | sed 's/^ *//')
    
    echo -e "${BOLD}macOS Version:${RESET} ${os_version}"
    echo -e "${BOLD}Hardware Model:${RESET} ${hardware_model}"
    echo -e "${BOLD}Processor / Architecture:${RESET} ${chip_type}"
    echo -e "${BOLD}Uptime:${RESET} ${uptime_str}"
    
    local total_mem_bytes total_mem_gb
    total_mem_bytes=$(sysctl -n hw.memsize)
    total_mem_gb=$(( total_mem_bytes / 1073741824 ))
    echo -e "${BOLD}Total RAM:${RESET} ${total_mem_gb} GB"
}

# 2. Thermal Throttling & Power State
check_thermal_status() {
    log_header "2. THERMAL THROTTLING & POWER DIAGNOSTICS"
    
    if command -v pmset >/dev/null 2>&1; then
        echo -e "${BOLD}Power & Thermal Event Log:${RESET}"
        pmset -g therm || true
    fi
    
    echo -e "\n${BOLD}Battery & Charging Status:${RESET}"
    pmset -g batt || true

    echo -e "\n${BOLD}Thermal Level Check (sysctl):${RESET}"
    local cpu_speed_limit
    cpu_speed_limit=$(sysctl -n machdep.xcpm.cpu_thermal_level 2>/dev/null || echo "N/A")
    if [ "$cpu_speed_limit" != "N/A" ]; then
        echo -e "CPU Thermal Level: ${cpu_speed_limit}"
        if [ "$cpu_speed_limit" -gt 0 ]; then
            log_alert "Thermal throttling detected on CPU thermal level ${cpu_speed_limit}!"
        else
            log_info "No active CPU thermal level throttling."
        fi
    else
        log_info "Apple Silicon / M-series thermals managed dynamically via macOS SMC framework."
    fi
}

# 3. CPU Usage & High-Load Processes
check_cpu_usage() {
    log_header "3. RUNAWAY CPU & HIGH LOAD PROCESSES"
    
    log_info "Top 10 Processes by CPU Consumption (%CPU):"
    echo -e "${BOLD} %CPU   %MEM   PID    COMMAND${RESET}"
    ps -eo %cpu,%mem,pid,comm | sort -nr -k1 | head -n 11 | tail -n 10 | while read -r cpu mem pid cmd; do
        if (( $(echo "$cpu > 80.0" | bc -l 2>/dev/null || echo 0) )); then
            echo -e " ${RED}${cpu}%${RESET}   ${mem}%   ${pid}   ${cmd}"
        elif (( $(echo "$cpu > 30.0" | bc -l 2>/dev/null || echo 0) )); then
            echo -e " ${YELLOW}${cpu}%${RESET}   ${mem}%   ${pid}   ${cmd}"
        else
            echo -e " ${cpu}%   ${mem}%   ${pid}   ${cmd}"
        fi
    done
}

# 4. Memory Pressure & Swap Usage
check_memory_status() {
    log_header "4. UNIFIED MEMORY & SWAP PRESSURE"
    
    log_info "Memory Statistics (vm_stat):"
    vm_stat | perl -ne '/page size of (\d+) bytes/ && ($s=$1); /Pages free:\s+(\d+)/ && printf("  Free Memory: %.2f GB\n", ($1*$s)/1073741824); /Pages active:\s+(\d+)/ && printf("  Active Memory: %.2f GB\n", ($1*$s)/1073741824); /Pages inactive:\s+(\d+)/ && printf("  Inactive Memory: %.2f GB\n", ($1*$s)/1073741824); /Pages wired down:\s+(\d+)/ && printf("  Wired Memory: %.2f GB\n", ($1*$s)/1073741824); /Pages occupied by compressor:\s+(\d+)/ && printf("  Compressed Memory: %.2f GB\n", ($1*$s)/1073741824);'
    
    echo -e "\n${BOLD}Swap File Usage:${RESET}"
    sysctl vm.swapusage
    
    echo -e "\n${BOLD}Top 5 Memory Consuming Processes:${RESET}"
    echo -e "${BOLD} %MEM   %CPU   PID    COMMAND${RESET}"
    ps -eo %mem,%cpu,pid,comm | sort -nr -k1 | head -n 6 | tail -n 5
}

# 5. System Daemons & Audio Subsystem Triage
check_system_daemons() {
    log_header "5. MAC OS DAEMONS & AUDIO SUBSYSTEM TRIAGE"
    
    log_info "Checking Audio & System Daemons (audioanalyticsd, coreaudiod, WindowServer, mds):"
    
    local audio_cpu audio_pid
    audio_cpu=$(ps -eo %cpu,comm | grep audioanalyticsd | awk '{print $1}' || echo "0.0")
    audio_pid=$(pgrep audioanalyticsd || echo "N/A")
    
    if [ "$audio_pid" != "N/A" ]; then
        echo -e "audioanalyticsd (PID: ${audio_pid}): ${audio_cpu}% CPU"
        if (( $(echo "$audio_cpu > 20.0" | bc -l 2>/dev/null || echo 0) )); then
            log_alert "audioanalyticsd is consuming high CPU (${audio_cpu}%). Recommended fix: run 'sudo killall audioanalyticsd'."
        fi
    fi

    local coreaudio_cpu coreaudio_pid
    coreaudio_cpu=$(ps -eo %cpu,comm | grep coreaudiod | awk '{print $1}' || echo "0.0")
    coreaudio_pid=$(pgrep coreaudiod || echo "N/A")
    
    if [ "$coreaudio_pid" != "N/A" ]; then
        echo -e "coreaudiod (PID: ${coreaudio_pid}): ${coreaudio_cpu}% CPU"
        if (( $(echo "$coreaudio_cpu > 20.0" | bc -l 2>/dev/null || echo 0) )); then
            log_alert "coreaudiod is consuming high CPU (${coreaudio_cpu}%). Recommended fix: run 'sudo killall coreaudiod'."
        fi
    fi

    local ws_cpu ws_pid
    ws_cpu=$(ps -eo %cpu,comm | grep WindowServer | awk '{print $1}' || echo "0.0")
    ws_pid=$(pgrep WindowServer || echo "N/A")
    echo -e "WindowServer (PID: ${ws_pid}): ${ws_cpu}% CPU"
}

# 6. Virtualization & Remote Desktop Check
check_virtualization() {
    log_header "6. VIRTUALIZATION & REMOTE DESKTOP OVERHEAD"
    
    local citrix_cpu docker_cpu
    citrix_cpu=$(ps -eo %cpu,comm | grep -i "citrix" | awk '{s+=$1} END {print s+0}')
    docker_cpu=$(ps -eo %cpu,comm | grep -i "docker" | awk '{s+=$1} END {print s+0}')
    
    echo -e "Citrix Total CPU Usage: ${citrix_cpu}%"
    echo -e "Docker Total CPU Usage: ${docker_cpu}%"
    
    if (( $(echo "$citrix_cpu > 50.0" | bc -l 2>/dev/null || echo 0) )); then
        log_warn "Citrix Workspace is heavy on resources (${citrix_cpu}% CPU). Consider lowering session frame rate or resolution."
    fi
}

# 7. Interactive Remediation
apply_quick_fix() {
    log_header "7. QUICK REMEDIATION & DAEMON RESET"
    echo "Choose an action to perform:"
    echo "1) Reset macOS Audio Subsystem (killall coreaudiod audioanalyticsd)"
    echo "2) Flush Memory Cache (purge - requires sudo)"
    echo "3) Restart Finder and Dock"
    echo "4) Exit diagnostic tool"
    
    read -rp "Enter choice [1-4]: " choice
    case $choice in
        1)
            log_info "Restarting audio daemons..."
            sudo killall audioanalyticsd coreaudiod 2>/dev/null || killall audioanalyticsd coreaudiod 2>/dev/null || true
            log_info "Audio daemons restarted."
            ;;
        2)
            log_info "Purging inactive memory cache..."
            sudo purge
            log_info "Memory cache purged."
            ;;
        3)
            log_info "Restarting Finder and Dock..."
            killall Finder Dock
            log_info "Finder & Dock restarted."
            ;;
        4)
            log_info "Exiting."
            exit 0
            ;;
        *)
            log_warn "Invalid choice."
            ;;
    esac
}

main() {
    check_system_overview
    check_thermal_status
    check_cpu_usage
    check_memory_status
    check_system_daemons
    check_virtualization
    
    if [ "${1:-}" = "--interactive" ] || [ "${1:-}" = "-i" ]; then
        apply_quick_fix
    fi
}

main "$@"
