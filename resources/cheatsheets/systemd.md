# systemd Cheatsheet

## Service Management

### Basic Service Commands

```bash
# Start/Stop/Restart service
systemctl start service_name
systemctl stop service_name
systemctl restart service_name
systemctl reload service_name       # Reload config without restart

# Enable/Disable service (start on boot)
systemctl enable service_name
systemctl disable service_name
systemctl enable --now service_name  # Enable and start

# Check service status
systemctl status service_name
systemctl is-active service_name
systemctl is-enabled service_name
systemctl is-failed service_name
```

### List Services

```bash
systemctl list-units --type=service              # All services
systemctl list-units --type=service --all        # Including inactive
systemctl list-units --type=service --state=running
systemctl list-units --type=service --state=failed

# List unit files
systemctl list-unit-files --type=service
systemctl list-unit-files --type=service --state=enabled
```

## Unit File Locations

```
/etc/systemd/system/          # System administrator units (priority)
/run/systemd/system/          # Runtime units
/lib/systemd/system/          # Installed package units
/usr/lib/systemd/system/      # Installed package units (alternative)
```

## Creating a Service Unit

### Basic Service Template

```ini
# /etc/systemd/system/myapp.service
[Unit]
Description=My Application Service
Documentation=https://example.com/docs
After=network.target
Requires=network.target

[Service]
Type=simple
User=appuser
Group=appgroup
WorkingDirectory=/opt/myapp
ExecStart=/opt/myapp/bin/start.sh
ExecStop=/opt/myapp/bin/stop.sh
ExecReload=/bin/kill -HUP $MAINPID
Restart=on-failure
RestartSec=5s

# Environment
Environment="NODE_ENV=production"
EnvironmentFile=/etc/myapp/config

# Limits
LimitNOFILE=65535
LimitNPROC=4096

[Install]
WantedBy=multi-user.target
```

### Service Types

| Type | Description |
|------|-------------|
| simple | Main process doesn't fork (default) |
| forking | Main process forks, parent exits |
| oneshot | Process must exit before starting next |
| dbus | Service acquires D-Bus name |
| notify | Service sends notification when ready |
| idle | Delays execution until other jobs complete |

### Restart Options

| Restart | Description |
|---------|-------------|
| no | Don't restart (default) |
| always | Always restart |
| on-success | Restart on clean exit |
| on-failure | Restart on failure |
| on-abnormal | Restart on crash/timeout |
| on-abort | Restart on unclean signal |

## Managing Units

```bash
# Reload systemd configuration
systemctl daemon-reload

# Edit unit file
systemctl edit service_name          # Create override
systemctl edit --full service_name   # Edit entire file

# View unit file
systemctl cat service_name

# Show unit dependencies
systemctl list-dependencies service_name
systemctl list-dependencies --reverse service_name

# Mask/Unmask (prevent starting)
systemctl mask service_name
systemctl unmask service_name
```

## Targets (Runlevels)

### Common Targets

| Target | SysV Runlevel | Description |
|--------|---------------|-------------|
| poweroff.target | 0 | Shut down |
| rescue.target | 1 | Single user mode |
| multi-user.target | 3 | Multi-user, no GUI |
| graphical.target | 5 | Multi-user with GUI |
| reboot.target | 6 | Reboot |

### Target Commands

```bash
# Get current target
systemctl get-default

# Set default target
systemctl set-default multi-user.target
systemctl set-default graphical.target

# Change to target
systemctl isolate multi-user.target
systemctl isolate rescue.target

# List targets
systemctl list-units --type=target
```

## Timers (Cron Alternative)

### Create Timer

```ini
# /etc/systemd/system/backup.timer
[Unit]
Description=Backup Timer
Requires=backup.service

[Timer]
OnCalendar=daily
OnCalendar=Mon *-*-* 04:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

```ini
# /etc/systemd/system/backup.service
[Unit]
Description=Backup Service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/backup.sh
```

### Timer Options

| Option | Description |
|--------|-------------|
| OnBootSec | Time after boot |
| OnActiveSec | Time after timer activation |
| OnStartupSec | Time after systemd startup |
| OnUnitActiveSec | Time after service last activated |
| OnUnitInactiveSec | Time after service last deactivated |
| OnCalendar | Calendar-based (like cron) |

### Calendar Examples

```
OnCalendar=*-*-* 04:00:00          # Daily at 4 AM
OnCalendar=Mon *-*-* 09:00:00      # Every Monday at 9 AM
OnCalendar=Mon..Fri *-*-* 10:00:00 # Weekdays at 10 AM
OnCalendar=*-*-1 02:00:00          # 1st of month at 2 AM
OnCalendar=hourly                   # Every hour
OnCalendar=daily                    # Every day
OnCalendar=weekly                   # Every week
OnCalendar=monthly                  # Every month
```

### Manage Timers

```bash
# List timers
systemctl list-timers
systemctl list-timers --all

# Enable and start timer
systemctl enable --now backup.timer

# Check next run
systemctl list-timers backup.timer

# Test calendar spec
systemd-analyze calendar "Mon *-*-* 04:00:00"
```

## Logging with journalctl

### View Logs

```bash
# Recent logs
journalctl

# Follow logs (like tail -f)
journalctl -f

# Service-specific logs
journalctl -u service_name
journalctl -u service_name -f

# Since/Until
journalctl --since "2024-01-01"
journalctl --since "1 hour ago"
journalctl --until "2024-01-31"
journalctl --since "10:00" --until "11:00"

# By priority
journalctl -p err           # Error and above
journalctl -p warning       # Warning and above
journalctl -p 3             # 0=emerg, 1=alert, 2=crit, 3=err

# Boot logs
journalctl -b               # Current boot
journalctl -b -1            # Previous boot
journalctl --list-boots     # All boots

# Kernel messages
journalctl -k
journalctl -k -b

# Specific user
journalctl _UID=1000

# Reverse order (newest first)
journalctl -r

# Show specific number of lines
journalctl -n 50            # Last 50 lines
journalctl -u nginx -n 100

# Output formats
journalctl -o json          # JSON format
journalctl -o json-pretty   # Pretty JSON
journalctl -o verbose       # All fields
journalctl -o cat           # Just messages
```

### Journal Management

```bash
# Disk usage
journalctl --disk-usage

# Vacuum (clean old logs)
journalctl --vacuum-time=2weeks
journalctl --vacuum-size=500M

# Verify integrity
journalctl --verify

# Configuration
/etc/systemd/journald.conf
```

## Resource Control (cgroups)

### CPU and Memory Limits

```ini
[Service]
# CPU
CPUQuota=50%                    # Limit to 50% of one CPU
CPUShares=1024                   # Relative CPU weight

# Memory
MemoryLimit=512M
MemoryHigh=400M                  # Throttle above this
MemoryMax=512M                   # Hard limit

# I/O
IOWeight=100                     # Relative I/O weight
IOReadBandwidthMax=/dev/sda 10M  # Max read speed
```

### View Resource Usage

```bash
systemd-cgtop                    # Top-like resource view
systemctl status service_name    # Shows resource usage
```

## System Control

### Power Management

```bash
systemctl poweroff              # Shut down
systemctl reboot                # Reboot
systemctl suspend               # Suspend
systemctl hibernate             # Hibernate
systemctl hybrid-sleep          # Hybrid sleep
```

### System State

```bash
systemctl is-system-running     # Check system state
systemctl rescue                # Enter rescue mode
systemctl emergency             # Enter emergency mode
```

## Socket Activation

### Socket Unit

```ini
# /etc/systemd/system/myapp.socket
[Unit]
Description=My App Socket

[Socket]
ListenStream=0.0.0.0:8080
Accept=no

[Install]
WantedBy=sockets.target
```

```ini
# /etc/systemd/system/myapp.service
[Unit]
Description=My App Service

[Service]
ExecStart=/usr/bin/myapp
StandardInput=socket
```

```bash
# Enable socket
systemctl enable --now myapp.socket

# Service starts automatically on connection
```

## Path Activation

```ini
# /etc/systemd/system/watchdir.path
[Unit]
Description=Watch Directory

[Path]
PathModified=/srv/data
Unit=process-data.service

[Install]
WantedBy=multi-user.target
```

## Troubleshooting

### Debug Service

```bash
# Detailed status
systemctl status service_name -l --no-pager

# Check for errors
journalctl -u service_name -p err

# Test service file syntax
systemd-analyze verify service_name.service

# See what would start
systemctl list-dependencies service_name

# Check startup time
systemd-analyze blame
systemd-analyze critical-chain

# Get service properties
systemctl show service_name
```

### Common Issues

```bash
# Service fails to start
journalctl -u service_name -n 50

# Dependency issues
systemctl list-dependencies service_name --all

# Permission denied
# Check User= in service file
# Check file permissions in ExecStart

# Service doesn't restart
# Check Restart= in [Service]

# Changes not taking effect
systemctl daemon-reload
```

## Quick Commands Reference

| Command | Description |
|---------|-------------|
| `systemctl start NAME` | Start service |
| `systemctl stop NAME` | Stop service |
| `systemctl restart NAME` | Restart service |
| `systemctl status NAME` | Service status |
| `systemctl enable NAME` | Enable at boot |
| `systemctl disable NAME` | Disable at boot |
| `systemctl reload NAME` | Reload config |
| `systemctl daemon-reload` | Reload systemd |
| `journalctl -u NAME` | View service logs |
| `journalctl -f` | Follow logs |

## Best Practices

1. **Always use `daemon-reload`** after editing unit files
2. **Use `systemctl edit`** to create overrides instead of editing directly
3. **Enable services** with `--now` to start immediately
4. **Set proper `User=` and `Group=`** for security
5. **Use `Restart=on-failure`** for production services
6. **Add resource limits** to prevent resource exhaustion
7. **Document services** with `Description=` and `Documentation=`
8. **Use timers** instead of cron for better integration
9. **Check logs** with `journalctl -u service` for debugging
10. **Test changes** in non-production first

---

**Remember**: systemd is the modern init system - learn it well!
