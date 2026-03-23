# Lab 01: /proc and /sys Filesystems

**Estimated Time:** 75 minutes

## Objective
In this lab, you will explore the /proc and /sys virtual filesystems, learn to access kernel and process information, modify kernel parameters at runtime, and understand how these interfaces expose kernel internals to userspace.

## Prerequisites
- Basic Linux navigation skills
- Understanding of processes and system resources
- Text editor proficiency
- Basic shell scripting knowledge

## Part 1: The /proc Filesystem

### 1.1 Process Information

```bash
# View information about current shell process
echo $$  # Get current PID

# Explore process directory
ls -la /proc/$$

# Process command line
cat /proc/$$/cmdline | tr '\0' ' '; echo

# Process environment
cat /proc/$$/environ | tr '\0' '\n' | head -20

# Process status
cat /proc/$$/status

# Process limits
cat /proc/$$/limits

# Memory maps
cat /proc/$$/maps | head -20

# File descriptors
ls -l /proc/$$/fd

# Current working directory
ls -l /proc/$$/cwd
```

**Question:** What is the VmSize vs VmRSS in `/proc/$$/status`?

### 1.2 System-Wide Information

```bash
# CPU information
cat /proc/cpuinfo

# Memory information
cat /proc/meminfo

# System uptime
cat /proc/uptime

# Load average
cat /proc/loadavg

# Mounted filesystems
cat /proc/mounts

# Disk statistics
cat /proc/diskstats

# Network statistics
cat /proc/net/dev
cat /proc/net/tcp
cat /proc/net/udp

# Kernel version
cat /proc/version

# Kernel command line
cat /proc/cmdline
```

### 1.3 Reading /proc Programmatically

```c
// proc-reader.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

struct process_info {
    pid_t pid;
    char name[256];
    char state;
    pid_t ppid;
    unsigned long vsize;
    long rss;
};

int read_process_info(pid_t pid, struct process_info *info) {
    char path[256];
    FILE *fp;
    
    snprintf(path, sizeof(path), "/proc/%d/stat", pid);
    fp = fopen(path, "r");
    
    if (!fp) {
        return -1;
    }
    
    // Parse /proc/[pid]/stat
    fscanf(fp, "%d %s %c %d", &info->pid, info->name, &info->state, &info->ppid);
    
    // Skip fields until we get to vsize (field 23) and rss (field 24)
    long dummy;
    for (int i = 0; i < 18; i++) {
        fscanf(fp, "%ld", &dummy);
    }
    
    fscanf(fp, "%lu %ld", &info->vsize, &info->rss);
    
    fclose(fp);
    
    // Remove parentheses from name
    if (info->name[0] == '(') {
        memmove(info->name, info->name + 1, strlen(info->name));
        info->name[strlen(info->name) - 1] = '\0';
    }
    
    return 0;
}

void read_memory_info() {
    FILE *fp = fopen("/proc/meminfo", "r");
    if (!fp) {
        perror("fopen");
        return;
    }
    
    char line[256];
    printf("\n=== Memory Information ===\n");
    
    while (fgets(line, sizeof(line), fp)) {
        if (strncmp(line, "MemTotal:", 9) == 0 ||
            strncmp(line, "MemFree:", 8) == 0 ||
            strncmp(line, "MemAvailable:", 13) == 0 ||
            strncmp(line, "Buffers:", 8) == 0 ||
            strncmp(line, "Cached:", 7) == 0) {
            printf("%s", line);
        }
    }
    
    fclose(fp);
}

void read_cpu_info() {
    FILE *fp = fopen("/proc/cpuinfo", "r");
    if (!fp) {
        perror("fopen");
        return;
    }
    
    char line[256];
    int cpu_count = 0;
    
    printf("\n=== CPU Information ===\n");
    
    while (fgets(line, sizeof(line), fp)) {
        if (strncmp(line, "processor", 9) == 0) {
            cpu_count++;
        } else if (strncmp(line, "model name", 10) == 0 && cpu_count == 1) {
            printf("%s", line);
        }
    }
    
    printf("CPU Count: %d\n", cpu_count);
    fclose(fp);
}

int main(int argc, char *argv[]) {
    pid_t pid = argc > 1 ? atoi(argv[1]) : getpid();
    
    struct process_info info;
    
    if (read_process_info(pid, &info) == 0) {
        printf("=== Process Information ===\n");
        printf("PID: %d\n", info.pid);
        printf("Name: %s\n", info.name);
        printf("State: %c\n", info.state);
        printf("Parent PID: %d\n", info.ppid);
        printf("Virtual Size: %lu KB\n", info.vsize / 1024);
        printf("RSS: %ld pages (%ld KB)\n", info.rss, info.rss * sysconf(_SC_PAGESIZE) / 1024);
    } else {
        fprintf(stderr, "Failed to read process info for PID %d\n", pid);
    }
    
    read_memory_info();
    read_cpu_info();
    
    return 0;
}
```

Compile and run:
```bash
gcc -o proc-reader proc-reader.c
./proc-reader
./proc-reader 1  # Read info about init process
```

## Part 2: The /sys Filesystem

### 2.1 Exploring sysfs

```bash
# List devices
ls /sys/devices/

# Block devices
ls /sys/block/

# Network devices
ls /sys/class/net/

# For each network interface
for dev in /sys/class/net/*; do
    if [ -f "$dev/address" ]; then
        echo "Device: $(basename $dev)"
        echo "  MAC: $(cat $dev/address)"
        echo "  State: $(cat $dev/operstate)"
        [ -f "$dev/speed" ] && echo "  Speed: $(cat $dev/speed 2>/dev/null) Mbps"
    fi
done

# CPU information
ls /sys/devices/system/cpu/

# CPU frequency
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo "No cpufreq"
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null || echo "No cpufreq"

# Power supply information
ls /sys/class/power_supply/ 2>/dev/null

# Thermal zones
ls /sys/class/thermal/
```

### 2.2 Writing to /sys

```bash
# NOTE: Most /sys writes require root privileges

# Enable/disable a CPU (if supported)
echo 0 | sudo tee /sys/devices/system/cpu/cpu1/online
echo 1 | sudo tee /sys/devices/system/cpu/cpu1/online

# Change CPU governor (if supported)
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors 2>/dev/null
echo "performance" | sudo tee /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null

# Network device settings
sudo ip link set eth0 down  # Better to use ip command
# echo 0 > /sys/class/net/eth0/carrier  # Some parameters can be modified
```

### 2.3 sysfs Reader Program

```c
// sysfs-reader.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <unistd.h>

void read_file(const char *path, char *buffer, size_t size) {
    FILE *fp = fopen(path, "r");
    if (fp) {
        if (fgets(buffer, size, fp)) {
            // Remove newline
            size_t len = strlen(buffer);
            if (len > 0 && buffer[len - 1] == '\n') {
                buffer[len - 1] = '\0';
            }
        }
        fclose(fp);
    } else {
        strcpy(buffer, "N/A");
    }
}

void list_network_devices() {
    DIR *dir = opendir("/sys/class/net");
    struct dirent *entry;
    char path[512];
    char buffer[256];
    
    if (!dir) {
        perror("opendir");
        return;
    }
    
    printf("\n=== Network Devices ===\n");
    
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_name[0] == '.') continue;
        
        printf("\nDevice: %s\n", entry->d_name);
        
        snprintf(path, sizeof(path), "/sys/class/net/%s/address", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        printf("  MAC Address: %s\n", buffer);
        
        snprintf(path, sizeof(path), "/sys/class/net/%s/operstate", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        printf("  State: %s\n", buffer);
        
        snprintf(path, sizeof(path), "/sys/class/net/%s/mtu", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        printf("  MTU: %s\n", buffer);
        
        snprintf(path, sizeof(path), "/sys/class/net/%s/speed", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        if (strcmp(buffer, "N/A") != 0) {
            printf("  Speed: %s Mbps\n", buffer);
        }
    }
    
    closedir(dir);
}

void list_block_devices() {
    DIR *dir = opendir("/sys/block");
    struct dirent *entry;
    char path[512];
    char buffer[256];
    
    if (!dir) {
        perror("opendir");
        return;
    }
    
    printf("\n=== Block Devices ===\n");
    
    while ((entry = readdir(dir)) != NULL) {
        if (entry->d_name[0] == '.') continue;
        
        // Skip loop and ram devices
        if (strncmp(entry->d_name, "loop", 4) == 0 ||
            strncmp(entry->d_name, "ram", 3) == 0) {
            continue;
        }
        
        printf("\nDevice: %s\n", entry->d_name);
        
        snprintf(path, sizeof(path), "/sys/block/%s/size", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        if (strcmp(buffer, "N/A") != 0) {
            unsigned long long sectors = strtoull(buffer, NULL, 10);
            unsigned long long bytes = sectors * 512;
            printf("  Size: %llu GB\n", bytes / 1024 / 1024 / 1024);
        }
        
        snprintf(path, sizeof(path), "/sys/block/%s/queue/rotational", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        if (strcmp(buffer, "0") == 0) {
            printf("  Type: SSD\n");
        } else if (strcmp(buffer, "1") == 0) {
            printf("  Type: HDD (rotational)\n");
        }
        
        snprintf(path, sizeof(path), "/sys/block/%s/queue/scheduler", entry->d_name);
        read_file(path, buffer, sizeof(buffer));
        printf("  Scheduler: %s\n", buffer);
    }
    
    closedir(dir);
}

int main() {
    list_network_devices();
    list_block_devices();
    
    return 0;
}
```

Compile and run:
```bash
gcc -o sysfs-reader sysfs-reader.c
./sysfs-reader
```

## Part 3: Runtime Kernel Parameters

### 3.1 Using sysctl

```bash
# View all kernel parameters
sysctl -a | head -20

# View specific parameters
sysctl kernel.hostname
sysctl kernel.ostype
sysctl kernel.osrelease

# Network parameters
sysctl net.ipv4.ip_forward
sysctl net.ipv4.tcp_syncookies
sysctl net.core.somaxconn

# VM parameters
sysctl vm.swappiness
sysctl vm.dirty_ratio
sysctl vm.dirty_background_ratio

# File system parameters
sysctl fs.file-max
sysctl fs.inode-max

# Modify parameters (temporary - until reboot)
sudo sysctl -w net.ipv4.ip_forward=1
sudo sysctl -w vm.swappiness=10

# Verify change
sysctl net.ipv4.ip_forward

# Make changes persistent
echo "net.ipv4.ip_forward = 1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p  # Reload configuration
```

### 3.2 Common Kernel Parameter Tuning

```bash
# Create tuning script
cat > tune-kernel.sh << 'EOF'
#!/bin/bash

echo "=== Current Kernel Parameters ==="

# Network tuning
echo "Network:"
sysctl net.core.rmem_max
sysctl net.core.wmem_max
sysctl net.ipv4.tcp_rmem
sysctl net.ipv4.tcp_wmem
sysctl net.core.netdev_max_backlog
sysctl net.ipv4.tcp_max_syn_backlog

# Virtual memory
echo -e "\nVirtual Memory:"
sysctl vm.swappiness
sysctl vm.dirty_ratio
sysctl vm.dirty_background_ratio
sysctl vm.vfs_cache_pressure

# File limits
echo -e "\nFile Limits:"
sysctl fs.file-max
sysctl fs.nr_open

# Kernel limits
echo -e "\nKernel:"
sysctl kernel.pid_max
sysctl kernel.threads-max

# Suggested tuning for performance (APPLY WITH CAUTION)
cat << 'TUNING'

# Suggested /etc/sysctl.conf additions for high-performance server:

# Network tuning
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
net.core.netdev_max_backlog = 5000
net.ipv4.tcp_max_syn_backlog = 8192

# Reduce swapping
vm.swappiness = 10

# Increase file handles
fs.file-max = 2097152

# Security
net.ipv4.tcp_syncookies = 1
net.ipv4.conf.all.rp_filter = 1
TUNING

EOF

chmod +x tune-kernel.sh
./tune-kernel.sh
```

### 3.3 Monitoring Kernel Parameters

```c
// sysctl-monitor.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/sysctl.h>

void print_sysctl_string(const char *name) {
    char value[256];
    size_t len = sizeof(value);
    
    if (sysctlbyname(name, value, &len, NULL, 0) == 0) {
        printf("%s = %s\n", name, value);
    } else {
        perror(name);
    }
}

void print_sysctl_int(const char *name) {
    int value;
    size_t len = sizeof(value);
    
    if (sysctlbyname(name, &value, &len, NULL, 0) == 0) {
        printf("%s = %d\n", name, value);
    } else {
        perror(name);
    }
}

void print_sysctl_long(const char *name) {
    long value;
    size_t len = sizeof(value);
    
    if (sysctlbyname(name, &value, &len, NULL, 0) == 0) {
        printf("%s = %ld\n", name, value);
    } else {
        perror(name);
    }
}

int main() {
    printf("=== System Information via sysctl ===\n\n");
    
    // Note: sysctl MIB names vary by system
    // These work on macOS and some BSD systems
    
    #ifdef __APPLE__
    print_sysctl_string("kern.ostype");
    print_sysctl_string("kern.osrelease");
    print_sysctl_string("kern.version");
    print_sysctl_string("kern.hostname");
    print_sysctl_int("kern.maxproc");
    print_sysctl_int("kern.maxfiles");
    print_sysctl_long("hw.memsize");
    print_sysctl_int("hw.ncpu");
    #else
    // On Linux, use /proc directly
    printf("On Linux, use /proc/sys/ or sysctl command\n");
    printf("Example: /proc/sys/kernel/ostype\n");
    
    FILE *fp = fopen("/proc/sys/kernel/ostype", "r");
    if (fp) {
        char value[256];
        if (fgets(value, sizeof(value), fp)) {
            printf("kernel.ostype = %s", value);
        }
        fclose(fp);
    }
    #endif
    
    return 0;
}
```

Compile and run:
```bash
gcc -o sysctl-monitor sysctl-monitor.c
./sysctl-monitor
```

## Challenge Exercises

### Challenge 1: Process Monitor

Build a process monitoring tool using /proc:

**Task:**
1. List all running processes
2. Display PID, name, state, memory usage
3. Sort by memory usage (RSS)
4. Update every 2 seconds
5. Highlight high-memory processes

<details>
<summary>Solution Outline</summary>

Scan /proc for numeric directories (PIDs), read /proc/[pid]/stat and /proc/[pid]/status, sort by RSS, use ANSI escape codes for display.
</details>

### Challenge 2: Network Statistics Dashboard

Create a real-time network statistics viewer:

**Task:**
1. Read /proc/net/dev for interface statistics
2. Calculate bytes/packets per second
3. Display RX/TX rates
4. Show error and drop counts
5. Refresh display every second

<details>
<summary>Solution Outline</summary>

Parse /proc/net/dev, store previous values, calculate deltas, format output with ANSI codes for in-place refresh.
</details>

### Challenge 3: System Health Monitor

Build a comprehensive system health monitoring tool:

**Task:**
1. CPU usage from /proc/stat
2. Memory usage from /proc/meminfo
3. Disk I/O from /proc/diskstats
4. Load average from /proc/loadavg
5. Display all metrics in a dashboard

<details>
<summary>Solution Outline</summary>

Read multiple /proc files, parse values, calculate percentages and rates, create ncurses-based dashboard or formatted terminal output.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Navigate /proc filesystem
- [ ] Read process information from /proc
- [ ] Understand /proc/[pid] contents
- [ ] Explore /sys filesystem structure
- [ ] Read device information from /sys
- [ ] Use sysctl to view parameters
- [ ] Modify kernel parameters with sysctl
- [ ] Make sysctl changes persistent
- [ ] Parse /proc files programmatically
- [ ] Understand virtual filesystem concepts

## Quick Reference

```bash
# Key /proc files
/proc/cpuinfo          # CPU information
/proc/meminfo          # Memory information
/proc/[pid]/stat       # Process statistics
/proc/[pid]/status     # Process status
/proc/[pid]/cmdline    # Command line
/proc/[pid]/environ    # Environment
/proc/[pid]/fd/        # File descriptors
/proc/[pid]/maps       # Memory mappings
/proc/sys/             # Kernel parameters

# Key /sys directories
/sys/block/            # Block devices
/sys/class/net/        # Network devices
/sys/devices/          # Device tree
/sys/module/           # Kernel modules

# sysctl commands
sysctl -a              # List all parameters
sysctl <param>         # Read parameter
sysctl -w <param>=<val> # Write parameter
sysctl -p              # Load from /etc/sysctl.conf
```

## Cleanup

```bash
rm -f proc-reader sysfs-reader sysctl-monitor
rm -f tune-kernel.sh
```

## Additional Resources

- `man 5 proc` - /proc filesystem documentation
- `man sysctl` - sysctl command
- `man 5 sysfs` - /sys filesystem
- Linux kernel documentation: Documentation/filesystems/proc.txt
- Linux kernel documentation: Documentation/filesystems/sysfs.txt

---

**Next Lab:** [Lab 02: Kernel Modules](lab02-kernel-modules.md)
