# Module 05: Process Management

## Overview

Understanding process management is crucial for effective Linux administration. This module covers process lifecycle, monitoring, control signals, job control, scheduling priorities, and systemd service management.

**Time to Complete**: 5-7 hours  
**Difficulty**: Intermediate  
**Prerequisites**: Module 01 (Linux Basics), Module 02 (Filesystem), Module 06 (Memory Architecture - recommended)

---

## Learning Objectives

By the end of this module, you will be able to:

- Understand process states and lifecycle
- Monitor processes with ps, top, htop, and /proc
- Send signals to control processes
- Manage background and foreground jobs
- Set process priorities with nice and renice
- Understand parent-child process relationships
- Work with systemd to manage services
- Diagnose and fix runaway processes
- Monitor system resource usage
- Create and manage daemon processes

---

## Table of Contents

1. [Understanding Processes](#1-understanding-processes)
2. [Process Attributes and Information](#2-process-attributes-and-information)
3. [Viewing Processes](#3-viewing-processes)
4. [Process Control - Signals](#4-process-control---signals)
5. [Job Control](#5-job-control)
6. [Process Priorities](#6-process-priorities)
7. [The /proc Filesystem](#7-the-proc-filesystem)
8. [Systemd Service Management](#8-systemd-service-management)
9. [Resource Management](#9-resource-management)
10. [Best Practices](#10-best-practices)

---

## 1. Understanding Processes

### What is a Process?

A **process** is a running instance of a program. Each process has:
- Unique Process ID (PID)
- Memory space (code, data, stack, heap)
- File descriptors (open files, sockets)
- Security context (user, group, capabilities)
- State (running, sleeping, stopped, zombie)

### Process vs Program

- **Program**: Executable file on disk (`/usr/bin/vim`)
- **Process**: Program loaded into memory and executing
- One program can have multiple processes running

```bash
# One program, multiple processes
firefox &  # PID 1234
firefox &  # PID 1235 (separate process)
```

### Process Creation

Linux processes are created through **forking**:

```
Parent Process (PID 100)
    |
    | fork() creates copy
    |
    v
Child Process (PID 101)
    |
    | exec() replaces with new program
    |
    v
New Program Running
```

**Example flow:**
1. Shell (bash) wants to run 'ls'
2. bash calls `fork()` → creates child process (copy of bash)
3. Child calls `exec(ls)` → replaces itself with 'ls' program
4. ls runs and exits
5. bash continues

### Init Process (PID 1)

- First process started by kernel
- Parent of all orphaned processes
- On modern systems: **systemd** (PID 1)
- Never terminates (runs until shutdown)

```bash
ps -p 1
# Output shows systemd or init
```

### Process States

| State | Code | Description |
|-------|------|-------------|
| **Running** | R | Executing on CPU or ready to run |
| **Sleeping** | S | Waiting for event (interruptible) |
| **Uninterruptible Sleep** | D | Waiting for I/O (cannot be interrupted) |
| **Stopped** | T | Suspended (Ctrl+Z or SIGSTOP) |
| **Zombie** | Z | Terminated but parent hasn't called wait() |
| **Dead** | X | Process being cleaned up |

**View process states:**
```bash
ps aux | head
# STAT column shows state
```

### Zombie Processes

**What**: Process that has finished but parent hasn't read exit status.

```bash
# Find zombies
ps aux | grep 'Z'

# Count zombies
ps aux | awk '$8 ~ /Z/ { count++ } END { print count }'
```

**Fix**: Usually requires killing or restarting parent process.

---

## 2. Process Attributes and Information

### Process ID (PID)

```bash
# Get PID of current shell
echo $$

# Get PID of last background process
echo $!

# Get PID of process by name
pidof firefox
pgrep firefox
```

### Parent Process ID (PPID)

Every process (except PID 1) has a parent:

```bash
# View parent
ps -o pid,ppid,cmd

# View process tree
pstree

# Show PIDs in tree
pstree -p

# Specific user's process tree
pstree username
```

### User and Group

Processes run with specific UID/GID:

```bash
# View process ownership
ps -eo user,pid,cmd

# View with numeric UID/GID
ps -eo uid,gid,pid,cmd

# Filter by user
ps -u username
```

### Working Directory

Each process has a current working directory:

```bash
# View process working directory
pwdx PID

# Or using /proc
ls -l /proc/PID/cwd
```

### Open Files

Processes maintain file descriptors:

```bash
# List open files for process
lsof -p PID

# Count open files
lsof -p PID | wc -l

# Files opened by specific program
lsof -c firefox
```

---

## 3. Viewing Processes

### `ps` - Process Status

**Basic usage:**
```bash
# Processes in current terminal
ps

# All processes (BSD style)
ps aux

# All processes (Unix style)
ps -ef

# Custom format
ps -eo pid,ppid,user,%cpu,%mem,cmd

# Process tree
ps auxf    # BSD style with tree
ps -ejH    # Unix style with tree
```

**Common ps options:**
```bash
# By user
ps -u username

# By PID
ps -p 1234

# By process name
ps -C firefox

# Sort by CPU usage
ps aux --sort=-%cpu | head

# Sort by memory
ps aux --sort=-%mem | head
```

**Understanding ps output:**
```
USER  PID %CPU %MEM    VSZ   RSS TTY  STAT START   TIME COMMAND
alice 1234 5.0  2.5 123456 78910 pts/1  S+  10:00  0:05 firefox
```

- **VSZ**: Virtual memory size (KB)
- **RSS**: Resident Set Size - physical RAM used (KB)
- **TTY**: Terminal (pts/1 = pseudo-terminal)
- **STAT**: Process state
- **TIME**: Cumulative CPU time

### `top` - Real-time Process Monitor

Interactive process viewer:

```bash
top
```

**Key commands in top:**
- `h` - Help
- `<Space>` - Refresh immediately
- `k` - Kill process (enter PID)
- `r` - Renice process
- `M` - Sort by memory
- `P` - Sort by CPU
- `c` - Show full command
- `u` - Filter by user
- `1` - Show individual CPUs
- `q` - Quit

**top command line options:**
```bash
# Update every 2 seconds
top -d 2

# Show specific user
top -u username

# Batch mode (for logging)
top -b -n 1 > top-snapshot.txt
```

**Understanding top header:**
```
top - 10:30:45 up 5 days,  3:45,  2 users,  load average: 0.50, 0.35, 0.20
Tasks: 245 total,   2 running, 243 sleeping,   0 stopped,   0 zombie
%Cpu(s):  5.0 us,  2.0 sy,  0.0 ni, 92.5 id,  0.5 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   7895.5 total,   1234.5 free,   3456.7 used,   3204.3 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   3890.2 avail Mem
```

- **load average**: 1, 5, and 15 minute load averages
- **us**: User space CPU time
- **sy**: System (kernel) CPU time
- **id**: Idle CPU time
- **wa**: I/O wait time
- **buff/cache**: Memory used for buffers and cache

### `htop` - Enhanced Interactive Viewer

Improved version of top with better interface:

```bash
# Install htop
sudo apt install htop

# Run
htop
```

**Features:**
- Colorful visualization
- Mouse support
- Easier process selection
- Built-in search (F3)
- Tree view (F5)
- Process filtering (F4)

**Key bindings:**
- `F1` - Help
- `F2` - Setup
- `F3` - Search
- `F4` - Filter
- `F5` - Tree view
- `F6` - Sort by
- `F9` - Kill process
- `F10` - Quit

### `pgrep` and `pkill`

Find processes by name:

```bash
# Find process IDs
pgrep firefox

# With full command
pgrep -f "python script.py"

# With process details
pgrep -a firefox

# Count processes
pgrep -c apache2

# Newest instance
pgrep -n firefox

# Oldest instance
pgrep -o firefox
```

---

## 4. Process Control - Signals

Signals are software interrupts sent to processes to trigger specific actions.

### Common Signals

|Signal | Number | Action | Description |
|-------|--------|--------|-------------|
| SIGHUP | 1 | Terminate | Hangup (terminal closed) |
| SIGINT | 2 | Terminate | Interrupt (Ctrl+C) |
| SIGQUIT | 3 | Core dump | Quit (Ctrl+\\) |
| SIGKILL | 9 | Terminate | Force kill (cannot be caught) |
| SIGTERM | 15 | Terminate | Graceful termination (default) |
| SIGSTOP | 19 | Stop | Pause process (cannot be caught) |
| SIGCONT | 18 | Continue | Resume paused process |
| SIGUSR1 | 10 | User-defined | Custom signal 1 |
| SIGUSR2 | 12 | User-defined | Custom signal 2 |

### Sending Signals with `kill`

```bash
# Send SIGTERM (graceful shutdown) - default
kill PID

# Send specific signal
kill -SIGKILL PID
kill -9 PID          # Same as above

# Send SIGHUP (reload configuration)
kill -HUP PID
kill -1 PID

# List all signals
kill -l

# Send to multiple processes
kill PID1 PID2 PID3

# Send to process group
kill -TERM -PID    # Negative PID = process group
```

### Using `killall`

Kill processes by name:

```bash
# Kill all instances
killall firefox

# Send specific signal
killall -9 firefox
killall -HUP nginx

# Interactive confirmation
killall -i firefox

# Wait for processes to die
killall -w firefox
```

### Using `pkill`

Kill with more flexibility:

```bash
# Kill by name
pkill firefox

# Kill by partial name
pkill -f "python.*script"

# Kill by user
pkill -u username

# Kill by terminal
pkill -t pts/1

# Signal with pkill
pkill -SIGUSR1 nginx
```

### Graceful vs Forceful Termination

**Graceful (SIGTERM - 15):**
```bash
kill PID
# Process can:
# - Save state
# - Close files properly
# - Clean up resources
# - May ignore signal
```

**Forceful (SIGKILL - 9):**
```bash
kill -9 PID
# Process:
# - Immediately terminated
# - Cannot be caught or ignored
# - No cleanup possible
# - Use as last resort!
```

**Best practice:**
```bash
# Try graceful first
kill PID
sleep 5

# Check if still running
if ps -p $PID > /dev/null; then
    # Force kill if still alive
    kill -9 PID
fi
```

---

## 5. Job Control

Job control allows managing multiple processes from a single shell.

### Foreground vs Background

**Foreground**: Process accepting terminal input, blocking shell
**Background**:Process running independently of shell

### Running in Background

```bash
# Start in background (& suffix)
command &

# Example
sleep 100 &
# [1] 12345
#  ↑    ↑
#  Job  PID
```

### Suspending and Resuming

```bash
# Start long-running command
sleep 100

# Suspend (Ctrl+Z)
# [1]+  Stopped                 sleep 100

# Resume in foreground
fg

# Resume in background
bg

# Resume specific job
fg %1
bg %2
```

### Listing Jobs

```bash
# List jobs in current shell
jobs

# With PIDs
jobs -l

# Running jobs only
jobs -r

# Stopped jobs only
jobs -s
```

### Job Control by Job Number

```bash
# Refer to jobs:
%1        # Job 1
%%        # Current job
%+        # Current job
%-        # Previous job
%string   # Job whose command starts with 'string'
%?string  # Job whose command contains 'string'

# Examples:
fg %1           # Bring job 1 to foreground
kill %2         # Kill job 2
bg %3           # Resume job 3 in background
```

### Detaching from Terminal

**Using `nohup`** (no hangup):
```bash
# Process continues after logout
nohup command &

# Output goes to nohup.out
nohup ./long-script.sh &
cat nohup.out
```

**Using `disown`**:
```bash
# Start normally
./long-script.sh &

# Disown from shell
disown

# Process survives shell exit
```

**Using `screen` or `tmux`**:
```bash
# Install screen
sudo apt install screen

# Start screen session
screen -S mysession

# Run commands
./long-running-task

# Detach: Ctrl+A, then D

# List sessions
screen -ls

# Reattach
screen -r mysession
```

---

## 6. Process Priorities

Linux uses priorities to determine CPU time allocation.

### Understanding Nice Values

- Range: **-20 (highest priority) to +19 (lowest priority)**
- Default: **0**
- Only root can set negative values (higher priority)
- Regular users can only decrease priority (increase nice value)

### Viewing Priorities

```bash
# View nice values
ps -eo pid,ni,cmd

# View in top (NI column)
top

# View in htop (NI column)
htop
```

### Starting with Priority (`nice`)

```bash
# Start with low priority
nice command

# Specific nice value (+10)
nice -n 10 command

# High priority (requires root)
sudo nice -n -10 command

# Example: low-priority backup
nice -n 19 tar czf backup.tar.gz /data/
```

### Changing Priority (`renice`)

```bash
# Change priority of running process
renice -n 10 -p PID

# Change by user
sudo renice -n 5 -u username

# Change by process group
renice -n 5 -g PGID

# Example: reduce priority of all user processes
sudo renice -n 10 -u alice
```

### CPU Affinity

Bind process to specific CPU cores:

```bash
# View CPU affinity
taskset -p PID

# Set affinity to cores 0 and 1
taskset -cp 0,1 PID

# Start with specific affinity
taskset -c 0,1 command
```

---

## 7. The /proc Filesystem

The `/proc` filesystem provides process information and kernel parameters.

### Per-Process Information

Each process has a directory: `/proc/PID/`

```bash
# View process command line
cat /proc/PID/cmdline

# View environment variables
cat /proc/PID/environ | tr '\0' '\n'

# View current directory
ls -l /proc/PID/cwd

# View open file descriptors
ls -l /proc/PID/fd/

# View memory maps
cat /proc/PID/maps

# View status information
cat /proc/PID/status
```

**Useful /proc/PID entries:**
```bash
# Process limits
cat /proc/PID/limits

# CPU and memory statistics
cat /proc/PID/stat

# I/O statistics
cat /proc/PID/io

# Network connections
cat /proc/PID/net/tcp
```

### System-Wide Information

```bash
# CPU info
cat /proc/cpuinfo

# Memory info
cat /proc/meminfo

# Uptime
cat /proc/uptime

# Load average
cat /proc/loadavg

# Kernel version
cat /proc/version

# Mounted filesystems
cat /proc/mounts

# Network interfaces
cat /proc/net/dev
```

### Kernel Parameters

Tuneable parameters in `/proc/sys/`:

```bash
# View parameter
cat /proc/sys/kernel/hostname

# Change temporarily
echo "newhostname" | sudo tee /proc/sys/kernel/hostname

# Make permanent (use /etc/sysctl.conf)
echo "kernel.hostname = newhostname" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

---

## 8. Systemd Service Management

Modern Linux systems use **systemd** to manage services (daemons).

### Understanding Units

Systemd manages different unit types:
- **service**: System services (daemons)
- **socket**: IPC sockets
- **target**: Group of units (like run levels)
- **mount**: Mount points
- **timer**: Scheduled tasks (like cron)

### Service Management Commands

```bash
# Start service
sudo systemctl start service-name

# Stop service
sudo systemctl stop service-name

# Restart service
sudo systemctl restart service-name

# Reload configuration (without restart)
sudo systemctl reload service-name

# Restart if running, otherwise start
sudo systemctl reload-or-restart service-name
```

### Service Status

```bash
# Check status
systemctl status service-name

# Is service active?
systemctl is-active service-name

# Is service enabled?
systemctl is-enabled service-name

# Is service failed?
systemctl is-failed service-name
```

### Enable/Disable Services

```bash
# Enable service (start at boot)
sudo systemctl enable service-name

# Disable service (don't start at boot)
sudo systemctl disable service-name

# Enable and start
sudo systemctl enable --now service-name

# Disable and stop
sudo systemctl disable --now service-name

# Prevent service from being started
sudo systemctl mask service-name

# Unmask service
sudo systemctl unmask service-name
```

### Listing Services

```bash
# All loaded units
systemctl list-units

# All services
systemctl list-units --type=service

# Running services
systemctl list-units --type=service --state=running

# Failed services
systemctl list-units --state=failed

# All available service files
systemctl list-unit-files --type=service
```

### Viewing Logs

```bash
# View service logs
journalctl -u service-name

# Follow logs (like tail -f)
journalctl -u service-name -f

# Recent logs
journalctl -u service-name -n 50

# Logs since boot
journalctl -u service-name -b

# Logs with timestamps
journalctl -u service-name -o short-precise
```

### Creating a Simple Service

**Example: Create a script service**

```bash
# 1. Create script
sudo tee /usr/local/bin/myservice.sh << 'EOF'
#!/bin/bash
while true; do
    echo "Service running at $(date)" >> /tmp/myservice.log
    sleep 60
done
EOF

sudo chmod +x /usr/local/bin/myservice.sh

# 2. Create service unit
sudo tee /etc/systemd/system/myservice.service << 'EOF'
[Unit]
Description=My Custom Service
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/myservice.sh
Restart=always
User=nobody

[Install]
WantedBy=multi-user.target
EOF

# 3. Reload systemd
sudo systemctl daemon-reload

# 4. Start and enable
sudo systemctl start myservice
sudo systemctl enable myservice

# 5. Check status
systemctl status myservice

# 6. View logs
tail /tmp/myservice.log
journalctl -u myservice -f
```

---

## 9. Resource Management

### Monitoring CPU Usage

```bash
# Top CPU consumers
top -o %CPU

# Or with ps
ps aux --sort=-%cpu | head -10

# CPU usage per process
pidstat 1    # Requires sysstat package
```

### Monitoring Memory Usage

```bash
# Overall memory
free -h

# Top memory consumers
top -o %MEM

# Or with ps
ps aux --sort=-%mem | head -10

# Memory map of process
pmap PID
```

### Monitoring I/O

```bash
# Install iotop
sudo apt install iotop

# Monitor I/O
sudo iotop

# I/O statistics
iostat 1    # Requires sysstat
```

### Load Average

```bash
# View load average
uptime
# 10:30:45 up 5 days, 3:45, 2 users, load average: 0.50, 0.35, 0.20

# From /proc
cat /proc/loadavg
```

**Interpretation:**
- Values are for 1, 5, and 15 minutes
- <1.0 per CPU = good
- >1.0 per CPU = system under load
- On 4-core system: 4.0 = fully loaded

---

## 10. Best Practices

### Process Management
✅ Use SIGTERM before SIGKILL  
✅ Understand process dependencies before killing  
✅ Monitor system resources regularly  
✅ Set appropriate nice values for batch jobs  
✅ Use systemd for persistent services  
✅ Keep services to minimum necessary

### Signal Handling
✅ Give processes time to clean up (SIGTERM)  
✅ Use kill -9 only as last resort  
✅ Verify process is dead after killing  
✅ Consider child processes when terminating  
✅ Use process groups for related processes

### Service Management
✅ Use `systemctl` instead of init scripts  
✅ Enable only needed services  
✅ Check logs after service failures  
✅ Test service files before deployment  
✅ Document custom services

### Resource Monitoring
✅ Monitor load average regularly  
✅ Identify resource-hungry processes  
✅ Set resource limits where appropriate  
✅ Use nice for non-critical background tasks  
✅ Plan capacity based on trends

---

## Hands-On Labs

### Lab 1: Process Exploration

**Objective**: Explore process information and relationships.

```bash
# 1. What's your shell PID?
echo $$

# 2. Who is your shell's parent?
ps -o pid,ppid,cmd -p $$

# 3. View full process tree
pstree -p | less

# 4. Find all bash processes
pgrep -a bash

# 5. Start a sleep process
sleep 300 &
SLEEP_PID=$!

# 6. Explore its /proc entry
ls -l /proc/$SLEEP_PID/
cat /proc/$SLEEP_PID/cmdline
cat /proc/$SLEEP_PID/status | grep -E '(Name|State|Pid|PPid)'

# 7. Find process working directory
pwdx $SLEEP_PID
ls -l /proc/$SLEEP_PID/cwd

# 8. View file descriptors
ls -l /proc/$SLEEP_PID/fd/

# 9. View environment
cat /proc/$SLEEP_PID/environ | tr '\0' '\n' | head

# 10. Cleanup
kill $SLEEP_PID
```

---

### Lab 2: Signal Practice

**Objective**: Send different signals and observe effects.

```bash
# 1. Start tester process
cat > signal_test.sh << 'EOF'
#!/bin/bash
trap 'echo "Caught SIGTERM, cleaning up..."; exit 0' TERM
trap 'echo "Caught SIGINT (Ctrl+C)"' INT
trap 'echo "Caught SIGHUP"' HUP

echo "PID: $$"
while true; do
    echo "Running at $(date)"
    sleep 5
done
EOF

chmod +x signal_test.sh

# 2. Run in background
./signal_test.sh &
TEST_PID=$!

# 3. Send SIGHUP
kill -HUP $TEST_PID
# Check output

# 4. Send SIGINT
kill -INT $TEST_PID

# 5. Send SIGTERM (graceful)
kill $TEST_PID
# Process should print cleanup message

# 6. If needed, force kill
kill -9 $TEST_PID 2>/dev/null

# Cleanup
rm signal_test.sh
```

---

### Lab 3: Job Control

**Objective**: Practice foreground/background job management.

```bash
# 1. Start long job in foreground
sleep 30

# 2. Suspend with Ctrl+Z
# (Press Ctrl+Z)

# 3. List jobs
jobs -l

# 4. Resume in background
bg

# 5. Start another job
sleep 40 &

# 6. List all jobs
jobs -l

# 7. Bring first to foreground
fg %1

# 8. Suspend again (Ctrl+Z)

# 9. Kill specific job
kill %1

# 10. Start with nohup
nohup sleep 60 &

# 11. Check process still running
ps aux | grep sleep

# 12. Cleanup
killall sleep
rm nohup.out
```

---

### Lab 4: Process Priorities

**Objective**: Understand and change process priorities.

```bash
# 1. CPU-intensive test script
cat > cpu_test.sh << 'EOF'
#!/bin/bash
echo "PID: $$"
while true; do
    : # Busy loop
done
EOF

chmod +x cpu_test.sh

# 2. Start with normal priority
./cpu_test.sh &
NORMAL_PID=$!

# 3. Start with low priority
nice -n 19 ./cpu_test.sh &
LOW_PID=$!

# 4. View in top (observe CPU usage)
# Press 'o' and filter by PID if needed
top -p $NORMAL_PID,$LOW_PID -n 1

# 5. Check nice values
ps -o pid,ni,cmd -p $NORMAL_PID,$LOW_PID

# 6. Change priority of running process
renice -n 10 -p $NORMAL_PID

# 7. Verify change
ps -o pid,ni,cmd -p $NORMAL_PID

# 8. Start with high priority (requires sudo)
sudo nice -n -10 ./cpu_test.sh &
HIGH_PID=$!

# 9. Compare priorities
ps -o pid,ni,cmd -p $NORMAL_PID,$LOW_PID,$HIGH_PID

# 10. Cleanup
kill $NORMAL_PID $LOW_PID
sudo kill $HIGH_PID
rm cpu_test.sh
```

---

### Lab 5: Systemd Service Creation

**Objective**: Create and manage a custom systemd service.

```bash
# 1. Create application script
sudo tee /usr/local/bin/hello-service.sh << 'EOF'
#!/bin/bash
LOG="/var/log/hello-service.log"
while true; do
    echo "[$(date)] Hello from service" >> "$LOG"
    sleep 10
done
EOF

sudo chmod +x /usr/local/bin/hello-service.sh

# 2. Create systemd service unit
sudo tee /etc/systemd/system/hello.service << 'EOF'
[Unit]
Description=Hello Service Example
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/hello-service.sh
Restart=on-failure
RestartSec=5s
StandardOutput=journal
StandardError=journal
User=nobody
Group=nogroup

[Install]
WantedBy=multi-user.target
EOF

# 3. Reload systemd
sudo systemctl daemon-reload

# 4. Start service
sudo systemctl start hello.service

# 5. Check status
systemctl status hello.service

# 6. View logs
sudo journalctl -u hello.service -n 20

# 7. Enable for boot
sudo systemctl enable hello.service

# 8. Test restart
sudo systemctl restart hello.service
systemctl status hello.service

# 9. Follow logs
sudo journalctl -u hello.service -f
# (Ctrl+C to stop)

# 10. Cleanup
sudo systemctl stop hello.service
sudo systemctl disable hello.service
sudo rm /etc/systemd/system/hello.service
sudo rm /usr/local/bin/hello-service.sh
sudo rm /var/log/hello-service.log
sudo systemctl daemon-reload
```

---

## Knowledge Check

Test your understanding:

1. What is the difference between a program and a process?
2. What is PID 1 and why is it special?
3. What is a zombie process and how do you fix it?
4. What's the difference between SIGTERM and SIGKILL?
5. How do you start a process that survives terminal logout?
6. What does a load average of 2.0 mean on a 4-core system?
7. What's the range of nice values and what do they mean?
8. How do you find which process is using a specific file?
9. What command shows real-time process information?
10. How do you view logs for a systemd service?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. Program is executable file on disk; process is running instance of program in memory

2. PID 1 is init/systemd - first process started by kernel, parent of all orphaned processes, never terminates

3. Zombie: terminated process whose parent hasn't called wait(). Fix by killing/restarting parent process

4. SIGTERM (15): graceful termination, can be caught/handled. SIGKILL (9): immediate termination, cannot be caught

5. Use `nohup command &`, `disown`, or run in screen/tmux session

6. System is at 50% capacity (2.0 load on 4 cores = half utilized)

7. -20 to +19. Lower = higher priority. Only root can set negative values. Default is 0.

8. `lsof filename` or `fuser filename`

9. `top`, `htop`, or `ps` in a loop

10. `journalctl -u service-name` or `systemctl status service-name`

</details>

---

## Advanced Challenges

1. **Process Monitor**: Write a script that alerts when any process exceeds 80% CPU or memory for more than 60 seconds.

2. **Zombie Hunter**: Create a script that detects zombie processes and automatically remediates them.

3. **Custom Scheduler**: Implement a job scheduler that prioritizes CPU-intensive tasks based on system load.

4. **Service Wrapper**: Create a systemd service template for running arbitrary scripts with automatic restart and logging.

5. **Resource Profiler**: Build a tool that profiles a process's resource usage over time and generates a report.

---

## Additional Resources

- `man ps` - Process status
- `man kill` - Send signals
- `man systemctl` - Systemd control
- `man journalctl` - Query systemd journal
- `man proc` - /proc filesystem
- [systemd documentation](https://systemd.io/)
- [Linux Process Management](https://tldp.org/LDP/tlk/kernel/processes.html)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Understand process states and lifecycle
- [ ] Use ps, top, and htop to monitor processes
- [ ] Send signals to control processes
- [ ] Manage foreground and background jobs
- [ ] Set and modify process priorities
- [ ] Navigate the /proc filesystem
- [ ] Manage systemd services (start, stop, enable, disable)
- [ ] Create custom systemd service units
- [ ] View and interpret system logs with journalctl
- [ ] Identify and fix runaway processes
- [ ] Interpret load averages and CPU usage

---

**Next Module**: [Module 06 - Memory Management](../06-memory-architecture/README.md) ✅ Already Complete

Or continue to: [Module 07 - Networking Fundamentals](../07-networking-fundamentals/README.md)

---

*Last Updated: March 11, 2026*
