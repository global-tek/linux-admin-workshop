# Lab 05: Sudo Configuration and Privilege Escalation

## Objective

Master the sudo command and sudoers configuration file. Learn how to grant specific administrative privileges to users safely without giving full root access.

**Estimated Time**: 60 minutes

---

## Prerequisites

- Completion of previous user and permission labs
- Understanding of users, groups, and permissions
- Access to a Linux system with sudo privileges
- **IMPORTANT**: Mistakes in sudoers can lock you out! Always use `visudo` for editing

---

## Part 1: Understanding Sudo

### Exercise 1.1: Basic Sudo Usage

```bash
# Check your sudo privileges
sudo -l

# Example output shows what you can run:
# User bob may run the following commands on hostname:
#     (ALL : ALL) ALL

# Run command as root
sudo whoami             # Should output: root

# Run command as different user
sudo -u www-data whoami # Runs as www-data user

# View last sudo commands
sudo -history           # If available

# Check sudo version
sudo -V | head -3
```

### Exercise 1.2: Sudo vs Su

```bash
# sudo: run one command as another user
sudo ls /root

# su: switch user (become that user)
# su -               # Switch to root (requires root password)
# su - username      # Switch to username

# sudo -i: simulate initial login as root
sudo -i
# Notice: you're in root's home directory
# prompt changes to #
exit

# sudo -s: start shell as root, keep current environment
sudo -s
echo $HOME          # Still your home directory
exit

# sudo bash: starts bash as root
sudo bash
exit
```

**Question**: Which method is safer and why?

<details>
<summary>Click to see answer</summary>

`sudo` is safer because:
- Uses your password, not root password
- Logs all commands
- Can grant limited privileges
- Doesn't require sharing root password
- Times out after a period
</details>

### Exercise 1.3: Sudo Timeout

```bash
# Run sudo command
sudo echo "test"

# Within 5-15 minutes (default timeout), run another
sudo echo "test2"     # No password prompt

# Wait longer than timeout (default ~15 min) or reset
sudo -k               # Reset timestamp

# Next sudo requires password again
sudo echo "test3"     # Password prompt appears
```

---

## Part 2: Viewing Sudo Configuration

### Exercise 2.1: The Sudoers File

```bash
# NEVER edit /etc/sudoers directly!
# Always use visudo

# View the sudoers file safely
sudo cat /etc/sudoers

# See where you're defined
sudo grep $USER /etc/sudoers /etc/sudoers.d/* 2>/dev/null

# Or check your group
groups
sudo grep "%$(groups | awk '{print $1}')" /etc/sudoers
```

### Exercise 2.2: Understanding Sudoers Syntax

Basic format:
```
user  hosts=(runas)  commands
```

Examples from /etc/sudoers:
```bash
# Root can run everything as anyone
# root ALL=(ALL:ALL) ALL

# Members of admin group can run anything
# %admin ALL=(ALL) ALL

# Specific user, specific command
# bob ALL=(ALL) /usr/bin/systemctl restart apache2
```

### Exercise 2.3: Sudoers Aliases

```bash
# View aliases in sudoers
sudo grep -E "^(User_Alias|Cmnd_Alias|Host_Alias|Runas_Alias)" /etc/sudoers

# Common pattern:
# User_Alias ADMINS = alice, bob, charlie
# Cmnd_Alias SERVICES = /usr/bin/systemctl restart *, /usr/bin/systemctl reload *
# ADMINS ALL=(ALL) SERVICES
```

---

## Part 3: Safe Sudo Configuration

### Exercise 3.1: Using Visudo

```bash
# Open sudoers file safely
sudo visudo

# visudo checks syntax before saving
# If you make an error, it warns you!
# Press 'e' to edit, 'x' to exit without saving
```

**Important**: For this lab, we'll use drop-in files in `/etc/sudoers.d/` which is safer for practice.

### Exercise 3.2: Create Test User

```bash
# Create test user for practice
sudo useradd -m -s /bin/bash testuser
sudo passwd testuser
# Set a simple password like "test123"

# Verify user exists
id testuser
```

### Exercise 3.3: Grant Basic Sudo Access

```bash
# Create sudoers drop-in file
sudo visudo -f /etc/sudoers.d/testuser

# Add this line:
# testuser ALL=(ALL:ALL) ALL

# Save and exit

# Test it
sudo -u testuser sudo -l
# Should show: (ALL : ALL) ALL
```

### Exercise 3.4: Validate Syntax

```bash
# Check syntax without editing
sudo visudo -c

# Check specific file
sudo visudo -c -f /etc/sudoers.d/testuser
```

---

## Part 4: Restricted Sudo Access

### Exercise 4.1: Specific Commands Only

```bash
# Allow testuser to only restart Apache (educational example)
sudo visudo -f /etc/sudoers.d/testuser

# Replace with:
# testuser ALL=(ALL) /usr/bin/systemctl restart apache2

# Test what commands are allowed
sudo -u testuser sudo -l

# Test (if Apache is installed)
# sudo -u testuser sudo systemctl restart apache2  # Works
# sudo -u testuser sudo systemctl status nginx     # Denied
```

### Exercise 4.2: Multiple Specific Commands

```bash
sudo visudo -f /etc/sudoers.d/testuser

# Allow multiple commands:
# testuser ALL=(ALL) /usr/bin/systemctl restart apache2, \
#                    /usr/bin/systemctl reload apache2, \
#                    /usr/bin/systemctl status apache2

# Or better, use wildcards:
# testuser ALL=(ALL) /usr/bin/systemctl * apache2
```

**Warning**: Be careful with wildcards! `/bin/*` would allow ANY command in /bin!

### Exercise 4.3: Read-Only Commands

```bash
# Allow viewing logs without editing
sudo visudo -f /etc/sudoers.d/testuser

# testuser ALL=(ALL) /usr/bin/journalctl, \
#                    /usr/bin/tail /var/log/*, \
#                    /bin/cat /var/log/*
```

### Exercise 4.4: Restrict to Specific User Identity

```bash
# Allow running commands only as www-data user
sudo visudo -f /etc/sudoers.d/testuser

# testuser ALL=(www-data) /bin/cat /var/log/apache2/*

# Test
sudo -u testuser sudo -u www-data cat /var/log/apache2/access.log  # Works
sudo -u testuser sudo cat /var/log/apache2/access.log              # Denied
```

---

## Part 5: NOPASSWD and Advanced Options

### Exercise 5.1: Password-Free Sudo

```bash
# Allow command without password prompt
sudo visudo -f /etc/sudoers.d/testuser

# testuser ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart apache2

# Test
sudo -u testuser sudo systemctl restart apache2
# No password prompt!
```

**Security Note**: Use NOPASSWD sparingly, only for non-sensitive automation tasks.

### Exercise 5.2: Mixed Password/NOPASSWD

```bash
sudo visudo -f /etc/sudoers.d/testuser

# testuser ALL=(ALL) NOPASSWD: /usr/bin/systemctl status *, \
#                    PASSWD: /usr/bin/systemctl restart *

# Status commands don't require password
# Restart commands do require password
```

### Exercise 5.3: Command Aliases

```bash
sudo visudo -f /etc/sudoers.d/testuser

# Create command alias
# Cmnd_Alias APACHE_MGMT = /usr/bin/systemctl start apache2, \
#                          /usr/bin/systemctl stop apache2, \
#                          /usr/bin/systemctl restart apache2
#
# testuser ALL=(ALL) APACHE_MGMT
```

### Exercise 5.4: User Aliases

```bash
sudo visudo -f /etc/sudoers.d/webadmins

# Create multiple users and group them
# User_Alias WEBADMINS = alice, bob, carol
# Cmnd_Alias WEB = /usr/bin/systemctl * apache2, \
#                  /usr/bin/systemctl * nginx
#
# WEBADMINS ALL=(ALL) WEB
```

---

## Part 6: Security Best Practices

### Exercise 6.1: Limit Path Manipulation

```bash
# View secure_path setting
sudo grep secure_path /etc/sudoers

# This prevents users from running malicious versions of commands
# Example:
# Defaults secure_path="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
```

### Exercise 6.2: Enable Sudo Logging

```bash
# View sudo log file
sudo grep -i sudo /var/log/auth.log | tail -20

# Each sudo command is logged with:
# - Username
# - Command run
# - Timestamp
# - Whether it succeeded or failed
```

### Exercise 6.3: Sudo Without Shell Escape

Some commands allow shell escapes (like vi, less, more). Be careful!

```bash
# UNSAFE:
# testuser ALL=(ALL) /usr/bin/vi /etc/nginx/nginx.conf

# From vi, user can run: :!/bin/bash
# And get a root shell!

# SAFER alternatives:
# - Use sudoedit
# - Limit to specific non-interactive commands
# - Use NOEXEC option

sudo visudo -f /etc/sudoers.d/testuser

# testuser ALL=(ALL) NOEXEC: /usr/bin/less /var/log/*
```

### Exercise 6.4: Time-Limited Sudo

```bash
# Set shorter timeout for specific users
sudo visudo -f /etc/sudoers.d/testuser

# Defaults:testuser timestamp_timeout=5
# testuser ALL=(ALL) ALL

# Now testuser's sudo timeout is only 5 minutes
```

---

## Part 7: Troubleshooting Sudo

### Exercise 7.1: Common Errors

```bash
# Error: "user is not in the sudoers file"
# Solution: Add user to sudoers or sudo group

# Error: "sudo: command not found"
# Solution: Install sudo package or use su -

# Error: syntax error
# Solution: Use visudo -c to check syntax

# Warning: "sudo: unable to resolve host"
# Solution: Check /etc/hosts has correct hostname
cat /etc/hostname
grep "$(cat /etc/hostname)" /etc/hosts
```

### Exercise 7.2: Debug Sudo

```bash
# Enable debug mode
sudo -D 9 whoami 2>&1 | less

# Check sudo version and plugins
sudo -V
```

### Exercise 7.3: Reset Sudo Timestamp

```bash
# If you want to test password prompts
sudo -k      # Reset current user timestamp
sudo -K      # Reset ALL user timestamps (requires root)
```

---

## Part 8: Practical Scenarios

### Exercise 8.1: Database Administrator

```bash
# User can manage PostgreSQL/MySQL but nothing else
sudo visudo -f /etc/sudoers.d/dbadmin

# User_Alias DBA = alice, bob
# Cmnd_Alias DB_MGMT = /usr/bin/systemctl * postgresql, \
#                      /usr/bin/systemctl * mysql, \
#                      /usr/bin/pg_dump, \
#                      /usr/bin/mysqldump
#
# DBA ALL=(ALL) NOPASSWD: DB_MGMT
```

### Exercise 8.2: Backup Operator

```bash
sudo visudo -f /etc/sudoers.d/backup

# User can read any file for backups
# backup_user ALL=(ALL) NOPASSWD: /usr/bin/tar, \
#                                 /usr/bin/rsync, \
#                                 /bin/cat /*, \
#                                 /usr/bin/find /

# But be careful - this gives a lot of read access!
```

### Exercise 8.3: Limited System Monitoring

```bash
sudo visudo -f /etc/sudoers.d/monitor

# User can view system status but not modify
# monitor_user ALL=(ALL) NOPASSWD: /usr/bin/systemctl status *, \
#                                  /usr/bin/journalctl, \
#                                  /usr/bin/top, \
#                                  /usr/bin/htop, \
#                                  /usr/bin/iotop, \
#                                  /bin/ps
```

---

## Challenge Exercises

### Challenge 1: Sudo Audit Script

Create a script that audits sudo configuration and identifies potential security issues.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

echo "=== Sudo Configuration Audit ==="
echo ""

# Check for NOPASSWD entries
echo "1. Checking for password-free sudo entries:"
sudo grep -h "NOPASSWD" /etc/sudoers /etc/sudoers.d/* 2>/dev/null | grep -v "^#"
echo ""

# Check for ALL ALL entries
echo "2. Checking for unrestricted sudo access:"
sudo grep -h "ALL=(ALL)" /etc/sudoers /etc/sudoers.d/* 2>/dev/null | grep -v "^#"
echo ""

# Check for wildcard commands
echo "3. Checking for wildcard command entries (potential risk):"
sudo grep -hE "^\s*[^#]*ALL.*\*" /etc/sudoers /etc/sudoers.d/* 2>/dev/null
echo ""

# List all users with sudo access
echo "4. Users with sudo access:"
sudo grep "^%sudo" /etc/group
sudo grep "^%admin" /etc/group 2>/dev/null
echo ""

# Check for insecure commands (shells, editors)
echo "5. Checking for dangerous commands (shells, editors):"
sudo grep -hE "/bin/(bash|sh|zsh)|/usr/bin/(vi|vim|nano|emacs)" \
    /etc/sudoers /etc/sudoers.d/* 2>/dev/null | grep -v "^#"
echo ""

# Check sudo log settings
echo "6. Sudo logging configuration:"
sudo grep -h "logfile" /etc/sudoers /etc/sudoers.d/* 2>/dev/null
echo ""

# Check secure_path
echo "7. Secure path setting:"
sudo grep -h "secure_path" /etc/sudoers /etc/sudoers.d/* 2>/dev/null
echo ""

echo "Audit complete."
```
</details>

### Challenge 2: Sudo Policy Generator

Create a script that generates sudo policies based on user role.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

generate_policy() {
    local username="$1"
    local role="$2"
    local output_file="/etc/sudoers.d/$username"
    
    echo "Generating sudo policy for $username (role: $role)"
    
    case "$role" in
        webadmin)
            cat << EOF | sudo tee "$output_file" > /dev/null
# Sudo policy for web administrator: $username
# Generated on $(date)

Cmnd_Alias WEB_SERVICES = /usr/bin/systemctl start apache2, \\
                          /usr/bin/systemctl stop apache2, \\
                          /usr/bin/systemctl restart apache2, \\
                          /usr/bin/systemctl reload apache2, \\
                          /usr/bin/systemctl start nginx, \\
                          /usr/bin/systemctl stop nginx, \\
                          /usr/bin/systemctl restart nginx, \\
                          /usr/bin/systemctl reload nginx

Cmnd_Alias WEB_LOGS = /usr/bin/tail /var/log/apache2/*, \\
                      /usr/bin/tail /var/log/nginx/*, \\
                      /bin/cat /var/log/apache2/*, \\
                      /bin/cat /var/log/nginx/*

$username ALL=(ALL) NOPASSWD: WEB_SERVICES, WEB_LOGS
EOF
            ;;
            
        developer)
            cat << EOF | sudo tee "$output_file" > /dev/null
# Sudo policy for developer: $username
# Generated on $(date)

Cmnd_Alias DEV_TOOLS = /usr/bin/systemctl restart *, \\
                       /usr/bin/tail /var/log/*, \\
                       /usr/bin/journalctl

$username ALL=(ALL) DEV_TOOLS
$username ALL=(www-data) /bin/cat /var/www/*
EOF
            ;;
            
        monitor)
            cat << EOF | sudo tee "$output_file" > /dev/null
# Sudo policy for monitoring user: $username
# Generated on $(date)

Cmnd_Alias MONITOR = /usr/bin/systemctl status *, \\
                     /usr/bin/journalctl, \\
                     /usr/bin/top, \\
                     /usr/bin/htop, \\
                     /bin/ps, \\
                     /usr/bin/tail /var/log/*

$username ALL=(ALL) NOPASSWD: MONITOR
EOF
            ;;
            
        backup)
            cat << EOF | sudo tee "$output_file" > /dev/null
# Sudo policy for backup operator: $username
# Generated on $(date)

Cmnd_Alias BACKUP = /usr/bin/tar, \\
                    /usr/bin/rsync, \\
                    /usr/bin/cp

$username ALL=(ALL) NOPASSWD: BACKUP
EOF
            ;;
            
        *)
            echo "Unknown role: $role"
            echo "Available roles: webadmin, developer, monitor, backup"
            return 1
            ;;
    esac
    
    # Validate syntax
    if sudo visudo -c -f "$output_file"; then
        echo "✓ Policy created successfully: $output_file"
    else
        echo "✗ Error in policy syntax!"
        sudo rm "$output_file"
        return 1
    fi
}

# Main script
if [ $# -lt 2 ]; then
    echo "Usage: $0 <username> <role>"
    echo "Roles: webadmin, developer, monitor, backup"
    exit 1
fi

generate_policy "$1" "$2"
```
</details>

### Challenge 3: Sudo Activity Monitor

Create a script that monitors and reports sudo activity in real-time.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

LOGFILE="/var/log/auth.log"
REPORT_FILE="/tmp/sudo_report_$(date +%Y%m%d).txt"

echo "=== Sudo Activity Monitor ==="
echo "Monitoring: $LOGFILE"
echo "Press Ctrl+C to stop"
echo ""

# Function to analyze sudo events
analyze_sudo() {
    local user="$1"
    local command="$2"
    local result="$3"
    local timestamp="$4"
    
    echo "[$timestamp] $user: $command ($result)" | tee -a "$REPORT_FILE"
}

# Watch auth log for sudo activity
sudo tail -f "$LOGFILE" | while read line; do
    if echo "$line" | grep -q "sudo:"; then
        # Extract details
        timestamp=$(echo "$line" | awk '{print $1, $2, $3}')
        
        if echo "$line" | grep -q "COMMAND="; then
            user=$(echo "$line" | grep -oP "(?<=sudo:\s{1,2})\w+")
            command=$(echo "$line" | grep -oP "(?<=COMMAND=).*")
            analyze_sudo "$user" "$command" "EXECUTED" "$timestamp"
            
        elif echo "$line" | grep -q "authentication failure"; then
            user=$(echo "$line" | grep -oP "(?<=user=)\w+")
            analyze_sudo "$user" "authentication" "FAILED" "$timestamp"
            
        elif echo "$line" | grep -q "not in sudoers"; then
            user=$(echo "$line" | grep -oP "(?<=sudo:\s{1,2})\w+")
            analyze_sudo "$user" "unauthorized" "DENIED" "$timestamp"
        fi
    fi
done
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Run commands with sudo
- [ ] Check your sudo privileges with `sudo -l`
- [ ] Understand the difference between `sudo`, `su`, `sudo -i`, and `sudo -s`
- [ ] Use `visudo` to safely edit sudoers
- [ ] Create drop-in files in `/etc/sudoers.d/`
- [ ] Grant specific command access to users
- [ ] Use NOPASSWD for password-free sudo
- [ ] Create command and user aliases
- [ ] Read sudo logs from `/var/log/auth.log`
- [ ] Understand security risks of wildcards and shell escapes
- [ ] Troubleshoot common sudo errors

---

## Quick Reference

### Basic Sudo Commands
```bash
sudo command                    # Run as root
sudo -u user command            # Run as specific user
sudo -i                         # Interactive root shell
sudo -s                         # Shell as root
sudo -l                         # List your privileges
sudo -k                         # Reset timestamp
sudo -V                         # Version info
```

### Editing Sudoers
```bash
sudo visudo                     # Edit main sudoers
sudo visudo -f /etc/sudoers.d/file  # Edit drop-in file
sudo visudo -c                  # Check syntax
```

### Sudoers Syntax
```
user  host=(runas)  commands
```

Examples:
```
alice ALL=(ALL:ALL) ALL                           # Full access
bob ALL=(ALL) /usr/bin/systemctl restart apache2  # Specific command
%developers ALL=(ALL) NOPASSWD: ALL               # Group, no password
```

### Aliases
```
User_Alias ADMINS = alice, bob
Cmnd_Alias SERVICES = /usr/bin/systemctl restart *
ADMINS ALL=(ALL) SERVICES
```

### Options
```
NOPASSWD:   # No password required
PASSWD:     # Password required (default)
NOEXEC:     # Prevent shell escapes
```

---

## Cleanup

```bash
# Remove test user
sudo userdel -r testuser

# Remove test sudoers files
sudo rm -f /etc/sudoers.d/testuser
sudo rm -f /etc/sudoers.d/webadmins
sudo rm -f /etc/sudoers.d/dbadmin
sudo rm -f /etc/sudoers.d/backup
sudo rm -f /etc/sudoers.d/monitor

# Verify no syntax errors
sudo visudo -c
```

---

## Key Takeaways

1. **Always use `visudo`** to edit sudoers files - it validates syntax
2. **Drop-in files** in `/etc/sudoers.d/` are easier to manage than editing main file
3. **Sudo logs** all commands to `/var/log/auth.log` for audit trails
4. **NOPASSWD** is convenient but reduces security - use sparingly
5. **Wildcards** in commands can be dangerous - be specific when possible
6. **Some commands** allow shell escapes (vi, less) - use NOEXEC or avoid
7. **Principle of least privilege** - grant only the minimum access needed
8. **Command aliases** make complex configurations more readable
9. **Secure_path** prevents PATH manipulation attacks
10. **Never share root password** - use sudo instead

**Congratulations!** You've completed the Users and Permissions module. Next: [Module 04 - Package Management](../../04-package-management/lab01-apt-basics.md)
