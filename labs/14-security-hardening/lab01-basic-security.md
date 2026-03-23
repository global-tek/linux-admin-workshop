# Lab 1: Basic System Security and Hardening

## Objective
Learn fundamental security practices to harden a Linux system against common threats.

## Prerequisites
- Ubuntu system with sudo access
- Completion of Module 01-03 (Linux Basics through User Management)
- Basic understanding of file permissions

## Estimated Time
75 minutes

---

## Part 1: User and Password Security

### Exercise 1.1: Password Policy Configuration

```bash
# Check current password policies
sudo cat /etc/login.defs | grep -E "PASS_MAX_DAYS|PASS_MIN_DAYS|PASS_WARN_AGE|PASS_MIN_LEN"

# View password aging info for your user
sudo chage -l $USER

# Install password quality checking library
sudo apt update
sudo apt install -y libpam-pwquality

# View current password quality requirements
sudo cat /etc/security/pwquality.conf | grep -v "^#" | grep -v "^$"
```

### Exercise 1.2: Enforce Strong Password Policies

```bash
# Backup the configuration
sudo cp /etc/security/pwquality.conf /etc/security/pwquality.conf.backup

# Set password requirements
sudo tee -a /etc/security/pwquality.conf > /dev/null << 'EOF'

# Minimum password length
minlen = 12

# Require at least one digit
dcredit = -1

# Require at least one uppercase letter
ucredit = -1

# Require at least one lowercase letter
lcredit = -1

# Require at least one special character
ocredit = -1

# Maximum consecutive characters
maxrepeat = 3

# Check against dictionary words
dictcheck = 1
EOF

# Verify configuration
sudo cat /etc/security/pwquality.conf | tail -20

# Test by creating a test user (will be removed later)
sudo useradd -m testuser
sudo passwd testuser
# Try weak passwords to see the requirements enforced
```

### Exercise 1.3: Configure Password Aging

```bash
# Set password aging for new users
sudo sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS   90/' /etc/login.defs
sudo sed -i 's/^PASS_MIN_DAYS.*/PASS_MIN_DAYS   1/' /etc/login.defs
sudo sed -i 's/^PASS_WARN_AGE.*/PASS_WARN_AGE   7/' /etc/login.defs

# Verify changes
sudo grep -E "PASS_MAX_DAYS|PASS_MIN_DAYS|PASS_WARN_AGE" /etc/login.defs

# Set aging for existing user (testuser)
sudo chage -M 90 -m 1 -W 7 testuser
sudo chage -l testuser
```

**Questions:**
1. What does PASS_MAX_DAYS control? _______________________
2. Why is PASS_MIN_DAYS important? _______________________
3. What does minlen in pwquality.conf specify? _______________________

---

## Part 2: Account Lockout and Login Security

### Exercise 2.1: Configure Account Lockout

```bash
# Backup PAM configuration
sudo cp /etc/pam.d/common-auth /etc/pam.d/common-auth.backup

# View current auth configuration
cat /etc/pam.d/common-auth

# Add account lockout (5 failed attempts, 10 min lockout)
# This line should be added after pam_unix.so
sudo sed -i '/pam_unix.so/a auth required pam_tally2.so deny=5 unlock_time=600 onerr=fail' /etc/pam.d/common-auth

# View updated configuration  
cat /etc/pam.d/common-auth

# Check failed login attempts
sudo pam_tally2 --user=$USER

# Test lockout (optional - be careful!)
# ssh testuser@localhost  # Enter wrong password 5 times

# To manually unlock a user:
# sudo pam_tally2 --user=testuser --reset
```

### Exercise 2.2: Disable Root Login via SSH

```bash
# Backup SSH configuration
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# Disable root login
sudo sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

# Also disable password authentication (force key-based auth)
sudo sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config

# Verify changes
sudo grep -E "PermitRootLogin|PasswordAuthentication" /etc/ssh/sshd_config

# Test configuration
sudo sshd -t

# Restart SSH (only if test passes!)
sudo systemctl restart sshd
sudo systemctl status sshd
```

---

## Part 3: File System Security

### Exercise 3.1: Secure File Permissions

```bash
# Create a directory for sensitive files
mkdir -p ~/secure_data
cd ~/secure_data

# Create a sensitive file
echo "Confidential Information" > secrets.txt

# Check default permissions
ls -l secrets.txt

# Set restrictive permissions (owner read/write only)
chmod 600 secrets.txt
ls -l secrets.txt

# Try accessing as another user
# sudo -u testuser cat ~/secure_data/secrets.txt
# Should fail with permission denied

# Set directory permissions
chmod 700 ~/secure_data
ls -ld ~/secure_data

# Create a shared directory with proper permissions
sudo mkdir /opt/shared
sudo chown root:developers /opt/shared
sudo chmod 2770 /opt/shared  # Setgid bit + rwx for owner and group
ls -ld /opt/shared
```

### Exercise 3.2: Find World-Writable Files

```bash
# Find world-writable files in home directory (security risk!)
find ~ -type f -perm -002 -ls 2>/dev/null

# Find world-writable directories
find ~ -type d -perm -002 -ls 2>/dev/null

# Find files with no owner (orphaned files)
sudo find / -nouser -o -nogroup 2>/dev/null | head -20

# Find SUID files (can be security risk if misconfigured)
sudo find / -perm -4000 -type f 2>/dev/null | head -20

# Find SGID files
sudo find / -perm -2000 -type f 2>/dev/null | head -20
```

### Exercise 3.3: Secure Temporary Directories

```bash
# Check /tmp permissions
ls -ld /tmp

# Ensure sticky bit is set on /tmp
sudo chmod +t /tmp
ls -ld /tmp

# The sticky bit (t) means only the owner can delete their files

# Create test files
echo "My file" > /tmp/myfile.txt
chmod 666 /tmp/myfile.txt

# Even with 666 permissions, only owner can delete due to sticky bit
ls -l /tmp/myfile.txt
```

---

## Part 4: Firewall Configuration (UFW)

### Exercise 4.1: Enable and Configure UFW

```bash
# Check UFW status
sudo ufw status

# Set default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH (important - don't lock yourself out!)
sudo ufw allow ssh
# Or specific port:
# sudo ufw allow 22/tcp

# Allow HTTP and HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Enable UFW
sudo ufw enable

# Check status
sudo ufw status verbose
sudo ufw status numbered
```

### Exercise 4.2: Advanced Firewall Rules

```bash
# Allow from specific IP
sudo ufw allow from 192.168.1.100

# Allow specific IP to specific port
sudo ufw allow from 192.168.1.0/24 to any port 22

# Deny specific IP
sudo ufw deny from 10.0.0.5

# Rate limiting (prevent brute force)
sudo ufw limit ssh
# This allows max 6 connections per 30 seconds

# Show all rules
sudo ufw status numbered

# Delete a rule by number
# sudo ufw delete 3

# Reset UFW (careful!)
# sudo ufw reset

# View logs
sudo tail -f /var/log/ufw.log
```

---

## Part 5: Service Hardening

### Exercise 5.1: Audit Running Services

```bash
# List all running services
systemctl list-units --type=service --state=running

# List all enabled services
systemctl list-unit-files --type=service --state=enabled

# Check listening ports
sudo netstat -tulpn
# Or with ss:
sudo ss -tulpn

# Check for services listening on all interfaces
sudo ss -tulpn | grep "0.0.0.0"
```

### Exercise 5.2: Disable Unnecessary Services

```bash
# Example: Disable Bluetooth if not needed
sudo systemctl stop bluetooth
sudo systemctl disable bluetooth
sudo systemctl status bluetooth

# Disable CUPS (printing) if not needed
sudo systemctl stop cups
sudo systemctl disable cups

# List all services to review
systemctl list-unit-files --type=service | grep enabled

# Re-enable if needed:
# sudo systemctl enable bluetooth
# sudo systemctl start bluetooth
```

---

## Part 6: System Auditing with Auditd

### Exercise 6.1: Install and Configure Auditd

```bash
# Install auditd
sudo apt install -y auditd audispd-plugins

# Start and enable auditd
sudo systemctl start auditd
sudo systemctl enable auditd
sudo systemctl status auditd

# View current audit rules
sudo auditctl -l

# Check audit configuration
sudo cat /etc/audit/auditd.conf | grep -v "^#"
```

### Exercise 6.2: Create Audit Rules

```bash
# Monitor file access
sudo auditctl -w /etc/passwd -p wa -k passwd_changes
sudo auditctl -w /etc/shadow -p wa -k shadow_changes
sudo auditctl -w /etc/sudoers -p wa -k sudoers_changes

# Monitor directory
sudo auditctl -w /var/log/ -p wa -k log_changes

# Monitor system calls
sudo auditctl -a always,exit -F arch=b64 -S adjtimex -S settimeofday -k time_change

# List all rules
sudo auditctl -l

# Search audit logs
sudo ausearch -k passwd_changes
sudo ausearch -k shadow_changes

# View recent audit events
sudo aureport --summary

# Generate report of successful authentications
sudo aureport -au --summary

# Generate report of failed authentications  
sudo aureport -au --summary --failed
```

---

## Part 7: Security Scanning and Monitoring

### Exercise 7.1: Install and Run Lynis

```bash
# Install Lynis (security auditing tool)
sudo apt install -y lynis

# Run security audit
sudo lynis audit system

# Review the report
# The report will be saved to /var/log/lynis.log

# View specific sections
sudo lynis show details

# Show warnings
sudo lynis show warnings

# Check for specific tests
sudo lynis show groups
```

### Exercise 7.2: Check for Rootkits with rkhunter

```bash
# Install rkhunter
sudo apt install -y rkhunter

# Update database
sudo rkhunter --update

# Update file properties database
sudo rkhunter --propupd

# Run scan
sudo rkhunter --check --skip-keypress

# View log
sudo cat /var/log/rkhunter.log | tail -50
```

---

## Part 8: Log Security and Monitoring

### Exercise 8.1: Secure Log Files

```bash
# Check log directory permissions
ls -la /var/log/

# Ensure logs are not world-readable
sudo chmod -R 640 /var/log/*.log
sudo chmod 750 /var/log

# View who's been logging in
last -a | head -20

# View failed login attempts
sudo lastb | head -20

# Check auth log
sudo tail -50 /var/log/auth.log

# Monitor for failed SSH attempts
sudo grep "Failed password" /var/log/auth.log | tail -20
```

### Exercise 8.2: Setup Log Rotation Security

```bash
# View logrotate configuration
cat /etc/logrotate.conf

# Create secure logrotate config for custom app
sudo tee /etc/logrotate.d/myapp > /dev/null << 'EOF'
/var/log/myapp/*.log {
    daily
    rotate 30
    compress
    delaycompress
    notifempty
    create 0640 root adm
    sharedscripts
}
EOF

# Test logrotate configuration
sudo logrotate -d /etc/logrotate.d/myapp

# Force rotation (for testing)
# sudo logrotate -f /etc/logrotate.conf
```

---

## Challenge Exercises

### Challenge 1: Create a Security Audit Script

Write a bash script that:
- Checks for world-writable files
- Lists SUID/SGID files
- Shows failed login attempts
- Lists users with empty passwords
- Generates a summary report

<details>
<summary>Solution</summary>

```bash
cat > security_audit.sh << 'EOF'
#!/bin/bash

echo "================================"
echo "  Security Audit Report"
echo "  Generated: $(date)"
echo "================================"
echo ""

echo "[1] World-Writable Files in /home:"
find /home -type f -perm -002 2>/dev/null | head -10
echo ""

echo "[2] SUID Files:"
sudo find / -perm -4000 -type f 2>/dev/null | head -10
echo ""

echo "[3] SGID Files:"
sudo find / -perm -2000 -type f 2>/dev/null | head -10
echo ""

echo "[4] Recent Failed Login Attempts:"
sudo lastb | head -10
echo ""

echo "[5] Users with No Password:"
sudo awk -F: '($2 == "") {print $1}' /etc/shadow
echo ""

echo "[6] Listening Services:"
sudo ss -tulpn | grep LISTEN
echo ""

echo "[7] Firewall Status:"
sudo ufw status
echo ""

echo "================================"
echo "  Audit Complete"
echo "================================"
EOF

chmod +x security_audit.sh
./security_audit.sh
```
</details>

### Challenge 2: SSH Key-Based Authentication

Set up SSH key-based authentication:
1. Generate SSH key pair
2. Copy public key to server
3. Disable password authentication
4. Test connection

<details>
<summary>Solution</summary>

```bash
# Generate SSH key pair
ssh-keygen -t ed25519 -C "your_email@example.com"

# Copy public key to server
ssh-copy-id username@server

# Or manually:
# cat ~/.ssh/id_ed25519.pub | ssh username@server "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"

# Set correct permissions on server
# chmod 700 ~/.ssh
# chmod 600 ~/.ssh/authorized_keys

# Disable password authentication (already done in Exercise 2.2)
# sudo sed -i 's/^#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
# sudo systemctl restart sshd

# Test connection
# ssh username@server
```
</details>

### Challenge 3: Intrusion Detection Setup

Install and configure fail2ban to automatically block IPs with failed login attempts.

<details>
<summary>Solution</summary>

```bash
# Install fail2ban
sudo apt install -y fail2ban

# Create local configuration
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local

# Configure SSH jail
sudo tee /etc/fail2ban/jail.local > /dev/null << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true
port = ssh
logpath = /var/log/auth.log
maxretry = 3
EOF

# Start and enable fail2ban
sudo systemctl start fail2ban
sudo systemctl enable fail2ban

# Check status
sudo fail2ban-client status
sudo fail2ban-client status sshd

# View banned IPs
sudo fail2ban-client get sshd banned

# Unban an IP
# sudo fail2ban-client set sshd unbanip <IP>
```
</details>

---

## Best Practices Checklist

- [ ] Strong password policies enforced
- [ ] Account lockout configured
- [ ] Root SSH login disabled
- [ ] Sensitive files have restrictive permissions
- [ ] Firewall enabled with minimal open ports
- [ ] Unnecessary services disabled
- [ ] System auditing enabled
- [ ] Regular security scans scheduled
- [ ] Logs monitored and secured
- [ ] SSH key-based authentication used
- [ ] Fail2ban or similar IDS configured
- [ ] System kept updated

---

## Security Hardening Quick Reference

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Enable automatic security updates
sudo apt install unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades

# Check for security updates
sudo apt list --upgradable | grep security

# Kernel parameters for security
sudo tee -a /etc/sysctl.conf > /dev/null << 'EOF'
# IP Spoofing protection
net.ipv4.conf.all.rp_filter = 1

# Ignore ICMP redirects
net.ipv4.conf.all.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0

# Ignore send redirects
net.ipv4.conf.all.send_redirects = 0

# Disable source packet routing
net.ipv4.conf.all.accept_source_route = 0
net.ipv6.conf.all.accept_source_route = 0

# Log Martians
net.ipv4.conf.all.log_martians = 1

# Ignore ICMP ping requests
net.ipv4.icmp_echo_ignore_all = 1
EOF

# Apply sysctl settings
sudo sysctl -p
```

---

## Cleanup

```bash
# Remove test user
sudo userdel -r testuser

# Remove test directory
rm -rf ~/secure_data

# Check
id testuser 2>/dev/null || echo "Test user removed successfully"
```

---

## Next Steps

Proceed to **Lab 2: Advanced Security - AppArmor and SELinux** to learn mandatory access controls.

---

**Congratulations! You've completed Lab 1: Basic System Security and Hardening!** 🔒
