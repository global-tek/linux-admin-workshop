# Lab 05: Disk Usage and Management

## Objective

Master the tools and techniques for monitoring disk space, analyzing disk usage, managing filesystems, finding large files, and performing disk cleanup operations.

**Estimated Time**: 70 minutes

---

## Prerequisites

- Completion of previous filesystem labs
- Understanding of filesystems and mounting
- Access to a Linux system with sudo privileges

---

## Part 1: Monitoring Disk Space

### Exercise 1.1: Using df (Disk Free)

The `df` command shows available disk space on mounted filesystems.

```bash
# Basic usage
df

# Human-readable sizes
df -h

# Show filesystem type
df -T

# Show inode usage instead of blocks
df -i

# Specific filesystem
df -h /home

# Exclude filesystem types
df -h --exclude-type=tmpfs --exclude-type=devtmpfs
```

**Question**: What's the total size and available space on your root filesystem?

### Exercise 1.2: Understanding df Output

```bash
# Detailed output analysis
df -h /

# Output columns:
# Filesystem: Device name or UUID
# Size: Total size
# Used: Space used
# Avail: Space available
# Use%: Percentage used
# Mounted on: Mount point
```

Create a script to parse df output:

```bash
cat > ~/disk-lab/df-parser.sh << 'EOF'
#!/bin/bash

df -h | tail -n +2 | while read filesystem size used avail percent mountpoint; do
    usage=${percent%\%}
    if [ "$usage" -gt 80 ]; then
        echo "WARNING: $mountpoint is ${percent} full"
    elif [ "$usage" -gt 90 ]; then
        echo "CRITICAL: $mountpoint is ${percent} full"
    fi
done
EOF

chmod +x ~/disk-lab/df-parser.sh
./disk-lab/df-parser.sh
```

### Exercise 1.3: Monitor Specific Filesystems

```bash
# Watch df output in real-time
watch -n 5 'df -h | grep -E "Filesystem|/$|/home"'

# Or create a monitoring loop
for i in {1..5}; do
    echo "=== Check $i ==="
    df -h / /home 2>/dev/null
    sleep 2
done
```

---

## Part 2: Analyzing Disk Usage with du

### Exercise 2.1: Basic du Usage

The `du` (disk usage) command estimates file space usage.

```bash
# Create test directory structure
mkdir -p ~/disk-lab
cd ~/disk-lab

# Create test files of various sizes
dd if=/dev/zero of=small.dat bs=1M count=10
dd if=/dev/zero of=medium.dat bs=1M count=50
dd if=/dev/zero of=large.dat bs=1M count=100

mkdir subdir1 subdir2
dd if=/dev/zero of=subdir1/file1.dat bs=1M count=25
dd if=/dev/zero of=subdir2/file2.dat bs=1M count=75

# Check disk usage
du -h small.dat
du -h .
du -sh .         # Summary only
du -h --max-depth=1 .  # Top-level only
```

### Exercise 2.2: Finding Large Directories

```bash
# Find largest directories in /var
sudo du -h /var/ 2>/dev/null | sort -rh | head -20

# Limit depth to avoid too much detail
sudo du -h --max-depth=2 /var/ 2>/dev/null | sort -rh | head -10

# Exclude certain paths
sudo du -h --exclude=/var/lib /var/ | sort -rh | head -10
```

### Exercise 2.3: Disk Usage Comparison

```bash
# Compare disk usage vs df

# Method 1: du summary
du -sh ~/disk-lab

# Method 2: df for that filesystem
df -h ~

# Question: Why might they differ?
```

### Exercise 2.4: Advanced du Options

```bash
# Show grand total
du -ch ~/disk-lab/* | tail -1

# Count apparent size (actual file content)
du -h --apparent-size ~/disk-lab/

# Exclude patterns
du -h --exclude='*.dat' ~/disk-lab/

# Show only directories
du -h --max-depth=1 ~/disk-lab/ | grep '^[0-9].*/'
```

---

## Part 3: Finding Large Files

### Exercise 3.1: Using find with size

```bash
# Find files larger than 10MB
find ~/disk-lab -type f -size +10M

# Find files larger than 50MB and show sizes
find ~/disk-lab -type f -size +50M -exec ls -lh {} \;

# Find files between 10MB and 100MB
find ~/disk-lab -type f -size +10M -size -100M

# Find empty files
find ~/disk-lab -type f -size 0
```

### Exercise 3.2: Combining find with du

```bash
# Find large files and show their disk usage sorted
find ~/disk-lab -type f -exec du -h {} \; | sort -rh | head -10

# More efficient version using -printf
find ~/disk-lab -type f -printf '%s %p\n' | sort -rn | head -10 | \
    awk '{printf "%.2f MB\t%s\n", $1/1024/1024, $2}'
```

### Exercise 3.3: Create Large File Finder Script

```bash
cat > ~/disk-lab/find-large-files.sh << 'EOF'
#!/bin/bash

# Default threshold: 100MB
THRESHOLD="${1:-100}"
SEARCH_PATH="${2:-.}"

echo "Searching for files larger than ${THRESHOLD}MB in $SEARCH_PATH"
echo ""

find "$SEARCH_PATH" -type f -size +${THRESHOLD}M 2>/dev/null \
    -exec ls -lh {} \; | \
    awk '{printf "%s\t%s\n", $5, $9}' | \
    sort -rh | \
    head -20
EOF

chmod +x ~/disk-lab/find-large-files.sh

# Test it
./disk-lab/find-large-files.sh 20 ~/disk-lab
```

---

## Part 4: Working with Block Devices

### Exercise 4.1: List Block Devices

```bash
# Using lsblk (list block devices)
lsblk

# Include filesystem types
lsblk -f

# Show UUIDs
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,UUID

# Tree view with more details
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,UUID
```

### Exercise 4.2: Device Information

```bash
# Using blkid
sudo blkid

# Specific device
sudo blkid /dev/sda1

# Using fdisk
sudo fdisk -l

# Partition information
cat /proc/partitions
```

### Exercise 4.3: Analyze Disk Performance

```bash
# I/O statistics
iostat 1 5    # If iostat is installed

# Or use /proc/diskstats
cat /proc/diskstats

# Real-time I/O monitoring
sudo iotop -o  # If installed: sudo apt install iotop
```

---

## Part 5: Inode Usage

### Exercise 5.1: Check Inode Usage

```bash
# Show inode usage
df -i

# Compare block usage vs inode usage
df -h /
df -i /
```

### Exercise 5.2: Create Inode Exhaustion Scenario

```bash
# WARNING: This creates many files
mkdir ~/disk-lab/inode-test
cd ~/disk-lab/inode-test

# Check current inode usage
df -i .

# Create many small files
for i in {1..10000}; do
    touch file_$i
done

# Check inode usage again
df -i .

# Count files
ls | wc -l

# Cleanup
cd ..
rm -rf inode-test
```

**Question**: Can you run out of inodes while still having free disk space?

### Exercise 5.3: Find Directories with Many Files

```bash
# Count files in each subdirectory
find ~/disk-lab -type d -exec sh -c 'echo -n "{}: "; ls -1 "{}" | wc -l' \;

# Find directories with the most files
for dir in $(find ~/disk-lab -type d); do
    count=$(find "$dir" -maxdepth 1 -type f | wc -l)
    echo "$count $dir"
done | sort -rn | head -10
```

---

## Part 6: Disk Cleanup Operations

### Exercise 6.1: Safe Cleanup Commands

```bash
# Clean package manager cache (Ubuntu/Debian)
sudo apt clean           # Remove downloaded packages
sudo apt autoclean       # Remove old package files
sudo apt autoremove      # Remove unused dependencies

# View space that would be freed
apt-cache policy | grep "Installed:"
```

### Exercise 6.2: Clean System Logs

```bash
# Check log sizes
sudo du -sh /var/log
sudo du -h /var/log | sort -rh | head -10

# View large log files
sudo find /var/log -type f -size +10M -exec ls -lh {} \;

# Safely clean old logs (using logrotate)
sudo logrotate -f /etc/logrotate.conf

# Or manually clean old compressed logs
sudo find /var/log -name "*.gz" -type f -mtime +30 -delete
sudo find /var/log -name "*.old" -type f -mtime +30 -delete
```

**Warning**: Don't delete active log files!

### Exercise 6.3: Clean Temporary Files

```bash
# Check /tmp usage
du -sh /tmp

# List old files in /tmp (older than 7 days)
find /tmp -type f -mtime +7 2>/dev/null

# Clean old temp files (be careful!)
sudo find /tmp -type f -mtime +7 -delete
sudo find /tmp -type d -empty -delete

# User temp directory
du -sh ~/.cache
rm -rf ~/.cache/thumbnails/*  # Safe to delete thumbnails
```

### Exercise 6.4: Find and Remove Duplicates

```bash
# Create some duplicate files for testing
cd ~/disk-lab
cp large.dat large_copy1.dat
cp large.dat large_copy2.dat

# Find duplicates using fdupes (install if needed)
# sudo apt install fdupes

# Or use a script with md5sum
cat > ~/disk-lab/find-dupes.sh << 'EOF'
#!/bin/bash

declare -A checksums

find "${1:-.}" -type f | while read file; do
    sum=$(md5sum "$file" | cut -d' ' -f1)
    
    if [ -n "${checksums[$sum]}" ]; then
        echo "Duplicate: $file"
        echo "  Original: ${checksums[$sum]}"
    else
        checksums[$sum]="$file"
    fi
done
EOF

chmod +x ~/disk-lab/find-dupes.sh
./disk-lab/find-dupes.sh ~/disk-lab
```

---

## Part 7: Monitoring and Alerting

### Exercise 7.1: Create Disk Usage Alert Script

```bash
cat > ~/disk-lab/disk-alert.sh << 'EOF'
#!/bin/bash

THRESHOLD=80
EMAIL="admin@localhost"

df -h | tail -n +2 | while read filesystem size used avail percent mountpoint; do
    usage=${percent%\%}
    
    if [ "$usage" -gt "$THRESHOLD" ]; then
        message="WARNING: $mountpoint is at ${percent} capacity"
        echo "$message"
        
        # In production, send email:
        # echo "$message" | mail -s "Disk Alert" $EMAIL
    fi
done
EOF

chmod +x ~/disk-lab/disk-alert.sh
./disk-lab/disk-alert.sh
```

### Exercise 7.2: Disk Usage Trend Tracker

```bash
cat > ~/disk-lab/disk-tracker.sh << 'EOF'
#!/bin/bash

LOG_FILE="/tmp/disk-usage.log"
DATE=$(date '+%Y-%m-%d %H:%M:%S')

# Log current usage
df -h | tail -n +2 | while read fs size used avail pct mount; do
    echo "$DATE|$mount|${pct%\%}|$used|$avail" >> "$LOG_FILE"
done

# Display trends if log exists
if [ -s "$LOG_FILE" ]; then
    echo "=== Disk Usage Trends ==="
    
    # Group by mount point and show last 5 entries
    for mount in $(df -h | tail -n +2 | awk '{print $6}' | sort -u); do
        echo ""
        echo "Mount: $mount"
        grep "|$mount|" "$LOG_FILE" | tail -5 | \
            awk -F'|' '{printf "  %s: %s%% (%s used, %s free)\n", $1, $3, $4, $5}'
    done
fi
EOF

chmod +x ~/disk-lab/disk-tracker.sh

# Run a few times to build history
for i in {1..3}; do
    ./disk-lab/disk-tracker.sh
    sleep 2
done
```

### Exercise 7.3: Automated Cleanup Script

```bash
cat > ~/disk-lab/auto-cleanup.sh << 'EOF'
#!/bin/bash

LOG="/tmp/cleanup.log"

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG"
}

log_msg "Starting automated cleanup"

# Clean package cache
if which apt-get >/dev/null 2>&1; then
    BEFORE=$(du -sm /var/cache/apt/archives | cut -f1)
    sudo apt-get clean >/dev/null 2>&1
    AFTER=$(du -sm /var/cache/apt/archives | cut -f1)
    FREED=$((BEFORE - AFTER))
    log_msg "Cleaned APT cache: ${FREED}MB freed"
fi

# Clean old logs
BEFORE=$(sudo du -sm /var/log | cut -f1)
sudo find /var/log -name "*.gz" -type f -mtime +30 -delete 2>/dev/null
sudo find /var/log -name "*.old" -type f -mtime +30 -delete 2>/dev/null
AFTER=$(sudo du -sm /var/log | cut -f1)
FREED=$((BEFORE - AFTER))
log_msg "Cleaned old logs: ${FREED}MB freed"

# Clean user cache
if [ -d ~/.cache ]; then
    BEFORE=$(du -sm ~/.cache 2>/dev/null | cut -f1)
    rm -rf ~/.cache/thumbnails/* 2>/dev/null
    AFTER=$(du -sm ~/.cache 2>/dev/null | cut -f1)
    FREED=$((BEFORE - AFTER))
    log_msg "Cleaned user cache: ${FREED}MB freed"
fi

# Clean /tmp
BEFORE=$(du -sm /tmp 2>/dev/null | cut -f1)
sudo find /tmp -type f -mtime +7 -delete 2>/dev/null
AFTER=$(du -sm /tmp 2>/dev/null | cut -f1)
FREED=$((BEFORE - AFTER))
log_msg "Cleaned /tmp: ${FREED}MB freed"

log_msg "Cleanup completed"
EOF

chmod +x ~/disk-lab/auto-cleanup.sh
```

---

## Challenge Exercises

### Challenge 1: Comprehensive Disk Report

Create a script that generates a comprehensive disk usage report including:
- Overall disk usage
- Top 20 largest directories
- Top 20 largest files
- Inode usage
- Growth trends (if historical data available)

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

REPORT_FILE="/tmp/disk-report-$(date +%Y%m%d-%H%M%S).txt"

{
    echo "========================================="
    echo "   COMPREHENSIVE DISK USAGE REPORT"
    echo "   Generated: $(date)"
    echo "========================================="
    echo ""
    
    echo "=== FILESYSTEM OVERVIEW ==="
    df -h | grep -v tmpfs | grep -v devtmpfs
    echo ""
    
    echo "=== INODE USAGE ==="
    df -i | grep -v tmpfs | grep -v devtmpfs
    echo ""
    
    echo "=== TOP 20 LARGEST DIRECTORIES ==="
    sudo du -h / 2>/dev/null | sort -rh | head -20
    echo ""
    
    echo "=== TOP 20 LARGEST FILES ==="
    sudo find / -type f -exec du -h {} \; 2>/dev/null | sort -rh | head -20
    echo ""
    
    echo "=== DISK USAGE BY FILESYSTEM TYPE ==="
    df -h -t ext4
    df -h -t xfs
    echo ""
    
    echo "=== MOUNTED FILESYSTEMS ==="
    findmnt --real
    echo ""
    
    echo "=== WARNING: FILESYSTEMS OVER 80% FULL ==="
    df -h | awk 'NR>1 {if (int($5) > 80) print $0}'
    echo ""
    
} | tee "$REPORT_FILE"

echo "Report saved to: $REPORT_FILE"
```
</details>

### Challenge 2: Intelligent Cleanup Tool

Create a smart cleanup tool that:
- Finds and suggests files to delete (old logs, caches, duplicates)
- Requires confirmation before deletion
- Logs all actions
- Can be set to automatic mode with thresholds

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

LOGFILE="/var/log/smart-cleanup.log"
DRY_RUN=false
AUTO_MODE=false
THRESHOLD=90

log_action() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | sudo tee -a "$LOGFILE"
}

check_threshold() {
    usage=$(df / | tail -1 | awk '{print int($5)}')
    if [ "$usage" -lt "$THRESHOLD" ]; then
        echo "Disk usage is ${usage}%, below threshold of ${THRESHOLD}%"
        exit 0
    fi
    echo "Disk usage is ${usage}%, starting cleanup..."
}

clean_apt_cache() {
    echo "=== APT Cache Cleanup ==="
    size=$(sudo du -sm /var/cache/apt/archives 2>/dev/null | cut -f1)
    echo "APT cache size: ${size}MB"
    
    if [ "$AUTO_MODE" = true ] || [ "$DRY_RUN" = true ]; then
        response="y"
    else
        read -p "Clean APT cache? (y/n): " response
    fi
    
    if [ "$response" = "y" ]; then
        if [ "$DRY_RUN" = false ]; then
            sudo apt-get clean
            log_action "Cleaned APT cache (${size}MB)"
        else
            echo "[DRY RUN] Would clean APT cache"
        fi
    fi
}

clean_old_logs() {
    echo "=== Old Log Cleanup ==="
    old_logs=$(sudo find /var/log -name "*.gz" -mtime +30 -o -name "*.old" -mtime +30)
    count=$(echo "$old_logs" | grep -c .)
    
    echo "Found $count old log files"
    
    if [ "$count" -gt 0 ]; then
        if [ "$AUTO_MODE" = true ] || [ "$DRY_RUN" = true ]; then
            response="y"
        else
            echo "$old_logs" | head -10
            read -p "Delete these old logs? (y/n): " response
        fi
        
        if [ "$response" = "y" ]; then
            if [ "$DRY_RUN" = false ]; then
                echo "$old_logs" | xargs sudo rm -f
                log_action "Deleted $count old log files"
            else
                echo "[DRY RUN] Would delete $count log files"
            fi
        fi
    fi
}

clean_tmp_files() {
    echo "=== Temporary Files Cleanup ==="
    old_tmp=$(sudo find /tmp -type f -mtime +7 2>/dev/null)
    count=$(echo "$old_tmp" | grep -c .)
    
    echo "Found $count old temp files"
    
    if [ "$count" -gt 0 ]; then
        if [ "$AUTO_MODE" = true ] || [ "$DRY_RUN" = true ]; then
            response="y"
        else
            read -p "Delete old temp files? (y/n): " response
        fi
        
        if [ "$response" = "y" ]; then
            if [ "$DRY_RUN" = false ]; then
                echo "$old_tmp" | xargs sudo rm -f
                log_action "Deleted $count temp files"
            else
                echo "[DRY RUN] Would delete $count temp files"
            fi
        fi
    fi
}

find_large_files() {
    echo "=== Large File Analysis ==="
    large_files=$(sudo find /home /var /tmp -type f -size +100M 2>/dev/null | head -20)
    
    if [ -n "$large_files" ]; then
        echo "Large files (>100MB):"
        echo "$large_files" | xargs sudo ls -lh
    else
        echo "No large files found"
    fi
}

while getopts "dat:h" opt; do
    case $opt in
        d) DRY_RUN=true ;;
        a) AUTO_MODE=true ;;
        t) THRESHOLD=$OPTARG ;;
        h)
            echo "Usage: $0 [-d] [-a] [-t threshold]"
            echo "  -d: Dry run (don't delete anything)"
            echo "  -a: Automatic mode (no prompts)"
            echo "  -t: Disk usage threshold (default: 90%)"
            exit 0
            ;;
    esac
done

if [ "$AUTO_MODE" = true ]; then
    check_threshold
fi

clean_apt_cache
clean_old_logs
clean_tmp_files
find_large_files

echo ""
echo "=== Cleanup Summary ==="
df -h / | tail -1
```
</details>

### Challenge 3: Disk Growth Predictor

Create a script that:
- Collects disk usage data over time
- Predicts when disk will be full based on growth rate
- Alerts when threshold dates are approaching

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

DATA_FILE="/var/tmp/disk-growth.dat"
ALERT_DAYS=30

record_usage() {
    timestamp=$(date +%s)
    usage=$(df / | tail -1 | awk '{print int($5)}')
    echo "$timestamp|$usage" >> "$DATA_FILE"
}

predict_full() {
    if [ ! -f "$DATA_FILE" ] || [ $(wc -l < "$DATA_FILE") -lt 2 ]; then
        echo "Not enough data for prediction"
        return
    fi
    
    # Get first and last readings
    first=$(head -1 "$DATA_FILE")
    last=$(tail -1 "$DATA_FILE")
    
    first_time=$(echo "$first" | cut -d'|' -f1)
    first_usage=$(echo "$first" | cut -d'|' -f2)
    last_time=$(echo "$last" | cut -d'|' -f1)
    last_usage=$(echo "$last" | cut -d'|' -f2)
    
    # Calculate growth rate
    time_diff=$((last_time - first_time))
    usage_diff=$((last_usage - first_usage))
    
    if [ "$usage_diff" -le 0 ]; then
        echo "Disk usage is stable or decreasing"
        return
    fi
    
    # Calculate days per percent
    days=$((time_diff / 86400))
    rate=$(echo "scale=2; $usage_diff / $days" | bc)
    
    # Calculate days until full
    remaining=$((100 - last_usage))
    days_until_full=$(echo "scale=0; $remaining / $rate" | bc)
    
    echo "=== DISK GROWTH PREDICTION ==="
    echo "Current usage: ${last_usage}%"
    echo "Growth rate: ${rate}% per day"
    echo "Days until full: $days_until_full"
    
    if [ "$days_until_full" -lt "$ALERT_DAYS" ]; then
        echo ""
        echo "⚠️  WARNING: Disk will be full in less than $ALERT_DAYS days!"
    fi
}

# Record current usage
record_usage

# Show prediction if enough data
predict_full
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Use `df` to check disk space on all filesystems
- [ ] Use `df -i` to check inode usage
- [ ] Use `du` to analyze directory sizes
- [ ] Find the top 10 largest directories
- [ ] Find files larger than a specific size
- [ ] Use `lsblk` to view block devices
- [ ] Check disk usage with both blocks and inodes
- [ ] Safely clean package manager caches
- [ ] Find and clean old log files
- [ ] Identify and remove duplicate files
- [ ] Create disk usage monitoring scripts
- [ ] Generate disk usage reports
- [ ] Understand the difference between `du` and `df` results

---

## Quick Reference

### Disk Space Commands
```bash
df -h                           # Human-readable disk space
df -i                           # Inode usage
df -T                           # Include filesystem type
du -sh directory/               # Directory summary
du -h --max-depth=1             # Top-level subdirectories
```

### Finding Large Items
```bash
du -h /var | sort -rh | head -20        # Largest directories
find / -type f -size +100M              # Files over 100MB
find / -type f -exec du -h {} \; | sort -rh | head -20  # Largest files
```

### Block Devices
```bash
lsblk                           # List block devices
lsblk -f                        # With filesystems
sudo blkid                      # Show UUIDs
sudo fdisk -l                   # Partition tables
```

### Cleanup
```bash
sudo apt clean                  # Clean package cache
sudo apt autoremove             # Remove unused packages
sudo find /var/log -name "*.gz" -mtime +30 -delete  # Old logs
sudo find /tmp -mtime +7 -delete        # Old temp files
```

### Monitoring
```bash
watch -n 5 'df -h'              # Monitor disk space
iostat 1 5                      # I/O statistics
sudo iotop                      # I/O by process
```

---

## Cleanup

Remove lab files:

```bash
cd ~
rm -rf disk-lab
sudo rm -f /tmp/disk-*.log /tmp/cleanup.log /var/tmp/disk-growth.dat
```

---

## Key Takeaways

1. **`df`** shows filesystem-level disk usage; **`du`** shows directory/file sizes
2. You can run out of **inodes** even with free disk space
3. **Package caches** and **old logs** are safe cleanup targets
4. Monitor both **disk blocks** and **inodes**
5. Use **find** with `-size` to locate large files
6. **lsblk** provides a clear view of block device hierarchy
7. Regular monitoring helps predict disk space issues
8. Always test cleanup scripts in dry-run mode first
9. Compressed logs (`.gz`) older than 30 days are usually safe to delete
10. **Trends matter**: track growth rate to predict future needs

**Congratulations!** You've completed the Filesystem module. Next: [Module 03 - Users and Permissions](../../03-users-permissions/lab01-user-management.md)
