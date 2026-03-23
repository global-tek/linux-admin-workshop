# Lab 05: Process Priorities

**Estimated Time**: 50 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Lab 01 (Process Basics), Lab 03 (Signals)

---

## Objective

Master Linux process scheduling priorities through the nice value system and CPU scheduling classes. Learn to manage system resources by controlling which processes get more CPU time, understand scheduler behavior, and optimize system performance.

**By the end of this lab, you will be able to:**
- Understand Linux process priorities and nice values
- Start processes with specific priorities using `nice`
- Change priorities of running processes using `renice`
- Interpret priority values in process listings
- Understand scheduler classes (real-time vs normal)
- Manage CPU-intensive workloads
- Optimize system responsiveness
- Understand the impact of priority on scheduling

---

## Part 1: Understanding Process Priorities

### Step 1.1: Priority Basics

```bash
cat << 'EOF' > ~/priority-concepts.txt
Linux Process Priority System:

Nice Value Range: -20 to +19
  -20  = Highest priority (most "nice" to the user)
  0    = Default priority
  +19  = Lowest priority (most "nice" to other processes)

Priority (PR) in ps/top: 0-39 (or higher)
  PR = 20 + NICE
  Example: NICE=-10 → PR=10
           NICE=0   → PR=20
           NICE=19  → PR=39

Key Concepts:
- Lower nice value = Higher priority = More CPU time
- Higher nice value = Lower priority = Less CPU time
- Only root can set negative nice values (higher priority)
- Regular users can only increase nice (lower priority)
- Regular users cannot "renice" to lower values

Scheduling:
- Processes with lower nice values run first/more often
- This is a "soft" priority (not hard real-time)
- Other factors affect scheduling (I/O wait, sleep time, etc.)
EOF

cat ~/priority-concepts.txt
```

### Step 1.2: View Current Priorities

```bash
# View processes with priority information
ps -eo pid,ni,pri,comm | head -20

# Columns:
# PID = Process ID
# NI  = Nice value (-20 to 19)
# PRI = Priority (kernel's internal priority, typically 0-139)
# COMM = Command

# View your current shell's nice value
ps -o pid,ni,comm -p $$

# View all processes sorted by nice value
ps -eo pid,ni,comm --sort=-ni | head -20
```

**Question**: What is the default nice value for a standard process?

### Step 1.3: Understanding Priority Display

```bash
# In top, press 'f' to select fields, look for:
# - NI (nice value)
# - PR (priority)

# Quick view with top
top -bn1 | head -20

# In htop (if installed)
# htop  # Press F2 > Columns to add NI column
```

---

## Part 2: Starting Processes with Priority

### Step 2.1: Default Priority

```bash
# Start process with default priority (nice = 0)
sleep 100 &
DEFAULT_PID=$!

# Check its nice value
ps -o pid,ni,comm -p $DEFAULT_PID

# Clean up
kill $DEFAULT_PID
```

### Step 2.2: Lower Priority (Higher Nice)

```bash
# Start with nice value of 10 (lower priority)
nice -n 10 sleep 100 &
NICE10_PID=$!

# Verify
ps -o pid,ni,comm -p $NICE10_PID
# Should show NI=10

# Clean up
kill $NICE10_PID
```

**Regular users can only increase nice values (0 to 19).**

### Step 2.3: Lowest Priority

```bash
# Start with lowest priority (nice = 19)
nice -n 19 sleep 100 &
LOWEST_PID=$!

# Verify
ps -o pid,ni,comm -p $LOWEST_PID

# Compare CPU priority (PR column)
ps -o pid,ni,pri,comm -p $LOWEST_PID

# Clean up
kill $LOWEST_PID
```

### Step 2.4: Higher Priority (Requires Root)

```bash
# Regular users cannot set negative nice values
nice -n -10 sleep 100 &
# This will fail or use nice=0

# With sudo (higher priority)
sudo nice -n -10 sleep 100 &
HIGH_PID=$!

# Verify (requires sudo to see full info)
sudo ps -o pid,ni,pri,comm -p $HIGH_PID

# Clean up
sudo kill $HIGH_PID
```

**Only root can decrease nice values (make processes higher priority).**

---

## Part 3: Changing Priority of Running Processes

### Step 3.1: Using renice

```bash
# Start a process with default priority
sleep 200 &
TEST_PID=$!

echo "Initial priority:"
ps -o pid,ni,pri,comm -p $TEST_PID

# Lower priority (increase nice value)
renice -n 10 -p $TEST_PID

echo "After renice to 10:"
ps -o pid,ni,pri,comm -p $TEST_PID

# Make even lower priority
renice -n 15 -p $TEST_PID

echo "After renice to 15:"
ps -o pid,ni,pri,comm -p $TEST_PID

# Regular users cannot decrease nice value from current
# This will fail:
renice -n 5 -p $TEST_PID || echo "Cannot reduce nice value (permission denied)"

# Clean up
kill $TEST_PID
```

### Step 3.2: Renice by User

```bash
# Lower priority of all processes owned by current user
# (Be careful with this!)

# View current processes
ps -u $USER -o pid,ni,comm | head -10

# Renice all your processes to nice=5
# renice -n 5 -u $USER

# Note: Don't actually run this in production!
# It would affect your shell and all commands
```

### Step 3.3: Renice by Process Group

```bash
# Start a process group (pipeline)
sleep 300 | sleep 300 | sleep 300 &

# Find the process group ID
PGID=$(ps j | grep "sleep 300" | grep -v grep | head -1 | awk '{print $3}')
echo "Process Group ID: $PGID"

# Renice entire process group
if [ -n "$PGID" ]; then
    renice -n 10 -g $PGID
    
    # Verify
    ps j | grep sleep | grep -v grep
fi

# Clean up
killall sleep 2>/dev/null
```

---

## Part 4: Real CPU Impact Testing

### Step 4.1: Create CPU-Intensive Script

```bash
cat > ~/cpu-burner.sh << 'EOF'
#!/bin/bash

ID=${1:-"default"}
echo "CPU Burner $ID started (PID: $$)"

# Infinite busy loop
while true; do
    : # No-op, but CPU intensive
done
EOF

chmod +x ~/cpu-burner.sh
```

### Step 4.2: Compare Different Priorities

**Terminal 1:**
```bash
# Start high-priority burner (requires sudo)
sudo nice -n -10 ~/cpu-burner.sh "HIGH" &
HIGH_PID=$!

# Start normal priority burner
nice -n 0 ~/cpu-burner.sh "NORMAL" &
NORMAL_PID=$!

# Start low priority burner
nice -n 19 ~/cpu-burner.sh "LOW" &
LOW_PID=$!

echo "High priority PID: $HIGH_PID"
echo "Normal priority PID: $NORMAL_PID"
echo "Low priority PID: $LOW_PID"

# Monitor CPU usage
top -p $HIGH_PID,$NORMAL_PID,$LOW_PID

# Watch for 30 seconds, then stop with Ctrl+C
# Observe which gets more CPU time

# Clean up
sudo kill $HIGH_PID
kill $NORMAL_PID $LOW_PID
```

**What to observe:**
- High priority (-10) should get the most CPU%
- Low priority (19) should get the least CPU%
- Distribution depends on CPU cores and other load

### Step 4.3: Analyze CPU Distribution

```bash
cat > ~/priority-test.sh << 'EOF'
#!/bin/bash

echo "Starting priority test..."

# CPU burner function
burner() {
    while true; do :; done
}

# Start burners with different priorities
nice -n 19 bash -c 'while true; do :; done' &
PID_LOW=$!

nice -n 0 bash -c 'while true; do :; done' &
PID_MED=$!

sudo nice -n -10 bash -c 'while true; do :; done' &
PID_HIGH=$!

echo "Low priority (19): $PID_LOW"
echo "Medium priority (0): $PID_MED"
echo "High priority (-10): $PID_HIGH"

sleep 10

# Collect CPU usage
echo "CPU usage after 10 seconds:"
ps -o pid,ni,%cpu,comm -p $PID_LOW,$PID_MED,$PID_HIGH

# Clean up
sudo kill $PID_HIGH
kill $PID_LOW $PID_MED

echo "Test complete"
EOF

chmod +x ~/priority-test.sh
# sudo ~/priority-test.sh  # Uncomment to run (will use CPU heavily!)
```

---

## Part 5: Practical Priority Management

### Step 5.1: Background Tasks

```bash
# Long-running backup or compilation
# Run with low priority to not affect interactive use

# Example: Compress large directory (simulated)
nice -n 19 tar -czf /tmp/backup.tar.gz ~/Documents &
BACKUP_PID=$!

echo "Backup running with low priority: $BACKUP_PID"

# Check priority
ps -o pid,ni,%cpu,comm -p $BACKUP_PID

# Can continue working with normal priority
# The backup won't slow down interactive tasks much

# Clean up (don't wait for it to finish)
kill $BACKUP_PID 2>/dev/null
rm -f /tmp/backup.tar.gz
```

### Step 5.2: Critical Foreground Tasks

```bash
# Important calculation or compile
# Run with higher priority (if root)

# Example: Video encoding (simulated with sleep)
if [ "$EUID" -eq 0 ]; then
    nice -n -5 sleep 60 &
    ENCODE_PID=$!
    echo "Critical task running with high priority: $ENCODE_PID"
    ps -o pid,ni,comm -p $ENCODE_PID
    kill $ENCODE_PID
else
    echo "Run with sudo to test high-priority tasks"
fi
```

### Step 5.3: Multi-Tier Job Scheduling

```bash
cat > ~/tiered-jobs.sh << 'EOF'
#!/bin/bash

echo "Starting tiered job system..."

# High priority: User-facing tasks
nice -n -5 echo "HIGH: Processing user request" &
sleep 0.1

# Normal priority: Regular tasks
nice -n 0 echo "NORMAL: Regular maintenance" &
sleep 0.1

# Low priority: Background cleanup
nice -n 15 echo "LOW: Background cleanup" &
sleep 0.1

# Very low priority: Archival
nice -n 19 echo "VERY LOW: Archive old logs" &

wait
echo "All tiers completed"
EOF

chmod +x ~/tiered-jobs.sh
sudo ~/tiered-jobs.sh  # Requires sudo for negative nice values
```

---

## Part 6: Monitoring and Tuning

### Step 6.1: Find High-Priority Processes

```bash
# List processes with negative nice values (high priority)
ps -eo pid,ni,comm --sort=ni | head -20

# Find all processes with nice < 0
ps -eo pid,ni,comm | awk '$2 < 0 {print}'
```

### Step 6.2: Find Low-Priority Processes

```bash
# List processes with high nice values (low priority)
ps -eo pid,ni,comm --sort=-ni | head -20

# Find all processes with nice > 10
ps -eo pid,ni,comm | awk '$2 > 10 {print}'
```

### Step 6.3: System Load Analysis

```bash
# View load average
uptime

# Load average explained:
cat << 'EOF'
Load Average shows:
  1-minute, 5-minute, 15-minute averages

Example: load average: 2.0, 1.5, 1.0

On 1-core system:
  1.0 = 100% utilized
  2.0 = 200% (one process waiting)
  0.5 = 50% idle

On 4-core system:
  4.0 = 100% utilized
  2.0 = 50% utilized
  8.0 = 200% (some waiting)

Rule of thumb:
  Load < cores = OK
  Load > cores = Overloaded
EOF

# View per-CPU usage
mpstat 1 5 || echo "Install sysstat package for mpstat"

# Alternative: view in top
top -bn1 | grep "Cpu(s)"
```

---

## Part 7: Advanced Priority Topics

### Step 7.1: I/O Priority

Linux also has I/O priority (separate from CPU nice):

```bash
# Install ionice
which ionice || echo "ionice is part of util-linux package"

# I/O priority classes:
cat << 'EOF'
I/O Priority Classes:
  0 - None (default)
  1 - Real-time (highest, requires root)
  2 - Best-effort (default)
  3 - Idle (only when system is idle)

Best-effort priority levels: 0-7
  0 = highest
  7 = lowest
EOF

# Start process with low I/O priority
ionice -c 3 -n 7 dd if=/dev/zero of=/tmp/test bs=1M count=100 &
IO_PID=$!

# Check I/O priority
ionice -p $IO_PID

# Clean up
kill $IO_PID 2>/dev/null
rm -f /tmp/test
```

### Step 7.2: CPU Affinity (Bonus)

```bash
# Pin process to specific CPU cores
which taskset || echo "taskset is part of util-linux package"

# Run on CPU 0 only
taskset -c 0 ~/cpu-burner.sh "CPU0" &
TASK0=$!

# Run on CPU 1 only (if multi-core)
taskset -c 1 ~/cpu-burner.sh "CPU1" &
TASK1=$!

# View affinity
taskset -p $TASK0
taskset -p $TASK1

# Clean up
kill $TASK0 $TASK1 2>/dev/null
```

### Step 7.3: Cgroups (Brief Introduction)

```bash
# Modern systems use cgroups for resource control
# cgroups provide more sophisticated control than nice values

# View cgroup controllers
cat /proc/cgroups

# See your shell's cgroup
cat /proc/$$/cgroup

# Note: Full cgroup management is beyond this lab
# See Module 05 Advanced topics for details
```

---

## Challenge Exercises

### Challenge 1: Priority-Based Task Scheduler

Create a script that runs tasks at different priority levels based on importance.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# task-scheduler.sh - Run tasks with priority

run_task() {
    local priority=$1
    local description=$2
    shift 2
    local command="$@"
    
    echo "[$priority] $description"
    nice -n $priority $command &
    echo "  Started PID $! with nice value $priority"
}

# High priority (requires sudo for negative values)
# run_task -10 "Critical database backup" sleep 30

# Normal priority
run_task 0 "Regular website rebuild" sleep 20

# Low priority
run_task 10 "Log compression" sleep 15

# Very low priority
run_task 19 "Old file cleanup" sleep 10

echo "All tasks started. Waiting for completion..."
wait

echo "All tasks completed!"
```

</details>

### Challenge 2: CPU Load Balancer

Create a script that automatically adjusts process priorities based on system load.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# load-balancer.sh - Adjust priorities based on load

get_load() {
    uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//'
}

NUM_CORES=$(nproc)
THRESHOLD=$(echo "$NUM_CORES * 0.8" | bc)

while true; do
    LOAD=$(get_load)
    
    echo "Current load: $LOAD (threshold: $THRESHOLD)"
    
    # When system is busy, reduce priority of background tasks
    if (( $(echo "$LOAD > $THRESHOLD" | bc -l) )); then
        echo "System busy - lowering background task priorities"
        
        # Find and renice low-priority tasks
        pgrep -u $USER backup | xargs -r renice 19 -p
        pgrep -u $USER archive | xargs -r renice 19 -p
    else
        echo "System idle - normal priorities"
    fi
    
    sleep 30
done
```

</details>

### Challenge 3: Priority Monitor

Create a monitoring script that alerts when high-priority processes are detected.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# priority-monitor.sh - Alert on high-priority processes

LOG="/tmp/priority-monitor.log"

echo "Monitoring high-priority processes..."
echo "Start time: $(date)" > "$LOG"

while true; do
    # Find processes with nice < 0 (high priority)
    HIGH_PRIO=$(ps -eo pid,ni,user,comm | awk '$2 < 0 {print}')
    
    if [ -n "$HIGH_PRIO" ]; then
        echo "=== $(date) ===" >> "$LOG"
        echo "High-priority processes detected:" >> "$LOG"
        echo "$HIGH_PRIO" >> "$LOG"
        echo "" >> "$LOG"
        
        # Could send alert here
        # mail -s "High Priority Alert" admin@example.com < "$LOG"
    fi
    
    sleep 60
done
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Understand nice values range (-20 to +19)
- [ ] View process nice values using `ps -o ni`
- [ ] Start a process with low priority using `nice -n 10 command`
- [ ] Change a running process priority using `renice`
- [ ] Explain why only root can set negative nice values
- [ ] Understand the relationship between nice and priority (PR)
- [ ] Compare CPU usage between high and low priority processes
- [ ] Use `top` or `htop` to monitor process priorities
- [ ] Explain when to use low priority for background tasks
- [ ] Understand that regular users can only increase nice values

---

## Quick Reference

### Nice and Renice Commands

```bash
# Starting with priority
nice command                  # Use default nice (10)
nice -n N command            # Set nice value N
nice --adjustment=N command  # Alternative syntax

# Examples
nice -n 19 make              # Lowest priority
nice -n 0 ./script.sh        # Normal priority
sudo nice -n -10 command     # High priority (root only)

# Changing priority
renice -n N -p PID           # Change process priority
renice -n N -g PGID          # Change process group
renice -n N -u USER          # Change all user's processes

# Examples
renice -n 10 -p 1234         # Set PID 1234 to nice=10
renice -n 5 -u bob           # Set bob's processes to nice=5

# Viewing priorities
ps -eo pid,ni,pri,comm       # Show nice and priority
ps -eo pid,ni,comm --sort=ni # Sort by nice value
top                           # Interactive (press 'r' to renice)
htop                          # Interactive with better UI
```

### Priority Ranges

```
Nice Value:  -20 ←  highest priority  |  0 = default  |  +19 → lowest priority
           
Priority:    Lower nice = Higher priority = More CPU time
            Higher nice = Lower priority = Less CPU time

Permissions:
- Regular users: Can only set nice 0-19 (lower priority)
- Root: Can set nice -20 to 19 (any priority)
- Increasing nice: Any user
- Decreasing nice: Root only
```

---

## Clean Up

```bash
# Kill any test processes
killall -9 cpu-burner.sh sleep 2>/dev/null

# Remove test scripts
rm -f ~/cpu-burner.sh
rm -f ~/priority-test.sh
rm -f ~/tiered-jobs.sh
rm -f ~/priority-concepts.txt

# Remove logs
rm -f /tmp/priority-monitor.log
```

---

## Additional Resources

- **nice man page**: `man nice`
- **renice man page**: `man renice`
- **Process scheduling**: `man 7 sched`
- **Linux scheduler**: https://www.kernel.org/doc/Documentation/scheduler/
- **I/O priorities**: `man ionice`

---

## Key Takeaways

1. **Nice values** range from -20 (highest priority) to +19 (lowest)
2. **Lower nice** values mean **higher** priority (confusing but remember: "being nice" means giving others priority)
3. **Regular users** can only lower priority (increase nice value)
4. **Root** can set any priority level
5. **Use low priority** for background tasks to maintain system responsiveness
6. **Priority affects CPU**, not I/O (use ionice for I/O priority)
7. **Modern systems** use CFS (Completely Fair Scheduler) which considers nice values

---

**Next Module**: [Module 06 - Memory Architecture](../../06-memory-architecture/lab01-virtual-memory.md)

**Previous Lab**: [Lab 04 - Job Control](lab04-job-control.md)
