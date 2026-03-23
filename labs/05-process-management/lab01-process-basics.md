# Lab 1: Process Management Fundamentals

## Objective
Understand processes, how to view them, manage them, and control their execution.

## Prerequisites
- Completion of Module 01
- Basic command line skills

## Estimated Time
50 minutes

---

## Part 1: Understanding Processes

### Exercise 1.1: Viewing Processes

```bash
# View your current shell process ID
echo $$

# View parent process ID
echo $PPID

# View all processes
ps

# View all processes with details
ps aux

# View all processes in tree format
ps auxf

# Or use pstree
pstree
pstree -p  # Show PIDs

# View processes for specific user
ps -u $USER

# View specific process by PID
ps -p $$

# View specific process with full details
ps -p $$ -f
```

**Questions:**
1. What is your shell's PID? _______________________
2. What is your shell's parent PID? _______________________
3. What user do most system processes run as? _______________________

### Exercise 1.2: Process Information from /proc

```bash
# Every process has a directory in /proc
ls /proc/$$ 

# View process status
cat /proc/$$/status | head -20

# View process command line
cat /proc/$$/cmdline
echo ""

# View process environment
cat /proc/$$/environ | tr '\0' '\n' | head -10

# View process limits
cat /proc/$$/limits

# View open file descriptors
ls -l /proc/$$/fd

# View memory maps
cat /proc/$$/maps | head -20
```

---

## Part 2: Process States

### Exercise 2.1: Understanding Process States

```bash
# View process states
ps aux | head -20

# State codes:
# R = Running
# S = Sleeping (interruptible)
# D = Sleeping (uninterruptible, usually I/O)
# T = Stopped
# Z = Zombie

# Count processes by state
echo "Running: $(ps aux | awk '$8 ~ /R/' | wc -l)"
echo "Sleeping: $(ps aux | awk '$8 ~ /S/' | wc -l)"
echo "Stopped: $(ps aux | awk '$8 ~ /T/' | wc -l)"
echo "Zombie: $(ps aux | awk '$8 ~ /Z/' | wc -l)"

# Find zombie processes (if any)
ps aux | awk '$8 ~ /Z/'
```

### Exercise 2.2: Creating Different Process States

```bash
# Create a running process (CPU-intensive)
yes > /dev/null &
BG_PID=$!
echo "Background process PID: $BG_PID"

# Check its state (should be R - Running)
ps -p $BG_PID -o pid,stat,cmd

# Stop the process
kill -STOP $BG_PID

# Check state (should be T - Stopped)
ps -p $BG_PID -o pid,stat,cmd

# Continue the process
kill -CONT $BG_PID

# Check state (back to R)
ps -p $BG_PID -o pid,stat,cmd

# Terminate it
kill $BG_PID

# Verify it's gone
ps -p $BG_PID 2>&1
```

---

## Part 3: Foreground and Background Processes

### Exercise 3.1: Background Jobs

```bash
# Start a long-running process in background
sleep 300 &

# View background jobs
jobs

# Start another
sleep 400 &

# View all jobs
jobs -l  # With PIDs

# Bring job to foreground
fg %1

# Press Ctrl+Z to suspend it

# View jobs (should show as stopped)
jobs

# Resume in background
bg %1

# View jobs
jobs

# Kill specific job
kill %2

# Kill all background jobs
kill $(jobs -p)

# Verify
jobs
```

### Exercise 3.2: Job Control

```bash
# Start a process in foreground
sleep 100

# Press Ctrl+Z to suspend

# Check jobs
jobs

# Resume in background
bg

# Start multiple jobs
for i in {1..3}; do
    sleep $((i * 100)) &
done

# List all jobs with PIDs
jobs -l

# Kill job by job number
kill %1

# Kill job by PID
jobs -l  # Note the PID
# kill <PID>

# Clean up all
kill $(jobs -p)
```

---

## Part 4: Process Priority and Nice Values

### Exercise 4.1: Understanding Nice Values

```bash
# View processes with priority
ps -eo pid,nice,cmd | head -20

# Nice values range from -20 (highest priority) to 19 (lowest)
# Default nice value is 0

# Start process with nice value
nice -n 10 sleep 300 &
NICE_PID=$!

# Check its nice value
ps -p $NICE_PID -o pid,nice,cmd

# Start high priority process (requires sudo)
sudo nice -n -10 sleep 300 &
HIGH_PID=$!

# Compare
ps -p $NICE_PID,$HIGH_PID -o pid,nice,cmd

# Clean up
kill $NICE_PID $HIGH_PID
sudo kill $HIGH_PID 2>/dev/null
```

### Exercise 4.2: Changing Process Priority

```bash
# Start a process
sleep 400 &
PID=$!

# Check current nice value
ps -p $PID -o pid,nice,cmd

# Increase nice value (lower priority)
renice +5 $PID

# Check new value
ps -p $PID -o pid,nice,cmd

# Decrease nice value (requires sudo)
sudo renice -5 $PID

# Check again
ps -p $PID -o pid,nice,cmd

# Clean up
kill $PID
```

---

## Part 5: Signals and Termination

### Exercise 5.1: Common Signals

```bash
# List all signals
kill -l

# Start test processes
sleep 1000 &
PID1=$!
sleep 1000 &
PID2=$!
sleep 1000 &
PID3=$!

echo "Test PIDs: $PID1, $PID2, $PID3"

# Send SIGTERM (default, graceful termination)
kill $PID1
ps -p $PID1 2>&1

# Send SIGKILL (forceful termination, cannot be caught)
kill -9 $PID2
ps -p $PID2 2>&1

# Send SIGHUP (hangup, can reload config)
kill -HUP $PID3
# For sleep, this will terminate it

# Common signals:
# SIGTERM (15) - Graceful termination
# SIGKILL (9) - Force kill
# SIGINT (2) - Interrupt (Ctrl+C)
# SIGHUP (1) - Hangup
# SIGSTOP (19) - Stop process
# SIGCONT (18) - Continue process
```

### Exercise 5.2: Signal Handling

```bash
# Create a script that catches signals
cat > signal_test.sh << 'EOF'
#!/bin/bash

cleanup() {
    echo "Caught signal, cleaning up..."
    exit 0
}

# Trap SIGTERM and SIGINT
trap cleanup SIGTERM SIGINT

echo "PID: $$"
echo "Press Ctrl+C or send SIGTERM to stop"

while true; do
    echo "Running... $(date)"
    sleep 2
done
EOF

chmod +x signal_test.sh

# Run in background
./signal_test.sh &
SCRIPT_PID=$!

# Give it a moment
sleep 3

# Send SIGTERM
kill $SCRIPT_PID

# Verify cleanup message appeared
wait $SCRIPT_PID 2>/dev/null
```

---

## Part 6: Monitoring Processes

### Exercise 6.1: Using top

```bash
# Launch top
# top

# Useful top commands:
# P - Sort by CPU
# M - Sort by memory
# k - Kill process
# r - Renice process
# q - Quit

# Batch mode (single snapshot)
top -b -n 1 | head -20

# Monitor specific user
top -b -n 1 -u $USER | head -20

# Monitor specific PID
top -b -n 1 -p $$
```

### Exercise 6.2: Using htop (if available)

```bash
# Install htop if not available
sudo apt install -y htop 2>/dev/null

# Run htop (if installed)
# htop

# htop features:
# F3 - Search
# F4 - Filter
# F5 - Tree view
# F6 - Sort by column
# F9 - Kill process
# F10 - Quit
```

### Exercise 6.3: Real-time Process Monitoring

```bash
# Watch process list
watch -n 1 'ps aux | head -20'

# Monitor specific process
PID=$$
watch -n 1 "ps -p $PID -o pid,vsz,rss,%mem,%cpu,cmd"

# Monitor system load
watch -n 1 uptime

# Press Ctrl+C to stop
```

---

## Part 7: Process Resource Usage

### Exercise 7.1: Memory Usage

```bash
# View memory usage by process
ps aux --sort=-%mem | head -10

# View detailed memory for specific process
ps -p $$ -o pid,vsz,rss,%mem,cmd

# Using pmap (memory map)
pmap $$

# Summary view
pmap -x $$ | tail -1

# View all processes memory summary
ps aux | awk '{sum+=$6} END {print "Total RSS: " sum/1024 " MB"}'
```

### Exercise 7.2: CPU Usage

```bash
# View CPU usage
ps aux --sort=-%cpu | head -10

# Create CPU-intensive process
cat > cpu_hog.sh << 'EOF'
#!/bin/bash
while true; do
    echo "Computing..." > /dev/null
done
EOF

chmod +x cpu_hog.sh

# Run CPU hog
./cpu_hog.sh &
HOG_PID=$!

# Monitor its CPU usage
for i in {1..5}; do
    ps -p $HOG_PID -o pid,%cpu,cmd
    sleep 1
done

# Kill it
kill $HOG_PID

# View CPU time used by process
ps -p $$ -o pid,user,time,cmd
```

---

## Part 8: Process Management with systemctl

### Exercise 8.1: Viewing System Processes

```bash
# List running services
systemctl list-units --type=service --state=running

# View status of specific service
systemctl status ssh

# View process tree of service
systemctl status ssh --no-pager

# Show all services
systemctl list-units --type=service --all

# Show failed services
systemctl --failed
```

---

## Challenge Exercises

### Challenge 1: Process Monitor Script

Create a script that monitors CPU and memory usage of a specific process.

<details>
<summary>Solution</summary>

```bash
cat > process_monitor.sh << 'EOF'
#!/bin/bash

if [ $# -ne 1 ]; then
    echo "Usage: $0 <PID>"
    exit 1
fi

PID=$1

if ! ps -p $PID > /dev/null 2>&1; then
    echo "Process $PID not found"
    exit 1
fi

echo "Monitoring PID $PID (Ctrl+C to stop)"
echo "TIME      CPU%  MEM%  VSZ      RSS"

while true; do
    ps -p $PID -o %cpu,%mem,vsz,rss --no-headers | \
        awk -v time="$(date +%H:%M:%S)" \
        '{printf "%s  %5s %5s %8s %8s\n", time, $1, $2, $3, $4}'
    sleep 2
done
EOF

chmod +x process_monitor.sh
```
</details>

### Challenge 2: Process Tree Visualizer

Write a one-liner to show parent-child relationship of processes.

<details>
<summary>Solution</summary>

```bash
# Show process tree for current shell
pstree -p $$

# Show full process tree
ps -ejH

# Or construct from scratch
ps -eo pid,ppid,cmd --sort=ppid | awk '
    NR>1 {
        indent="";
        for(i=0;i<depth[$2];i++) indent=indent"  ";
        print indent $1, $3;
        depth[$1]=depth[$2]+1;
    }
' | head -50
```
</details>

### Challenge 3: Top Memory Consumers

Find top 10 processes by memory usage and total memory consumed.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

{
    echo "=== Top 10 Memory Consumers ==="
    echo "USER       PID    %MEM   RSS(KB)  COMMAND"
    ps aux --sort=-%mem | awk 'NR<=11 {printf "%-10s %-6s %5s %8s  %s\n", $1, $2, $4, $6, $11}'
    echo ""
    echo "Total Memory Usage:"
    free -h
} | tee memory_report.txt
```
</details>

---

## Verification Checklist

- [ ] Viewed processes with ps and /proc
- [ ] Understood process states (R, S, D, T, Z)
- [ ] Managed foreground and background jobs
- [ ] Used nice and renice for priority
- [ ] Sent signals to processes
- [ ] Monitored processes with top/htop
- [ ] Analyzed memory and CPU usage
- [ ] Used systemctl to view services
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# Viewing processes
ps                         # Current terminal processes
ps aux                     # All processes
ps -u USER                 # User's processes
pstree                     # Process tree
top                        # Interactive monitor

# Background jobs
command &                  # Run in background
jobs                       # List jobs
fg %N                      # Foreground job N
bg %N                      # Background job N

# Process control
kill PID                   # Send SIGTERM
kill -9 PID               # Send SIGKILL
killall NAME              # Kill by name
pkill NAME                # Kill by pattern

# Priority
nice -n N command         # Start with nice value
renice N PID              # Change priority

# Monitoring
top                       # Interactive monitor
ps aux --sort=-%cpu       # Sort by CPU
ps aux --sort=-%mem       # Sort by memory
```

---

## Cleanup

```bash
# Kill any remaining background jobs
kill $(jobs -p) 2>/dev/null

# Remove scripts
rm -f signal_test.sh cpu_hog.sh process_monitor.sh memory_report.txt

echo "Process management lab cleanup complete"
```

---

## Next Steps

Proceed to **Lab 2: Advanced Process Control and Debugging** to learn about strace, lsof, and process debugging.

---

**Congratulations! You've completed Lab 1: Process Management Fundamentals!** ⚙️
