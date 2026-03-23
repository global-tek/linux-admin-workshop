# Lab 03: Application Security

## Objectives
- Secure web applications
- Implement container security
- Configure service hardening
- Apply security best practices

## Prerequisites
- Root/sudo access
- Understanding of web applications
- Completed Lab 01-02

## Estimated Time
70 minutes

## Part 1: Web Application Security

### 1.1 Nginx Security Configuration

```bash
# Create lab directory
mkdir -p ~/appsec-lab
cd ~/appsec-lab

cat > nginx-hardening.conf << 'EOF'
# Nginx security configuration

# Hide version
server_tokens off;

# HTTP security headers
add_header X-Frame-Options "SAMEORIGIN" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
add_header Referrer-Policy "no-referrer-when-downgrade" always;
add_header Content-Security-Policy "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline';" always;

# SSL/TLS configuration
ssl_protocols TLSv1.2 TLSv1.3;
ssl_ciphers 'ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256';
ssl_prefer_server_ciphers off;

# Rate limiting
limit_req_zone $binary_remote_addr zone=one:10m rate=1r/s;
limit_req zone=one burst=5;

# Block common attack patterns
location ~ /\. {
    deny all;
}

location ~* \.(sql|bak|old|save|swp)$ {
    deny all;
}

# PHP security (if using PHP-FPM)
location ~ \.php$ {
    fastcgi_param HTTP_PROXY "";
    fastcgi_param PHP_ADMIN_VALUE "open_basedir=/var/www";
    include fastcgi_params;
}

EOF

echo "Nginx security configuration created"
```

### 1.2 Apache Security

```bash
cat > apache-hardening.conf << 'EOF'
# Apache security configuration

# Server tokens
ServerTokens Prod
ServerSignature Off

# Security headers
Header always set X-Frame-Options "SAMEORIGIN"
Header always set X-Content-Type-Options "nosniff"
Header always set X-XSS-Protection "1; mode=block"
Header always set Referrer-Policy "no-referrer-when-downgrade"

# Disable directory listing
Options -Indexes

# Disable server-side includes
Options -Includes

# Disable CGI execution
Options -ExecCGI

# Limit request size
LimitRequestBody 102400

# Timeout settings
Timeout 60
KeepAliveTimeout 5

# Disable TRACE
TraceEnable off

# mod_security rules
<IfModule mod_security2.c>
    SecRuleEngine On
    SecRequestBodyLimit 13107200
    SecRequestBodyNoFilesLimit 131072
</IfModule>

# SSL configuration
SSLProtocol all -SSLv3 -TLSv1 -TLSv1.1
SSLCipherSuite HIGH:!aNULL:!MD5
SSLHonorCipherOrder on

EOF

echo "Apache security configuration created"
```

## Part 2: Container Security

### 2.1 Docker Security

```bash
cat > docker-security.sh << 'EOF'
#!/bin/bash

echo "=== Docker Security Best Practices ==="

cat << 'PRACTICES'
1. Run containers as non-root:
   Dockerfile:
     RUN useradd -m appuser
     USER appuser

2. Use minimal base images:
   FROM alpine:latest
   # or
   FROM scratch

3. Scan for vulnerabilities:
   docker scan myimage:tag
   trivy image myimage:tag

4. Limit resources:
   docker run --memory=512m --cpus=1 myimage

5. Read-only filesystem:
   docker run --read-only myimage

6. Drop capabilities:
   docker run --cap-drop=ALL --cap-add=NET_BIND_SERVICE myimage

7. Use security profiles:
   docker run --security-opt=no-new-privileges myimage
   docker run --security-opt apparmor=docker-default myimage

8. No privileged containers:
   # Avoid: docker run --privileged

9. Scan images:
   # Dockerfile linting
   docker run --rm -i hadolint/hadolint < Dockerfile

10. Network isolation:
    docker network create --driver bridge isolated
    docker run --network=isolated myimage

PRACTICES

# Example secure Dockerfile
cat > Dockerfile.secure << 'DOCKER'
FROM alpine:3.18

# Run as non-root
RUN addgroup -g 1000 appgroup && \
    adduser -D -u 1000 -G appgroup appuser

# Install dependencies
RUN apk --no-cache add python3

# Copy application
WORKDIR /app
COPY --chown=appuser:appgroup . /app

# Switch to non-root
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=3s \
  CMD wget --quiet --tries=1 --spider http://localhost:8080/health || exit 1

# Run application
CMD ["python3", "app.py"]
DOCKER

echo "Created Dockerfile.secure"

EOF

chmod +x docker-security.sh
./docker-security.sh
```

### 2.2 Container Runtime Security

```bash
cat > container-runtime-security.sh << 'EOF'
#!/bin/bash

echo "=== Container Runtime Security ==="

# Create Docker daemon configuration
cat > daemon.json << 'JSON'
{
  "icc": false,
  "log-level": "info",
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "userland-proxy": false,
  "no-new-privileges": true,
  "seccomp-profile": "/etc/docker/seccomp.json",
  "live-restore": true
}
JSON

echo "Docker daemon config created: daemon.json"
echo "Copy to: /etc/docker/daemon.json"

# Example docker-compose with security
cat > docker-compose-secure.yml << 'COMPOSE'
version: '3.8'

services:
  webapp:
    image: myapp:latest
    read_only: true
    security_opt:
      - no-new-privileges:true
      - apparmor:docker-default
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
    tmpfs:
      - /tmp
    networks:
      - frontend
    deploy:
      resources:
        limits:
          cpus: '0.5'
          memory: 512M
        reservations:
          cpus: '0.25'
          memory: 256M

networks:
  frontend:
    driver: bridge
    driver_opts:
      com.docker.network.bridge.enable_icc: "false"
COMPOSE

echo "Created docker-compose-secure.yml"

EOF

chmod +x container-runtime-security.sh
./container-runtime-security.sh
```

## Part 3: Service Hardening

### 3.1 SSH Hardening

```bash
cat >ssh-hardening.sh << 'EOF'
#!/bin/bash

echo "=== SSH Hardening ==="

# Backup original config
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# Create hardened configuration
cat > sshd_config.hardened << 'SSH'
# SSH Hardened Configuration

# Protocol and Port
Port 22
Protocol 2

# Authentication
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys
PermitEmptyPasswords no
ChallengeResponseAuthentication no

# Key Exchange
KexAlgorithms curve25519-sha256,curve25519-sha256@libssh.org,diffie-hellman-group-exchange-sha256
Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com,aes256-ctr,aes192-ctr,aes128-ctr
MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com

# Limits
MaxAuthTries 3
MaxSessions 2
LoginGraceTime 20s
ClientAliveInterval 300
ClientAliveCountMax 2

# Access Control
AllowUsers yourusername
DenyUsers root
AllowGroups sshusers

# Features
X11Forwarding no
AllowTcpForwarding no
AllowAgentForwarding no
PermitTunnel no
GatewayPorts no

# Logging
SyslogFacility AUTH
LogLevel VERBOSE

# Banner
Banner /etc/ssh/banner.txt

SSH

echo "Hardened SSH config created: sshd_config.hardened"
echo "Review and copy to /etc/ssh/sshd_config"

# Create banner
cat > banner.txt << 'BANNER'
******************************************************************
*                    AUTHORIZED ACCESS ONLY                      *
*          Unauthorized access is prohibited by law              *
*            All activities are monitored and logged             *
******************************************************************
BANNER

echo "Created banner.txt"

EOF

chmod +x ssh-hardening.sh
./ssh-hardening.sh
```

### 3.2 Database Security

```bash
cat > database-security.sh << 'EOF'
#!/bin/bash

echo "=== Database Security Hardening ==="

# MySQL/MariaDB hardening
cat > mysql-hardening.sh << 'MYSQL'
#!/bin/bash

echo "MySQL/MariaDB Security Checklist"

# Secure installation
sudo mysql_secure_installation

# Configuration hardening
cat >> /etc/mysql/my.cnf << 'CNF'
[mysqld]
# Network
bind-address = 127.0.0.1
skip-networking

# Security
local-infile = 0
symbolic-links = 0

# Logging
log-error = /var/log/mysql/error.log
general_log = 1
general_log_file = /var/log/mysql/general.log

# SSL
require_secure_transport = ON
ssl-ca = /etc/mysql/ca.pem
ssl-cert = /etc/mysql/server-cert.pem
ssl-key = /etc/mysql/server-key.pem
CNF

# User permissions
mysql -u root -p << 'SQL'
-- Remove anonymous users
DELETE FROM mysql.user WHERE User='';

-- Remove remote root
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');

-- Remove test database
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';

-- Create app user with limited permissions
CREATE USER 'appuser'@'localhost' IDENTIFIED BY 'strong_password';
GRANT SELECT, INSERT, UPDATE, DELETE ON appdb.* TO 'appuser'@'localhost';

FLUSH PRIVILEGES;
SQL

MYSQL

# PostgreSQL hardening
cat > postgresql-hardening.sh << 'PGSQL'
#!/bin/bash

# Edit postgresql.conf
cat >> /etc/postgresql/*/main/postgresql.conf << 'CONF'
listen_addresses = 'localhost'
ssl = on
ssl_cert_file = '/etc/ssl/certs/server.crt'
ssl_key_file = '/etc/ssl/private/server.key'
log_connections = on
log_disconnections = on
log_duration = on
log_line_prefix = '%t [%p]: [%l-1] user=%u,db=%d,app=%a,client=%h '
CONF

# Edit pg_hba.conf
cat > /etc/postgresql/*/main/pg_hba.conf << 'HBA'
# TYPE  DATABASE        USER            ADDRESS                 METHOD
local   all            postgres                                peer
local   all            all                                     peer
host    all            all             127.0.0.1/32            scram-sha-256
host    all            all             ::1/128                 scram-sha-256
HBA

PGSQL

chmod +x mysql-hardening.sh postgresql-hardening.sh
echo "Database hardening scripts created"

EOF

chmod +x database-security.sh
./database-security.sh
```

## Part 4: Security Scanning

### 4.1 Vulnerability Scanning

```bash
cat > vulnerability-scan.sh << 'EOF'
#!/bin/bash

echo "=== Vulnerability Scanning ==="

# Install scanning tools
echo "1. Lynis - System auditing:"
if ! command -v lynis &> /dev/null; then
    echo "  Install: sudo apt-get install lynis"
fi
echo "  Run: sudo lynis audit system"

echo -e "\n2. OpenVAS - Vulnerability scanner:"
echo "  Install: sudo apt-get install openvas"
echo "  Setup: sudo gvm-setup"
echo "  Run: sudo gvm-start"

echo -e "\n3. Nmap - Network scanner:"
if command -v nmap &> /dev/null; then
    echo "  Scan localhost: nmap -sV localhost"
fi

echo -e "\n4. ClamAV - Antivirus:"
if command -v clamscan &> /dev/null; then
    echo "  Update: sudo freshclam"
    echo "  Scan: sudo clamscan -r /home"
fi

# Create scanning script
cat > weekly-scan.sh << 'SCAN'
#!/bin/bash

REPORT="/var/log/security-scan-$(date +%Y%m%d).txt"

{
    echo "Security Scan Report"
    echo "Date: $(date)"
    echo "================================"
    
    echo -e "\n1. LYNIS AUDIT"
    sudo lynis audit system --quick
    
    echo -e "\n2. PORT SCAN"
    nmap -sV localhost
    
    echo -e "\n3. ROOTKIT CHECK"
    sudo rkhunter --check --skip-keypress
    
    echo -e "\n4. FILE INTEGRITY"
    sudo aide --check
    
} > "$REPORT"

echo "Scan complete: $REPORT"
SCAN

chmod +x weekly-scan.sh
echo "Created weekly-scan.sh"

EOF

chmod +x vulnerability-scan.sh
./vulnerability-scan.sh
```

## Challenge Exercises

### Challenge 1: Complete Web App Hardening

Fully secure web application:

**Task:**
1. Configure reverse proxy
2. SSL/TLS with A+ rating
3. Implement WAF rules
4. Setup monitoring

<details>
<summary>Solution</summary>

```nginx
# Nginx with ModSecurity
server {
    listen 443 ssl http2;
    ssl_certificate /etc/ssl/cert.pem;
    ssl_certificate_key /etc/ssl/key.pem;
    ssl_protocols TLSv1.3;
    
    modsecurity on;
    modsecurity_rules_file /etc/nginx/modsec/main.conf;
    
    location / {
        proxy_pass http://backend;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```
</details>

### Challenge 2: Zero-Trust Container

Build secure container:

**Task:**
1. Minimal Alpine image
2. Non-root user
3. Read-only filesystem
4. Security scanning

<details>
<summary>Solution</summary>

```dockerfile
FROM alpine:3.18
RUN adduser -D appuser
COPY --chown=appuser:appuser app /app
USER appuser
WORKDIR /app
CMD ["./app"]

# Build and scan:
# docker build -t secureapp .
# trivy image secureapp
```
</details>

### Challenge 3: Automated Security Auditing

Create audit automation:

**Task:**
1. Daily vulnerability scans
2. Configuration drift detection
3. Compliance reporting
4. Automated remediation

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# Daily security audit

# Vulnerability scan
lynis audit system --cronjob

# Check for unauthorized changes
aide --check

# Review logs
ausearch -ts today -i > /var/log/audit-daily.log

# Compliance check
oscap xccdf eval --profile pci-dss scan.xml
```
</details>

## Verification Checklist

- [ ] Harden web server configuration
- [ ] Secure container deployment
- [ ] Configure SSH security
- [ ] Implement database hardening
- [ ] Run vulnerability scans
- [ ] Setup security monitoring

## Quick Reference

```bash
# Web Server
nginx -t                  # Test config
apachectl configtest      # Test config

# Docker
docker scan IMAGE
docker inspect IMAGE
docker run --read-only IMAGE

# SSH
ssh-keygen -t ed25519
ssh-copy-id user@host
sudo sshd -t              # Test config

# Scanning
sudo lynis audit system
nmap -sV TARGET
sudo rkhunter --check
```

## Cleanup

```bash
cd ~/appsec-lab
rm -f *.sh *.conf *.yml Dockerfile.*
```

## Additional Resources

- OWASP Top 10: https://owasp.org/www-project-top-ten/
- CIS Benchmarks: https://www.cisecurity.org/
- Docker Security: https://docs.docker.com/engine/security/
- SSH Hardening Guide

---

**Module Completed!** Continue to [Module 15: Git and Version Control](../../15-git-version-control/README.md)
