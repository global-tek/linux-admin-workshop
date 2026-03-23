# Lab 02: Systemd Service Management

## Objective

Master systemd service management, understand service units, create custom services, manage service dependencies, analyze service status, and troubleshoot service issues using systemctl and journalctl.

**Estimated Time**: 60 minutes

---

## Prerequisites

- Understanding of processes and daemons
- Basic command-line skills
- Sudo privileges
- Completion of previous process labs

---

## Part 1: Understanding Systemd

### Exercise 1.1: What is Systemd?

```bash
# Systemd is the init system (PID 1) on modern Linux
ps -p 1

# Show systemd version
systemctl --version

# Systemd manages:
# - Services (daemons)
# - Sockets
# - Devices
# - Mount points
# - Timers (like cron jobs)
# - And more...
```

### Exercise 1.2: Unit Types

```bash
# List all unit types
systemctl list-units --all --type help

# Common unit types:
# .service  - System services
# .socket   - IPC sockets
# .target   - Groups of units
# .timer    - Scheduled tasks
# .mount    - Mount points
# .device   - Hardware devices

# Count units by type
systemctl list-units --type=service --all | wc -l
systemctl list-units --type=timer --all | wc -l
```

### Exercise 1.3: Service States

```bash
# Possible service states:
# active (running)     - Service is running
# active (exited)      - One-time service completed
# active (waiting)     - Service is active but waiting
# inactive (dead)      - Service is stopped
# failed               - Service failed to start

# View services by state
systemctl list-units --type=service --state=running
systemctl list-units --type=service --state=failed
```

---

## Part 2: Managing Services

### Exercise 2.1: View Service Status

```bash
# Check specific service
systemctl status ssh

# Shows:
# - Current status (active/inactive/failed)
# - PID
# - Memory usage
# - Recent log entries
# - Since when it's been running

# Check multiple services
systemctl status ssh cron systemd-timesyncd
```

### Exercise 2.2: Start and Stop Services

```bash
# Stop a service
sudo systemctl stop cron

# Verify it's stopped
systemctl status cron | grep Active

# Start the service
sudo systemctl start cron

# Verify it's running
systemctl status cron | grep Active

# Restart a service (stop then start)
sudo systemctl restart cron

# Reload configuration without restarting
sudo systemctl reload ssh  # If service supports it
```

### Exercise 2.3: Enable and Disable Services

```bash
# Enable = start automatically at boot
# Disable = don't start at boot

# Check if service is enabled
systemctl is-enabled ssh

# Disable service (won't start at boot)
sudo systemctl disable cron

# Verify
systemctl is-enabled cron

# Enable service
sudo systemctl enable cron

# Enable and start in one command
sudo systemctl enable --now cron

# Disable and stop in one command
# sudo systemctl disable --now cron
```

### Exercise 2.4: Mask and Unmask Services

```bash
# Mask = completely prevent service from starting
# Useful for security or conflicts

# Mask a service
sudo systemctl mask bluetooth

# Try to start it (will fail)
sudo systemctl start bluetooth

# Check status
systemctl status bluetooth

# Unmask
sudo systemctl unmask bluetooth
```

---

## Part 3: Service Information

### Exercise 3.1: List All Services

```bash
# List all services
systemctl list-units --type=service

# List all services (including inactive)
systemctl list-units --type=service --all

# List only running services
systemctl list-units --type=service --state=running

# List only failed services
systemctl list-units --type=service --state=failed
```

### Exercise 3.2: Show Service Details

```bash
# Show full service details
systemctl show ssh

# Show specific properties
systemctl show ssh --property=MainPID
systemctl show ssh --property=ExecStart
systemctl show ssh --property=MemoryCurrent

# Show as JSON (for scripting)
systemctl show ssh --output=json-pretty | head -20
```

### Exercise 3.3: View Service Dependencies

```bash
# What does this service require?
systemctl list-dependencies ssh

# Reverse: what requires this service?
systemctl list-dependencies ssh --reverse

# Show all dependency levels
systemctl list-dependencies ssh --all

# Just immediate dependencies
systemctl list-dependencies ssh --no-pager | head -15
```

### Exercise 3.4: Find Service Unit Files

```bash
# Where is the unit file?
systemctl cat ssh

# Shows the actual unit file content

# Find unit file location
systemctl show ssh --property=FragmentPath

# List all unit file locations
systemctl show ssh --property=FragmentPath,DropInPaths
```

---

## Part 4: Service Logs with Journalctl

### Exercise 4.1: View Service Logs

```bash
# View logs for a service
sudo journalctl -u ssh

# Last 50 lines
sudo journalctl -u ssh -n 50

# Follow logs in real-time (like tail -f)
sudo journalctl -u ssh -f

# Press Ctrl+C to stop following

# Logs since yesterday
sudo journalctl -u ssh --since yesterday

# Logs from the last hour
sudo journalctl -u ssh --since "1 hour ago"
```

### Exercise 4.2: Advanced Log Filtering

```bash
# Logs from specific time range
sudo journalctl -u ssh --since "2024-01-01" --until "2024-01-02"

# Priority levels (emerg, alert, crit, err, warning, notice, info, debug)
sudo journalctl -u ssh -p err

# Only errors and above
sudo journalctl -u ssh -p err..emerg

# Combine service and time
sudo journalctl -u ssh --since "10 minutes ago" -p warning
```

### Exercise 4.3: Log Output Formats

```bash
# Different output formats
sudo journalctl -u ssh -n 5 -o short          # Default
sudo journalctl -u ssh -n 5 -o verbose        # All fields
sudo journalctl -u ssh -n 5 -o json           # JSON format
sudo journalctl -u ssh -n 5 -o json-pretty    # Readable JSON
sudo journalctl -u ssh -n 5 -o cat            # Just the message

# For scripting
sudo journalctl -u ssh -n 5 -o json | jq '.MESSAGE'
```

### Exercise 4.4: Service Boot Analysis

```bash
# Show logs from current boot
sudo journalctl -u ssh -b

# Show logs from previous boot
sudo journalctl -u ssh -b -1

# List available boots
sudo journalctl --list-boots

# Show when service started in current boot
sudo journalctl -u ssh -b | grep -i "started\|starting" | head -1
```

---

## Part 5: Creating Custom Services

### Exercise 5.1: Simple Service Unit

```bash
# Create a simple script to run as a service
cat > ~/my-service.sh << 'EOF'
#!/bin/bash
echo "Service started at $(date)"

while true; do
    echo "Service running: $(date)" >> /tmp/my-service.log
    sleep 10
done
EOF

chmod +x ~/my-service.sh

# Test the script
~/my-service.sh &
SERVICE_PID=$!
sleep 5
tail /tmp/my-service.log
kill $SERVICE_PID
rm /tmp/my-service.log
```

### Exercise 5.2: Create Service Unit File

```bash
# Create systemd unit file
sudo tee /etc/systemd/system/my-service.service > /dev/null << EOF
[Unit]
Description=My Custom Service
After=network.target

[Service]
Type=simple
ExecStart=$HOME/my-service.sh
Restart=on-failure
RestartSec=5s
User=$USER

[Install]
WantedBy=multi-user.target
EOF

# Reload systemd to recognize new service
sudo systemctl daemon-reload

# Check if service is recognized
systemctl status my-service
```

### Exercise 5.3: Manage Custom Service

```bash
# Start the service
sudo systemctl start my-service

# Check status
systemctl status my-service

# View logs
sudo journalctl -u my-service -n 20

# Check the log file
tail /tmp/my-service.log

# Enable for auto-start
sudo systemctl enable my-service

# Stop the service
sudo systemctl stop my-service
```

### Exercise 5.4: Service with Environment Variables

```bash
# Create improved service with environment file
cat > ~/my-service-v2.sh << 'EOF'
#!/bin/bash
echo "Service: $SERVICE_NAME started at $(date)"
echo "Interval: $LOG_INTERVAL seconds"

while true; do
    echo "[$SERVICE_NAME] $(date): Counter=$COUNTER" >> /tmp/my-service.log
    COUNTER=$((COUNTER + 1))
    sleep $LOG_INTERVAL
done
EOF

chmod +x ~/my-service-v2.sh

# Create environment file
sudo tee /etc/my-service.env > /dev/null << EOF
SERVICE_NAME=MyAwesomeService
LOG_INTERVAL=5
COUNTER=0
EOF

# Update service unit
sudo tee /etc/systemd/system/my-service-v2.service > /dev/null << EOF
[Unit]
Description=My Custom Service V2
After=network.target

[Service]
Type=simple
ExecStart=$HOME/my-service-v2.sh
EnvironmentFile=/etc/my-service.env
Restart=always
RestartSec=3s
User=$USER

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl start my-service-v2
sleep 15
sudo journalctl -u my-service-v2 -n 10
tail /tmp/my-service.log
sudo systemctl stop my-service-v2
```

---

## Part 6: Service Types and Restart Policies

### Exercise 6.1: Service Types

```bash
# Type=simple (default) - Process doesn't fork
# Type=forking - Process forks (traditional daemon)
# Type=oneshot - Runs once and exits
# Type=notify - Service signals when ready

# Create oneshot service
sudo tee /etc/systemd/system/backup-check.service > /dev/null << 'EOF'
[Unit]
Description=Check Backup Status

[Service]
Type=oneshot
ExecStart=/bin/echo "Backup check completed at $(date)"
User=root

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl start backup-check
systemctl status backup-check
```

### Exercise 6.2: Restart Policies

```bash
# Restart options:
# no          - Never restart
# on-success  - Restart only if exits successfully
# on-failure  - Restart only on failure
# on-abnormal - Restart on abnormal exit
# always      - Always restart

# Create service that fails
cat > ~/failing-service.sh << 'EOF'
#!/bin/bash
echo "Starting service..."
sleep 5
echo "Exiting with error!"
exit 1
EOF

chmod +x ~/failing-service.sh

sudo tee /etc/systemd/system/restart-test.service > /dev/null << EOF
[Unit]
Description=Restart Test Service

[Service]
Type=simple
ExecStart=$HOME/failing-service.sh
Restart=on-failure
RestartSec=5s
StartLimitBurst=3
StartLimitIntervalSec=30s
User=$USER
EOF

sudo systemctl daemon-reload
sudo systemctl start restart-test

# Watch it fail and restart
sleep 20
systemctl status restart-test
sudo journalctl -u restart-test -n 30

# It will try 3 times then give up
sudo systemctl stop restart-test
```

---

## Part 7: Timers (Alternative to Cron)

### Exercise 7.1: Create Timer Unit

```bash
# Create service to run periodically
sudo tee /etc/systemd/system/hello-timer.service > /dev/null << 'EOF'
[Unit]
Description=Hello Timer Service

[Service]
Type=oneshot
ExecStart=/bin/echo "Hello from timer at $(date)"
EOF

# Create corresponding timer
sudo tee /etc/systemd/system/hello-timer.timer > /dev/null << 'EOF'
[Unit]
Description=Run Hello Every Minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min

[Install]
WantedBy=timers.target
EOF

sudo systemctl daemon-reload
```

### Exercise 7.2: Manage Timers

```bash
# Start and enable timer
sudo systemctl start hello-timer.timer
sudo systemctl enable hello-timer.timer

# List all timers
systemctl list-timers

# Check timer status
systemctl status hello-timer.timer

# See when it will run next
systemctl list-timers hello-timer.timer

# Watch logs
sudo journalctl -u hello-timer.service -f

# Press Ctrl+C after seeing a few executions

# Stop timer
sudo systemctl stop hello-timer.timer
sudo systemctl disable hello-timer.timer
```

---

## Challenge Exercises

### Challenge 1: Service Monitor Dashboard

Create a comprehensive service monitoring script.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

monitor_services() {
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║            Systemd Service Monitor Dashboard                ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo ""
    
    # System uptime
    echo "📊 System Status:"
    echo "   Uptime: $(uptime -p)"
    echo "   Systemd version: $(systemctl --version | head -1 | awk '{print $2}')"
    echo ""
    
    # Total services
    total_services=$(systemctl list-units --type=service --all --no-pager | grep "loaded" | wc -l)
    running_services=$(systemctl list-units --type=service --state=running --no-pager | grep "loaded" | wc -l)
    failed_services=$(systemctl list-units --type=service --state=failed --no-pager | grep "loaded" | wc -l)
    
    echo "🔧 Service Summary:"
    echo "   Total services: $total_services"
    echo "   Running: $running_services"
    echo "   Failed: $failed_services"
    echo ""
    
    # Failed services
    if [ $failed_services -gt 0 ]; then
        echo "❌ Failed Services:"
        systemctl list-units --type=service --state=failed --no-pager | grep "loaded" | \
            awk '{print "   • " $1}' | sed 's/.service//'
        echo ""
    fi
    
    # Recently restarted
    echo "🔄 Recently Restarted (last hour):"
    sudo journalctl --since "1 hour ago" | grep -i "started\|stopped" | \
        grep ".service" | tail -5 | while read line; do
            echo "   $line"
        done
    echo ""
    
    # Memory usage by services (top 5)
    echo "💾 Top 5 Memory Consumers:"
    systemctl status | grep -E "\.service.*running" | awk '{print $2}' | \
        while read svc; do
            mem=$(systemctl show "$svc" --property=MemoryCurrent --value 2>/dev/null)
            if [ ! -z "$mem" ] && [ "$mem" != "18446744073709551615" ] && [ "$mem" != "0" ]; then
                mem_mb=$((mem / 1024 / 1024))
                echo "$mem_mb MB|$svc"
            fi
        done | sort -rn | head -5 | while IFS="|" read mem svc; do
            echo "   $mem | ${svc%.service}"
        done
    echo ""
    
    # Critical services check
    echo "✓ Critical Services Check:"
    critical_services=("ssh" "cron" "systemd-journald" "systemd-logind")
    
    for svc in "${critical_services[@]}"; do
        if systemctl is-active --quiet "$svc"; then
            echo "   ✓ $svc"
        else
            echo "   ✗ $svc (NOT RUNNING)"
        fi
    done
    echo ""
    
    # Enabled but not running
    echo "⚠️  Enabled but Not Running:"
    comm -23 \
        <(systemctl list-unit-files --type=service --state=enabled --no-pager | awk '{print $1}' | grep -v "^$" | sed 's/.service$//' | sort) \
        <(systemctl list-units --type=service --state=running --no-pager | awk '{print $1}' | sed 's/.service$//' | sort) | \
        head -5 | while read svc; do
            echo "   • $svc"
        done
    echo ""
}

watch_service() {
    local service="$1"
    
    echo "Watching $service (Ctrl+C to stop)..."
    echo ""
    
    while true; do
        clear
        systemctl status "$service"
        echo ""
        echo "─── Latest Logs ───"
        sudo journalctl -u "$service" -n 10 --no-pager
        sleep 2
    done
}

case "${1:-monitor}" in
    monitor)
        monitor_services
        ;;
    watch)
        if [ -z "$2" ]; then
            echo "Usage: $0 watch <service-name>"
            exit 1
        fi
        watch_service "$2"
        ;;
    *)
        echo "Usage: $0 {monitor|watch} [service-name]"
        ;;
esac
```
</details>

### Challenge 2: Service Deployment Tool

Create a tool to easily deploy and manage custom services.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

create_service() {
    local name="$1"
    local script="$2"
    local description="$3"
    
    if [ ! -f "$script" ]; then
        echo "Error: Script not found: $script"
        return 1
    fi
    
    # Make script executable
    chmod +x "$script"
    
    # Create service unit
    sudo tee "/etc/systemd/system/${name}.service" > /dev/null << EOF
[Unit]
Description=${description:-Custom Service: $name}
After=network.target

[Service]
Type=simple
ExecStart=$(realpath $script)
Restart=on-failure
RestartSec=5s
User=$USER

[Install]
WantedBy=multi-user.target
EOF
    
    # Reload systemd
    sudo systemctl daemon-reload
    
    echo "✓ Service created: $name"
    echo "  Start: sudo systemctl start $name"
    echo "  Enable: sudo systemctl enable $name"
    echo "  Status: systemctl status $name"
}

remove_service() {
    local name="$1"
    
    # Stop and disable
    sudo systemctl stop "$name" 2>/dev/null
    sudo systemctl disable "$name" 2>/dev/null
    
    # Remove unit file
    sudo rm "/etc/systemd/system/${name}.service" 2>/dev/null
    
    # Reload
    sudo systemctl daemon-reload
    
    echo "✓ Service removed: $name"
}

list_custom_services() {
    echo "=== Custom Services ===" 
    echo ""
    
    ls /etc/systemd/system/*.service 2>/dev/null | while read unit; do
        name=$(basename "$unit" .service)
        
        # Skip system services (heuristic: check if created by user)
        if sudo grep -q "User=$USER" "$unit" 2>/dev/null; then
            status=$(systemctl is-active "$name" 2>/dev/null || echo "inactive")
            enabled=$(systemctl is-enabled "$name" 2>/dev/null || echo "disabled")
            
            echo "Service: $name"
            echo "  Status: $status"
            echo "  Enabled: $enabled"
            echo "  File: $unit"
            echo ""
        fi
    done
}

case "${1:-list}" in
    create)
        if [ $# -lt 3 ]; then
            echo "Usage: $0 create <service-name> <script-path> <description>"
            echo ""
            echo "Example:"
            echo "  $0 create my-app /home/user/app.sh 'My Application Service'"
            exit 1
        fi
        create_service "$2" "$3" "$4"
        ;;
    remove)
        if [ -z "$2" ]; then
            echo "Usage: $0 remove <service-name>"
            exit 1
        fi
        remove_service "$2"
        ;;
    list)
        list_custom_services
        ;;
    *)
        echo "Usage: $0 {create|remove|list}"
        ;;
esac
```
</details>

### Challenge 3: Service Dependency Visualizer

Create a tool to visualize service dependencies.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

show_dependencies() {
    local service="$1"
    local indent="${2:-}"
    local seen="${3:-}"
    
    # Prevent infinite recursion
    if echo "$seen" | grep -q "|$service|"; then
        return
    fi
    
    seen="${seen}|${service}|"
    
    echo "${indent}${service}"
    
    # Limit depth
    if [ ${#indent} -gt 12 ]; then
        return
    fi
    
    # Get dependencies
    systemctl list-dependencies "$service" --plain --no-pager 2>/dev/null | \
        grep "\.service$\|\.target$" | head -5 | while read dep; do
            show_dependencies "$dep" "${indent}  " "$seen"
        done
}

analyze_service() {
    local service="$1"
    
    echo "╔════════════════════════════════════════════════════╗"
    echo "║  Service Dependency Analysis: $service"
    echo "╚════════════════════════════════════════════════════╝"
    echo ""
    
    # Forward dependencies
    echo "📥 What This Service Requires:"
    echo "────────────────────────────────"
    show_dependencies "$service" "  "
    echo ""
    
    # Reverse dependencies
    echo "📤 What Requires This Service:"
    echo "────────────────────────────────"
    systemctl list-dependencies "$service" --reverse --plain --no-pager 2>/dev/null | \
        grep "\.service$" | head -10 | while read dep; do
            echo "  ← $dep"
        done
    echo ""
    
    # Ordering
    echo "⏱️  Ordering:"
    echo "────────────"
    after=$(systemctl show "$service" --property=After --value)
    before=$(systemctl show "$service" --property=Before --value)
    
    if [ ! -z "$after" ]; then
        echo "  After: $after"
    fi
    
    if [ ! -z "$before" ]; then
        echo "  Before: $before"
    fi
    echo ""
}

if [ -z "$1" ]; then
    echo "Usage: $0 <service-name>"
    echo ""
    echo "Example:"
    echo "  $0 ssh"
    exit 1
fi

analyze_service "$1"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] View service status with systemctl status
- [ ] Start, stop, and restart services
- [ ] Enable and disable services for boot
- [ ] Mask and unmask services
- [ ] View service logs with journalctl
- [ ] Filter logs by time, priority, and service
- [ ] List service dependencies
- [ ] Create custom service unit files
- [ ] Use environment files with services
- [ ] Configure service restart policies
- [ ] Create and manage systemd timers
- [ ] Troubleshoot failed services

---

## Quick Reference

### Basic Service Management
```bash
systemctl status service        # View status
systemctl start service         # Start service
systemctl stop service          # Stop service
systemctl restart service       # Restart service
systemctl enable service        # Enable at boot
systemctl disable service       # Disable at boot
systemctl mask service          # Prevent starting
```

### Service Information
```bash
systemctl list-units --type=service      # List services
systemctl show service                   # Show properties
systemctl cat service                    # Show unit file
systemctl list-dependencies service      # Show dependencies
```

### Logs
```bash
journalctl -u service                        # Service logs
journalctl -u service -f                     # Follow logs
journalctl -u service --since "1 hour ago"   # Time filter
journalctl -u service -p err                 # Priority filter
```

### Managing Units
```bash
sudo systemctl daemon-reload     # Reload unit files
sudo systemctl reset-failed      # Clear failed state
```

---

## Cleanup

```bash
# Stop and remove custom services
sudo systemctl stop my-service my-service-v2 restart-test hello-timer.timer 2>/dev/null
sudo systemctl disable my-service my-service-v2 restart-test hello-timer.timer 2>/dev/null

# Remove unit files
sudo rm /etc/systemd/system/my-service.service 2>/dev/null
sudo rm /etc/systemd/system/my-service-v2.service 2>/dev/null
sudo rm /etc/systemd/system/restart-test.service 2>/dev/null
sudo rm /etc/systemd/system/hello-timer.* 2>/dev/null
sudo rm /etc/systemd/system/backup-check.service 2>/dev/null

# Remove scripts and files
rm ~/my-service.sh ~/my-service-v2.sh ~/failing-service.sh 2>/dev/null
sudo rm /etc/my-service.env 2>/dev/null
rm /tmp/my-service.log 2>/dev/null

# Reload systemd
sudo systemctl daemon-reload
```

---

## Key Takeaways

1. **Systemd** is the modern init system and service manager
2. **systemctl** manages services (start, stop, enable, disable)
3. **journalctl** views service logs with powerful filtering
4. **Unit files** define service behavior and dependencies
5. **Enable vs Start**: enable = auto-start at boot, start = run now
6. **Mask** prevents a service from being started at all
7. **timers** are the systemd alternative to cron jobs
8. **daemon-reload** required after editing unit files
9. Service **dependencies** control startup order
10. Custom services should use **Type=simple** or **Type=forking**

**Next Lab**: [Lab 03 - Process Signals and Job Control](lab03-signals.md)
