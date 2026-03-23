# Lab 03: Complete Security Hardening

## Objectives
- Apply comprehensive security hardening
- Implement defense-in-depth strategy
- Configure SELinux/AppArmor policies
- Set up intrusion detection
- Implement security auditing
- Configure automated compliance checking

## Prerequisites
- Completed Lab 01-02
- Module 14 Security knowledge
- Running infrastructure

## Estimated Time
90 minutes

## Overview

Implement complete security stack:
- **Mandatory Access Control**: SELinux/AppArmor
- **Network Security**: Firewall, IDS/IPS
- **Application Security**: Web server hardening
- **Data Security**: Encryption at rest and in transit
- **Audit**: Comprehensive logging and monitoring
- **Compliance**: Automated security scans

## Part 1: SELinux Configuration

### 1.1 SELinux Policy for Web Application

```bash
cat > configure-selinux.sh << 'EOF'
#!/bin/bash

echo "=== Configuring SELinux for Web Stack ==="

# Enable SELinux (if not already)
sudo setenforce 1
sudo sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config

# Set contexts for application
sudo semanage fcontext -a -t httpd_sys_content_t "/var/www(/.*)?"
sudo semanage fcontext -a -t httpd_sys_rw_content_t "/var/www/static(/.*)?"
sudo semanage fcontext -a -t httpd_log_t "/var/log/nginx(/.*)?"
sudo semanage fcontext -a -t mysqld_db_t "/data/mysql(/.*)?"
sudo restorecon -Rv /var/www /var/log/nginx /data/mysql

# Allow nginx to connect to application
sudo setsebool -P httpd_can_network_connect 1
sudo setsebool -P httpd_can_network_connect_db 1

# Allow nginx to send email (for alerts)
sudo setsebool -P httpd_can_sendmail 1

# Custom policy for application
cat > appserver.te << 'POLICY'
module appserver 1.0;

require {
    type httpd_t;
    type redis_port_t;
    type mysqld_port_t;
    class tcp_socket name_connect;
}

# Allow httpd to connect to Redis
allow httpd_t redis_port_t:tcp_socket name_connect;

# Allow httpd to connect to MySQL
allow httpd_t mysqld_port_t:tcp_socket name_connect;
POLICY

# Compile and install module
checkmodule -M -m -o appserver.mod appserver.te
semodule_package -o appserver.pp -m appserver.mod
sudo semodule -i appserver.pp

echo "SELinux configured"

EOF

chmod +x configure-selinux.sh
# sudo ./configure-selinux.sh  # Run on RHEL/CentOS
```

### 1.2 AppArmor Profiles (Ubuntu)

```bash
cat > configure-apparmor.sh << 'EOF'
#!/bin/bash

echo "=== Configuring AppArmor ==="

# Install AppArmor utilities
sudo apt-get install -y apparmor-utils apparmor-profiles

# Create profile for application
cat > /etc/apparmor.d/opt.app.app << 'PROFILE'
#include <tunables/global>

/opt/app/venv/bin/python3 {
  #include <abstractions/base>
  #include <abstractions/python>
  
  # Application files
  /opt/app/** r,
  /opt/app/venv/** r,
  /opt/app/venv/bin/python3 ix,
  
  # Configuration
  /etc/app/** r,
  
  # Logging
  /var/log/app/** rw,
  
  # Database socket
  /var/run/mysqld/mysqld.sock rw,
  
  # Redis socket
  /var/run/redis/redis.sock rw,
  
  # Network
  network inet stream,
  network inet dgram,
  network inet6 stream,
  network inet6 dgram,
  
  # System
  /proc/sys/net/core/somaxconn r,
  /sys/devices/system/cpu/ r,
  
  # Deny dangerous capabilities
  deny capability sys_admin,
  deny capability sys_module,
  deny capability sys_rawio,
}
PROFILE

# Nginx profile
cat > /etc/apparmor.d/usr.sbin.nginx << 'NGINX'
#include <tunables/global>

/usr/sbin/nginx {
  #include <abstractions/base>
  #include <abstractions/nameservice>
  #include <abstractions/openssl>
  
  capability dac_override,
  capability setgid,
  capability setuid,
  capability net_bind_service,
  
  # Configuration
  /etc/nginx/** r,
  /etc/ssl/certs/** r,
  /etc/ssl/private/** r,
  
  # Web content
  /var/www/** r,
  
  # Logging
  /var/log/nginx/** w,
  
  # Runtime
  /run/nginx.pid w,
  /var/cache/nginx/** rw,
  
  # Upstream connections
  network inet stream,
  network inet6 stream,
  
  # Deny dangerous access
  deny /etc/shadow r,
  deny /etc/passwd w,
  deny /root/** rw,
}
NGINX

# Load profiles
sudo apparmor_parser -r /etc/apparmor.d/opt.app.app
sudo apparmor_parser -r /etc/apparmor.d/usr.sbin.nginx

# Set to enforce
sudo aa-enforce /opt/app/venv/bin/python3
sudo aa-enforce /usr/sbin/nginx

echo "AppArmor configured"

EOF

chmod +x configure-apparmor.sh
sudo ./configure-apparmor.sh
```

## Part 2: Network Security

### 2.1 Advanced Firewall Rules

```bash
cat > configure-firewall.sh << 'EOF'
#!/bin/bash

echo "=== Configuring Advanced Firewall ==="

# Install nftables
sudo apt-get install -y nftables

# Create nftables configuration
cat > /etc/nftables.conf << 'NFT'
#!/usr/sbin/nft -f

flush ruleset

# Define variables
define wan_if = eth0
define dmz_if = eth1
define internal_if = eth2

define web_servers = { 10.0.10.11, 10.0.10.12 }
define app_servers = { 10.0.20.11, 10.0.20.12, 10.0.20.13 }
define db_servers = { 10.0.30.11, 10.0.30.12, 10.0.30.13 }

define allowed_countries = { US, CA, GB }

table inet filter {
    # Rate limiting
    set ratelimit_ssh {
        type ipv4_addr
        flags timeout
    }

    set blacklist {
        type ipv4_addr
        flags timeout
    }

    # Input chain
    chain input {
        type filter hook input priority 0; policy drop;
        
        # Accept loopback
        iif lo accept
        
        # Accept established/related
        ct state established,related accept
        
        # Drop invalid
        ct state invalid drop
        
        # Blacklist
        ip saddr @blacklist drop
        
        # ICMP
        ip protocol icmp icmp type { echo-request, echo-reply } limit rate 5/second accept
        
        # SSH with rate limiting
        tcp dport 22 ct state new limit rate 3/minute add @ratelimit_ssh { ip saddr timeout 1m } accept
        
        # Management networks only
        iif $internal_if tcp dport { 9090, 3000, 9200, 5601 } accept
        
        # Drop and log everything else
        log prefix "INPUT_DROP: " limit rate 5/minute drop
    }

    # Forward chain
    chain forward {
        type filter hook forward priority 0; policy drop;
        
        # Established/related
        ct state established,related accept
        
        # DMZ to Application tier
        iif $dmz_if oif $internal_if ip saddr $web_servers ip daddr $app_servers tcp dport 8000 accept
        
        # Application to Database tier
        iif $internal_if ip saddr $app_servers ip daddr $db_servers tcp dport { 3306, 5432 } accept
        
        # Application to Redis
        iif $internal_if ip saddr $app_servers tcp dport 6379 accept
        
        # Log dropped forwards
        log prefix "FORWARD_DROP: " limit rate 5/minute drop
    }

    # Output chain
    chain output {
        type filter hook output priority 0; policy accept;
        
        # Allow outbound
        ct state new,established,related accept
    }
}

# NAT table
table ip nat {
    chain prerouting {
        type nat hook prerouting priority -100;
        
        # Port forwarding
        tcp dport 80 dnat to 10.0.10.10:80
        tcp dport 443 dnat to 10.0.10.10:443
    }

    chain postrouting {
        type nat hook postrouting priority 100;
        
        # Masquerade outbound
        oif $wan_if masquerade
    }
}

# DDoS protection
table inet ddos {
    set syn_flood {
        type ipv4_addr
        flags timeout
    }

    chain input {
        type filter hook input priority -100;
        
        # SYN flood protection
        tcp flags & (fin|syn|rst|ack) == syn \
            ct state new \
            limit rate over 20/second burst 30 packets \
            add @syn_flood { ip saddr timeout 10m } \
            drop
        
        # Port scan protection
        tcp flags & (fin|syn|rst|psh|ack|urg) == fin|syn|rst|psh|ack|urg drop
        tcp flags & (fin|syn) == fin|syn drop
        tcp flags & (syn|rst) == syn|rst drop
        tcp flags & (fin|rst) == fin|rst drop
        tcp flags == fin|psh|urg drop
    }
}
NFT

sudo systemctl enable nftables
sudo systemctl restart nftables

echo "Firewall configured"

EOF

chmod +x configure-firewall.sh
sudo ./configure-firewall.sh
```

### 2.2 Intrusion Detection System

```bash
cat > install-ids.sh << 'EOF'
#!/bin/bash

echo "=== Installing Suricata IDS ==="

sudo apt-get install -y software-properties-common
sudo add-apt-repository ppa:oisf/suricata-stable
sudo apt-get update
sudo apt-get install -y suricata

# Update rules
sudo suricata-update

# Configure Suricata
cat > /etc/suricata/suricata.yaml << 'YAML'
vars:
  address-groups:
    HOME_NET: "[10.0.0.0/8]"
    EXTERNAL_NET: "!$HOME_NET"
    HTTP_SERVERS: "$HOME_NET"
    SMTP_SERVERS: "$HOME_NET"
    SQL_SERVERS: "[10.0.30.0/24]"
    DNS_SERVERS: "$HOME_NET"

af-packet:
  - interface: eth0
    cluster-id: 99
    cluster-type: cluster_flow
    defrag: yes

outputs:
  - eve-log:
      enabled: yes
      filetype: regular
      filename: eve.json
      types:
        - alert
        - http
        - dns
        - tls
        - files
        - ssh

  - stats:
      enabled: yes
      filename: stats.log

# Rules
default-rule-path: /var/lib/suricata/rules
rule-files:
  - suricata.rules

# Detection engine
detect-engine:
  - profile: high
  - sgh-mpm-context: full
  - inspection-recursion-limit: 3000

# App layer protocols
app-layer:
  protocols:
    http:
      enabled: yes
    tls:
      enabled: yes
    ssh:
      enabled: yes
    smtp:
      enabled: yes
YAML

# Custom rules
cat > /var/lib/suricata/rules/custom.rules << 'RULES'
# SQL injection attempts
alert http any any -> $HTTP_SERVERS any (msg:"Possible SQL injection";  content:"union"; http_uri; nocase; sid:1000001;)
alert http any any -> $HTTP_SERVERS any (msg:"Possible SQL injection"; content:"select"; http_uri; nocase; sid:1000002;)

# Command injection
alert http any any -> $HTTP_SERVERS any (msg:"Possible command injection"; pcre:"/(\||;|`|\\$\()/"; sid:1000003;)

# Path traversal
alert http any any -> $HTTP_SERVERS any (msg:"Path traversal attempt"; content:"../"; http_uri; sid:1000004;)

# Brute force SSH
alert ssh any any -> $HOME_NET 22 (msg:"SSH brute force attempt"; threshold: type both, track by_src, count 5, seconds 60; sid:1000005;)

# Port scanning
alert tcp any any -> $HOME_NET any (msg:"Port scan detected"; flags:S; threshold: type both, track by_src, count 20, seconds 10; sid:1000006;)
RULES

sudo systemctl enable suricata
sudo systemctl start suricata

echo "Suricata IDS installed"

EOF

chmod +x install-ids.sh
sudo ./install-ids.sh
```

## Part 3: Data Encryption

### 3.1 SSL/TLS Configuration

```bash
cat > configure-ssl.sh << 'EOF'
#!/bin/bash

echo "=== Configuring SSL/TLS ==="

# Generate self-signed certificate (use Let's Encrypt in production)
sudo mkdir -p /etc/ssl/private
sudo openssl req -x509 -nodes -days 365 -newkey rsa:4096 \
    -keyout /etc/ssl/private/nginx-selfsigned.key \
    -out /etc/ssl/certs/nginx-selfsigned.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=app.example.com"

# Generate Diffie-Hellman parameters
sudo openssl dhparam -out /etc/ssl/certs/dhparam.pem 2048

# SSL configuration snippet
cat > /etc/nginx/snippets/ssl-params.conf << 'SSL'
# Modern SSL configuration
ssl_protocols TLSv1.2 TLSv1.3;
ssl_prefer_server_ciphers on;
ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384;
ssl_ecdh_curve secp384r1;
ssl_session_timeout 10m;
ssl_session_cache shared:SSL:10m;
ssl_session_tickets off;
ssl_stapling on;
ssl_stapling_verify on;

# DH parameters
ssl_dhparam /etc/ssl/certs/dhparam.pem;

# Security headers
add_header Strict-Transport-Security "max-age=63072000; includeSubDomains; preload" always;
add_header X-Frame-Options DENY always;
add_header X-Content-Type-Options nosniff always;
add_header X-XSS-Protection "1; mode=block" always;
add_header Referrer-Policy "no-referrer-when-downgrade" always;
add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;
SSL

# Update nginx config
cat > /etc/nginx/sites-available/app-secure << 'NGINX'
# HTTP to HTTPS redirect
server {
    listen 80;
    server_name app.example.com;
    return 301 https://$server_name$request_uri;
}

# HTTPS server
server {
    listen 443 ssl http2;
    server_name app.example.com;
    
    ssl_certificate /etc/ssl/certs/nginx-selfsigned.crt;
    ssl_certificate_key /etc/ssl/private/nginx-selfsigned.key;
    include snippets/ssl-params.conf;
    
    # Logging
    access_log /var/log/nginx/app-ssl-access.log;
    error_log /var/log/nginx/app-ssl-error.log;
    
    # Application proxy
    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINX

sudo ln -sf /etc/nginx/sites-available/app-secure /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx

echo "SSL/TLS configured"

EOF

chmod +x configure-ssl.sh
sudo ./configure-ssl.sh
```

### 3.2 Database Encryption

```bash
cat > configure-db-encryption.sh << 'EOF'
#!/bin/bash

echo "=== Configuring Database Encryption ==="

# Enable MySQL encryption at rest
cat >> /etc/mysql/mysql.conf.d/encryption.cnf << 'ENCRYPT'
[mysqld]
# Encryption at rest
early-plugin-load=keyring_file.so
keyring_file_data=/var/lib/mysql-keyring/keyring

# Enable table encryption
default_table_encryption=ON
innodb_encrypt_tables=ON
innodb_encrypt_log=ON
innodb_encrypt_online_alter_logs=ON
innodb_encrypt_temporary_tables=ON

# Binary log encryption
binlog_encryption=ON
ENCRYPT

# Create keyring directory
sudo mkdir -p /var/lib/mysql-keyring
sudo chown mysql:mysql /var/lib/mysql-keyring
sudo chmod 750 /var/lib/mysql-keyring

# SSL for MySQL connections
sudo mysql_ssl_rsa_setup --datadir=/var/lib/mysql

cat >> /etc/mysql/mysql.conf.d/ssl.cnf << 'MYSQLSSL'
[mysqld]
# Require SSL
require_secure_transport=ON

# SSL configuration
ssl-ca=/var/lib/mysql/ca.pem
ssl-cert=/var/lib/mysql/server-cert.pem
ssl-key=/var/lib/mysql/server-key.pem

[client]
ssl-ca=/var/lib/mysql/ca.pem
ssl-cert=/var/lib/mysql/client-cert.pem
ssl-key=/var/lib/mysql/client-key.pem
MYSQLSSL

sudo systemctl restart mysql

echo "Database encryption configured"

EOF

chmod +x configure-db-encryption.sh
# sudo ./configure-db-encryption.sh  # Requires MySQL 5.7.11+
```

## Part 4: Security Auditing

### 4.1 Comprehensive Audit Rules

```bash
cat > configure-auditing.sh << 'EOF'
#!/bin/bash

echo "=== Configuring Security Auditing ==="

sudo apt-get install -y auditd audispd-plugins

# Audit rules
cat > /etc/audit/rules.d/hardening.rules << 'AUDIT'
# Delete all existing rules
-D

# Buffer size
-b 8192

# Failure mode
-f 1

# Audit system calls
-a always,exit -F arch=b64 -S adjtimex -S settimeofday -k time-change
-a always,exit -F arch=b64 -S clock_settime -k time-change
-a always,exit -F arch=b64 -S sethostname -S setdomainname -k system-locale

# User/group modifications
-w /etc/group -p wa -k identity
-w /etc/passwd -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# Network configuration
-a always,exit -F arch=b64 -S sethostname -S setdomainname -k network-change
-w /etc/hosts -p wa -k network-change
-w /etc/network/ -p wa -k network-change

# Login/logout events
-w /var/log/faillog -p wa -k logins
-w /var/log/lastlog -p wa -k logins
-w /var/run/utmp -p wa -k session
-w /var/log/wtmp -p wa -k session
-w /var/log/btmp -p wa -k session

# Process and session initiation
-w /etc/sudoers -p wa -k sudoers
-w /etc/sudoers.d/ -p wa -k sudoers

# Application file integrity
-w /opt/app/ -p wa -k app-files
-w /etc/nginx/ -p wa -k nginx-config
-w /etc/mysql/ -p wa -k mysql-config

# Privileged commands
-a always,exit -F path=/usr/bin/sudo -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged
-a always,exit -F path=/usr/bin/su -F perm=x -F auid>=1000 -F auid!=4294967295 -k privileged

# File deletion by users
-a always,exit -F arch=b64 -S unlink -S unlinkat -S rename -S renameat -F auid>=1000 -F auid!=4294967295 -k delete

# Make configuration immutable
-e 2
AUDIT

# Load rules
sudo augenrules --load

# Configure auditd
cat > /etc/audit/auditd.conf << 'CONF'
log_file = /var/log/audit/audit.log
log_format = ENRICHED
log_group = root
priority_boost = 4
flush = INCREMENTAL_ASYNC
freq = 50
num_logs = 5
max_log_file = 100
max_log_file_action = ROTATE
space_left = 500
space_left_action = EMAIL
action_mail_acct = root
admin_space_left = 100
admin_space_left_action = HALT
disk_full_action = HALT
disk_error_action = HALT
CONF

sudo systemctl enable auditd
sudo systemctl restart auditd

echo "Auditing configured"

EOF

chmod +x configure-auditing.sh
sudo ./configure-auditing.sh
```

### 4.2 Log Monitoring Script

```bash
cat > /opt/scripts/security-monitoring.sh << 'EOF'
#!/bin/bash

echo "=== Security Monitoring Report ==="
echo "Generated: $(date)"

# Failed login attempts
echo -e "\n=== Failed Login Attempts (Last Hour) ==="
ausearch -ts recent -m USER_LOGIN -sv no 2>/dev/null | grep -c "res=failed" || echo "0"

# Sudo usage
echo -e "\n=== Sudo Commands (Last Hour) ==="
ausearch -ts recent -k privileged 2>/dev/null | aureport -x --summary | head -20

# File modifications
echo -e "\n=== Configuration Changes (Last Hour) ==="
ausearch -ts recent -k nginx-config -k mysql-config -k app-files 2>/dev/null | wc -l

# Network changes
echo -e "\n=== Network Configuration Changes ==="
ausearch -ts today -k network-change 2>/dev/null | wc -l

# SELinux/AppArmor denials
echo -e "\n=== Security Module Denials ==="
if command -v ausearch &> /dev/null; then
    ausearch -m avc -ts recent 2>/dev/null | wc -l || echo "0"
fi
if command -v aa-status &> /dev/null; then
    sudo aa-status --profiled 2>/dev/null | grep -c "complain\|enforce" || echo "0"
fi

# Suspicious activities
echo -e "\n=== Suspicious Activities ==="
grep -i "failed\|error\|denied" /var/log/auth.log | tail -10

# IDS alerts
echo -e "\n=== IDS Alerts (Top 10) ==="
if [ -f /var/log/suricata/eve.json ]; then
    jq -r 'select(.event_type=="alert") | .alert.signature' /var/log/suricata/eve.json 2>/dev/null | \
        sort | uniq -c | sort -rn | head -10
fi

EOF

chmod +x /opt/scripts/security-monitoring.sh

# Add to cron
(crontab -l 2>/dev/null; echo "0 */6 * * * /opt/scripts/security-monitoring.sh | mail -s 'Security Report' admin@example.com") | crontab -
```

## Part 5: Compliance Automation

### 5.1 CIS Benchmark Compliance

```bash
cat > /opt/scripts/compliance-check.sh << 'EOF'
#!/bin/bash

echo "=== CIS Benchmark Compliance Check ==="

score=0
total=0

check() {
    ((total++))
    if eval "$2"; then
        echo "✓ $1"
        ((score++))
    else
        echo "✗ $1"
    fi
}

# Filesystem configuration
check "Separate /var partition" "mount | grep -q ' /var '"
check "Separate /tmp partition" "mount | grep -q ' /tmp '"

# Secure boot settings
check "Password required for single-user mode" "grep -q '^root:[*!]:' /etc/shadow"

# Network security
check "IP forwarding disabled" "sysctl net.ipv4.ip_forward | grep -q '= 0'"
check "ICMP redirects disabled" "sysctl net.ipv4.conf.all.accept_redirects | grep -q '= 0'"
check "Secure ICMP redirects disabled" "sysctl net.ipv4.conf.all.secure_redirects | grep -q '= 0'"
check "Martian packets logged" "sysctl net.ipv4.conf.all.log_martians | grep -q '= 1'"

# Services
check "Avahi daemon disabled" "! systemctl is-enabled avahi-daemon 2>/dev/null"
check "CUPS disabled" "! systemctl is-enabled cups 2>/dev/null"
check "NFS disabled" "! systemctl is-enabled nfs-server 2>/dev/null"

# SSH hardening
check "SSH Protocol 2" "grep -q '^Protocol 2' /etc/ssh/sshd_config"
check "SSH root login disabled" "grep -q '^PermitRootLogin no' /etc/ssh/sshd_config"
check "SSH empty passwords disabled" "grep -q '^PermitEmptyPasswords no' /etc/ssh/sshd_config"

# File permissions
check "/etc/passwd permissions" "stat -L -c '%a' /etc/passwd | grep -q '644'"
check "/etc/shadow permissions" "stat -L -c '%a' /etc/shadow | grep -q '[0]00'"
check "/etc/group permissions" "stat -L -c '%a' /etc/group | grep -q '644'"

# Logging
check "Auditd enabled" "systemctl is-enabled auditd &>/dev/null"
check "Rsyslog enabled" "systemctl is-enabled rsyslog &>/dev/null"

# PAM
check "Password complexity enforced" "grep -q 'pam_pwquality.so' /etc/pam.d/common-password"
check "Failed password attempts limited" "grep -q 'pam_tally2' /etc/pam.d/common-auth || grep -q 'pam_faillock' /etc/pam.d/common-auth"

# Summary
echo -e "\n=== Compliance Score: $score/$total ==="
percentage=$((score * 100 / total))
echo "Compliance: $percentage%"

if [ $percentage -lt 70 ]; then
    echo "Status: CRITICAL - Immediate action required"
    exit 2
elif [ $percentage -lt 90 ]; then
    echo "Status: WARNING - Improvement needed"
    exit 1
else
    echo "Status: PASS"
    exit 0
fi

EOF

chmod +x /opt/scripts/compliance-check.sh
```

### 5.2 Automated Security Scanning

```bash
cat > /opt/scripts/security-scan.sh << 'EOF'
#!/bin/bash

echo "=== Automated Security Scan ==="

# Install Lynis if not present
if ! command -v lynis &> /dev/null; then
    sudo apt-get install -y lynis
fi

# Run Lynis audit
sudo lynis audit system --quick --quiet > /tmp/lynis-report.txt

# Extract key findings
echo "=== Lynis Findings ==="
grep -A5 "Suggestions" /tmp/lynis-report.txt | head -20

# Vulnerability scanning with OpenVAS (if installed)
if command -v openvas &> /dev/null; then
    echo -e "\n=== Vulnerability Scan ==="
    # Run OpenVAS scan
fi

# Check for weak passwords
echo -e "\n=== Weak Password Check ==="
sudo john --wordlist=/usr/share/john/password.lst /etc/shadow --format=crypt

# Check for rootkits
if command -v rkhunter &> /dev/null; then
    echo -e "\n=== Rootkit Check ==="
    sudo rkhunter --check --skip-keypress --report-warnings-only
fi

EOF

chmod +x /opt/scripts/security-scan.sh
```

## Challenge Exercises

### Challenge 1: Zero-Trust Architecture

**Task:** Implement zero-trust principles:
1. Mutual TLS between all services
2. Service mesh with Istio/Linkerd
3. Policy-based access control
4. Continuous authentication
5. Micro-segmentation

### Challenge 2: Security Automation

**Task:** Build automated security response:
1. Auto-block IPs after failed attempts
2. Automated vulnerability patching
3. Security event correlation
4. Automated incident response
5. Self-healing security policies

### Challenge 3: Compliance Dashboard

**Task:** Create comprehensive compliance dashboard:
1. Real-time compliance status
2. Automated remediation scripts
3. Audit trail visualization
4. Compliance reporting
5. Evidence collection

## Verification Checklist

- [ ] SELinux/AppArmor enforcing
- [ ] Firewall rules active
- [ ] IDS/IPS running and detecting
- [ ] SSL/TLS configured
- [ ] Database encryption enabled
- [ ] Audit logging comprehensive
- [ ] Compliance automated
- [ ] Security scanning scheduled

## Quick Reference

```bash
# SELinux
getenforce
semanage fcontext -l
setsebool -P boolean value
audit2allow -a

# AppArmor
aa-status
aa-enforce /path/to/profile
aa-complain /path/to/profile
aa-logprof

# Firewall
nft list ruleset
nft add rule inet filter input tcp dport 80 accept

# Audit
ausearch -k keyname
aureport --summary
auditctl -l

# Compliance
/opt/scripts/compliance-check.sh
sudo lynis audit system
```

## Cleanup

```bash
# Reset firewall if needed
sudo nft flush ruleset

# Disable audit immutable mode for changes
sudo auditctl -e 1
```

## Next Steps

Continue to [Lab 04: Automation and Orchestration](lab04-automation-orchestration.md)

---

**Estimated Completion: 90 minutes**
