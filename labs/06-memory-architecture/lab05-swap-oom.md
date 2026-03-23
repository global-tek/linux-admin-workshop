# Lab 05: Swap Space and OOM Killer

**Estimated Time**: 55 minutes  
**Difficulty**: Intermediate to Advanced  
**Prerequisites**: Lab 01 (Virtual Memory), Lab 04 (Memory Monitoring)

---

## Objective

Understand Linux swap space, memory overcommit, and the Out-Of-Memory (OOM) killer mechanism. Learn to configure swap, monitor swap usage, and understand how Linux handles memory exhaustion scenarios.

**By the end of this lab, you will be able to:**
- Understand the role of swap space in virtual memory
- Create and configure swap files and partitions
- Monitor swap usage and detect swap thrashing
- Understand memory overcommit modes
- Comprehend how the OOM killer works and selects victims
- Configure OOM killer behavior
- Interpret /proc/sys/vm memory settings
- Handle out-of-memory situations

---

## Part 1: Understanding Swap Space

### Step 1.1: Swap Concepts

```bash
cat << 'EOF' > ~/swap-concepts.txt
Swap Space Overview:

What is Swap?
- Disk space used as "overflow" for RAM
- Allows system to handle more processes than fit in RAM
- Much slower than RAM (1000x+ slower)
- Extends virtual memory beyond physical RAM

When is Swap Used?
- When RAM is full
- Kernel swaps out inactive pages
- Allows running more processes
- Better than OOM killing processes

Types of Swap:
1. Swap Partition - Dedicated disk partition
2. Swap File - Regular file on existing filesystem (more flexible)

Swap vs No Swap:
WITH Swap:
  ✓ Can run more processes
  ✓ System less likely to crash
  ✗ Severe performance hit when swapping heavily
  
WITHOUT Swap:
  ✓ Forces efficient memory usage
  ✗ OOM killer may kill processes
  ✗ System may become unresponsive

Swappiness:
- Kernel parameter (0-100)
- Controls how aggressively kernel swaps
- 0 = Avoid swap unless necessary
- 100 = Swap aggressively
- Default: Usually 60
EOF

cat ~/swap-concepts.txt
```

### Step 1.2: Check Current Swap

```bash
# View swap usage
free -h | grep Swap

# Detailed swap information
swapon --show

# All swap devices
cat /proc/swaps

# Swap statistics
vmstat -s | grep swap

# Real-time monitoring
vmstat 2 5 | awk '{print $7, $8}'  # si and so columns
```

---

## Part 2: Creating and Managing Swap

### Step 2.1: Create Swap File

```bash
# Note: This example creates a small swap file for demonstration
# Requires root privileges

# Check current swap
free -h

# Create 512MB swap file (change size as needed)
sudo dd if=/dev/zero of=/swapfile bs=1M count=512 status=progress

# Set correct permissions (important for security!)
sudo chmod 600 /swapfile

# Make it a swap file
sudo mkswap /swapfile

# Enable the swap file
sudo swapon /swapfile

# Verify it's active
sudo swapon --show
free -h

# Check priority
cat /proc/swaps
```

**Swap Priority**: Lower number = lower priority. Multiple swaps used in priority order.

### Step 2.2: Make Swap Permanent

```bash
# To make swap permanent across reboots:
# Add to /etc/fstab (requires root)

# Check current fstab
cat /etc/fstab | grep swap

# Add line (example - don't run if you already have swap!)
# echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

### Step 2.3: Remove Swap

```bash
# Disable swap file
sudo swapoff /swapfile

# Verify it's removed
sudo swapon --show

# Delete the file (if desired)
sudo rm /swapfile

# Remove from /etc/fstab if added
# sudo sed -i '/swapfile/d' /etc/fstab
```

---

## Part 3: Swap Monitoring

### Step 3.1: Monitor Swap Usage

```bash
# Create swap monitor script
cat > ~/swap-monitor.sh << 'EOF'
#!/bin/bash

echo "Swap Usage Monitor"
echo "Press Ctrl+C to stop"
echo ""

printf "%-20s %10s %10s %10s %10s\n" "Time" "Total" "Used" "Free" "Usage%"
printf "%s\n" "─────────────────────────────────────────────────────────────"

while true; do
    # Get swap info from /proc/meminfo
    TOTAL=$(awk '/SwapTotal/ {print $2}' /proc/meminfo)
    FREE=$(awk '/SwapFree/ {print $2}' /proc/meminfo)
    USED=$((TOTAL - FREE))
    
    if [ $TOTAL -gt 0 ]; then
        PERCENT=$((USED * 100 / TOTAL))
    else
        PERCENT=0
    fi
    
    TOTAL_MB=$((TOTAL / 1024))
    USED_MB=$((USED / 1024))
    FREE_MB=$((FREE / 1024))
    
    printf "%-20s %8d MB %8d MB %8d MB %9d%%\n" \
        "$(date '+%H:%M:%S')" "$TOTAL_MB" "$USED_MB" "$FREE_MB" "$PERCENT"
    
    if [ $PERCENT -gt 80 ]; then
        echo "  ⚠️  WARNING: Swap usage critical!"
    fi
    
    sleep 2
done
EOF

chmod +x ~/swap-monitor.sh

# Run it
# ./swap-monitor.sh
```

### Step 3.2: Swap Activity Detection

```bash
# Check for swap activity (si/so = swap in/out)
vmstat 1 10 | awk 'NR>2 {si+=$7; so+=$8; count++} END {
    print "Average swap in:  " si/count " KB/s"
    print "Average swap out: " so/count " KB/s"
    if (si/count > 100 || so/count > 100) {
        print "⚠️  Heavy swap activity detected!"
    }
}'

# Watch swap activity in real-time
watch -n 1 'vmstat 1 2 | tail -1 | awk "{printf \"Swap In: %s KB/s, Swap Out: %s KB/s\n\", \$7, \$8}"'
```

### Step 3.3: Identify Swapped Processes

```bash
# Processes using swap
for pid in /proc/[0-9]*; do
    if [ -f $pid/status ]; then
        swap=$(awk '/VmSwap/ {print $2}' $pid/status 2>/dev/null)
        if [ -n "$swap" ] && [ "$swap" -gt 0 ]; then
            cmd=$(awk '/Name/ {print $2}' $pid/status)
            echo "PID: $(basename $pid), Swap: $((swap/1024)) MB, Command: $cmd"
        fi
    fi
done | sort -t: -k2 -rn | head -10
```

---

## Part 4: Swappiness Configuration

### Step 4.1: Check Swappiness

```bash
# View current swappiness
cat /proc/sys/vm/swappiness

# Typical values:
# 0   = Avoid swap unless absolutely necessary
# 10  = Recommended for desktop (lower latency)
# 60  = Default on many systems
# 100 = Aggressive swapping
```

### Step 4.2: Temporarily Change Swappiness

```bash
# Set to 10 (less aggressive)
sudo sysctl vm.swappiness=10

# Verify change
cat /proc/sys/vm/swappiness

# Test with memory pressure (creates memory demand)
# stress --vm 2 --vm-bytes 512M --timeout 30s
# (Install stress if needed: sudo apt install stress)
```

### Step 4.3: Permanent Swappiness Change

```bash
# Make permanent change
echo "vm.swappiness=10" | sudo tee -a /etc/sysctl.conf

# Or create dedicated file
echo "vm.swappiness=10" | sudo tee /etc/sysctl.d/99-swappiness.conf

# Apply immediately
sudo sysctl -p

# Revert (for this lab)
sudo sed -i '/vm.swappiness/d' /etc/sysctl.conf 2>/dev/null
sudo rm -f /etc/sysctl.d/99-swappiness.conf
```

---

## Part 5: Understanding the OOM Killer

### Step 5.1: OOM Killer Concepts

```bash
cat << 'EOF' > ~/oom-concepts.txt
Out-Of-Memory (OOM) Killer:

What is OOM Killer?
- Linux kernel mechanism that kills processes when memory is exhausted
- Last resort when no more memory available
- Prevents total system freeze

When Does It Activate?
- Physical RAM is full
- Swap is full (or disabled)
- Kernel unable to allocate memory
- System would otherwise deadlock

How Does It Choose Victims?
OOM Score = calculated for each process based on:
- Memory usage (RSS, swap)
- Process runtime (newer processes score higher)
- User privilege (root processes score lower)
- OOM adjust value (manual override)

OOM Score Range:
- 0 = Never kill
- 1-999 = Normal processes
- 1000 = Most likely to kill

Viewing OOM Scores:
- /proc/PID/oom_score - Current calculated score
- /proc/PID/oom_score_adj - Admin adjustment (-1000 to 1000)
- /proc/PID/oom_adj - Legacy adjustment

Protection:
- Setting oom_score_adj to -1000 = Never kill
- Setting to +1000 = Always kill first
EOF

cat ~/oom-concepts.txt
```

### Step 5.2: View OOM Scores

```bash
# View OOM scores for all processes
printf "%-8s %-30s %10s %10s\n" "PID" "Command" "OOM_Score" "OOM_Adj"
printf "%s\n" "──────────────────────────────────────────────────────────"

for pid in /proc/[0-9]*; do
    if [ -f $pid/oom_score ]; then
        score=$(cat $pid/oom_score 2>/dev/null)
        adj=$(cat $pid/oom_score_adj 2>/dev/null)
        cmd=$(cat $pid/comm 2>/dev/null)
        
        if [ -n "$score" ]; then
            printf "%-8s %-30s %10s %10s\n" \
                "$(basename $pid)" "$cmd" "$score" "$adj"
        fi
    fi
done | sort -k3 -rn | head -20

# Processes most likely to be killed by OOM
echo ""
echo "Top 10 OOM candidates (highest score):"
echo "──────────────────────────────────────"
```

### Step 5.3: Adjust OOM Scores

```bash
# Start a test process
sleep 300 &
TEST_PID=$!

echo "Test process PID: $TEST_PID"

# View its OOM score
echo "Current OOM score: $(cat /proc/$TEST_PID/oom_score)"
echo "Current OOM adj:   $(cat /proc/$TEST_PID/oom_score_adj)"

# Make it more likely to be killed
echo 500 | sudo tee /proc/$TEST_PID/oom_score_adj

# Verify change
echo "New OOM score: $(cat /proc/$TEST_PID/oom_score)"

# Protect from OOM killer (requires root)
echo -1000 | sudo tee /proc/$TEST_PID/oom_score_adj
echo "Protected OOM score: $(cat /proc/$TEST_PID/oom_score)"

# Clean up
kill $TEST_PID
```

---

## Part 6: Memory Overcommit

### Step 6.1: Overcommit Modes

```bash
# Check current overcommit mode
cat /proc/sys/vm/overcommit_memory

# Modes:
# 0 = Heuristic (default) - Kernel guesses if allocation will succeed
# 1 = Always - Always allow overcommit (risky)
# 2 = Never - Strict accounting, no overcommit

cat << 'EOF'
Overcommit Modes Explained:

Mode 0 (Heuristic):
- Kernel estimates if enough memory
- Allows some overcommit
- Can fail large allocations even if memory available

Mode 1 (Always):
- Always allows allocation
- Relies on OOM killer if actually needed
- Can lead to OOM situations

Mode 2 (Never):
- Strict accounting
- Only allows allocation if guaranteed available
- Less likely to OOM, but may deny valid allocations
EOF
```

### Step 6.2: Overcommit Ratio

```bash
# When overcommit_memory=2, check ratio
cat /proc/sys/vm/overcommit_ratio

# This percentage of RAM can be overcommitted
# Formula: Allocatable = RAM * (overcommit_ratio/100) + Swap

# Calculate current overcommit limit
awk '/MemTotal/ {mem=$2} /SwapTotal/ {swap=$2} END {
    ratio='$(cat /proc/sys/vm/overcommit_ratio)'
    limit = (mem * ratio / 100) + swap
    printf "Overcommit limit: %.2f GB\n", limit/1024/1024
}' /proc/meminfo

# View committed memory
awk '/Committed_AS/ {
    printf "Currently committed: %.2f GB\n", $2/1024/1024
}' /proc/meminfo
```

---

## Part 7: Simulating Memory Pressure

### Step 7.1: Memory Hog Program

```bash
cat > memory_hog.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define MB (1024 * 1024)

int main(int argc, char *argv[]) {
    int mb_to_allocate = argc > 1 ? atoi(argv[1]) : 100;
    int allocated = 0;
    
    printf("PID: %d\n", getpid());
    printf("Attempting to allocate %d MB...\n", mb_to_allocate);
    printf("OOM score: ");
    fflush(stdout);
    system("cat /proc/$$/oom_score");
    
    while (allocated < mb_to_allocate) {
        char *block = malloc(MB);
        
        if (block == NULL) {
            printf("Allocation failed at %d MB\n", allocated);
            break;
        }
        
        // Touch the memory to force allocation
        memset(block, 0, MB);
        allocated++;
        
        if (allocated % 100 == 0) {
            printf("Allocated %d MB\n", allocated);
        }
        
        sleep(1);  // Slow it down
    }
    
    printf("Total allocated: %d MB\n", allocated);
    printf("Sleeping... (Ctrl+C to exit)\n");
    
    while (1) {
        sleep(10);
    }
    
    return 0;
}
EOF

gcc -o memory_hog memory_hog.c

# DON'T run with large values unless you know what you're doing!
# ./memory_hog 100  # 100 MB - safe on most systems
# ./memory_hog 1000 # 1 GB - may trigger OOM on small systems!
```

### Step 7.2: Safe OOM Test

```bash
# Create limited cgroup to safely test OOM
# (Requires cgroupsv2)

# This is just an example - don't run on production systems
cat << 'EOF'
To safely test OOM killer:

1. Use systemd-run with memory limits:
   systemd-run --scope -p MemoryMax=100M ./memory_hog 200

2. This will trigger OOM in the cgroup, not system-wide

3. Check kernel log for OOM messages:
   sudo dmesg | grep -i oom

4. Look for lines like:
   "Out of memory: Killed process PID (memory_hog)"
EOF
```

---

## Challenge Exercises

### Challenge 1: Swap Health Monitor

Create a comprehensive swap monitoring tool.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# swap-health.sh

check_swap_health() {
    SWAP_TOTAL=$(awk '/SwapTotal/ {print $2}' /proc/meminfo)
    SWAP_FREE=$(awk '/SwapFree/ {print $2}' /proc/meminfo)
    
    if [ $SWAP_TOTAL -eq 0 ]; then
        echo "⚠️  No swap configured"
        return 1
    fi
    
    SWAP_USED=$((SWAP_TOTAL - SWAP_FREE))
    SWAP_PERCENT=$((SWAP_USED * 100 / SWAP_TOTAL))
    
    echo "Swap Status:"
    echo "  Total: $((SWAP_TOTAL/1024)) MB"
    echo "  Used:  $((SWAP_USED/1024)) MB ($SWAP_PERCENT%)"
    echo "  Free:  $((SWAP_FREE/1024)) MB"
    
    # Check swap activity
    SWAP_IN=$(vmstat 1 2 | tail -1 | awk '{print $7}')
    SWAP_OUT=$(vmstat 1 2 | tail -1 | awk '{print $8}')
    
    echo ""
    echo "Swap Activity:"
    echo "  In:  $SWAP_IN KB/s"
    echo "  Out: $SWAP_OUT KB/s"
    
    # Health assessment
    echo ""
    if [ $SWAP_PERCENT -gt 80 ]; then
        echo "❌ CRITICAL: Swap usage very high"
    elif [ $SWAP_PERCENT -gt 50 ]; then
        echo "⚠️  WARNING: Swap usage elevated"
    elif [ $SWAP_IN -gt 1000 ] || [ $SWAP_OUT -gt 1000 ]; then
        echo "⚠️  WARNING: Heavy swap activity (thrashing?)"
    else
        echo "✓ OK: Swap usage healthy"
    fi
}

check_swap_health
```

</details>

### Challenge 2: OOM Predictor

Monitor system and predict OOM risk.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# oom-predictor.sh

predict_oom_risk() {
    MEM_AVAIL=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
    MEM_TOTAL=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
    SWAP_FREE=$(awk '/SwapFree/ {print $2}' /proc/meminfo)
    
    AVAIL_PERCENT=$((MEM_AVAIL * 100 / MEM_TOTAL))
    
    echo "OOM Risk Assessment:"
    echo "  Available memory: $((MEM_AVAIL/1024)) MB ($AVAIL_PERCENT%)"
    echo "  Free swap: $((SWAP_FREE/1024)) MB"
    
    echo ""
    if [ $AVAIL_PERCENT -lt 5 ] && [ $SWAP_FREE -lt 102400 ]; then
        echo "🔴 CRITICAL: OOM imminent!"
    elif [ $AVAIL_PERCENT -lt 10 ]; then
        echo "🟠 HIGH: Memory pressure detected"
    elif [ $AVAIL_PERCENT -lt 20 ]; then
        echo "🟡 MODERATE: Monitor closely"
    else
        echo "🟢 LOW: Sufficient memory"
    fi
    
    # Show top OOM candidates
    echo ""
    echo "Top 3 OOM candidates:"
    for pid in /proc/[0-9]*; do
        [ -f $pid/oom_score ] || continue
        score=$(cat $pid/oom_score 2>/dev/null)
        cmd=$(cat $pid/comm 2>/dev/null)
        [ -n "$score" ] && echo "$score $cmd $(basename $pid)"
    done | sort -rn | head -3 | \
        awk '{printf "  %s (score: %d, PID: %s)\n", $2, $1, $3}'
}

predict_oom_risk
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] View current swap status using `free` and `swapon`
- [ ] Create a swap file using `dd` and `mkswap`
- [ ] Enable/disable swap with `swapon`/`swapoff`
- [ ] Monitor swap usage over time
- [ ] Understand swappiness and adjust it
- [ ] Explain what the OOM killer does
- [ ] View OOM scores for processes
- [ ] Adjust OOM scores to protect/expose processes
- [ ] Understand memory overcommit modes
- [ ] Identify swap thrashing

---

## Quick Reference

### Swap Commands

```bash
# View swap
free -h | grep Swap
swapon --show
cat /proc/swaps

# Create swap file
sudo dd if=/dev/zero of=/swapfile bs=1M count=512
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Remove swap
sudo swapoff /swapfile
sudo rm /swapfile

# Adjust swappiness
sudo sysctl vm.swappiness=10
```

### OOM Killer

```bash
# View OOM scores
cat /proc/PID/oom_score
cat /proc/PID/oom_score_adj

# Protect process
echo -1000 | sudo tee /proc/PID/oom_score_adj

# View OOM messages
sudo dmesg | grep -i oom
sudo journalctl -k | grep -i oom
```

---

## Clean Up

```bash
# Remove test programs
rm -f memory_hog memory_hog.c

# Remove scripts
rm -f ~/swap-monitor.sh
rm -f ~/swap-concepts.txt
rm -f ~/oom-concepts.txt
```

---

## Additional Resources

- **Swap management**: `man swapon`, `man mkswap`
- **OOM killer**: https://www.kernel.org/doc/gorman/html/understand/understand016.html
- **Memory overcommit**: Documentation/vm/overcommit-accounting.rst

---

**Module Complete!** 

**Next Module**: [Module 07 - Networking Fundamentals](../../07-networking-fundamentals/lab01-interfaces.md)

**Previous Lab**: [Lab 04 - Memory Monitoring](lab04-memory-monitoring.md)
