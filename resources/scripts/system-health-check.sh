#!/bin/bash

###############################################################################
# System Health Check Script
# 
# Description: Comprehensive system health monitoring script
# Usage: ./system-health-check.sh [-v] [-o output_file]
# Author: Linux Admin Workshop
# Version: 1.0
###############################################################################

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
VERBOSE=0
OUTPUT_FILE=""
CPU_THRESHOLD=80
MEMORY_THRESHOLD=85
DISK_THRESHOLD=85
LOAD_THRESHOLD=4.0

# Parse command line arguments
while getopts "vo:h" opt; do
    case $opt in
        v)
            VERBOSE=1
            ;;
        o)
            OUTPUT_FILE=$OPTARG
            ;;
        h)
            echo "Usage: $0 [-v] [-o output_file]"
            echo "  -v: Verbose output"
            echo "  -o: Output file for report"
            echo "  -h: Show this help"
            exit 0
            ;;
        \?)
            echo "Invalid option: -$OPTARG" >&2
            exit 1
            ;;
    esac
done

# Logging function
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case $level in
        ERROR)
            echo -e "${RED}[ERROR]${NC} $message"
            ;;
        WARNING)
            echo -e "${YELLOW}[WARNING]${NC} $message"
            ;;
        OK)
            echo -e "${GREEN}[OK]${NC} $message"
            ;;
        INFO)
            echo "[INFO] $message"
            ;;
    esac
    
    if [ -n "$OUTPUT_FILE" ]; then
        echo "[$timestamp] [$level] $message" >> "$OUTPUT_FILE"
    fi
}

# Print section header
print_section() {
    echo ""
    echo "═══════════════════════════════════════════════════"
    echo " $1"
    echo "═══════════════════════════════════════════════════"
}

# Check if running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        log WARNING "Not running as root. Some checks may be limited."
    fi
}

# System information
check_system_info() {
    print_section "System Information"
    
    echo "Hostname: $(hostname)"
    echo "Kernel: $(uname -r)"
    echo "OS: $(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d '"' -f 2 || echo "Unknown")"
    echo "Uptime: $(uptime -p 2>/dev/null || uptime)"
    echo "Current time: $(date)"
    
    log INFO "System information collected"
}

# Check CPU usage
check_cpu() {
    print_section "CPU Usage"
    
    # Get CPU usage (average over 1 second)
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}')
    
    echo "CPU Usage: ${cpu_usage}%"
    
    if (( $(echo "$cpu_usage > $CPU_THRESHOLD" | bc -l) )); then
        log WARNING "CPU usage is high: ${cpu_usage}% (threshold: ${CPU_THRESHOLD}%)"
    else
        log OK "CPU usage is normal: ${cpu_usage}%"
    fi
    
    if [ $VERBOSE -eq 1 ]; then
        echo ""
        echo "Top 5 CPU consuming processes:"
        ps aux --sort=-%cpu | head -6
    fi
}

# Check memory usage
check_memory() {
    print_section "Memory Usage"
    
    local mem_total=$(free -m | awk 'NR==2{print $2}')
    local mem_used=$(free -m | awk 'NR==2{print $3}')
    local mem_percent=$(awk "BEGIN {printf \"%.2f\", ($mem_used/$mem_total)*100}")
    
    echo "Memory Total: ${mem_total}MB"
    echo "Memory Used: ${mem_used}MB"
    echo "Memory Usage: ${mem_percent}%"
    
    if (( $(echo "$mem_percent > $MEMORY_THRESHOLD" | bc -l) )); then
        log WARNING "Memory usage is high: ${mem_percent}% (threshold: ${MEMORY_THRESHOLD}%)"
    else
        log OK "Memory usage is normal: ${mem_percent}%"
    fi
    
    if [ $VERBOSE -eq 1 ]; then
        echo ""
        free -h
        echo ""
        echo "Top 5 memory consuming processes:"
        ps aux --sort=-%mem | head -6
    fi
}

# Check disk usage
check_disk() {
    print_section "Disk Usage"
    
    local alert=0
    
    while read -r line; do
        local use=$(echo $line | awk '{print $5}' | sed 's/%//')
        local mount=$(echo $line | awk '{print $6}')
        
        if [ -n "$use" ] && [ "$use" -eq "$use" ] 2>/dev/null; then
            echo "$line"
            if [ "$use" -gt "$DISK_THRESHOLD" ]; then
                log WARNING "Disk usage is high on $mount: ${use}% (threshold: ${DISK_THRESHOLD}%)"
                alert=1
            fi
        fi
    done < <(df -h | grep -v "Filesystem")
    
    if [ $alert -eq 0 ]; then
        log OK "All disk usage is within normal limits"
    fi
    
    if [ $VERBOSE -eq 1 ]; then
        echo ""
        echo "Inode usage:"
        df -i | grep -v "Filesystem"
    fi
}

# Check load average
check_load() {
    print_section "System Load"
    
    local load1=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//')
    local cpu_cores=$(nproc)
    
    echo "Load Average (1 min): $load1"
    echo "CPU Cores: $cpu_cores"
    
    if (( $(echo "$load1 > $LOAD_THRESHOLD" | bc -l) )); then
        log WARNING "Load average is high: $load1 (threshold: $LOAD_THRESHOLD)"
    else
        log OK "Load average is normal: $load1"
    fi
}

# Check critical services
check_services() {
    print_section "Critical Services"
    
    local services=("sshd" "ssh" "cron" "rsyslog" "systemd-journald")
    
    for service in "${services[@]}"; do
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            log OK "$service is running"
        else
            # Try alternative service names
            if systemctl is-active --quiet "${service}.service" 2>/dev/null; then
                log OK "$service is running"
            else
                log WARNING "$service is not running or not installed"
            fi
        fi
    done
}

# Check network connectivity
check_network() {
    print_section "Network Connectivity"
    
    # Check loopback
    if ping -c 1 127.0.0.1 &>/dev/null; then
        log OK "Loopback interface is working"
    else
        log ERROR "Loopback interface is not responding"
    fi
    
    # Check DNS
    if ping -c 1 google.com &>/dev/null; then
        log OK "External connectivity and DNS working"
    else
        log WARNING "Cannot reach external hosts (check network/DNS)"
    fi
    
    if [ $VERBOSE -eq 1 ]; then
        echo ""
        echo "Active network interfaces:"
        ip -br addr show
    fi
}

# Check failed login attempts
check_security() {
    print_section "Security Checks"
    
    # Check for failed SSH login attempts (last 24 hours)
    if [ -f /var/log/auth.log ]; then
        local failed_ssh=$(grep "Failed password" /var/log/auth.log 2>/dev/null | grep "$(date +%b\ %d)" | wc -l)
        
        if [ "$failed_ssh" -gt 0 ]; then
            log WARNING "Failed SSH login attempts today: $failed_ssh"
        else
            log OK "No failed SSH login attempts today"
        fi
    fi
    
    # Check for world-writable files in /etc
    if [ "$EUID" -eq 0 ]; then
        local writable=$(find /etc -type f -perm -002 2>/dev/null | wc -l)
        if [ "$writable" -gt 0 ]; then
            log WARNING "Found $writable world-writable files in /etc"
        else
            log OK "No world-writable files in /etc"
        fi
    fi
}

# Check for pending updates
check_updates() {
    print_section "System Updates"
    
    if command -v apt &>/dev/null; then
        local updates=$(apt list --upgradable 2>/dev/null | grep -c upgradable || echo "0")
        echo "Pending updates (apt): $updates"
        if [ "$updates" -gt 0 ]; then
            log WARNING "$updates package updates available"
        else
            log OK "System is up to date"
        fi
    elif command -v yum &>/dev/null; then
        local updates=$(yum check-update 2>/dev/null | grep -v "^$" | grep -v "Loaded plugins" | wc -l || echo "0")
        echo "Pending updates (yum): $updates"
        if [ "$updates" -gt 0 ]; then
            log WARNING "$updates package updates available"
        else
            log OK "System is up to date"
        fi
    fi
}

# Main execution
main() {
    echo "=========================================="
    echo " System Health Check Report"
    echo " Generated: $(date)"
    echo "=========================================="
    
    if [ -n "$OUTPUT_FILE" ]; then
        echo "Report will be saved to: $OUTPUT_FILE"
        : > "$OUTPUT_FILE"  # Clear output file
    fi
    
    check_root
    check_system_info
    check_cpu
    check_memory
    check_disk
    check_load
    check_services
    check_network
    check_security
    check_updates
    
    print_section "Summary"
    log INFO "Health check completed"
    
    if [ -n "$OUTPUT_FILE" ]; then
        echo "Full report saved to: $OUTPUT_FILE"
    fi
}

# Run main function
main "$@"
