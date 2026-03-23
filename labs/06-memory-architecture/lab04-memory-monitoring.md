# Lab 04: Memory Monitoring and Profiling

**Estimated Time**: 50 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Lab 01 (Virtual Memory), Lab 02 (Memory Leaks)

---

## Objective

Master tools and techniques for monitoring memory usage at both system and process levels. Learn to identify memory issues, track consumption over time, and optimize memory usage in applications.

**By the end of this lab, you will be able to:**
- Monitor system memory using free, vmstat, and /proc/meminfo
- Track process memory using ps, top, and /proc/PID/status
- Understand memory metrics (RSS, VSZ, shared, cached)
- Create custom memory monitoring scripts
- Identify memory-hungry processes
- Detect memory leaks in running applications
- Use tools like smem and pmap for detailed analysis
- Graph memory usage over time

---

## Part 1: System-Wide Memory Monitoring

### Step 1.1: Using `free` Command

```bash
# Basic memory display
free

# Human-readable format
free -h

# Show in MB
free -m

# Continuous monitoring (update every 2 seconds)
free -h -s 2
# (Ctrl+C to stop)

# Wide format (easier to read)
free -w -h
```

**Understanding the Output:**
```
              total        used        free      shared  buff/cache   available
Mem:           7.7Gi       2.1Gi       3.2Gi       145Mi       2.4Gi       5.2Gi
Swap:          2.0Gi          0B       2.0Gi

Fields:
- total: Total physical RAM
- used: Used by processes (excluding cache)
- free: Completely unused
- shared: Shared memory (tmpfs)
- buff/cache: Kernel buffers and page cache
- available: Memory available for new processes
```

### Step 1.2: Using `vmstat`

```bash
# Virtual memory statistics
vmstat

# Update every 2 seconds, 5 times
vmstat 2 5

# Detailed memory stats
vmstat -s

# Active/inactive memory
vmstat -a

# Disk statistics too
vmstat -d
```

**Key `vmstat` fields:**
```
procs -----------memory---------- ---swap-- -----io---- -system-- ------cpu-----
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st

memory:
- swpd: Virtual memory used (swap)
- free: Idle memory
- buff: Buffer memory
- cache: Page cache

swap:
- si: Swap in (KB/s) - indicates memory pressure
- so: Swap out (KB/s) - indicates memory pressure
```

### Step 1.3: Detailed /proc/meminfo

```bash
# Complete memory information
cat /proc/meminfo

# Key fields only
cat /proc/meminfo | grep -E '(MemTotal|MemFree|MemAvailable|Buffers|Cached|SwapTotal|SwapFree|Dirty)'

# Calculate memory usage percentage
awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "Memory Used: %.1f%%\n", (t-a)/t*100}' /proc/meminfo

# Watch in real-time
watch -n 1 'cat /proc/meminfo | head -20'
```

### Step 1.4: Memory Warning Script

```bash
cat > ~/memory-monitor.sh << 'EOF'
#!/bin/bash

THRESHOLD=80  # Alert if over 80% used

while true; do
    # Calculate memory usage
    TOTAL=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
    AVAILABLE=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
    USED=$((TOTAL - AVAILABLE))
    PERCENT=$((USED * 100 / TOTAL))
    
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    printf "[%s] Memory: %d%% (%d MB / %d MB)\n" \
        "$TIMESTAMP" "$PERCENT" "$((USED/1024))" "$((TOTAL/1024))"
    
    if [ $PERCENT -gt $THRESHOLD ]; then
        echo "  ⚠️  WARNING: Memory usage above ${THRESHOLD}%"
        # Could send alert here
    fi
    
    sleep 5
done
EOF

chmod +x ~/memory-monitor.sh

# Run it (Ctrl+C to stop)
#./memory-monitor.sh
```

---

## Part 2: Process-Level Memory Monitoring

### Step 2.1: Using `ps` for Memory Info

```bash
# Memory of specific process
ps -p $$ -o pid,vsz,rss,cmd

# Top 10 memory consumers
ps aux --sort=-rss | head -11

# Custom format
ps -eo pid,ppid,cmd,%mem,rss,vsz --sort=-%mem | head -20

# Watch specific process
watch -n 2 'ps -p $(pgrep firefox | head -1) -o pid,rss,vsz,%mem,cmd 2>/dev/null'
```

**Field Meanings:**
- **VSZ (Virtual Size)**: Total virtual memory (code + data + shared libs + swapped)
- **RSS (Resident Set Size)**: Physical RAM currently used
- **%MEM**: Percentage of physical RAM used

### Step 2.2: Using `top` Interactively

```bash
# Start top
top

# Useful keys:
# M - Sort by memory
# P - Sort by CPU
# c - Show command line
# 1 - Show individual CPUs
# E - Change memory units
# f - Choose display fields
# q - Quit

# Batch mode (for scripts)
top -b -n 1 -o %MEM | head -20
```

### Step 2.3: Process Memory via /proc

```bash
# Start a test process
sleep 300 &
TEST_PID=$!

echo "Monitoring PID: $TEST_PID"

# Memory status
cat /proc/$TEST_PID/status | grep -i vm

# Memory map
cat /proc/$TEST_PID/maps | head -20

# Calculate total mapped memory
awk '{
    split($1, a, "-")
    start = strtonum("0x" a[1])
    end = strtonum("0x" a[2])
    total += (end - start)
} END {
    printf "Total mapped: %.2f MB\n", total/1024/1024
}' /proc/$TEST_PID/maps

# Detailed memory mapping
cat /proc/$TEST_PID/smaps | head -50

# Clean up
kill $TEST_PID
```

---

## Part 3: Advanced Memory Analysis Tools

### Step 3.1: Using `pmap`

```bash
# Start test process
sleep 500 &
PID=$!

# Show memory map
pmap $PID

# Extended format
pmap -x $PID

# Show device
pmap -d $PID

# Summary only
pmap -X $PID | tail -1

kill $PID
```

### Step 3.2: Using `smem` (Install if needed)

```bash
# Install smem
sudo apt install -y smem

# Show memory usage (includes shared memory calculations)
smem -t

# Per-user totals
smem -u

# Sort by PSS (Proportional Set Size)
smem -s pss

# Show percentages
smem -p

# Memory map
smem -m

# Export to CSV
smem --csv -t > memory-report.csv
head memory-report.csv
rm memory-report.csv
```

### Step 3.3: Memory Profiling with Valgrind Massif

```bash
cat > mem_profile.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

void allocate_and_use() {
    size_t sizes[] = {1024, 2048, 4096, 8192, 16384};
    void *ptrs[5];
    
    for (int i = 0; i < 5; i++) {
        printf("Allocating %zu bytes\n", sizes[i]);
        ptrs[i] = malloc(sizes[i]);
        // Simulate work
        for (int j = 0; j < 1000000; j++);
    }
    
    // Free half
    for (int i = 0; i < 3; i++) {
        free(ptrs[i]);
    }
}

int main() {
    allocate_and_use();
    return 0;
}
EOF

gcc -g -o mem_profile mem_profile.c

# Profile with massif
valgrind --tool=massif --massif-out-file=massif.out ./mem_profile

# View results
ms_print massif.out | less

# Clean up
rm mem_profile mem_profile.c massif.out*
```

---

## Part 4: Tracking Memory Over Time

### Step 4.1: Log Memory Usage

```bash
cat > ~/mem-logger.sh << 'EOF'
#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <PID> [interval_seconds]"
    exit 1
fi

PID=$1
INTERVAL=${2:-2}
LOGFILE="/tmp/mem-log-$PID.csv"

# CSV header
echo "Timestamp,VmSize,VmRSS,VmData,VmStk,VmExe,VmLib" > "$LOGFILE"

echo "Logging memory usage for PID $PID to $LOGFILE"
echo "Press Ctrl+C to stop"

while kill -0 $PID 2>/dev/null; do
    TIMESTAMP=$(date +%s)
    VMSIZE=$(awk '/VmSize/ {print $2}' /proc/$PID/status)
    VMRSS=$(awk '/VmRSS/ {print $2}' /proc/$PID/status)
    VMDATA=$(awk '/VmData/ {print $2}' /proc/$PID/status)
    VMSTK=$(awk '/VmStk/ {print $2}' /proc/$PID/status)
    VMEXE=$(awk '/VmExe/ {print $2}' /proc/$PID/status)
    VMLIB=$(awk '/VmLib/ {print $2}' /proc/$PID/status)
    
    echo "$TIMESTAMP,$VMSIZE,$VMRSS,$VMDATA,$VMSTK,$VMEXE,$VMLIB" >> "$LOGFILE"
    
    sleep $INTERVAL
done

echo "Process ended. Log saved to: $LOGFILE"
EOF

chmod +x ~/mem-logger.sh

# Test it
# sleep 60 &
# PID=$!
# ./mem-logger.sh $PID 1
```

### Step 4.2: Analyze Logged Data

```bash
cat > ~/analyze-memlog.sh << 'EOF'
#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <logfile.csv>"
    exit 1
fi

LOGFILE=$1

echo "Memory Usage Statistics"
echo "======================="

awk -F',' 'NR>1 {
    vmsize_sum += $2
    vmrss_sum += $3
    count++
    
    if ($2 > vmsize_max) vmsize_max = $2
    if ($3 > vmrss_max) vmrss_max = $3
    
    if (NR == 2) {
        vmsize_min = $2
        vmrss_min = $3
    }
    
    if ($2 < vmsize_min) vmsize_min = $2
    if ($3 < vmrss_min) vmrss_min = $3
}
END {
    printf "VmSize (Virtual):\n"
    printf "  Average: %.2f MB\n", (vmsize_sum/count)/1024
    printf "  Min:     %.2f MB\n", vmsize_min/1024
    printf "  Max:     %.2f MB\n", vmsize_max/1024
    printf "\n"
    printf "VmRSS (Resident):\n"
    printf "  Average: %.2f MB\n", (vmrss_sum/count)/1024
    printf "  Min:     %.2f MB\n", vmrss_min/1024
    printf "  Max:     %.2f MB\n", vmrss_max/1024
}' "$LOGFILE"
EOF

chmod +x ~/analyze-memlog.sh
```

---

## Part 5: Detecting Memory Leaks in Running Processes

### Step 5.1: Create Leaking Program

```bash
cat > continuous_leak.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>
#include <unistd.h>

int main() {
    printf("PID: %d\n", getpid());
    printf("Leaking 1MB per second...\n");
    printf("Monitor with: ps -p %d -o pid,rss,vsz,cmd\n", getpid());
    
    int count = 0;
    while (1) {
        // Leak 1MB per iteration
        void *leak = malloc(1024 * 1024);
        
        count++;
        if (count % 10 == 0) {
            printf("Leaked %d MB so far\n", count);
        }
        
        sleep(1);
    }
    
    return 0;
}
EOF

gcc -o continuous_leak continuous_leak.c
```

### Step 5.2: Monitor the Leak

```bash
# Terminal 1: Run the leaker
./continuous_leak &
LEAK_PID=$!

# Terminal 2: Watch memory grow
watch -n 1 "ps -p $LEAK_PID -o pid,rss,vsz,%mem,cmd"

# Or use our logger
# ./mem-logger.sh $LEAK_PID 1

# Kill after observing growth
sleep 30
kill $LEAK_PID

rm continuous_leak continuous_leak.c
```

### Step 5.3: Automated Leak Detection

```bash
cat > ~/detect-leak.sh << 'EOF'
#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <PID> [duration_seconds]"
    exit 1
fi

PID=$1
DURATION=${2:-60}
SAMPLES=10
INTERVAL=$((DURATION / SAMPLES))

echo "Monitoring PID $PID for memory leaks (${DURATION}s)"

# First sample
RSS1=$(awk '/VmRSS/ {print $2}' /proc/$PID/status)
sleep $INTERVAL

# Middle sample
RSS_MID=$(awk '/VmRSS/ {print $2}' /proc/$PID/status)
sleep $((INTERVAL * (SAMPLES - 2)))

# Final sample
RSS2=$(awk '/VmRSS/ {print $2}' /proc/$PID/status)

GROWTH=$((RSS2 - RSS1))
RATE=$((GROWTH / DURATION))

echo "Initial RSS: $((RSS1/1024)) MB"
echo "Final RSS:   $((RSS2/1024)) MB"
echo "Growth:      $((GROWTH/1024)) MB"
echo "Rate:        $((RATE)) KB/s"

if [ $GROWTH -gt 10240 ]; then  # > 10MB growth
    echo "⚠️  Possible memory leak detected!"
else
    echo "✓ Memory usage stable"
fi
EOF

chmod +x ~/detect-leak.sh
```

---

## Challenge Exercises

### Challenge 1: Memory Dashboard

Create a comprehensive memory monitoring dashboard script.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# memory-dashboard.sh

clear

while true; do
    clear
    echo "==========================================="
    echo "       MEMORY MONITORING DASHBOARD"
    echo "==========================================="
    echo "Time: $(date)"
    echo ""
    
    # System memory
    echo "SYSTEM MEMORY:"
    free -h | grep -E '(Mem|Swap)'
    
    echo ""
    echo "TOP 5 MEMORY CONSUMERS:"
    ps aux --sort=-rss | head -6 | tail -5 | \
        awk '{printf "  %-20s %6s MB  %5s%%\n", $11, $6/1024, $4}'
    
    echo ""
    echo "SWAP ACTIVITY:"
    vmstat 1 2 | tail -1 | awk '{printf "  Swap In:  %d KB/s\n  Swap Out: %d KB/s\n", $7, $8}'
    
    echo ""
    echo "Press Ctrl+C to exit"
    
    sleep 5
done
```

</details>

### Challenge 2: Process Memory Heatmap

Visualize memory usage of all processes over time.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# memory-heatmap.sh - Simple text-based heatmap

DURATION=60
INTERVAL=2

echo "Process Memory Heatmap (${DURATION}s)"
echo "Legend: . (low) = (med) # (high)"
echo ""

END_TIME=$(($(date +%s) + DURATION))

while [ $(date +%s) -lt $END_TIME ]; do
    printf "%s " "$(date +%H:%M:%S)"
    
    # Get top 5 processes by memory
    ps aux --sort=-rss | head -6 | tail -5 | while read line; do
        MEM=$(echo $line | awk '{print $4}')
        MEM_INT=$(printf "%.0f" $MEM)
        
        if [ $MEM_INT -lt 5 ]; then
            printf "."
        elif [ $MEM_INT -lt 15 ]; then
            printf "="
        else
            printf "#"
        fi
    done
    
    echo ""
    sleep $INTERVAL
done
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Use `free -h` to view system memory
- [ ] Understand buff/cache vs available memory
- [ ] Use `vmstat` to monitor memory over time
- [ ] Interpret /proc/meminfo fields
- [ ] Track process memory with `ps`
- [ ] Use `top` to find memory-hungry processes
- [ ] Understand VSZ vs RSS
- [ ] View process memory map with `pmap`
- [ ] Monitor memory usage over time
- [ ] Detect potential memory leaks
- [ ] Create custom monitoring scripts

---

## Quick Reference

### Memory Monitoring Commands

```bash
# System-wide
free -h                      # Memory overview
vmstat 2                     # Updates every 2 seconds
cat /proc/meminfo            # Detailed memory info
watch -n 1 'free -h'         # Real-time monitoring

# Process-specific
ps aux --sort=-rss | head    # Top memory users
top -o %MEM                  # Interactive, sorted by memory
pmap PID                     # Process memory map
cat /proc/PID/status | grep Vm  # Virtual memory details
smem -t                      # Proportional memory (if installed)

# Logging/Analysis
ps -p PID -o rss,vsz         # Track specific process
valgrind --tool=massif prog  # Heap profiling
```

### Memory Metrics

```
System Level:
- MemTotal: Total RAM
- MemFree: Unused RAM
- MemAvailable: Available for new processes
- Buffers/Cached: Kernel caches (reclaimable)
- SwapTotal/SwapFree: Swap space

Process Level:
- VSZ: Virtual memory size (total allocated)
- RSS: Resident Set Size (in physical RAM)
- PSS: Proportional Set Size (shared mem divided)
- %MEM: Percentage of physical RAM used
```

---

## Clean Up

```bash
# Remove scripts
rm -f ~/memory-monitor.sh
rm -f ~/mem-logger.sh
rm -f ~/analyze-memlog.sh
rm -f ~/detect-leak.sh

# Remove any log files
rm -f /tmp/mem-log-*.csv
```

---

**Next Lab**: [Lab 05 - Swap and OOM](lab05-swap-oom.md)

**Previous Lab**: [Lab 03 - Stack Limits](lab03-stack-limits.md)
