# Lab 04: Kernel Parameters and Tuning

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn to configure kernel parameters for performance tuning, understand runtime kernel configuration via /proc/sys, optimize system behavior for different workloads, and monitor the impact of kernel parameters on system performance.

## Prerequisites
- Completion of Labs 01-03
- Understanding of Linux system architecture
- Root/sudo access
- Basic performance monitoring knowledge

## Part 1: Kernel Parameter Fundamentals

### 1.1 Viewing Kernel Parameters

```bash
# View all kernel parameters
sysctl -a | head -50

# Count total parameters
sysctl -a | wc -l

# View specific categories
sysctl -a | grep ^vm       # Virtual memory
sysctl -a | grep ^net      # Network
sysctl -a | grep ^kernel   # Kernel
sysctl -a | grep ^fs       # Filesystem

# View specific parameter
sysctl kernel.hostname
sysctl vm.swappiness
sysctl net.ipv4.ip_forward

# Alternative: read from /proc/sys
cat /proc/sys/kernel/hostname
cat /proc/sys/vm/swappiness
cat /proc/sys/net/ipv4/ip_forward
```

### 1.2 Modifying Parameters at Runtime

```bash
# Temporary changes (lost on reboot)
sudo sysctl -w vm.swappiness=10
sysctl vm.swappiness  # Verify

sudo sysctl -w net.ipv4.ip_forward=1
sysctl net.ipv4.ip_forward

# Alternative: write to /proc/sys
echo 10 | sudo tee /proc/sys/vm/swappiness
cat /proc/sys/vm/swappiness

# Multiple parameters
sudo sysctl -w vm.swappiness=10 -w vm.vfs_cache_pressure=50
```

### 1.3 Persistent Configuration

```bash
# Edit main sysctl configuration
sudo nano /etc/sysctl.conf

# Add parameters (example)
# vm.swappiness = 10
# vm.vfs_cache_pressure = 50
# net.ipv4.ip_forward = 1

# Or create custom configuration file
sudo tee /etc/sysctl.d/99-custom.conf << 'EOF'
# Custom kernel parameters
vm.swappiness = 10
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
EOF

# Load configuration
sudo sysctl -p /etc/sysctl.d/99-custom.conf

# Or reload all
sudo sysctl --system

# Verify changes
sysctl vm.swappiness vm.dirty_ratio
```

## Part 2: Virtual Memory Tuning

### 2.1 Memory Management Parameters

```bash
# Create VM tuning script
cat > vm-tune.sh << 'EOF'
#!/bin/bash

echo "=== Current Virtual Memory Parameters ==="

echo -e "\nSwap Behavior:"
sysctl vm.swappiness
sysctl vm.swappiness | awk '{print "  " $3 " (0=avoid swap, 100=aggressive swap)"}'

echo -e "\nDirty Pages:"
sysctl vm.dirty_ratio
sysctl vm.dirty_background_ratio
sysctl vm.dirty_expire_centisecs
sysctl vm.dirty_writeback_centisecs

echo -e "\nCache Pressure:"
sysctl vm.vfs_cache_pressure
sysctl vm.vfs_cache_pressure | awk '{print "  " $3 " (default 100)"}'

echo -e "\nMemory Overcommit:"
sysctl vm.overcommit_memory
case $(sysctl -n vm.overcommit_memory) in
    0) echo "  Heuristic overcommit (default)" ;;
    1) echo "  Always overcommit" ;;
    2) echo "  Never overcommit" ;;
esac
sysctl vm.overcommit_ratio

echo -e "\nTransparent Huge Pages:"
cat /sys/kernel/mm/transparent_hugepage/enabled

echo -e "\n=== Memory Information ==="
free -h

echo -e "\n=== Recommendations ==="
cat << 'TIPS'
Desktop:
  vm.swappiness = 10-20
  vm.vfs_cache_pressure = 50

Server (with lots of RAM):
  vm.swappiness = 1-10
  vm.dirty_ratio = 10-15
  vm.dirty_background_ratio = 5-10

Database Server:
  vm.swappiness = 1
  vm.dirty_ratio = 10
  vm.dirty_background_ratio = 3
  vm.dirty_expire_centisecs = 500
TIPS

EOF

chmod +x vm-tune.sh
./vm-tune.sh
```

### 2.2 Applying VM Optimizations

```bash
# Desktop optimization
cat > vm-desktop.conf << 'EOF'
# Desktop VM optimization
vm.swappiness = 10
vm.vfs_cache_pressure = 50
vm.dirty_ratio = 20
vm.dirty_background_ratio = 10
EOF

# Server optimization
cat > vm-server.conf << 'EOF'
# Server VM optimization
vm.swappiness = 1
vm.vfs_cache_pressure = 50
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5
vm.dirty_expire_centisecs = 500
vm.dirty_writeback_centisecs = 100
EOF

# Database server optimization
cat > vm-database.conf << 'EOF'
# Database server optimization
vm.swappiness = 1
vm.dirty_ratio = 10
vm.dirty_background_ratio = 3
vm.dirty_expire_centisecs = 500
vm.dirty_writeback_centisecs = 100
vm.zone_reclaim_mode = 0
EOF

# Apply configuration (example: server)
sudo cp vm-server.conf /etc/sysctl.d/60-vm-server.conf
sudo sysctl -p /etc/sysctl.d/60-vm-server.conf
```

### 2.3 Memory Monitoring Script

```c
// mem-monitor.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

struct mem_info {
    unsigned long total;
    unsigned long free;
    unsigned long available;
    unsigned long buffers;
    unsigned long cached;
    unsigned long swap_total;
    unsigned long swap_free;
    unsigned long dirty;
    unsigned long writeback;
};

void read_meminfo(struct mem_info *info) {
    FILE *fp = fopen("/proc/meminfo", "r");
    char line[256];
    
    memset(info, 0, sizeof(*info));
    
    while (fgets(line, sizeof(line), fp)) {
        unsigned long value;
        
        if (sscanf(line, "MemTotal: %lu", &value) == 1)
            info->total = value;
        else if (sscanf(line, "MemFree: %lu", &value) == 1)
            info->free = value;
        else if (sscanf(line, "MemAvailable: %lu", &value) == 1)
            info->available = value;
        else if (sscanf(line, "Buffers: %lu", &value) == 1)
            info->buffers = value;
        else if (sscanf(line, "Cached: %lu", &value) == 1)
            info->cached = value;
        else if (sscanf(line, "SwapTotal: %lu", &value) == 1)
            info->swap_total = value;
        else if (sscanf(line, "SwapFree: %lu", &value) == 1)
            info->swap_free = value;
        else if (sscanf(line, "Dirty: %lu", &value) == 1)
            info->dirty = value;
        else if (sscanf(line, "Writeback: %lu", &value) == 1)
            info->writeback = value;
    }
    
    fclose(fp);
}

void read_vm_param(const char *param, long *value) {
    char path[256];
    snprintf(path, sizeof(path), "/proc/sys/vm/%s", param);
    
    FILE *fp = fopen(path, "r");
    if (fp) {
        fscanf(fp, "%ld", value);
        fclose(fp);
    }
}

int main() {
    struct mem_info info;
    long swappiness, dirty_ratio, dirty_bg_ratio;
    
    read_meminfo(&info);
    read_vm_param("swappiness", &swappiness);
    read_vm_param("dirty_ratio", &dirty_ratio);
    read_vm_param("dirty_background_ratio", &dirty_bg_ratio);
    
    printf("=== Memory Status ===\n");
    printf("Total:     %10lu KB (%lu MB)\n", info.total, info.total / 1024);
    printf("Free:      %10lu KB (%lu MB)\n", info.free, info.free / 1024);
    printf("Available: %10lu KB (%lu MB)\n", info.available, info.available / 1024);
    printf("Buffers:   %10lu KB (%lu MB)\n", info.buffers, info.buffers / 1024);
    printf("Cached:    %10lu KB (%lu MB)\n", info.cached, info.cached / 1024);
    
    unsigned long used = info.total - info.free - info.buffers - info.cached;
    printf("Used:      %10lu KB (%lu MB)\n", used, used / 1024);
    printf("Usage:     %10.1f%%\n", 100.0 * used / info.total);
    
    printf("\n=== Swap Status ===\n");
    printf("Total:     %10lu KB (%lu MB)\n", info.swap_total, info.swap_total / 1024);
    printf("Free:      %10lu KB (%lu MB)\n", info.swap_free, info.swap_free / 1024);
    if (info.swap_total > 0) {
        unsigned long swap_used = info.swap_total - info.swap_free;
        printf("Used:      %10lu KB (%lu MB)\n", swap_used, swap_used / 1024);
        printf("Usage:     %10.1f%%\n", 100.0 * swap_used / info.swap_total);
    }
    
    printf("\n=== Dirty Pages ===\n");
    printf("Dirty:     %10lu KB (%lu MB)\n", info.dirty, info.dirty / 1024);
    printf("Writeback: %10lu KB (%lu MB)\n", info.writeback, info.writeback / 1024);
    
    printf("\n=== VM Parameters ===\n");
    printf("Swappiness:           %ld\n", swappiness);
    printf("Dirty ratio:          %ld%%\n", dirty_ratio);
    printf("Dirty bg ratio:       %ld%%\n", dirty_bg_ratio);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o mem-monitor mem-monitor.c
./mem-monitor
```

## Part 3: Network Tuning

### 3.1 Network Parameters

```bash
# Create network tuning script
cat > network-tune.sh << 'EOF'
#!/bin/bash

echo "=== Current Network Parameters ==="

echo -e "\nTCP/IP Settings:"
sysctl net.ipv4.tcp_timestamps
sysctl net.ipv4.tcp_window_scaling
sysctl net.ipv4.tcp_sack
sysctl net.ipv4.tcp_syncookies

echo -e "\nBuffer Sizes:"
sysctl net.core.rmem_default
sysctl net.core.rmem_max
sysctl net.core.wmem_default
sysctl net.core.wmem_max
sysctl net.ipv4.tcp_rmem
sysctl net.ipv4.tcp_wmem

echo -e "\nConnection Settings:"
sysctl net.core.somaxconn
sysctl net.core.netdev_max_backlog
sysctl net.ipv4.tcp_max_syn_backlog
sysctl net.ipv4.tcp_fin_timeout

echo -e "\n=== Recommendations ==="
cat << 'TIPS'
High-performance server:
  net.core.rmem_max = 16777216
  net.core.wmem_max = 16777216
  net.ipv4.tcp_rmem = 4096 87380 16777216
  net.ipv4.tcp_wmem = 4096 65536 16777216
  net.core.somaxconn = 1024
  net.core.netdev_max_backlog = 5000
  net.ipv4.tcp_max_syn_backlog = 8192

Web server:
  net.ipv4.tcp_fin_timeout = 15
  net.ipv4.tcp_tw_reuse = 1
  net.core.somaxconn = 4096

Low latency:
  net.ipv4.tcp_low_latency = 1
  net.ipv4.tcp_sack = 1
  net.ipv4.tcp_timestamps = 1
TIPS

EOF

chmod +x network-tune.sh
./network-tune.sh
```

### 3.2 Network Optimization Profiles

```bash
# High-throughput server
cat > net-throughput.conf << 'EOF'
# Network throughput optimization
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.tcp_window_scaling = 1
net.ipv4.tcp_timestamps = 1
net.ipv4.tcp_sack = 1
EOF

# Web server optimization
cat > net-webserver.conf << 'EOF'
# Web server optimization
net.core.somaxconn = 4096
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_syncookies = 1
net.ipv4.ip_local_port_range = 10000 65535
EOF

# Low latency optimization
cat > net-lowlatency.conf << 'EOF'
# Low latency optimization
net.ipv4.tcp_low_latency = 1
net.ipv4.tcp_sack = 1
net.ipv4.tcp_timestamps = 1
net.core.busy_poll = 50
net.core.busy_read = 50
EOF

# Apply (example: throughput)
sudo cp net-throughput.conf /etc/sysctl.d/70-net-throughput.conf
sudo sysctl -p /etc/sysctl.d/70-net-throughput.conf
```

## Part 4: File System and I/O Tuning

### 4.1 File System Parameters

```bash
# Create filesystem tuning script
cat > fs-tune.sh << 'EOF'
#!/bin/bash

echo "=== File System Parameters ==="

echo -e "\nFile Handles:"
sysctl fs.file-max
sysctl fs.file-nr

echo -e "\nInodes:"
sysctl fs.inode-max 2>/dev/null || echo "fs.inode-max: not available"
sysctl fs.inode-nr 2>/dev/null || echo "fs.inode-nr: not available"

echo -e "\nFile Watchers:"
sysctl fs.inotify.max_user_watches
sysctl fs.inotify.max_user_instances

echo -e "\nPipes:"
sysctl fs.pipe-max-size

echo -e "\nDirectory Entry Cache:"
cat /proc/sys/fs/dentry-state

echo -e "\n=== Current Usage ==="
FILE_NR=($(cat /proc/sys/fs/file-nr))
echo "Allocated: ${FILE_NR[0]}"
echo "Used: ${FILE_NR[1]}"
echo "Maximum: ${FILE_NR[2]}"
USAGE=$(awk "BEGIN {printf \"%.1f\", ${FILE_NR[1]} * 100 / ${FILE_NR[2]}}")
echo "Usage: $USAGE%"

echo -e "\n=== Recommendations ==="
cat << 'TIPS'
High-load server:
  fs.file-max = 2097152
  fs.inotify.max_user_watches = 524288

Development machine:
  fs.inotify.max_user_watches = 524288
  fs.inotify.max_user_instances = 1024
TIPS

EOF

chmod +x fs-tune.sh
./fs-tune.sh
```

### 4.2 I/O Scheduler Tuning

```bash
# Check current I/O schedulers
cat /sys/block/sda/queue/scheduler 2>/dev/null || \
cat /sys/block/vda/queue/scheduler 2>/dev/null || \
echo "No block device found in /sys/block/sda or /sys/block/vda"

# List all block devices and their schedulers
for dev in /sys/block/sd* /sys/block/vd* /sys/block/nvme*; do
    if [ -d "$dev" ]; then
        DEV=$(basename $dev)
        echo "$DEV: $(cat $dev/queue/scheduler 2>/dev/null || echo 'N/A')"
    fi
done 2>/dev/null

# Change scheduler (temporary)
# echo deadline | sudo tee /sys/block/sda/queue/scheduler

# Make persistent via udev rule
sudo tee /etc/udev/rules.d/60-scheduler.rules << 'EOF'
# Set I/O scheduler
ACTION=="add|change", KERNEL=="sd[a-z]|vd[a-z]", ATTR{queue/scheduler}="deadline"
ACTION=="add|change", KERNEL=="nvme*", ATTR{queue/scheduler}="none"
EOF

# Reload udev
sudo udevadm control --reload-rules
```

## Part 5: Performance Testing

### 5.1 Parameter Change Testing Script

```bash
cat > test-params.sh << 'EOF'
#!/bin/bash

# Test script to measure impact of parameter changes

test_vm_swappiness() {
    local old_value=$(sysctl -n vm.swappiness)
    
    echo "=== Testing vm.swappiness ==="
    echo "Current value: $old_value"
    
    for value in 10 30 60; do
        echo -e "\nTesting with vm.swappiness = $value"
        sudo sysctl -w vm.swappiness=$value > /dev/null
        
        # Generate memory pressure
        sleep 2
        free -h
    done
    
    # Restore original value
    sudo sysctl -w vm.swappiness=$old_value > /dev/null
    echo -e "\nRestored vm.swappiness to $old_value"
}

test_network_buffers() {
    local old_rmem=$(sysctl -n net.core.rmem_max)
    local old_wmem=$(sysctl -n net.core.wmem_max)
    
    echo "=== Testing network buffer sizes ==="
    echo "Current rmem_max: $old_rmem"
    echo "Current wmem_max: $old_wmem"
    
    # Test with larger buffers
    echo -e "\nSetting larger buffers..."
    sudo sysctl -w net.core.rmem_max=16777216 > /dev/null
    sudo sysctl -w net.core.wmem_max=16777216 > /dev/null
    
    sysctl net.core.rmem_max net.core.wmem_max
    
    echo -e "\nTest network performance here..."
    # Add actual network test if needed
    
    # Restore
    sudo sysctl -w net.core.rmem_max=$old_rmem > /dev/null
    sudo sysctl -w net.core.wmem_max=$old_wmem > /dev/null
    echo "Restored original values"
}

# Run tests
test_vm_swappiness
echo
test_network_buffers

EOF

chmod +x test-params.sh
./test-params.sh
```

### 5.2 System Performance Before/After

```bash
# Capture baseline
cat > baseline-capture.sh << 'EOF'
#!/bin/bash

OUTPUT="baseline-$(date +%Y%m%d-%H%M%S).txt"

echo "=== System Performance Baseline ===" | tee $OUTPUT
echo "Date: $(date)" | tee -a $OUTPUT
echo | tee -a $OUTPUT

echo "=== Kernel Parameters ===" | tee -a $OUTPUT
sysctl vm.swappiness vm.dirty_ratio vm.dirty_background_ratio | tee -a $OUTPUT
sysctl net.core.rmem_max net.core.wmem_max | tee -a $OUTPUT
sysctl fs.file-max | tee -a $OUTPUT
echo | tee -a $OUTPUT

echo "=== Memory ===" | tee -a $OUTPUT
free -h | tee -a $OUTPUT
echo | tee -a $OUTPUT

echo "=== CPU ===" | tee -a $OUTPUT
top -bn1 | head -20 | tee -a $OUTPUT
echo | tee -a $OUTPUT

echo "=== Disk I/O ===" | tee -a $OUTPUT
iostat -x 1 3 | tee -a $OUTPUT
echo | tee -a $OUTPUT

echo "=== Network ===" | tee -a $OUTPUT
ss -s | tee -a $OUTPUT

echo "Baseline saved to $OUTPUT"
EOF

chmod +x baseline-capture.sh
./baseline-capture.sh
```

## Challenge Exercises

### Challenge 1: Performance Tuning Profile

Create comprehensive tuning profiles for different workloads:

**Task:**
1. Define parameters for web server workload
2. Define parameters for database workload
3. Define parameters for desktop workload
4. Create switcher script to apply profiles
5. Measure performance difference

<details>
<summary>Hint</summary>

Create separate .conf files for each profile with appropriate VM, network, and FS parameters. Script loads specific profile and reloads sysctl.
</details>

### Challenge 2: Parameter Impact Analysis

Build a tool to analyze parameter impact:

**Task:**
1. Capture baseline metrics
2. Change parameter
3. Run benchmark test
4. Compare results
5. Generate report

<details>
<summary>Hint</summary>

Use shell script with sysctl, capture metrics with free/vmstat/iostat, run stress test, collect results, calculate percentage changes.
</details>

### Challenge 3: Auto-Tuning System

Implement an auto-tuning system:

**Task:**
1. Monitor system load
2. Detect performance bottlenecks
3. Adjust parameters automatically
4. Log changes and results
5. Prevent over-tuning

<details>
<summary>Hint</summary>

Daemon script monitors /proc/loadavg, /proc/meminfo, /proc/net/dev. Use thresholds to trigger parameter adjustments. Log to syslog.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] View kernel parameters with sysctl
- [ ] Modify parameters at runtime
- [ ] Make parameter changes persistent
- [ ] Understand VM tuning parameters
- [ ] Configure network performance parameters
- [ ] Tune file system parameters
- [ ] Change I/O schedulers
- [ ] Test parameter changes
- [ ] Measure performance impact
- [ ] Create tuning profiles

## Quick Reference

```bash
# Viewing parameters
sysctl -a                # All parameters
sysctl <param>           # Specific parameter
cat /proc/sys/...        # Read directly

# Modifying
sudo sysctl -w <param>=<value>  # Runtime change
echo <value> | sudo tee /proc/sys/...  # Alternative

# Persistent changes
/etc/sysctl.conf         # Main config
/etc/sysctl.d/*.conf     # Drop-in configs
sudo sysctl -p           # Reload config
sudo sysctl --system     # Reload all

# Key parameters
vm.swappiness            # Swap tendency
vm.dirty_ratio           # Dirty page writeback
net.core.rmem_max        # Max receive buffer
net.core.wmem_max        # Max send buffer
fs.file-max              # Max file handles
```

## Cleanup

```bash
rm -f vm-tune.sh network-tune.sh fs-tune.sh
rm -f test-params.sh baseline-capture.sh
rm -f vm-*.conf net-*.conf
rm -f mem-monitor baseline-*.txt
```

## Additional Resources

- `man sysctl` - sysctl command
- `man sysctl.conf` - Configuration file
- `/usr/share/doc/sysctl/` - Documentation
- Linux kernel documentation: Documentation/sysctl/
- Red Hat Performance Tuning Guide

---

**Next Lab:** [Lab 05: Kernel Debugging](lab05-kernel-debugging.md)
