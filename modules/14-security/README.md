# Module 14: Security & Hardening

## Overview

Security is paramount in system administration. This module covers essential security concepts, hardening techniques, firewalls, encryption, access control systems, and security auditing. Learn to protect Linux systems from threats and maintain secure configurations.

**Time to Complete**: 8-10 hours  
**Difficulty**: Expert  
**Prerequisites**: All previous modules

---

## Learning Objectives

By the end of this module, you will be able to:

- Implement defense-in-depth security strategies
- Configure and manage firewalls (iptables, nftables, ufw)
- Work with SELinux and AppArmor
- Implement encryption for data at rest and in transit
- Secure SSH and remote access
- Perform security auditing and monitoring
- Harden Linux systems following best practices
- Understand and mitigate common attack vectors
- Configure secure authentication mechanisms
- Implement intrusion detection systems

---

## Table of Contents

1. [Security Fundamentals](#1-security-fundamentals)
2. [Firewall Configuration](#2-firewall-configuration)
3. [SELinux and AppArmor](#3-selinux-and-apparmor)
4. [SSH Hardening](#4-ssh-hardening)
5. [Encryption](#5-encryption)
6. [User and Access Management](#6-user-and-access-management)
7. [Security Auditing](#7-security-auditing)
8. [System Hardening](#8-system-hardening)
9. [Intrusion Detection](#9-intrusion-detection)
10. [Security Best Practices](#10-security-best-practices)

---

## 1. Security Fundamentals

### The CIA Triad

**Confidentiality**: Only authorized users can access data  
**Integrity**: Data remains accurate and unmodified  
**Availability**: Systems and data are accessible when needed

### Defense in Depth

Layer multiple security controls:

```
┌─────────────────────────────────────────┐
│ Physical Security (restricted access)   │
├─────────────────────────────────────────┤
│ Network Security (firewall, IDS)        │
├─────────────────────────────────────────┤
│ Host Security (hardening, updates)      │
├─────────────────────────────────────────┤
│ Application Security (patches, config)  │
├─────────────────────────────────────────┤
│ Data Security (encryption, backup)      │
└─────────────────────────────────────────┘
```

### The Principle of Least Privilege

- Users should have minimum permissions needed
- Processes should run with minimal privileges
- Services should operate with dedicated users

### Security Assessment Checklist

```bash
# Check for rootkits
sudo rkhunter --check

# Scan for vulnerabilities
sudo lynis audit system

# Check open ports
sudo ss -tuln

# List users
cat /etc/passwd | cut -d: -f1

# Check sudo access
sudo cat /etc/sudoers

# Review authentication logs
sudo journalctl -u ssh
```

---

## 2. Firewall Configuration

### iptables Basics

**iptables** is the traditional Linux firewall utility.

**Tables:**
- `filter`: Default table for filtering packets
- `nat`: Network Address Translation
- `mangle`: Packet alteration
- `raw`: Connection tracking configuration

**Chains:**
- `INPUT`: Incoming packets
- `OUTPUT`: Outgoing packets
- `FORWARD`: Routed packets

**Basic commands:**
```bash
# List rules
sudo iptables -L -v -n

# List rules with line numbers
sudo iptables -L --line-numbers

# Flush all rules
sudo iptables -F

# Set default policies
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT
```

### Common iptables Rules

```bash
# Allow loopback traffic
sudo iptables -A INPUT -i lo -j ACCEPT
sudo iptables -A OUTPUT -o lo -j ACCEPT

# Allow established connections
sudo iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Allow SSH (port 22)
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Allow HTTP and HTTPS
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Allow ping
sudo iptables -A INPUT -p icmp --icmp-type echo-request -j ACCEPT

# Block specific IP
sudo iptables -A INPUT -s 192.168.1.100 -j DROP

# Allow from specific subnet
sudo iptables -A INPUT -s 192.168.1.0/24 -j ACCEPT

# Rate limit SSH connections (anti-brute-force)
sudo iptables -A INPUT -p tcp --dport 22 -m recent --set --name SSH
sudo iptables -A INPUT -p tcp --dport 22 -m recent --update --seconds 60 --hitcount 4 --name SSH -j DROP

# Log dropped packets
sudo iptables -A INPUT -j LOG --log-prefix "iptables-dropped: "
sudo iptables -A INPUT -j DROP
```

### Save and Restore Rules

```bash
# Save rules (Ubuntu/Debian)
sudo iptables-save > /etc/iptables/rules.v4

# Restore rules
sudo iptables-restore < /etc/iptables/rules.v4

# Install persistence package
sudo apt install iptables-persistent

# Save after changes
sudo netfilter-persistent save
```

### nftables (Modern Replacement)

**nftables** is the successor to iptables, providing better performance.

```bash
# List rules
sudo nft list ruleset

# Create table
sudo nft add table inet filter

# Create chain
sudo nft add chain inet filter input { type filter hook input priority 0 \; policy drop \; }

# Add rules
sudo nft add rule inet filter input ct state established,related accept
sudo nft add rule inet filter input tcp dport 22 accept
sudo nft add rule inet filter input tcp dport 80 accept
sudo nft add rule inet filter input tcp dport 443 accept

# Save configuration
sudo nft list ruleset > /etc/nftables.conf
```

### ufw (Uncomplicated Firewall)

**ufw** is a user-friendly frontend for iptables.

```bash
# Enable firewall
sudo ufw enable

# Check status
sudo ufw status verbose

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH
sudo ufw allow ssh
# or
sudo ufw allow 22/tcp

# Allow HTTP/HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Allow from specific IP
sudo ufw allow from 192.168.1.100

# Allow specific port from specific IP
sudo ufw allow from 192.168.1.100 to any port 3306

# Deny specific port
sudo ufw deny 23/tcp

# Delete rule
sudo ufw delete allow 80/tcp

# Rate limiting (SSH brute-force protection)
sudo ufw limit ssh

# Application profiles
sudo ufw app list
sudo ufw allow 'Nginx Full'
```

---

## 3. SELinux and AppArmor

### SELinux (Security-Enhanced Linux)

**SELinux** provides Mandatory Access Control (MAC).

**Modes:**
- **Enforcing**: SELinux actively blocks violations
- **Permissive**: SELinux logs violations but doesn't block
- **Disabled**: SELinux is turned off

**Check status:**
```bash
# Current mode
getenforce

# Detailed status
sestatus
```

**Change mode:**
```bash
# Temporary change
sudo setenforce 0    # Permissive
sudo setenforce 1    # Enforcing

# Permanent change (edit /etc/selinux/config)
SELINUX=enforcing
```

**SELinux contexts:**
```bash
# View file contexts
ls -Z /var/www/html/

# View process contexts
ps -eZ

# View user contexts
id -Z
```

**Managing contexts:**
```bash
# Change file context
sudo chcon -t httpd_sys_content_t /var/www/html/index.html

# Restore default context
sudo restorecon -Rv /var/www/html/

# Make context change permanent
sudo semanage fcontext -a -t httpd_sys_content_t "/web(/.*)?"
sudo restorecon -Rv /web/
```

**Booleans:**
```bash
# List all booleans
getsebool -a

# Check specific boolean
getsebool httpd_can_network_connect

# Set boolean (temporary)
sudo setsebool httpd_can_network_connect on

# Set boolean (permanent)
sudo setsebool -P httpd_can_network_connect on
```

**Troubleshooting:**
```bash
# View SELinux denials
sudo ausearch -m avc -ts recent

# Analyze and suggest fixes
sudo sealert -a /var/log/audit/audit.log

# Generate policy module from denials
sudo audit2allow -a -M mypolicy
sudo semodule -i mypolicy.pp
```

### AppArmor

**AppArmor** is an alternative MAC system (default on Ubuntu).

**Check status:**
```bash
# AppArmor status
sudo aa-status

# Check if enabled
sudo systemctl status apparmor
```

**Modes:**
- **Enforce**: Profile actively restricts
- **Complain**: Profile logs violations only

**Managing profiles:**
```bash
# List profiles
ls /etc/apparmor.d/

# Put profile in complain mode
sudo aa-complain /etc/apparmor.d/usr.bin.firefox

# Put profile in enforce mode
sudo aa-enforce /etc/apparmor.d/usr.bin.firefox

# Disable profile
sudo ln -s /etc/apparmor.d/usr.bin.firefox /etc/apparmor.d/disable/
sudo apparmor_parser -R /etc/apparmor.d/usr.bin.firefox

# Reload all profiles
sudo systemctl reload apparmor
```

**Creating profiles:**
```bash
# Generate profile automatically
sudo aa-genprof /path/to/program

# Edit profile
sudo nano /etc/apparmor.d/usr.bin.myapp

# Reload profile
sudo apparmor_parser -r /etc/apparmor.d/usr.bin.myapp
```

**Example profile:**
```
#include <tunables/global>

/usr/bin/myapp {
  #include <abstractions/base>
  
  /usr/bin/myapp r,
  /etc/myapp/** r,
  /var/log/myapp/* w,
  
  # Allow network
  network inet stream,
  
  # Deny everything else is the default
}
```

---

## 4. SSH Hardening

### Secure SSH Configuration

**Edit `/etc/ssh/sshd_config`:**

```bash
# Disable root login
PermitRootLogin no

# Use key-based authentication only
PasswordAuthentication no
PubkeyAuthentication yes

# Disable empty passwords
PermitEmptyPasswords no

# Change default port
Port 2222

# Limit users
AllowUsers alice bob
AllowGroups sshusers

# Protocol 2 only (default in modern SSH)
Protocol 2

# Disable X11 forwarding if not needed
X11Forwarding no

# Set idle timeout
ClientAliveInterval 300
ClientAliveCountMax 2

# Limit authentication attempts
MaxAuthTries 3
MaxSessions 2

# Disable unused authentication methods
ChallengeResponseAuthentication no
KerberosAuthentication no
GSSAPIAuthentication no

# Use strong ciphers
Ciphers aes256-gcm@openssh.com,aes128-gcm@openssh.com
MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com
KexAlgorithms curve25519-sha256@libssh.org,diffie-hellman-group-exchange-sha256

# Banner
Banner /etc/ssh/banner.txt
```

**Apply changes:**
```bash
# Test configuration
sudo sshd -t

# Restart SSH
sudo systemctl restart sshd
```

### SSH Key-Based Authentication

```bash
# Generate key pair
ssh-keygen -t ed25519 -C "your_email@example.com"
# or for RSA
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"

# Copy public key to server
ssh-copy-id user@server

# Or manually
cat ~/.ssh/id_ed25519.pub | ssh user@server "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"

# Set proper permissions
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

### Two-Factor Authentication

```bash
# Install Google Authenticator
sudo apt install libpam-google-authenticator

# Configure for user
google-authenticator

# Edit /etc/pam.d/sshd (add at top)
auth required pam_google_authenticator.so

# Edit /etc/ssh/sshd_config
ChallengeResponseAuthentication yes

# Restart SSH
sudo systemctl restart sshd
```

### Fail2ban

Automatically ban IPs with repeated failed login attempts.

```bash
# Install
sudo apt install fail2ban

# Configure /etc/fail2ban/jail.local
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5
destemail = admin@example.com
sendername = Fail2Ban
action = %(action_mwl)s

[sshd]
enabled = true
port = ssh
logpath = /var/log/auth.log
maxretry = 3

# Start service
sudo systemctl enable fail2ban
sudo systemctl start fail2ban

# Check status
sudo fail2ban-client status sshd

# Unban IP
sudo fail2ban-client set sshd unbanip 192.168.1.100
```

---

## 5. Encryption

### Disk Encryption (LUKS)

**LUKS** (Linux Unified Key Setup) provides full-disk encryption.

```bash
# Check if device is already encrypted
sudo cryptsetup isLuks /dev/sdb1

# Encrypt partition (DESTROYS DATA!)
sudo cryptsetup luksFormat /dev/sdb1

# Open encrypted partition
sudo cryptsetup luksOpen /dev/sdb1 my_encrypted_disk

# Create filesystem
sudo mkfs.ext4 /dev/mapper/my_encrypted_disk

# Mount
sudo mount /dev/mapper/my_encrypted_disk /mnt/secure

# Use normally...

# Unmount and close
sudo umount /mnt/secure
sudo cryptsetup luksClose my_encrypted_disk
```

**Auto-mount encrypted partition:**

```bash
# Add key file
sudo dd if=/dev/urandom of=/root/keyfile bs=1024 count=4
sudo chmod 0400 /root/keyfile
sudo cryptsetup luksAddKey /dev/sdb1 /root/keyfile

# Add to /etc/crypttab
my_encrypted_disk /dev/sdb1 /root/keyfile luks

# Add to /etc/fstab
/dev/mapper/my_encrypted_disk /mnt/secure ext4 defaults 0 2
```

### File Encryption (GPG)

```bash
# Generate GPG key
gpg --full-generate-key

# List keys
gpg --list-keys

# Encrypt file
gpg --encrypt --recipient your_email@example.com file.txt

# Decrypt file
gpg --decrypt file.txt.gpg > file.txt

# Encrypt symmetrically (password-based)
gpg --symmetric file.txt

# Sign file
gpg --sign file.txt

# Verify signature
gpg --verify file.txt.gpg
```

### SSL/TLS Certificates

**Generate self-signed certificate:**
```bash
# Create private key and certificate
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/private/selfsigned.key \
    -out /etc/ssl/certs/selfsigned.crt

# Create strong DH parameters
sudo openssl dhparam -out /etc/ssl/certs/dhparam.pem 2048
```

**Let's Encrypt (certbot):**
```bash
# Install certbot
sudo apt install certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d example.com -d www.example.com

# Auto-renewal (already configured)
sudo systemctl status certbot.timer

# Test renewal
sudo certbot renew --dry-run
```

---

## 6. User and Access Management

### User Account Security

```bash
# Set password expiry
sudo chage -M 90 username     # Max 90 days
sudo chage -m 7 username      # Min 7 days between changes
sudo chage -W 7 username      # Warning 7 days before expiry

# View password settings
sudo chage -l username

# Lock account
sudo usermod -L username
# or
sudo passwd -l username

# Unlock account
sudo usermod -U username

# Set account expiration
sudo usermod -e 2026-12-31 username

# Disable account (no login possible)
sudo usermod -s /usr/sbin/nologin username
```

### Password Policy

**Edit `/etc/login.defs`:**
```bash
PASS_MAX_DAYS   90
PASS_MIN_DAYS   7
PASS_MIN_LEN    12
PASS_WARN_AGE   14
```

**Install password quality checker:**
```bash
sudo apt install libpam-pwquality

# Edit /etc/pam.d/common-password
password requisite pam_pwquality.so retry=3 minlen=12 difok=3 ucredit=-1 lcredit=-1 dcredit=-1 ocredit=-1
```

### sudo Configuration

```bash
# Edit sudoers (ALWAYS use visudo)
sudo visudo

# Grant specific command
username ALL=(ALL) /usr/bin/systemctl restart nginx

# Passwordless sudo for specific command
username ALL=(ALL) NOPASSWD: /usr/bin/apt update

# Sudo group (standard)
%sudo ALL=(ALL:ALL) ALL

# Limit sudo to specific hosts
username webserver=(ALL) ALL

# Sudo logging
Defaults logfile="/var/log/sudo.log"
Defaults log_year, log_host, loglinelen=0

# Require password re-entry
Defaults timestamp_timeout=0
```

### PAM (Pluggable Authentication Modules)

```bash
# View PAM configuration
ls /etc/pam.d/

# Common configurations
/etc/pam.d/common-auth       # Authentication
/etc/pam.d/common-password   # Password management
/etc/pam.d/common-session    # Session setup
/etc/pam.d/common-account    # Account verification

# Lock account after failed attempts
# Edit /etc/pam.d/common-auth
auth required pam_tally2.so deny=5 unlock_time=900

# View failed attempts
sudo pam_tally2 --user username

# Reset failed attempts
sudo pam_tally2 --user username --reset
```

---

## 7. Security Auditing

### Log Monitoring

```bash
# Authentication logs
sudo tail -f /var/log/auth.log

# System logs
sudo journalctl -f

# Failed login attempts
sudo grep "Failed password" /var/log/auth.log

# Successful logins
sudo grep "Accepted" /var/log/auth.log

# Sudo usage
sudo grep "sudo" /var/log/auth.log

# Watch for specific user
sudo grep "user alice" /var/log/auth.log
```

### Automated Auditing Tools

**Lynis:**
```bash
# Install
sudo apt install lynis

# Run audit
sudo lynis audit system

# Review report
sudo cat /var/log/lynis.log

# Automated daily scans
echo "0 3 * * * root /usr/sbin/lynis audit system --cronjob" | sudo tee -a /etc/crontab
```

**rkhunter (Rootkit Hunter):**
```bash
# Install
sudo apt install rkhunter

# Update database
sudo rkhunter --update

# Run scan
sudo rkhunter --check --skip-keypress

# View log
sudo cat /var/log/rkhunter.log

# Daily scans
sudo systemctl enable rkhunter.timer
```

**AIDE (Advanced Intrusion Detection Environment):**
```bash
# Install
sudo apt install aide

# Initialize database
sudo aideinit

# Copy database
sudo cp /var/lib/aide/aide.db.new /var/lib/aide/aide.db

# Run check
sudo aide --check

# Update database after legitimate changes
sudo aide --update
sudo cp /var/lib/aide/aide.db.new /var/lib/aide/aide.db
```

### File Integrity Monitoring

```bash
# Create checksums at installation
sudo find /bin /sbin /usr/bin /usr/sbin -type f -exec md5sum {} \; > /root/checksums.txt

# Verify later
md5sum -c /root/checksums.txt
```

---

## 8. System Hardening

### Kernel Hardening (sysctl)

**Edit `/etc/sysctl.conf` or files in `/etc/sysctl.d/`:**

```bash
# Prevent IP spoofing
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Disable IP forwarding (unless router)
net.ipv4.ip_forward = 0
net.ipv6.conf.all.forwarding = 0

# Disable ICMP redirects
net.ipv4.conf.all.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0

# Ignore ICMP ping requests (optional)
net.ipv4.icmp_echo_ignore_all = 1

# Log suspicious packets
net.ipv4.conf.all.log_martians = 1

# Protect against SYN flood
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_max_syn_backlog = 2048

# Increase randomness for PID generation
kernel.pid_max = 65536

# Disable core dumps
kernel.core_uses_pid = 1
fs.suid_dumpable = 0

# Apply changes
sudo sysctl -p
```

### Remove Unnecessary Services

```bash
# List all services
systemctl list-unit-files --type=service

# Disable unnecessary services
sudo systemctl disable bluetooth.service
sudo systemctl disable cups.service
sudo systemctl disable avahi-daemon.service

# Remove unnecessary packages
sudo apt purge telnet ftp rsh-client
```

### Secure Shared Memory

```bash
# Edit /etc/fstab (add)
tmpfs /run/shm tmpfs defaults,noexec,nosuid 0 0

# Remount
sudo mount -o remount /run/shm
```

### File Permission Hardening

```bash
# Secure sensitive files
sudo chmod 600 /etc/ssh/sshd_config
sudo chmod 600 /boot/grub/grub.cfg
sudo chmod 640 /etc/shadow

# Find world-writable files
sudo find / -perm -0002 -type f 2>/dev/null

# Find files with no owner
sudo find / -nouser -o -nogroup 2>/dev/null

# Find SUID/SGID files
sudo find / -perm /6000 -type f 2>/dev/null
```

### Disable USB Storage

```bash
# Blacklist USB storage
echo "blacklist usb-storage" | sudo tee /etc/modprobe.d/blacklist-usb.conf

# Apply (reboot or)
sudo modprobe -r usb-storage
```

---

## 9. Intrusion Detection

### OSSEC (Host-based IDS)

```bash
# Download and install
wget https://github.com/ossec/ossec-hids/archive/3.7.0.tar.gz
tar -xzf 3.7.0.tar.gz
cd ossec-hids-3.7.0
sudo ./install.sh

# Start OSSEC
sudo /var/ossec/bin/ossec-control start

# View alerts
sudo tail -f /var/ossec/logs/alerts/alerts.log
```

### Snort (Network IDS)

```bash
# Install
sudo apt install snort

# Configure /etc/snort/snort.conf
# Set HOME_NET to your network

# Run Snort
sudo snort -A console -c /etc/snort/snort.conf -i eth0

# View logs
sudo tail -f /var/log/snort/alert
```

### Tripwire (File Integrity)

```bash
# Install
sudo apt install tripwire

# Initialize
sudo tripwire --init

# Run check
sudo tripwire --check

# Update database after changes
sudo tripwire --update --twrfile /var/lib/tripwire/report/hostname-YYYYMMDD-HHMMSS.twr
```

---

## 10. Security Best Practices

### Regular Updates

```bash
# Enable automatic security updates (Ubuntu)
sudo apt install unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades

# Manual updates
sudo apt update && sudo apt upgrade -y
```

### Minimal Installation

- Install only what you need
- Remove unnecessary packages
- Disable unused services
- Close unused ports

### Network Segmentation

- Use VLANs to separate traffic
- Implement DMZ for public-facing services
- Isolate sensitive systems

### Backup Strategy

```bash
# 3-2-1 Rule:
# - 3 copies of data
# - 2 different media types
# - 1 offsite backup

# Example backup script
#!/bin/bash
DATE=$(date +%Y%m%d)
tar -czf /backup/system-$DATE.tar.gz /etc /home
rsync -avz /backup/ remote-server:/remote/backup/
```

### Security Checklist

✅ Keep system updated  
✅ Use strong passwords / key-based auth  
✅ Enable firewall  
✅ Disable root login  
✅ Use sudo instead of root  
✅ Enable SELinux/AppArmor  
✅ Encrypt sensitive data  
✅ Monitor logs regularly  
✅ Perform regular backups  
✅ Audit user accounts  
✅ Remove unnecessary services  
✅ Use fail2ban  
✅ Enable automatic security updates  
✅ Implement IDS/IPS  
✅ Regular security audits  

---

## Hands-On Labs

### Lab 1: Configure Firewall

Set up a complete firewall configuration with ufw.

```bash
# Reset firewall
sudo ufw --force reset

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH (limit for brute-force protection)
sudo ufw limit 22/tcp

# Allow web traffic
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Allow from specific network
sudo ufw allow from 192.168.1.0/24

# Enable firewall
sudo ufw enable

# Check status
sudo ufw status verbose
```

### Lab 2: Harden SSH

Implement comprehensive SSH security.

### Lab 3: Implement File Encryption

Practice encrypting files and partitions.

### Lab 4: Security Audit

Run a complete security audit with Lynis and address findings.

### Lab 5: Intrusion Detection Setup

Set up and configure fail2ban with custom rules.

---

## Knowledge Check

1. What are the three components of the CIA triad?
2. What is the difference between SELinux and AppArmor?
3. How do you save iptables rules permanently?
4. What is the purpose of fail2ban?
5. How does LUKS encryption work?
6. What is the principle of least privilege?
7. Why should you never edit /etc/sudoers directly?
8. What is the difference between host-based and network-based IDS?
9. What is a SUID bit and why is it a security concern?
10. What is defense in depth?

---

## Advanced Challenges

1. **Build a Bastion Host**: Configure a hardened jump server for secure access.

2. **Implement Network Segmentation**: Set up multiple security zones with iptables.

3. **Create Security Automation**: Build scripts to automatically harden new systems.

4. **Setup Centralized Logging**: Configure syslog-ng to aggregate logs from multiple servers.

5. **Penetration Testing**: Use your own isolated network to test security measures.

---

## Additional Resources

- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks/)
- [NIST Cybersecurity Framework](https://www.nist.gov/cyberframework)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [Linux Security Wiki](https://kernsec.org/wiki/)
- [Red Hat SELinux Guide](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/using_selinux/)

---

## Module Checklist

- [ ] Configure and manage firewalls
- [ ] Implement SELinux or AppArmor
- [ ] Harden SSH configuration
- [ ] Encrypt data at rest and in transit
- [ ] Manage user accounts securely
- [ ] Perform security audits
- [ ] Implement system hardening measures
- [ ] Set up intrusion detection
- [ ] Monitor logs for security events
- [ ] Follow security best practices

---

**Next Module**: [Module 16 - Capstone Project](../16-capstone-project/README.md)

---

*Last Updated: March 11, 2026*
