# Lab 1: Exploring the Linux Filesystem Hierarchy

## Objective
Navigate and understand the purpose of key directories in the Linux Filesystem Hierarchy Standard (FHS).

## Prerequisites
- Completion of Module 01
- Comfortable with basic navigation commands

## Estimated Time
45 minutes

---

## Part 1: Root Directory Structure

### Exercise 1.1: Survey the Root

```bash
# List everything in the root directory
ls -lh /

# View with colors and details
ls -lhF --color=auto /

# Count subdirectories in root
ls -ld /* | grep '^d' | wc -l

# Show directory sizes (requires sudo for some)
sudo du -sh /* 2>/dev/null | sort -rh
```

**Questions:**
1. How many directories are directly under `/`? _______________________
2. Which directory is consuming the most space? _______________________

### Exercise 1.2: Essential Directories Purpose

```bash
# Create a report file
mkdir -p ~/workshop/lab02-filesystem
cd ~/workshop/lab02-filesystem

cat > directory_exploration.txt << 'EOF'
Directory Exploration Report
============================

EOF

# /bin - Essential user binaries
echo "/bin - Essential user binaries:" | tee -a directory_exploration.txt
ls /bin | head -10 | tee -a directory_exploration.txt
echo "Count: $(ls /bin | wc -l) files" | tee -a directory_exploration.txt
echo "" | tee -a directory_exploration.txt

# /etc - Configuration files
echo "/etc - Configuration files:" | tee -a directory_exploration.txt
ls /etc | grep  "\.conf$" | head -10 | tee -a directory_exploration.txt
echo "Config files count: $(find /etc -name '*.conf' 2>/dev/null | wc -l)" | tee -a directory_exploration.txt
echo "" | tee -a directory_exploration.txt

# /home - User home directories
echo "/home - User directories:" | tee -a directory_exploration.txt
ls -ld /home/* 2>/dev/null | tee -a directory_exploration.txt
echo "" | tee -a directory_exploration.txt

# /var - Variable data
echo "/var - Variable data directories:" | tee -a directory_exploration.txt
ls -lh /var | tee -a directory_exploration.txt
echo "" | tee -a directory_exploration.txt

# /tmp - Temporary files
echo "/tmp - Temporary files:" | tee -a directory_exploration.txt
ls -ld /tmp | tee -a directory_exploration.txt
echo "Temp files count: $(find /tmp -type f 2>/dev/null | wc -l)" | tee -a directory_exploration.txt
echo "" | tee -a directory_exploration.txt

cat directory_exploration.txt
```

---

## Part 2: Binary and Library Locations

### Exercise 2.1: Finding Commands

```bash
# Where is the bash executable?
which bash
type bash

# Find all locations of bash
whereis bash

# Check if it's binary, script, or alias
type -a ls
type -a ll

# View your PATH
echo $PATH | tr ':' '\n'

# Find where common commands are located
for cmd in cat grep sed awk find; do
    echo "$cmd: $(which $cmd)"
done

# Search for specific binary
find /bin /usr/bin -name "python*" 2>/dev/null
```

### Exercise 2.2: Library Investigation

```bash
# List shared libraries
ls -lh /lib
ls -lh /usr/lib | head -20

# Find libraries for a specific program
ldd /bin/bash

# Find library dependencies
ldd $(which ls)

# Search for specific library
find /lib /usr/lib -name "libc.so*" 2>/dev/null

# Count shared libraries
find /lib /usr/lib -name "*.so*" -type f 2>/dev/null | wc -l
```

---

## Part 3: Variable Data (/var)

### Exercise 3.1: Exploring /var

```bash
# Examine /var structure
tree -L 2 /var 2>/dev/null || ls -R /var | head -50

# /var/log - System logs
ls -lh /var/log

# View recent log entries
sudo tail -20 /var/log/syslog

# Find largest log files
sudo find /var/log -type f -exec ls -lh {} \; 2>/dev/null | sort -k5 -hr | head -10

# /var/cache - Application cache
ls -lh /var/cache

# Check cache sizes
sudo du -sh /var/cache/*

# /var/tmp - Temporary files (persistent across reboots)
ls -la /var/tmp

# Compare /tmp vs /var/tmp permissions
ls -ld /tmp /var/tmp
```

### Exercise 3.2: Log Analysis

```bash
# Count log files
find /var/log -type f -name "*.log" 2>/dev/null | wc -l

# Find oldest log file
sudo find /var/log -type f -printf '%T+ %p\n' 2>/dev/null | sort | head -5

# Find newest log file
sudo find /var/log -type f -printf '%T+ %p\n' 2>/dev/null | sort -r | head -5

# Total size of logs
sudo du -sh /var/log

# Breakdown by subdirectory
sudo du -sh /var/log/* 2>/dev/null | sort -rh
```

---

## Part 4: System Information (/proc and /sys)

### Exercise 4.1: Exploring /proc

```bash
# /proc is a virtual filesystem
ls -l /proc | head -20

# View CPU information
cat /proc/cpuinfo | grep "model name" | head -1
cat /proc/cpuinfo | grep "processor" | wc -l

# View memory information
cat /proc/meminfo | head -10
cat /proc/meminfo | grep -E "MemTotal|MemFree|MemAvailable"

# View system uptime
cat /proc/uptime
uptime

# View current processes (directories with numbers are PIDs)
ls -ld /proc/[0-9]* | head -10

# View your shell's information
cat /proc/$$/status | head -20
cat /proc/$$/cmdline; echo

# View system load average
cat /proc/loadavg
```

### Exercise 4.2: Exploring /sys

```bash
# /sys is also a virtual filesystem
ls -l /sys

# View block devices
ls -l /sys/block

# View network devices
ls -l /sys/class/net

# View power information (if available)
ls -l /sys/class/power_supply 2>/dev/null

# View CPU information from sysfs
ls -l /sys/devices/system/cpu

# View kernel parameters
ls -l /sys/kernel

# Check thermal information
find /sys/class/thermal -name "temp" -exec cat {} \; 2>/dev/null | head -5
```

---

## Part 5: Configuration Files (/etc)

### Exercise 5.1: Important Configuration Files

```bash
# View hostname configuration
cat /etc/hostname

# View hosts file
cat /etc/hosts

# View network configuration
ls -l /etc/netplan 2>/dev/null || ls -l /etc/network

# View DNS resolvers
cat /etc/resolv.conf

# View user and group databases
wc -l /etc/passwd /etc/group /etc/shadow 2>/dev/null

# View shell configuration
cat /etc/shells

# View system-wide environment
cat /etc/environment

# View timezone
cat /etc/timezone
ls -l /etc/localtime
```

### Exercise 5.2: Configuration Structure

```bash
# Count configuration files
find /etc -name "*.conf" 2>/dev/null | wc -l

# List configuration files
find /etc -maxdepth 1 -name "*.conf" -type f 2>/dev/null

# View systemd configuration
ls -l /etc/systemd/

# View cron jobs
ls -l /etc/cron.d 2>/dev/null
cat /etc/crontab

# View apt sources (Ubuntu/Debian)
cat /etc/apt/sources.list 2>/dev/null
ls -l /etc/apt/sources.list.d/ 2>/dev/null
```

---

## Part 6: User Directories

### Exercise 6.1: Home Directory Structure

```bash
# View your home directory
ls -la ~

# Common hidden files
ls -la ~ | grep "^\."

# View .bashrc
cat ~/.bashrc | head -20

# View .profile
cat ~/.profile 2>/dev/null | head -20

# Check XDG directories
ls -ld ~/Desktop ~/Documents ~/Downloads ~/Pictures 2>/dev/null

# View bash history
wc -l ~/.bash_history 2>/dev/null
tail -20 ~/.bash_history 2>/dev/null
```

### Exercise 6.2: User-specific Configurations

```bash
# Create common directory structure
mkdir -p ~/Documents ~/Downloads ~/Projects ~/Backup

# View .config directory (XDG Base Directory)
ls -la ~/.config 2>/dev/null | head -20

# View .local directory
ls -la ~/.local 2>/dev/null

# Local binaries
ls -l ~/.local/bin 2>/dev/null

# Local man pages
ls -l ~/.local/share/man 2>/dev/null
```

---

## Part 7: Device Files (/dev)

### Exercise 7.1: Understanding /dev

```bash
# List device files
ls -l /dev | head -20

# Character devices (c)
ls -l /dev | grep "^c" | head -10

# Block devices (b)
ls -l /dev | grep "^b" | head -10

# Null device
ls -l /dev/null
echo "This disappears" > /dev/null

# Random number generators
ls -l /dev/random /dev/urandom

# Generate random data
head -c 10 /dev/urandom | base64

# Zero device
head -c 20 /dev/zero | hexdump -C | head -5

# Terminal devices
ls -l /dev/tty*
tty
```

### Exercise 7.2: Disk Devices

```bash
# List disk devices
ls -l /dev/sd* 2>/dev/null
ls -l /dev/nvme* 2>/dev/null

# View block device information
lsblk

# View detailed block device info
lsblk -f

# Check disk device by-id
ls -l /dev/disk/by-id/ 2>/dev/null | head -10

# Check disk device by-uuid
ls -l /dev/disk/by-uuid/ 2>/dev/null | head -10
```

---

## Challenge Exercises

### Challenge 1: Filesystem Map

Create a script that generates a map showing the purpose and size of each major directory under `/`.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

cat > filesystem_map.sh << 'EOF'
#!/bin/bash

echo "===================================="
echo " Linux Filesystem Hierarchy Map"
echo "===================================="
echo ""

for dir in /bin /boot /dev /etc /home /lib /media /mnt /opt /proc /root /run /sbin /srv /sys /tmp /usr /var; do
    if [ -d "$dir" ]; then
        size=$(sudo du -sh $dir 2>/dev/null | cut -f1)
        case $dir in
            /bin) desc="Essential user command binaries" ;;
            /boot) desc="Boot loader files" ;;
            /dev) desc="Device files" ;;
            /etc) desc="System configuration files" ;;
            /home) desc="User home directories" ;;
            /lib) desc="Shared libraries" ;;
            /media) desc="Removable media mount points" ;;
            /mnt) desc="Temporary mount points" ;;
            /opt) desc="Optional application packages" ;;
            /proc) desc="Process and kernel information (virtual)" ;;
            /root) desc="Root user home directory" ;;
            /run) desc="Runtime data since last boot" ;;
            /sbin) desc="System binaries" ;;
            /srv) desc="Service data" ;;
            /sys) desc="System and hardware information (virtual)" ;;
            /tmp) desc="Temporary files" ;;
            /usr) desc="User programs and data" ;;
            /var) desc="Variable data" ;;
        esac
        printf "%-10s %-10s %s\n" "$dir" "$size" "$desc"
    fi
done
EOF

chmod +x filesystem_map.sh
./filesystem_map.sh
```
</details>

### Challenge 2: Configuration Finder

Write a one-liner to find all `.conf` files in `/etc` and count how many lines each contains.

<details>
<summary>Solution</summary>

```bash
find /etc -name "*.conf" -type f 2>/dev/null -exec wc -l {} \; | sort -rn | head -20
```
</details>

### Challenge 3: Process Explorer

Create a script that shows the command line and working directory of all running processes.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
echo "PID    CMD                          CWD"
echo "====   ============================= ===================="
for pid in /proc/[0-9]*; do
    if [ -d "$pid" ]; then
        pid_num=$(basename $pid)
        cmd=$(cat $pid/cmdline 2>/dev/null | tr '\0' ' ' | cut -c1-30)
        cwd=$(readlink $pid/cwd 2>/dev/null)
        if [ -n "$cmd" ]; then
            printf "%-6s %-30s %s\n" "$pid_num" "$cmd" "$cwd"
        fi
    fi
done | head -20
```
</details>

---

## Verification Checklist

- [ ] Explored and understood root directory structure
- [ ] Found command locations with which, whereis, type
- [ ] Investigated shared libraries
- [ ] Analyzed /var/log for system logs
- [ ] Explored /proc and /sys virtual filesystems
- [ ] Examined /etc configuration files
- [ ] Understood device files in /dev
- [ ] Created filesystem exploration report
- [ ] Completed at least one challenge

---

## Quick Reference: FHS Directories

```
/           Root directory
/bin        Essential user binaries
/boot       Boot loader files
/dev        Device files
/etc        Configuration files
/home       User home directories
/lib        Shared libraries
/media      Removable media mount points
/mnt        Temporary mount points
/opt        Optional software packages
/proc       Process and kernel info (virtual)
/root       Root user home directory
/run        Runtime data
/sbin       System administration binaries
/srv        Service data
/sys        Device and hardware info (virtual)
/tmp        Temporary files
/usr        User programs and data
/var        Variable data (logs, caches, etc.)
```

---

## Cleanup

```bash
cd ~
# Keep the report for reference, but remove temporary files
# rm -rf ~/workshop/lab02-filesystem

echo "Lab 01 complete! Report saved in ~/workshop/lab02-filesystem/"
```

---

## Next Steps

Proceed to **Lab 2: Working with Inodes and File Metadata** to understand the low-level filesystem structure.

---

**Congratulations! You've completed Lab 1: Exploring the Linux Filesystem Hierarchy!** 📂
