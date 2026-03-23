# Lab 04: System Auditing

## Objectives
- Configure Linux audit framework (auditd)
- Create audit rules for file and syscall monitoring
- Analyze audit logs
- Implement compliance auditing
- Generate audit reports

## Prerequisites
- Root/sudo access
- Understanding of Linux security
- Familiarity with systemd

## Estimated Time
75 minutes

## Part 1: Audit Daemon Setup

### 1.1 Installing and Configuring auditd

```bash
# Create lab directory
mkdir -p ~/audit-lab
cd ~/audit-lab

# Check audit status
cat > check-audit.sh << 'EOF'
#!/bin/bash

echo "=== Audit System Status ==="

if command -v auditctl &> /dev/null; then
    echo "1. Audit service status:"
    sudo systemctl status auditd | grep -E "Active|Loaded"
    
    echo -e "\n2. Audit version:"
    auditctl -v
    
    echo -e "\n3. Current audit rules:"
    sudo auditctl -l
    
    echo -e "\n4. Audit statistics:"
    sudo auditctl -s
    
    echo -e "\n5. Audit log location:"
    ls -lh /var/log/audit/audit.log
else
    echo "auditd not installed"
    echo "Install: sudo apt-get install auditd audispd-plugins"
    echo "  or: sudo yum install audit audit-libs"
fi

EOF

chmod +x check-audit.sh
./check-audit.sh
```

### 1.2 Audit Configuration

```bash
cat > configure-audit.sh << 'EOF'
#!/bin/bash

echo "=== Audit Configuration ==="

echo "1. Main configuration: /etc/audit/auditd.conf"
if [ -f /etc/audit/auditd.conf ]; then
    echo "Key settings:"
    grep -v "^#" /etc/audit/auditd.conf | grep -v "^$" | head -15
fi

echo -e "\n2. Audit rules: /etc/audit/rules.d/"
ls -l /etc/audit/rules.d/ 2>/dev/null || echo "Directory not found"

cat << 'CONFIG'

Key configuration parameters:

log_file = /var/log/audit/audit.log
log_format = RAW
max_log_file = 8            # MB
max_log_file_action = ROTATE
num_logs = 5                # Number of rotated logs
space_left = 75             # MB
space_left_action = SYSLOG
admin_space_left = 50       # MB
disk_full_action = SUSPEND
disk_error_action = SUSPEND

CONFIG

EOF

chmod +x configure-audit.sh
./configure-audit.sh
```

## Part 2: Creating Audit Rules

### 2.1 File Watch Rules

```bash
cat > file-watch-rules.sh << 'EOF'
#!/bin/bash

echo "=== File Watch Audit Rules ==="

cat > file-audit.rules << 'RULES'
# Watch /etc/passwd for any access
-w /etc/passwd -p wa -k passwd_changes

# Watch /etc/shadow
-w /etc/shadow -p wa -k shadow_changes

# Watch /etc/sudoers
-w /etc/sudoers -p wa -k sudoers_changes

# Watch SSH configuration
-w /etc/ssh/sshd_config -p wa -k sshd_config_changes

# Watch audit configuration
-w /etc/audit/ -p wa -k audit_config_changes

# Watch login/logout events
-w /var/log/lastlog -p wa -k logins
-w /var/run/faillock/ -p wa -k logins

# Watch key system directories
-w /bin/ -p wa -k binaries
-w /sbin/ -p wa -k binaries
-w /usr/bin/ -p wa -k binaries
-w /usr/sbin/ -p wa -k binaries

Permissions:
  r = read
  w = write
  x = execute
  a = attribute change

RULES

cat file-audit.rules

echo -e "\nTo load these rules:"
echo "  sudo cp file-audit.rules /etc/audit/rules.d/"
echo "  sudo augenrules --load"
echo "  sudo systemctl restart auditd"

EOF

chmod +x file-watch-rules.sh
./file-watch-rules.sh
```

### 2.2 Syscall Audit Rules

```bash
cat > syscall-audit-rules.sh << 'EOF'
#!/bin/bash

echo "=== Syscall Audit Rules ==="

cat > syscall-audit.rules << 'RULES'
# Capture all executions by specific user
-a always,exit -F arch=b64 -S execve -F uid=1000 -k user_executions

# Monitor all file deletions
-a always,exit -F arch=b64 -S unlink,unlinkat,rename,renameat -k file_deletion

# Monitor permission changes
-a always,exit -F arch=b64 -S chmod,fchmod,fchmodat -k perm_mod
-a always,exit -F arch=b64 -S chown,fchown,lchown,fchownat -k ownership_mod

# Monitor network connections
-a always,exit -F arch=b64 -S socket,connect,accept -k network_connections

# Monitor process creation
-a always,exit -F arch=b64 -S clone,fork,vfork -k process_creation

# Monitor privilege escalation
-a always,exit -F arch=b64 -S setuid,setgid,setreuid,setregid -k privilege_escalation

# Monitor mounts
-a always,exit -F arch=b64 -S mount,umount2 -k mounts

# Monitor kernel module operations
-a always,exit -F arch=b64 -S init_module,delete_module -k kernel_modules

Notes:
  -a: add rule  
  always,exit: always log at syscall exit
  -F: filter
  -S: syscall name
  -k: key for searching

RULES

cat syscall-audit.rules

echo -e "\nCombine with file-audit.rules in /etc/audit/rules.d/"

EOF

chmod +x syscall-audit-rules.sh
./syscall-audit-rules.sh
```

### 2.3 User and Process Monitoring

```bash
cat > user-audit-rules.sh << 'EOF'
#!/bin/bash

echo "=== User and Process Monitoring Rules ==="

cat > user-monitoring.rules << 'RULES'
# Monitor specific user (UID 1000)
-a always,exit -F arch=b64 -F uid=1000 -S all -k user_1000_activity

# Monitor root actions
-a always,exit -F arch=b64 -F euid=0 -S all -k root_actions

# Authentication events
-w /var/log/wtmp -p wa -k logins
-w /var/log/btmp -p wa -k failed_logins
-w /var/run/utmp -p wa -k session

# Sudoer changes
-w /etc/sudoers.d/ -p wa -k sudoers_changes

# User/group changes
-w /etc/group -p wa -k group_changes
-w /etc/gshadow -p wa -k group_changes
-w /etc/security/opasswd -p wa -k password_changes

# Monitor cron
-w /etc/cron.allow -p wa -k cron_changes
-w /etc/cron.deny -p wa -k cron_changes
-w /etc/cron.d/ -p wa -k cron_changes
-w /etc/cron.daily/ -p wa -k cron_changes
-w /etc/cron.hourly/ -p wa -k cron_changes
-w /etc/cron.monthly/ -p wa -k cron_changes
-w /etc/cron.weekly/ -p wa -k cron_changes
-w /etc/crontab -p wa -k cron_changes

RULES

cat user-monitoring.rules

EOF

chmod +x user-audit-rules.sh
./user-audit-rules.sh
```

## Part 3: Searching Audit Logs

### 3.1 Using ausearch

```bash
cat > search-audit-logs.sh << 'EOF'
#!/bin/bash

echo "=== Searching Audit Logs with ausearch ==="

cat << 'EXAMPLES'
ausearch Examples:

1. Search by key:
   sudo ausearch -k passwd_changes

2. Search by user ID:
   sudo ausearch -ui 1000

3. Search recent events (last 10 minutes):
   sudo ausearch -ts recent

4. Search  by date/time:
   sudo ausearch -ts today
   sudo ausearch -ts yesterday
   sudo ausearch -ts 10/24/2024 12:00:00
   sudo ausearch -ts '10/24/2024 12:00:00' -te '10/24/2024 18:00:00'

5. Search by process ID:
   sudo ausearch -p 1234

6. Search by syscall:
   sudo ausearch -sc execve

7. Search by message type:
   sudo ausearch -m USER_LOGIN

8. Search for failures:
   sudo ausearch --success no

9. Interpret raw logs:
   sudo ausearch -i -k file_deletion

10. Output to file:
    sudo ausearch -k root_actions > root_activity.log

EXAMPLES

echo "Sample searches:"

echo -e "\n1. Recent events:"
sudo ausearch -ts recent 2>/dev/null | head -20 || echo "No recent events or insufficient permissions"

echo -e "\n2. Command executions:"
sudo ausearch -sc execve -i 2>/dev/null | head -20 || echo "No execve events"

EOF

chmod +x search-audit-logs.sh
./search-audit-logs.sh
```

### 3.2 Using aureport

```bash
cat > audit-reports.sh << 'EOF'
#!/bin/bash

echo "=== Generating Audit Reports with aureport ==="

cat << 'EXAMPLES'
aureport Examples:

1. Summary report:
   sudo aureport

2. Authentication report:
   sudo aureport --auth

3. Failed login attempts:
   sudo aureport --login --failed

4. File access report:
   sudo aureport -f

5. Executable report:
   sudo aureport -x

6. User report:
   sudo aureport -u

7. Process report:
   sudo aureport --exe

8. Time-based report:
   sudo aureport --start today --end now

9. Successful events:
   sudo aureport --success

10. Summary by key:
    sudo aureport -k

EXAMPLES

echo "Sample reports:"

echo -e "\n1. Summary:"
sudo aureport 2>/dev/null | head -30 || echo "Insufficient permissions"

echo -e "\n2. Failed events:"
sudo aureport --failed 2>/dev/null | head -20 || echo "No failed events"

EOF

chmod +x audit-reports.sh
./audit-reports.sh
```

## Part 4: Real-World Monitoring

### 4.1 Compliance Monitoring

```bash
cat > compliance-rules.sh << 'EOF'
#!/bin/bash

echo "=== PCI-DSS / Security Compliance Rules ==="

cat > compliance.rules << 'RULES'
## PCI-DSS Security Compliance Audit Rules

# 10.2.1 - All individual user accesses
-a always,exit -F arch=b64 -S all -F uid>=1000 -F uid!=4294967295 -k user_access

# 10.2.2 - All actions with root privileges
-a always,exit -F arch=b64 -F euid=0 -S all -k root_commands

# 10.2.3 - Access to audit trails
-w /var/log/audit/ -p wa -k audit_log_access

# 10.2.4 - Invalid logical access attempts
-w /var/log/faillog -p wa -k failed_access
-w /var/log/tallylog -p wa -k failed_access

# 10.2.5 - Changes to identification and authentication
-w /etc/passwd -p wa -k identity_changes
-w /etc/shadow -p wa -k identity_changes
-w /etc/group -p wa -k identity_changes
-w /etc/gshadow -p wa -k identity_changes

# 10.2.6 - Initialization of audit logs
-w /etc/audit/ -p wa -k audit_config

# 10.2.7 - Creation and deletion of system-level objects
-a always,exit -F arch=b64 -S unlink,rmdir,rename -k object_deletion
-a always,exit -F arch=b64 -S mkdir,creat,open -k object_creation

# Network configuration changes
-w /etc/hosts -p wa -k network_config
-w /etc/network/ -p wa -k network_config
-w /etc/sysconfig/network -p wa -k network_config

# Time changes
-a always,exit -F arch=b64 -S adjtimex,settimeofday -k time_change
-a always,exit -F arch=b64 -S clock_settime -k time_change
-w /etc/localtime -p wa -k time_change

# Firewall changes
-w /etc/iptables/ -p wa -k firewall_changes
-w /etc/ufw/ -p wa -k firewall_changes

RULES

cat compliance.rules

echo -e "\nDeploy: sudo cp compliance.rules /etc/audit/rules.d/"

EOF

chmod +x compliance-rules.sh
./compliance-rules.sh
```

### 4.2 Creating Alert Script

```bash
cat > audit-alert.sh << 'EOF'
#!/bin/bash

echo "=== Audit Alert Script ==="

cat > monitor-audit-events.sh << 'MONITOR'
#!/bin/bash
# Real-time audit monitoring and alerting

LOG_FILE="/var/log/audit/audit.log"
ALERT_EMAIL="admin@example.com"
ALERT_LOG="/var/log/audit-alerts.log"

# Monitor specific events
tail -Fn0 "$LOG_FILE" | while read line; do
    # Alert on root command execution
    if  echo "$line" | grep -q "key=\"root_commands\""; then
        TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
        echo "$TIMESTAMP - ROOT COMMAND: $line" >> "$ALERT_LOG"
        echo "Root command detected" | logger -t audit-monitor
    fi
    
    # Alert on failed login
    if echo "$line" | grep -q "failed.*login"; then
        TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
        echo "$TIMESTAMP - FAILED LOGIN: $line" >> "$ALERT_LOG"
        echo "Failed login attempt" | logger -t audit-monitor
    fi
    
    # Alert on file deletion
    if echo "$line" | grep -q "key=\"file_deletion\""; then
        TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
        echo "$TIMESTAMP - FILE DELETION: $line" >> "$ALERT_LOG"
        echo "File deletion detected" | logger -t audit-monitor
    fi
done
MONITOR

chmod +x monitor-audit-events.sh

echo "Created monitor-audit-events.sh"
echo "Run in background: sudo ./monitor-audit-events.sh &"

EOF

chmod +x audit-alert.sh
./audit-alert.sh
```

## Part 5: Audit Analysis

### 5.1 Daily Audit Report

```bash
cat > daily-audit-report.sh << 'SCRIPT'
#!/bin/bash
# Generate daily audit report

REPORT_DATE=$(date +%Y-%m-%d)
REPORT_FILE="/var/log/audit-report-$REPORT_DATE.txt"

{
    echo "======================================"
    echo "Daily Audit Report - $REPORT_DATE"
    echo "======================================"
    echo
    
    echo "1. SUMMARY"
    echo "----------"
    sudo aureport --summary
    echo
    
    echo "2. AUTHENTICATION EVENTS"
    echo "------------------------"
    sudo aureport --auth --failed --summary
    echo
    
    echo "3. FILE MODIFICATIONS"
    echo "---------------------"
    sudo ausearch -ts today -k passwd_changes,shadow_changes,sudoers_changes -i | \
        grep -E "type=|file=" | head -20
    echo
    
    echo "4. ROOT ACTIVITY"
    echo "----------------"
    sudo ausearch -ts today -k root_actions -i | head -30
    echo
    
    echo "5. NETWORK CONNECTIONS"
    echo "----------------------"
    sudo ausearch -ts today -k network_connections -i | head -20
    echo
    
    echo "6. FILE DELETIONS"
    echo "-----------------"
    sudo ausearch -ts today -k file_deletion -i | head -20
    echo
    
    echo "Report generated: $(date)"
    
} > "$REPORT_FILE"

echo "Report saved to: $REPORT_FILE"

# Optional: Email report
# mail -s "Daily Audit Report - $REPORT_DATE" admin@example.com < "$REPORT_FILE"

SCRIPT

chmod +x daily-audit-report.sh
echo "Created daily-audit-report.sh"
```

### 5.2 Forensic Analysis Script

```bash
cat > forensic-analysis.sh << 'SCRIPT'
#!/bin/bash
# Forensic analysis of specific time period

if [ $# -lt 2 ]; then
    echo "Usage: $0 <start-time> <end-time>"
    echo "Example: $0 '10/24/2024 09:00:00' '10/24/2024 17:00:00'"
    exit 1
fi

START_TIME="$1"
END_TIME="$2"

echo "=== Forensic Analysis ==="
echo "Period: $START_TIME to $END_TIME"
echo

echo "1. All events in time range:"
sudo ausearch -ts "$START_TIME" -te "$END_TIME" -i | wc -l

echo -e "\n2. User activity:"
sudo ausearch -ts "$START_TIME" -te "$END_TIME" -i | \
    grep "uid=" | awk '{print $NF}' | sort | uniq -c | sort -rn | head -10

echo -e "\n3. Commands executed:"
sudo ausearch -ts "$START_TIME" -te "$END_TIME" -sc execve -i | \
    grep "exe=" | head -20

echo -e "\n4. Files accessed:"
sudo ausearch -ts "$START_TIME" -te "$END_TIME" -i | \
    grep "name=" | head -20

echo -e "\n5. Failed operations:"
sudo ausearch -ts "$START_TIME" -te "$END_TIME" --success no -i | head -20

SCRIPT

chmod +x forensic-analysis.sh
echo "Created forensic-analysis.sh"
```

## Challenge Exercises

### Challenge 1: Custom Monitoring Rules

Create comprehensive monitoring:

**Task:**
1. Monitor specific application directory
2. Track all user command executions
3. Alert on suspicious activity
4. Generate hourly reports

<details>
<summary>Solution</summary>

```bash
# /etc/audit/rules.d/app-monitoring.rules
-w /opt/myapp/ -p wa -k myapp_changes
-a always,exit -F arch=b64 -S execve -F uid>=1000 -k user_commands

# Alert script:
#!/bin/bash
ausearch -ts recent -k myapp_changes | \
  grep -q "type=SYSCALL" && \
  logger -p alert "MyApp file modification detected"
```
</details>

### Challenge 2: Audit Log Rotation

Configure log management:

**Task:**
1. Setup log rotation
2. Compress old logs
3. Retention policy (90 days)
4. Remote log shipping

<details>
<summary>Solution</summary>

```bash
# /etc/audit/auditd.conf
max_log_file = 10
num_logs = 90
max_log_file_action = rotate

# /etc/logrotate.d/audit
/var/log/audit/audit.log {
    daily
    rotate 90
    compress
    delaycompress
    missingok
}
```
</details>

### Challenge 3: Intrusion Detection

Build simple IDS:

**Task:**
1. Monitor for brute force attempts
2. Detect privilege escalation
3. Track file integrity
4. Automated response

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# Monitor failed logins
FAILED=$(ausearch -ts recent -m USER_LOGIN --success no | wc -l)
if [ "$FAILED" -gt 5 ]; then
    echo "Possible brute force" | mail -s "Alert" admin@example.com
fi

# Check for new SUID files
find / -perm -4000 -newer /var/log/suid-check.log 2>/dev/null | \
  mail -s "New SUID files" admin@example.com
touch /var/log/suid-check.log
```
</details>

## Verification Checklist

- [ ] Install and configure auditd
- [ ] Create file watch rules
- [ ] Create syscall audit rules
- [ ] Search audit logs with ausearch
- [ ] Generate reports with aureport
- [ ] Implement alerting mechanism

## Quick Reference

```bash
# Audit Control
sudo systemctl start|stop|status auditd
sudo auditctl -l                    # List rules
sudo auditctl -D                    # Delete all rules
sudo augenrules --load              # Load rules from /etc/audit/rules.d/

# Rule Management
auditctl -w /path -p rwxa -k keyname
auditctl -a always,exit -F arch=b64 -S syscall -k keyname

# Searching
sudo ausearch -k keyname
sudo ausearch -ts recent
sudo ausearch -ui UID
sudo ausearch -i                    # Interpret

# Reporting
sudo aureport
sudo aureport --auth
sudo aureport --failed
sudo aureport -x                    # Executables
```

## Cleanup

```bash
cd ~/audit-lab
rm -f *.sh *.rules *.txt

# Optional: Remove test audit rules
# sudo rm /etc/audit/rules.d/test*.rules
# sudo augenrules --load
```

## Additional Resources

- Audit Documentation: `man auditd`
- Red Hat Audit Guide
- CIS Linux Benchmarks
- PCI-DSS Requirements

---

**Module Completed!** Continue to [Module 15: Git and Version Control](../../15-git/README.md)
