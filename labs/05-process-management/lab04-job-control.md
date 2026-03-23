# Lab 04: Job Control

**Estimated Time**: 45 minutes  
**Difficulty**: Beginner to Intermediate  
**Prerequisites**: Lab 01 (Process Basics), Lab 03 (Signals)

---

## Objective

Master Unix job control - the shell's ability to manage multiple processes running in foreground and background. Learn to start, stop, resume, and manage jobs from the command line, including how to run processes that survive terminal disconnection.

**By the end of this lab, you will be able to:**
- Run processes in foreground and background
- Suspend and resume processes
- Move jobs between foreground and background
- List and manage active jobs
- Use job specifications to reference jobs
- Run processes that survive shell logout
- Understand job control signals (SIGTSTP, SIGCONT)
- Manage jobs in terminal multiplexers

---

## Part 1: Foreground vs Background

### Step 1.1: Foreground Execution (Default)

```bash
# Run in foreground (blocks terminal)
sleep 10

# Terminal is blocked for 10 seconds
# Cannot enter other commands until it completes
```

**Foreground**: Process attached to terminal, receives keyboard input, blocks prompt.

### Step 1.2: Background Execution

```bash
# Run in background (frees terminal)
sleep 30 &

# Note the output:
# [1] 12345
# [1] = Job number
# 12345 = Process ID (PID)

# Terminal prompt returns immediately
echo "Terminal is free!"
ps -p $!  # $! contains last background PID
```

**Background**: Process runs independently, terminal is free for other commands.

### Step 1.3: Multiple Background Jobs

```bash
# Start several background jobs
sleep 20 &
sleep 25 &
sleep 30 &

# View active jobs (wait ~2 seconds first to see them running)
jobs

# Expected output:
# [1]   Running                 sleep 20 &
# [2]-  Running                 sleep 25 &
# [3]+  Running                 sleep 30 &
```

**Symbols**:
- `+` = Current job (most recent)
- `-` = Previous job (second most recent)
- No symbol = Older jobs

---

## Part 2: Job Control Basics

### Step 2.1: Suspend a Foreground Process

```bash
# Start long-running foreground process
sleep 60

# Press Ctrl+Z to suspend it
# (The process will pause)

# Expected output:
# ^Z
# [1]+  Stopped                 sleep 60

# Process is now suspended (not running, not terminated)
```

**Ctrl+Z**: Sends SIGTSTP signal, pausing the process.

### Step 2.2: Resume in Background

```bash
# Resume the suspended job in background
bg

# OR specify job number:
# bg %1

# Expected output:
# [1]+ sleep 60 &

# Check status
jobs
# [1]+  Running                 sleep 60 &
```

**`bg`**: Continues suspended job in background.

### Step 2.3: Bring to Foreground

```bash
# With job still running in background
# Bring it back to foreground
fg

# OR specify job:
# fg %1

# Now sleep 60 is in foreground again
# Terminal is blocked

# Ctrl+C to terminate, or Ctrl+Z to suspend again
```

**`fg`**: Moves background/suspended job to foreground.

---

## Part 3: Job Specifications

### Step 3.1: Referencing Jobs

```bash
# Start three test jobs
sleep 100 &
sleep 200 &
sleep 300 &

# View jobs
jobs -l  # -l shows PIDs too
```

### Step 3.2: Job Reference Syntax

```bash
# Different ways to reference jobs:

# By job number
fg %1          # Job 1
bg %2          # Job 2

# By command prefix
fg %sleep      # First job matching "sleep"
fg %sl         # Also works (prefix match)

# Current and previous jobs
fg %+          # Current job (same as 'fg' with no args)
fg %-          # Previous job
fg %%          # Also means current job

# By PID
# (Not directly supported, but can use kill)
kill -CONT PID  # Resume by PID
```

### Step 3.3: Practice Job References

```bash
# Start specific jobs with different commands
vim /tmp/test1.txt &
nano /tmp/test2.txt &
sleep 500 &

# List jobs
jobs

# Bring vim to foreground by command
fg %vim

# (Press Ctrl+Z to suspend)

# Bring nano to foreground
fg %nano

# (Press Ctrl+Z to suspend)

# Kill specific job by command
kill %sleep

# Verify
jobs
# Only vim and nano should remain (both stopped)

# Clean up
kill %vim %nano
```

---

## Part 4: Job Status and Information

### Step 4.1: View Detailed Job Information

```bash
# Start some test jobs
sleep 1000 &
sleep 2000 &
cat > /dev/null &  # Will wait for input

# Basic job list
jobs

# Detailed format with PIDs
jobs -l

# Show only running jobs
jobs -r

# Show only stopped jobs
jobs -s

# Show just PIDs
jobs -p
```

### Step 4.2: Job State Changes

```bash
# Start a job
sleep 120 &
JOB_NUM=1  # Likely job number (may vary)

# Check status
jobs %$JOB_NUM

# Suspend it (send SIGSTOP)
kill -STOP %$JOB_NUM

# Check status (now Stopped)
jobs %$JOB_NUM

# Resume it
kill -CONT %$JOB_NUM

# Check status (now Running)
jobs %$JOB_NUM

# Terminate it
kill %$JOB_NUM
```

---

## Part 5: Job Control Signals

### Step 5.1: Understanding Control Signals

```bash
cat << 'EOF' > ~/job-control-signals.txt
Job Control Signals:

Signal    Name       Key        Catchable  Description
------    ----       ---        ---------  -----------
SIGTSTP   Terminal   Ctrl+Z     Yes        Suspend (can be trapped)
          Stop
          
SIGSTOP   Stop       (none)     No         Force suspend
                                            (cannot be caught)
                                            
SIGCONT   Continue   (none)     Yes        Resume suspended process

SIGINT    Interrupt  Ctrl+C     Yes        Terminate process

SIGQUIT   Quit       Ctrl+\     Yes        Terminate with core dump

Job States:
- Running: Actively executing
- Stopped: Suspended (SIGTSTP or SIGSTOP)
- Done: Completed successfully
- Terminated: Killed by signal
EOF

cat ~/job-control-signals.txt
```

### Step 5.2: Trapping SIGTSTP

```bash
cat > ~/suspend-trap.sh << 'EOF'
#!/bin/bash

handle_suspend() {
    echo ""
    echo "Caught Ctrl+Z, but I'm ignoring it!"
    echo "Use Ctrl+C or kill to terminate me."
}

# Trap SIGTSTP (Ctrl+Z)
trap handle_suspend TSTP

echo "Process that ignores Ctrl+Z (PID: $$)"
echo "Try pressing Ctrl+Z..."
echo ""

counter=0
while true; do
    echo "Counter: $counter"
    counter=$((counter + 1))
    sleep 2
done
EOF

chmod +x ~/suspend-trap.sh

# Run it
~/suspend-trap.sh

# Try Ctrl+Z (should be caught)
# Use Ctrl+C to exit
```

**Key Point**: SIGTSTP can be caught and ignored, unlike SIGSTOP.

### Step 5.3: Force Suspend with SIGSTOP

```bash
# Start the trap script in background
~/suspend-trap.sh &
TRAP_PID=$!

sleep 2

# Try SIGTSTP (will be trapped)
kill -TSTP $TRAP_PID
sleep 2
jobs  # Still running (signal was caught)

# Force suspend with SIGSTOP (cannot be caught)
kill -STOP $TRAP_PID
sleep 1
jobs  # Now stopped

# Resume
kill -CONT $TRAP_PID
jobs  # Running again

# Terminate
kill $TRAP_PID
```

---

## Part 6: Surviving Shell Logout

### Step 6.1: The Logout Problem

```bash
# Start a background process
sleep 300 &
SLEEP_PID=$!

# Check it's running
ps -p $SLEEP_PID

# If you close the terminal now, the process dies
# This is because of SIGHUP sent on logout

# Don't close yet! Clean up:
kill $SLEEP_PID
```

### Step 6.2: Using `nohup`

```bash
# Start with nohup (No HangUp)
nohup sleep 300 &

# Output redirected to nohup.out
cat nohup.out

# Process ignores SIGHUP now
NOHUP_PID=$(pgrep -f "sleep 300")
echo "nohup PID: $NOHUP_PID"

# Verify it ignores HUP
kill -HUP $NOHUP_PID
sleep 1
ps -p $NOHUP_PID && echo "Still running (HUP ignored)"

# Clean up
kill $NOHUP_PID
rm nohup.out
```

**`nohup`**: Runs command immune to hangups (SIGHUP).

### Step 6.3: Using `disown`

```bash
# Start normal background job
sleep 300 &
SLEEP_PID=$!

# View jobs
jobs -l

# Disown it (remove from job table)
disown %1

# No longer in job list
jobs

# But still running
ps -p $SLEEP_PID

# Clean up (can't use job number anymore)
kill $SLEEP_PID
```

**`disown`**: Removes job from shell's job table, preventing SIGHUP.

### Step 6.4: Comparison: nohup vs disown vs screen

```bash
cat << 'EOF' > ~/survival-comparison.txt
Methods to Survive Shell Logout:

Method      When to Use                  Advantages              Disadvantages
------      -----------                  ----------              -------------
nohup       Starting new command         Simple, portable        Creates nohup.out
            nohup cmd &                  

disown      Already running job          No file output          Must start first,
            cmd & ; disown               Can selectively remove  then disown

screen/     Interactive sessions         Full terminal           Requires install,
tmux        screen -S name               Reattachable           more complex
            
systemd     Long-running services        Auto-restart,           Requires root,
Service     systemctl start service      Logging, depends        more setup

Background  Quick tasks                  Simple                  Dies on logout
&           cmd &

Example use cases:
- Long download: nohup wget http://... &
- Already running: Ctrl+Z, bg, disown
- Development server: screen -S dev ; npm start
- Production service: Create systemd unit
EOF

cat ~/survival-comparison.txt
```

---

## Part 7: Advanced Job Control

### Step 7.1: Job Control in Scripts

```bash
cat > ~/parallel-jobs.sh << 'EOF'
#!/bin/bash

echo "Starting parallel background jobs..."

# Function to run
worker() {
    local id=$1
    local duration=$2
    echo "Worker $id started (PID: $$)"
    sleep $duration
    echo "Worker $id completed"
}

# Export function to make it available to subshells
export -f worker

# Start jobs in background
worker 1 5 &
PID1=$!

worker 2 7 &
PID2=$!

worker 3 3 &
PID3=$!

echo "All jobs started"
echo "PIDs: $PID1, $PID2, $PID3"

# Wait for all jobs to complete
echo "Waiting for all jobs..."
wait

echo "All jobs completed!"
EOF

chmod +x ~/parallel-jobs.sh
~/parallel-jobs.sh
```

### Step 7.2: Selective Wait

```bash
cat > ~/selective-wait.sh << 'EOF'
#!/bin/bash

echo "Starting jobs..."

sleep 5 &
PID1=$!
echo "Job 1 PID: $PID1 (5 seconds)"

sleep 10 &
PID2=$!
echo "Job 2 PID: $PID2 (10 seconds)"

sleep 3 &
PID3=$!
echo "Job 3 PID: $PID3 (3 seconds)"

# Wait for specific job
echo "Waiting only for Job 2..."
wait $PID2
echo "Job 2 completed!"

# Check if others are done
if kill -0 $PID1 2>/dev/null; then
    echo "Job 1 still running"
else
    echo "Job 1 completed"
fi

if kill -0 $PID3 2>/dev/null; then
    echo "Job 3 still running"
else
    echo "Job 3 completed"
fi

# Wait for all remaining
wait
echo "All jobs completed!"
EOF

chmod +x ~/selective-wait.sh
~/selective-wait.sh
```

### Step 7.3: Job Failure Detection

```bash
cat > ~/job-monitor.sh << 'EOF'
#!/bin/bash

# Start some jobs (some will fail)
true &  # Success
PID_SUCCESS=$!

false &  # Failure
PID_FAIL=$!

sleep 2 &
PID_SLEEP=$!

# Monitor completion
wait $PID_SUCCESS
echo "Success job exit code: $?"

wait $PID_FAIL
echo "Fail job exit code: $?"

wait $PID_SLEEP
echo "Sleep job exit code: $?"
EOF

chmod +x ~/job-monitor.sh
~/job-monitor.sh
```

---

## Part 8: Real-World Scenarios

### Step 8.1: Long-Running Download

```bash
# Simulate long download (use with nohup)
cat > ~/download-sim.sh << 'EOF'
#!/bin/bash

echo "Starting download simulation..."
echo "Start time: $(date)"

for i in {1..20}; do
    echo "Progress: $((i * 5))% ($(date))"
    sleep 3
done

echo "Download complete: $(date)"
EOF

chmod +x ~/download-sim.sh

# Run with nohup
nohup ~/download-sim.sh &

# Can close terminal, job continues
# Check progress anytime:
tail -f nohup.out

# (Ctrl+C to stop tailing)

# Clean up
pkill -f download-sim
rm nohup.out
```

### Step 8.2: Interactive Process Management

```bash
cat > ~/task-manager.sh << 'EOF'
#!/bin/bash

show_menu() {
    echo ""
    echo "=== Simple Task Manager ==="
    echo "1. Start new job"
    echo "2. List jobs"
    echo "3. Suspend job"
    echo "4. Resume job"
    echo "5. Kill job"
    echo "6. Quit"
    echo -n "Choice: "
}

while true; do
    show_menu
    read choice
    
    case $choice in
        1)
            echo -n "Enter command: "
            read cmd
            eval "$cmd" &
            echo "Started job $! "
            ;;
        2)
            jobs -l
            ;;
        3)
            echo -n "Job number to suspend: "
            read jobnum
            kill -STOP %$jobnum 2>/dev/null && echo "Suspended" || echo "Failed"
            ;;
        4)
            echo -n "Job number to resume: "
            read jobnum
            bg %$jobnum 2>/dev/null && echo "Resumed" || echo "Failed"
            ;;
        5)
            echo -n "Job number to kill: "
            read jobnum
            kill %$jobnum 2>/dev/null && echo "Killed" || echo "Failed"
            ;;
        6)
            echo "Killing all jobs..."
            jobs -p | xargs kill 2>/dev/null
            echo "Goodbye!"
            exit 0
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
done
EOF

chmod +x ~/task-manager.sh
# ~/task-manager.sh  # Uncomment to run interactively
```

---

## Challenge Exercises

### Challenge 1: Parallel Processing Script

Create a script that runs multiple tasks in parallel and reports when all complete.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# parallel-exec.sh - Run commands in parallel

if [ $# -lt 2 ]; then
    echo "Usage: $0 <num_parallel> <command> [args...]"
    exit 1
fi

NUM_PARALLEL=$1
shift
COMMAND="$@"

echo "Running $NUM_PARALLEL instances of: $COMMAND"

# Start parallel jobs
PIDS=()
for i in $(seq 1 $NUM_PARALLEL); do
    $COMMAND &
    PIDS+=($!)
    echo "Started job $i (PID: ${PIDS[-1]})"
done

echo "Waiting for all jobs to complete..."

# Wait for all
for pid in "${PIDS[@]}"; do
    wait $pid
    echo "Job $pid completed"
done

echo "All jobs finished!"
```

Test:
```bash
chmod +x parallel-exec.sh
./parallel-exec.sh 3 sleep 2
```

</details>

### Challenge 2: Long-Running Job Manager

Create a wrapper that runs a job, logs output, and emails on completion.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# job-wrapper.sh - Run and monitor long job

if [ $# -lt 1 ]; then
    echo "Usage: $0 <command> [args...]"
    exit 1
fi

COMMAND="$@"
LOGFILE="/tmp/job-$$.log"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

echo "[$TIMESTAMP] Starting: $COMMAND" > "$LOGFILE"

# Run with nohup
nohup $COMMAND >> "$LOGFILE" 2>&1 &
JOB_PID=$!

echo "Job started with PID: $JOB_PID"
echo "Log file: $LOGFILE"
echo "PID: $JOB_PID" >> "$LOGFILE"

# Monitor in background
(
    wait $JOB_PID
    EXIT_CODE=$?
    END_TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$END_TIMESTAMP] Completed with exit code: $EXIT_CODE" >> "$LOGFILE"
    
    # Could send email here:
    # mail -s "Job Completed" user@example.com < "$LOGFILE"
    
    echo "Job completed. Check $LOGFILE"
) &

echo "Monitor started. Job will run in background."
```

</details>

### Challenge 3: Job Cleanup on Exit

Create a script that ensures all child jobs are terminated when script exits.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# cleanup-demo.sh

cleanup() {
    echo "Cleaning up all child processes..."
    jobs -p | xargs kill 2>/dev/null
    echo "Cleanup complete"
    exit
}

# Trap exit signals
trap cleanup EXIT INT TERM

echo "Starting jobs (will auto-cleanup on exit)..."

sleep 100 &
sleep 200 &
sleep 300 &

echo "Started $(jobs -p | wc -l) jobs"
echo "PIDs: $(jobs -p | tr '\n' ' ')"
echo "Press Ctrl+C to trigger cleanup"

# Keep script running
wait
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Run a command in the background using `&`
- [ ] Suspend a foreground process using Ctrl+Z
- [ ] Resume a suspended job in background using `bg`
- [ ] Bring a background job to foreground using `fg`
- [ ] List all jobs using `jobs` command
- [ ] Reference jobs by number using `%n` syntax
- [ ] Reference jobs by command prefix using `%cmd`
- [ ] Kill a job using `kill %n`
- [ ] Understand difference between `jobs -r` and `jobs -s`
- [ ] Run a command immune to hangup using `nohup`
- [ ] Remove a job from job table using `disown`
- [ ] Wait for background jobs to complete using `wait`

---

## Quick Reference

### Job Control Commands

```bash
# Starting jobs
command &                   # Start in background
nohup command &            # Start immune to hangup

# Controlling jobs
Ctrl+Z                     # Suspend foreground job
bg                         # Resume suspended job in background
fg                         # Bring job to foreground
jobs                       # List jobs
jobs -l                    # List with PIDs
jobs -r                    # List running jobs
jobs -s                    # List stopped jobs
jobs -p                    # List PIDs only

# Job references
%n                         # Job number n
%string                    # Job starting with string
%+, %%                     # Current job
%-                         # Previous job

# Managing jobs
kill %n                    # Kill job n
kill -STOP %n             # Suspend job n
kill -CONT %n             # Resume job n
disown %n                 # Remove job from table
wait                      # Wait for all jobs
wait %n                   # Wait for job n
wait PID                  # Wait for specific PID
```

### Job States

```
Running   - Actively executing
Stopped   - Suspended (Ctrl+Z or SIGSTOP)
Done      - Completed successfully  
Killed    - Terminated by signal
```

---

## Clean Up

```bash
# Kill any remaining jobs
jobs -p | xargs kill 2>/dev/null

# Remove test scripts
rm -f ~/suspend-trap.sh
rm -f ~/parallel-jobs.sh
rm -f ~/selective-wait.sh
rm -f ~/job-monitor.sh
rm -f ~/download-sim.sh
rm -f ~/task-manager.sh
rm -f ~/job-control-signals.txt
rm -f ~/survival-comparison.txt

# Remove log files
rm -f nohup.out
rm -f /tmp/job-*.log
```

---

## Additional Resources

- **jobs man page**: `man bash` (search for "Job Control")
- **wait command**: `help wait` in bash
- **disown command**: `help disown` in bash
- **Job Control Tutorial**: https://www.gnu.org/software/bash/manual/html_node/Job-Control.html

---

**Next Lab**: [Lab 05 - Process Priorities](lab05-priorities.md)

**Previous Lab**: [Lab 03 - Process Signals](lab03-signals.md)
