# Lab 03: Process Signals

**Estimated Time**: 50 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Lab 01 (Process Basics)

---

## Objective

Master Linux process signals - the inter-process communication mechanism used to control, terminate, and communicate with processes. Learn to send signals, handle them in scripts, and understand the differences between various signals.

**By the end of this lab, you will be able to:**
- Understand what signals are and how they work
- Send different types of signals to processes
- Distinguish between catchable and uncatchable signals
- Use trap to handle signals in shell scripts
- Understand signal numbers and names
- Diagnose and terminate unresponsive processes appropriately
- Send signals to process groups
- Use signals for graceful service shutdowns

---

## Part 1: Understanding Signals

### Step 1.1: List Available Signals

```bash
# View all signals
kill -l

# View with numbers (bash built-in)
trap -l

# More detailed view
man 7 signal | grep -A 1 "Signal.*"
````

**Question**: How many signals are available on your system?

### Step 1.2: Key Signals Reference

Create a quick reference:

```bash
cat << 'EOF' > ~/signal-reference.txt
Common Linux Signals:

Signal  Number  Description                Can Catch?  Default Action
------  ------  -------------------------  ----------  --------------
SIGHUP     1    Hangup (terminal closed)   Yes         Terminate
SIGINT     2    Interrupt (Ctrl+C)         Yes         Terminate
SIGQUIT    3    Quit (Ctrl+\)              Yes         Core dump
SIGKILL    9    Kill (forced)              NO          Terminate
SIGTERM   15    Termination request        Yes         Terminate
SIGSTOP   19    Stop process               NO          Stop
SIGCONT   18    Continue if stopped        Yes         Continue
SIGTSTP   20    Terminal stop (Ctrl+Z)     Yes         Stop
SIGUSR1   10    User-defined signal 1      Yes         Terminate
SIGUSR2   12    User-defined signal 2      Yes         Terminate
SIGCHLD   17    Child process changed      Yes         Ignore
SIGALRM   14    Timer expired              Yes         Terminate
SIGPIPE   13    Broken pipe                Yes         Terminate

Key concepts:
- Signals 1-31 are standard POSIX signals
- Signals 34-64 are real-time signals
- SIGKILL (9) and SIGSTOP (19) cannot be caught, blocked, or ignored
- Default signal is SIGTERM (15)
- SIGTERM allows cleanup, SIGKILL does not
EOF

cat ~/signal-reference.txt
```

**Question**: Which two signals cannot be caught or ignored?

---

## Part 2: Sending Signals

### Step 2.1: Start a Test Process

```bash
# Create long-running process
sleep 300 &
SLEEP_PID=$!

echo "Started sleep process with PID: $SLEEP_PID"

# Verify it's running
ps -p $SLEEP_PID
```

### Step 2.2: Send SIGTERM (Graceful Termination)

```bash
# Send default signal (SIGTERM)
kill $SLEEP_PID

# Verify it's terminated
ps -p $SLEEP_PID || echo "Process terminated"

# Equivalent ways to send SIGTERM:
# kill -15 $SLEEP_PID
# kill -TERM $SLEEP_PID
# kill -SIGTERM $SLEEP_PID
```

**SIGTERM (15)**: Polite request to terminate. Process can catch and cleanup.

### Step 2.3: Send SIGKILL (Forced Termination)

```bash
# Start another sleep
sleep 300 &
SLEEP_PID=$!

# Try to KILL it (signal 9)
kill -9 $SLEEP_PID

# OR
# kill -KILL $SLEEP_PID

# Verify
ps -p $SLEEP_PID || echo "Process forcefully killed"
```

**SIGKILL (9)**: Cannot be caught. Immediate termination. Use as last resort.

### Step 2.4: Send SIGHUP (Reload Configuration)

Many daemons reload their configuration when receiving SIGHUP:

```bash
# Example with real service (requires sudo)
# This just demonstrates the concept
sudo systemctl start nginx 2>/dev/null || echo "nginx not installed (OK for demo)"

# If nginx is running:
if pgrep nginx > /dev/null; then
    # Send HUP to reload config
    sudo kill -HUP $(pgrep nginx | head -1)
    echo "Sent SIGHUP to nginx master process"
fi
```

**SIGHUP (1)**: Historically "hangup" when terminal disconnects. Now often means "reload config".

---

## Part 3: Signal Handling in Scripts

### Step 3.1: Create Signal Handler Script

```bash
cat > ~/signal-handler.sh << 'EOF'
#!/bin/bash

# Function to handle cleanup
cleanup() {
    echo ""
    echo "=== Caught SIGTERM - Cleaning up ==="
    echo "Removing temporary files..."
    rm -f /tmp/signal-test-*
    echo "Saving state..."
    echo "Shutdown completed gracefully"
    exit 0
}

# Function to handle interrupt
handle_interrupt() {
    echo ""
    echo "=== Caught SIGINT (Ctrl+C) ==="
    echo "Please use 'kill -TERM' for graceful shutdown"
    echo "Or send SIGKILL (kill -9) to force quit"
}

# Function to handle SIGHUP
handle_hup() {
    echo ""
    echo "=== Caught SIGHUP - Reloading configuration ==="
    echo "Simulating config reload..."
    sleep 1
    echo "Configuration reloaded"
}

# Register signal handlers
trap cleanup TERM
trap handle_interrupt INT
trap handle_hup HUP

# Create temp file
touch /tmp/signal-test-$$

echo "Signal Handler Demo"
echo "PID: $$"
echo "Try these commands in another terminal:"
echo "  kill -HUP $$    # Reload config"
echo "  kill -INT $$    # Interrupt"
echo "  kill -TERM $$   # Graceful termination"
echo "  kill -9 $$      # Force kill (ungraceful)"
echo ""
echo "Running... (Ctrl+C to test SIGINT)"

# Main loop
counter=0
while true; do
    echo "Loop iteration: $counter ($(date '+%H:%M:%S'))"
    counter=$((counter + 1))
    sleep 5
done
EOF

chmod +x ~/signal-handler.sh
```

### Step 3.2: Test Signal Handling

```bash
# Run the handler script in background
~/signal-handler.sh &
HANDLER_PID=$!

echo "Handler PID: $HANDLER_PID"

# Wait a moment
sleep 3

# Test signals one by one
echo "=== Sending SIGHUP (reload) ==="
kill -HUP $HANDLER_PID
sleep 3

echo "=== Sending SIGINT (interrupt) ==="
kill -INT $HANDLER_PID
sleep 3

echo "=== Sending SIGTERM (graceful) ==="
kill -TERM $HANDLER_PID

# Verify cleanup happened
sleep 2
ps -p $HANDLER_PID || echo "Process terminated gracefully"
ls /tmp/signal-test-* 2>/dev/null || echo "Temp files cleaned up"
```

**Question**: What happened when you sent SIGTERM versus SIGINT?

### Step 3.3: Test Unhandled SIGKILL

```bash
# Start handler again
~/signal-handler.sh &
HANDLER_PID=$!

# Wait a moment
sleep 2

# Force kill (cannot be caught)
echo "=== Sending SIGKILL (force) ==="
kill -9 $HANDLER_PID

# Check if cleanup ran
sleep 1
ls /tmp/signal-test-* 2>/dev/null && echo "Temp files NOT cleaned up (SIGKILL bypasses handlers)"
rm -f /tmp/signal-test-*
```

**Key Lesson**: SIGKILL bypasses signal handlers. Use SIGTERM first for graceful shutdown.

---

## Part 4: Process Group Signals

### Step 4.1: Understanding Process Groups

```bash
# Start a pipeline (creates process group)
sleep 100 | sleep 100 | sleep 100 &

# View process group
ps j | grep sleep | grep -v grep

# Find process group ID (PGID)
PGID=$(ps j | grep sleep | grep -v grep | head -1 | awk '{print $3}')
echo "Process Group ID: $PGID"
```

### Step 4.2: Send Signal to Process Group

```bash
# Kill entire process group
kill -TERM -$PGID

# Verify all terminated
sleep 2
ps aux | grep sleep | grep -v grep || echo "All sleep processes terminated"
```

**Negative PID**: `-$PGID` sends signal to all processes in that group.

### Step 4.3: Create Process Group Demo

```bash
cat > ~/process-group.sh << 'EOF'
#!/bin/bash

echo "Parent PID: $$"
echo "Starting child processes..."

# Trap to handle termination
trap 'echo "Parent caught signal, cleaning up..."; kill 0; exit' TERM INT

# Start children
sleep 300 &
CHILD1=$!
echo "Child 1 PID: $CHILD1"

sleep 300 &
CHILD2=$!
echo "Child 2 PID: $CHILD2"

sleep 300 &
CHILD3=$!
echo "Child 3 PID: $CHILD3"

echo "All children started"
echo "Send signal to parent ($$) to terminate all"

# Wait for all children
wait
EOF

chmod +x ~/process-group.sh

# Run it
~/process-group.sh &
PARENT_PID=$!

sleep 2
echo "Process tree:"
pstree -p $PARENT_PID

# Kill parent (should kill all children via trap)
sleep 3
kill -TERM $PARENT_PID

sleep 2
ps -p $PARENT_PID || echo "Process group terminated"
```

---

## Part 5: Real-World Signal Scenarios

### Step 5.1: Graceful Service Reload

Simulate a web server that reloads on SIGHUP:

```bash
cat > ~/simple-server.sh << 'EOF'
#!/bin/bash

CONFIG_FILE="/tmp/server-config.txt"

# Initial config
echo "port=8080" > $CONFIG_FILE
echo "workers=4" > $CONFIG_FILE

load_config() {
    echo "Loading configuration..."
    source $CONFIG_FILE
    echo "  Port: $port"
    echo "  Workers: $workers"
}

reload_config() {
    echo "=== SIGHUP received - Reloading configuration ==="
    load_config
}

shutdown() {
    echo "=== SIGTERM received - Shutting down ==="
    echo "Closing connections..."
    echo "Saving state..."
    rm -f $CONFIG_FILE
    exit 0
}

trap reload_config HUP
trap shutdown TERM INT

echo "Simple Server (PID: $$)"
load_config
echo "Server running..."

while true; do
    echo "Serving requests... ($(date '+%H:%M:%S'))"
    sleep 10
done
EOF

chmod +x ~/simple-server.sh

# Start server
~/simple-server.sh &
SERVER_PID=$!

sleep 3

# Modify config
echo "port=9090" > /tmp/server-config.txt
echo "workers=8" >> /tmp/server-config.txt

# Reload config
echo "Sending reload signal..."
kill -HUP $SERVER_PID

sleep 3

# Shutdown gracefully
kill -TERM $SERVER_PID
wait $SERVER_PID
```

### Step 5.2: Timeout Mechanism

Send signal if process doesn't complete in time:

```bash
cat > ~/timeout-demo.sh << 'EOF'
#!/bin/bash

timeout_handler() {
    echo "TIMEOUT! Process took too long"
    exit 124  # Standard timeout exit code
}

trap timeout_handler ALRM

echo "Starting 30-second task (timeout: 5 seconds)..."
echo "PID: $$"

# Another shell sends SIGALRM after 5 seconds
(sleep 5; kill -ALRM $$) &
TIMEOUT_PID=$!

# Simulate long-running task
sleep 30

# If we reach here, cancel timeout
kill $TIMEOUT_PID 2>/dev/null
echo "Task completed successfully"
EOF

chmod +x ~/timeout-demo.sh
~/timeout-demo.sh
echo "Exit code: $?"  # Should be 124 (timeout)
```

### Step 5.3: Handling Multiple Signals

```bash
cat > ~/multi-signal.sh << 'EOF'
#!/bin/bash

# Shared cleanup function
cleanup() {
    echo "Performing cleanup..."
    rm -f /tmp/multi-sig-$$
}

# Different handlers
handle_term() {
    echo "SIGTERM: Graceful shutdown requested"
    cleanup
    exit 0
}

handle_int() {
    echo "SIGINT: Interrupted by user"
    cleanup
    exit 130
}

handle_hup() {
    echo "SIGHUP: Daemon reload requested"
    # Don't exit, just reload
}

# Register all handlers
trap handle_term TERM
trap handle_int INT
trap handle_hup HUP

echo "Multi-signal handler (PID: $$)"
touch /tmp/multi-sig-$$

while true; do
    sleep 2
done
EOF

chmod +x ~/multi-signal.sh

# Test it
~/multi-signal.sh &
MS_PID=$!

sleep 2
kill -HUP $MS_PID   # Should print message, continue running
sleep 2
kill -INT $MS_PID   # Should cleanup and exit
```

---

## Part 6: Signal Debugging

### Step 6.1: Find Unresponsive Process

```bash
# Start process that ignores SIGTERM
cat > ~/stubborn.sh << 'EOF'
#!/bin/bash

# Ignore SIGTERM
trap '' TERM

echo "Stubborn process (PID: $$)"
echo "I ignore SIGTERM! Try kill -9 to stop me."

while true; do
    sleep 5
done
EOF

chmod +x ~/stubborn.sh
~/stubborn.sh &
STUBBORN_PID=$!

# Try SIGTERM (won't work)
kill -TERM $STUBBORN_PID
sleep 2
ps -p $STUBBORN_PID && echo "Still running (ignoring SIGTERM)"

# Force kill
kill -9 $STUBBORN_PID
sleep 1  
ps -p $STUBBORN_PID || echo "Terminated with SIGKILL"
```

### Step 6.2: Trace Signals Sent to Process

If strace is available:

```bash
# Install strace if needed
# sudo apt install strace

# Start test process
sleep 300 &
TRACE_PID=$!

# Trace signals received
sudo strace -p $TRACE_PID -e trace='signal' &
STRACE_PID=$!

sleep 2

# Send various signals
kill -USR1 $TRACE_PID
sleep 1
kill -USR2 $TRACE_PID
sleep 1
kill -TERM $TRACE_PID

# Cleanup
sudo kill $STRACE_PID 2>/dev/null
```

---

## Challenge Exercises

### Challenge 1: Self-Healing Service

Create a script that automatically restarts if killed with SIGTERM, but exits on SIGINT.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# self-heal.sh

RESTART_FLAG="/tmp/self-heal-restart"

cleanup() {
    if [ -f "$RESTART_FLAG" ]; then
        echo "Restarting service..."
        exec "$0" "$@"
    fi
    exit 0
}

stop() {
    rm -f "$RESTART_FLAG"
    echo "Stopping permanently (SIGINT received)"
    exit 0
}

trap cleanup TERM
trap stop INT

touch "$RESTART_FLAG"

echo "Self-healing service (PID: $$)"
echo "kill -TERM: Auto-restart"
echo "kill -INT: Permanent stop"

while true; do
    echo "Running at $(date)"
    sleep 5
done
```

Test:
```bash
chmod +x self-heal.sh
./self-heal.sh &
PID=$!

# Should restart
kill -TERM $PID
sleep 3
pgrep -f self-heal  # New PID

# Should stop permanently
NEW_PID=$(pgrep -f self-heal)
kill -INT $NEW_PID
sleep 2
pgrep -f self-heal || echo "Stopped"
rm -f /tmp/self-heal-restart
```

</details>

### Challenge 2: Signal Logger

Create a script that logs all received signals with timestamps.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# signal-logger.sh

LOG="/tmp/signal-log-$$.txt"

log_signal() {
    local sig=$1
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Received signal: $sig" >> "$LOG"
}

# Trap common signals
trap 'log_signal HUP' HUP
trap 'log_signal INT' INT
trap 'log_signal TERM; cat $LOG; rm $LOG; exit' TERM
trap 'log_signal USR1' USR1
trap 'log_signal USR2' USR2

echo "Signal logger started (PID: $$)"
echo "Log file: $LOG"

while true; do
    sleep 1
done
```

</details>

### Challenge 3: Process Timeout Wrapper

Create a wrapper that kills a command if it exceeds a timeout.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# timeout-wrapper.sh timeout_seconds command [args...]

if [ $# -lt 2 ]; then
    echo "Usage: $0 <timeout> <command> [args...]"
    exit 1
fi

TIMEOUT=$1
shift
COMMAND="$@"

# Run command in background
$COMMAND &
CMD_PID=$!

# Start timeout timer
(
    sleep $TIMEOUT
    if kill -0 $CMD_PID 2>/dev/null; then
        echo "Timeout reached, killing process $CMD_PID"
        kill -KILL $CMD_PID
    fi
) &
TIMER_PID=$!

# Wait for command
wait $CMD_PID
EXIT_CODE=$?

# Cancel timer if command finished
kill $TIMER_PID 2>/dev/null

exit $EXIT_CODE
```

Test:
```bash
chmod +x timeout-wrapper.sh

# Should succeed
./timeout-wrapper.sh 5 sleep 2

# Should timeout
./timeout-wrapper.sh 2 sleep 10
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] List all available signals using `kill -l`
- [ ] Send SIGTERM to a process using `kill PID`
- [ ] Force kill a process using `kill -9 PID`
- [ ] Explain the difference between SIGTERM and SIGKILL
- [ ] Use `trap` to handle signals in a bash script
- [ ] Create a script that performs cleanup on SIGTERM
- [ ] Send signals by name (e.g., `kill -HUP PID`)
- [ ] Send signals to a process group using negative PID
- [ ] Understand which signals can and cannot be caught
- [ ] Handle multiple different signals in one script
- [ ] Implement graceful shutdown in a script

---

## Quick Reference

### Common Signal Commands

```bash
# Send signals
kill PID                    # Send SIGTERM (default)
kill -15 PID               # Send SIGTERM (explicit)
kill -TERM PID             # Send SIGTERM (by name)
kill -9 PID                # Send SIGKILL (force)
kill -HUP PID              # Send SIGHUP (reload)
kill -INT PID              # Send SIGINT (interrupt)

# Process groups
kill -TERM -PGID           # Signal to process group
kill 0                     # Signal to current process group

# Signal handling in scripts
trap 'commands' SIGNAL     # Handle signal
trap '' SIGNAL             # Ignore signal
trap - SIGNAL              # Reset to default

# List signals
kill -l                    # List all signals
trap -l                    # List with numbers
```

### Signal Priority

```
1. Try SIGTERM (-15)  ← Graceful, allows cleanup
2. Wait 10-30 seconds
3. Try SIGKILL (-9)   ← Force kill if unresponsive
```

---

## Clean Up

```bash
# Kill any remaining test processes
pkill -f signal-handler
pkill -f simple-server
pkill -f multi-signal
killall sleep 2>/dev/null

# Remove test files
rm -f ~/signal-*.sh
rm -f ~/stubborn.sh
rm -f ~/process-group.sh
rm -f ~/timeout-demo.sh
rm -f ~/signal-reference.txt
rm -f /tmp/signal-*
rm -f /tmp/server-config.txt
rm -f /tmp/multi-sig-*
```

---

## Additional Resources

- **Signal man page**: `man 7 signal` - Complete signal reference
- **kill command**: `man kill` - Send signals to processes
- **trap built-in**: `help trap` - Bash signal handling
- **Process signals**: https://www.gnu.org/software/libc/manual/html_node/Signal-Handling.html

---

**Next Lab**: [Lab 04 - Job Control](lab04-job-control.md)

**Previous Lab**: [Lab 02 - Systemd Service Management](lab02-systemd.md)
