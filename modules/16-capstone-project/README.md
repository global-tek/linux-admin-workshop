# Module 16: Capstone Project - Production Infrastructure Deployment

## Overview

This capstone project integrates everything you've learned throughout the workshop. You'll build a complete, production-ready infrastructure including web servers, databases, monitoring, security hardening, and automation—demonstrating mastery of Linux system administration from beginner to expert level.

**Time to Complete**: 20-40 hours  
**Difficulty**: Expert  
**Prerequisites**: All previous modules (01-15)

---

## Project Goal

Deploy a **complete three-tier web application infrastructure** with:
- Load-balanced web servers
- Database cluster
- Caching layer
- Monitoring and logging
- Security hardening
- Automated deployment
- Disaster recovery plan

**Technologies Used:**
- Ubuntu Linux 22.04 LTS
- Nginx (web server/load balancer)
- PHP-FPM / Python Flask (application)
- MySQL/PostgreSQL (database)
- Redis (caching)
- Prometheus + Grafana (monitoring)
- ELK Stack (logging)
- Docker (optional containerization)
- Ansible/Terraform (automation)
- Git (version control)

---

## Project Architecture

```
                    Internet
                       ↓
                 [Firewall/NAT]
                       ↓
          ╔════════════════════════╗
          ║   Load Balancer (LB)   ║
          ║    nginx (HAProxy)     ║
          ╚════════════════════════╝
                       ↓
        ┌──────────────┼──────────────┐
        ↓              ↓              ↓
   ┌─────────┐   ┌─────────┐   ┌─────────┐
   │  Web 1  │   │  Web 2  │   │  Web 3  │
   │  Nginx  │   │  Nginx  │   │  Nginx  │
   │ PHP-FPM │   │ PHP-FPM │   │ PHP-FPM │
   └─────────┘   └─────────┘   └─────────┘
        │              │              │
        └──────────────┼──────────────┘
                       ↓
              ┌─────────────────┐
              │  Redis Cache    │
              └─────────────────┘
                       ↓
              ┌──────────────────┐
              │  Database Master │
              │   MySQL/Postgres  │
              └──────────────────┘
                       ↓
              ┌──────────────────┐
              │ Database Replica  │
              │   (Read-only)     │
              └──────────────────┘

    ┌──────────────────┐  ┌──────────────────┐
    │   Monitoring     │  │     Logging      │
    │  Prometheus +    │  │   ELK Stack      │
    │   Grafana        │  │ (Elasticsearch)  │
    └──────────────────┘  └──────────────────┘

    ┌──────────────────┐
    │  Backup Server   │
    │  Automated Daily │
    └──────────────────┘
```

---

## Phase 1: Infrastructure Setup

### 1.1 Environment Preparation

**Create Virtual Machines:**

```bash
# Using VirtualBox or cloud provider
# Create 8 VMs with Ubuntu 22.04:

VM1: load-balancer (192.168.1.10)
VM2: web-server-1   (192.168.1.21)
VM3: web-server-2   (192.168.1.22)
VM4: web-server-3   (192.168.1.23)
VM5: cache-server   (192.168.1.30)
VM6: db-master      (192.168.1.40)
VM7: db-replica     (192.168.1.41)
VM8: monitor-server (192.168.1.50)
```

**Objectives:**
- [ ] Create all VMs with appropriate resources
- [ ] Configure static IP addresses
- [ ] Set up SSH key-based authentication
- [ ] Configure hostname for each server
- [ ] Set up DNS or /etc/hosts entries
- [ ] Perform initial security hardening

**Script: `infrastructure/setup-vm.sh`**
```bash
#!/bin/bash
# Initial VM configuration

set -euo pipefail

HOSTNAME=$1
IP_ADDRESS=$2

# Update system
sudo apt update && sudo apt upgrade -y

# Set hostname
sudo hostnamectl set-hostname "$HOSTNAME"

# Configure static IP
cat <<EOF | sudo tee /etc/netplan/00-installer-config.yaml
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: no
      addresses: [$IP_ADDRESS/24]
      gateway4: 192.168.1.1
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]
EOF

sudo netplan apply

# Install essential packages
sudo apt install -y vim git curl wget htop net-tools

# Create admin user
sudo useradd -m -s /bin/bash -G sudo admin

# SSH hardening
sudo sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
sudo sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart sshd

echo "VM $HOSTNAME configured successfully!"
```

---

## Phase 2: Web Tier Deployment

### 2.1 Install and Configure Nginx

**On web-server-1, web-server-2, web-server-3:**

```bash
# Install Nginx and PHP-FPM
sudo apt install -y nginx php8.1-fpm php8.1-mysql php8.1-redis php8.1-curl php8.1-xml

# Configure Nginx
sudo tee /etc/nginx/sites-available/app <<'EOF'
server {
    listen 80;
    server_name _;
    root /var/www/app/public;
    index index.php index.html;

    access_log /var/log/nginx/app-access.log;
    error_log /var/log/nginx/app-error.log;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.php$ {
        fastcgi_pass unix:/var/run/php/php8.1-fpm.sock;
        fastcgi_index index.php;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        include fastcgi_params;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF

# Enable site
sudo ln -s /etc/nginx/sites-available/app /etc/nginx/sites-enabled/
sudo rm /etc/nginx/sites-enabled/default

# Test and reload
sudo nginx -t
sudo systemctl reload nginx
```

### 2.2 Deploy Sample Application

**Create directory structure:**
```bash
sudo mkdir -p /var/www/app/public
sudo chown -R www-data:www-data /var/www/app
```

**Sample PHP Application (`/var/www/app/public/index.php`):**
```php
<?php
// Database configuration
$db_host = '192.168.1.40';
$db_name = 'webapp';
$db_user = 'webapp_user';
$db_pass = 'secure_password';

// Redis configuration
$redis_host = '192.168.1.30';
$redis_port = 6379;

// Connect to Redis
try {
    $redis = new Redis();
    $redis->connect($redis_host, $redis_port);
    $page_views = $redis->incr('page_views');
} catch (Exception $e) {
    $page_views = 'N/A';
}

// Connect to MySQL
try {
    $pdo = new PDO("mysql:host=$db_host;dbname=$db_name", $db_user, $db_pass);
    $stmt = $pdo->query("SELECT NOW() as current_time");
    $db_time = $stmt->fetch()['current_time'];
} catch (Exception $e) {
    $db_time = 'N/A';
}

// Server information
$hostname = gethostname();
$server_ip = $_SERVER['SERVER_ADDR'];

?>
<!DOCTYPE html>
<html>
<head>
    <title>Production Web App</title>
    <style>
        body { font-family: Arial; margin: 40px; background: #f0f0f0; }
        .container { background: white; padding: 30px; border-radius: 8px; }
        .metric { margin: 20px 0; padding: 15px; background: #e9ecef; border-radius: 5px; }
        h1 { color: #2c3e50; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Production Web Application</h1>
        
        <div class="metric">
            <strong>Server:</strong> <?= $hostname ?> (<?= $server_ip ?>)
        </div>
        
        <div class="metric">
            <strong>Page Views:</strong> <?= $page_views ?>
        </div>
        
        <div class="metric">
            <strong>Database Time:</strong> <?= $db_time ?>
        </div>
        
        <div class="metric">
            <strong>Load Average:</strong> <?= sys_getloadavg()[0] ?>
        </div>
        
        <div class="metric">
            <strong>PHP Version:</strong> <?= phpversion() ?>
        </div>
    </div>
</body>
</html>
```

### 2.3 Configure Load Balancer

**On load-balancer VM:**

```bash
# Install Nginx
sudo apt install -y nginx

# Configure as load balancer
sudo tee /etc/nginx/sites-available/loadbalancer <<'EOF'
upstream backend {
    least_conn;
    server 192.168.1.21:80 max_fails=3 fail_timeout=30s;
    server 192.168.1.22:80 max_fails=3 fail_timeout=30s;
    server 192.168.1.23:80 max_fails=3 fail_timeout=30s;
}

server {
    listen 80;
    server_name app.example.com;

    location / {
        proxy_pass http://backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        
        # Health check
        proxy_next_upstream error timeout invalid_header http_500 http_502 http_503;
    }

    location /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
}
EOF

# Enable and reload
sudo ln -s /etc/nginx/sites-available/loadbalancer /etc/nginx/sites-enabled/
sudo rm /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
```

**Objectives:**
- [ ] Install Nginx on all web servers
- [ ] Deploy application code
- [ ] Configure load balancer with health checks
- [ ] Test load distribution
- [ ] Configure SSL/TLS (bonus)

---

## Phase 3: Database Tier

### 3.1 Install MySQL/PostgreSQL

**On db-master:**

```bash
# Install MySQL
sudo apt install -y mysql-server

# Secure installation
sudo mysql_secure_installation

# Create database and user
sudo mysql <<EOF
CREATE DATABASE webapp;
CREATE USER 'webapp_user'@'%' IDENTIFIED BY 'secure_password';
GRANT ALL PRIVILEGES ON webapp.* TO 'webapp_user'@'%';
FLUSH PRIVILEGES;

USE webapp;
CREATE TABLE visits (
    id INT AUTO_INCREMENT PRIMARY KEY,
    ip_address VARCHAR(45),
    visited_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
EOF

# Configure for replication
sudo tee -a /etc/mysql/mysql.conf.d/mysqld.cnf <<EOF
server-id = 1
log_bin = /var/log/mysql/mysql-bin.log
binlog_do_db = webapp
EOF

# Bind to all interfaces
sudo sed -i 's/bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf

# Restart MySQL
sudo systemctl restart mysql

# Create replication user
sudo mysql <<EOF
CREATE USER 'replication_user'@'%' IDENTIFIED BY 'replication_password';
GRANT REPLICATION SLAVE ON *.* TO 'replication_user'@'%';
FLUSH PRIVILEGES;
SHOW MASTER STATUS;
EOF
```

### 3.2 Configure Replica

**On db-replica:**

```bash
# Install MySQL
sudo apt install -y mysql-server

# Configure as replica
sudo tee -a /etc/mysql/mysql.conf.d/mysqld.cnf <<EOF
server-id = 2
relay-log = /var/log/mysql/mysql-relay-bin.log
log_bin = /var/log/mysql/mysql-bin.log
binlog_do_db = webapp
read_only = 1
EOF

# Bind to all interfaces
sudo sed -i 's/bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf

# Restart MySQL
sudo systemctl restart mysql

# Set up replication (use MASTER_LOG_FILE and MASTER_LOG_POS from master)
sudo mysql <<EOF
CHANGE MASTER TO
    MASTER_HOST='192.168.1.40',
    MASTER_USER='replication_user',
    MASTER_PASSWORD='replication_password',
    MASTER_LOG_FILE='mysql-bin.000001',
    MASTER_LOG_POS=154;

START SLAVE;
SHOW SLAVE STATUS\G
EOF
```

**Objectives:**
- [ ] Install and configure MySQL master
- [ ] Set up MySQL replication
- [ ] Test database connectivity from web servers
- [ ] Implement automated backups
- [ ] Configure slow query logging

---

## Phase 4: Caching Layer

### 4.1 Redis Installation and Configuration

**On cache-server:**

```bash
# Install Redis
sudo apt install -y redis-server

# Configure Redis
sudo tee /etc/redis/redis.conf <<EOF
bind 0.0.0.0
protected-mode yes
port 6379
tcp-backlog 511
timeout 0
tcp-keepalive 300
daemonize yes
supervised systemd
pidfile /var/run/redis/redis-server.pid
loglevel notice
logfile /var/log/redis/redis-server.log
databases 16
save 900 1
save 300 10
save 60 10000
maxmemory 256mb
maxmemory-policy allkeys-lru
appendonly yes
appendfilename "appendonly.aof"
EOF

# Restart Redis
sudo systemctl restart redis-server

# Test
redis-cli ping
```

**Objectives:**
- [ ] Install and configure Redis
- [ ] Integrate caching in application
- [ ] Monitor cache hit/miss ratio
- [ ] Configure persistence

---

## Phase 5: Monitoring and Logging

### 5.1 Prometheus Setup

**On monitor-server:**

```bash
# Create prometheus user
sudo useradd --no-create-home --shell /bin/false prometheus

# Download Prometheus
wget https://github.com/prometheus/prometheus/releases/download/v2.45.0/prometheus-2.45.0.linux-amd64.tar.gz
tar xzf prometheus-2.45.0.linux-amd64.tar.gz
sudo cp prometheus-2.45.0.linux-amd64/prometheus /usr/local/bin/
sudo cp prometheus-2.45.0.linux-amd64/promtool /usr/local/bin/

# Create directories
sudo mkdir /etc/prometheus /var/lib/prometheus
sudo cp -r prometheus-2.45.0.linux-amd64/consoles /etc/prometheus/
sudo cp -r prometheus-2.45.0.linux-amd64/console_libraries /etc/prometheus/

# Configuration
sudo tee /etc/prometheus/prometheus.yml <<EOF
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'node_exporters'
    static_configs:
      - targets: 
        - '192.168.1.21:9100'
        - '192.168.1.22:9100'
        - '192.168.1.23:9100'
        - '192.168.1.40:9100'

  - job_name: 'nginx'
    static_configs:
      - targets: 
        - '192.168.1.10:9113'
EOF

# Systemd service
sudo tee /etc/systemd/system/prometheus.service <<EOF
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
    --config.file /etc/prometheus/prometheus.yml \
    --storage.tsdb.path /var/lib/prometheus/ \
    --web.console.templates=/etc/prometheus/consoles \
    --web.console.libraries=/etc/prometheus/console_libraries

[Install]
WantedBy=multi-user.target
EOF

# Set permissions
sudo chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus

# Start Prometheus
sudo systemctl daemon-reload
sudo systemctl enable prometheus
sudo systemctl start prometheus
```

### 5.2 Install Node Exporters

**On all servers:**

```bash
# Download node exporter
wget https://github.com/prometheus/node_exporter/releases/download/v1.6.0/node_exporter-1.6.0.linux-amd64.tar.gz
tar xzf node_exporter-1.6.0.linux-amd64.tar.gz
sudo cp node_exporter-1.6.0.linux-amd64/node_exporter /usr/local/bin/

# Create systemd service
sudo tee /etc/systemd/system/node_exporter.service <<EOF
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=nobody
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

# Start service
sudo systemctl daemon-reload
sudo systemctl enable node_exporter
sudo systemctl start node_exporter
```

### 5.3 Grafana Installation

```bash
# Install Grafana
sudo apt install -y software-properties-common
sudo add-apt-repository "deb https://packages.grafana.com/oss/deb stable main"
wget -q -O - https://packages.grafana.com/gpg.key | sudo apt-key add -
sudo apt update
sudo apt install -y grafana

# Start Grafana
sudo systemctl enable grafana-server
sudo systemctl start grafana-server

# Access at http://192.168.1.50:3000 (admin/admin)
```

**Objectives:**
- [ ] Install Prometheus and Grafana
- [ ] Deploy node exporters on all servers
- [ ] Create dashboards for system metrics
- [ ] Set up alerting rules
- [ ] Configure email notifications

---

## Phase 6: Security Hardening

### 6.1 Firewall Configuration

**Apply on each server:**

```bash
# Reset firewall
sudo ufw --force reset

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Load balancer
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Web servers (only from load balancer)
sudo ufw allow from 192.168.1.10 to any port 80
sudo ufw allow 22/tcp

# Database (only from web servers and replica)
sudo ufw allow from 192.168.1.0/24 to any port 3306

# Redis (only from web servers)
sudo ufw allow from 192.168.1.0/24 to any port 6379

# Enable
sudo ufw enable
```

### 6.2 SELinux/AppArmor

### 6.3 Fail2Ban Configuration

```bash
# Install
sudo apt install -y fail2ban

# Configure
sudo tee /etc/fail2ban/jail.local <<EOF
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true

[nginx-http-auth]
enabled = true

[nginx-noscript]
enabled = true

[nginx-badbots]
enabled = true
EOF

# Start
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
```

**Objectives:**
- [ ] Configure firewalls on all servers
- [ ] Set up fail2ban
- [ ] Enable SELinux/AppArmor
- [ ] Harden SSH on all servers
- [ ] Implement SSL/TLS certificates
- [ ] Regular security audits

---

## Phase 7: Automation and Deployment

### 7.1 Ansible Playbook

**Create `deploy.yml`:**

```yaml
---
- name: Deploy Web Application
  hosts: webservers
  become: yes
  tasks:
    - name: Update application code
      git:
        repo: 'https://github.com/yourname/webapp.git'
        dest: /var/www/app
        version: main
        
    - name: Set permissions
      file:
        path: /var/www/app
        owner: www-data
        group: www-data
        recurse: yes
        
    - name: Reload PHP-FPM
      systemd:
        name: php8.1-fpm
        state: reloaded
        
    - name: Reload Nginx
      systemd:
        name: nginx
        state: reloaded

- name: Clear Redis cache
  hosts: cache
  tasks:
    - name: Flush cache
      command: redis-cli FLUSHALL
```

### 7.2 Backup Automation

```bash
#!/bin/bash
# backup.sh

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/backup"

# Database backup
mysqldump -h 192.168.1.40 -u webapp_user -p'secure_password' webapp > $BACKUP_DIR/db_$DATE.sql

# Application backup
tar -czf $BACKUP_DIR/app_$DATE.tar.gz /var/www/app

# Sync to remote server
rsync -avz $BACKUP_DIR/ backup-server:/remote/backups/

# Cleanup old backups (keep last 7 days)
find $BACKUP_DIR -type f -mtime +7 -delete

echo "Backup completed: $DATE"
```

**Objectives:**
- [ ] Write Ansible playbooks for deployment
- [ ] Implement automated backups
- [ ] Create disaster recovery procedures
- [ ] Document deployment process
- [ ] Set up CI/CD pipeline (bonus)

---

## Testing and Validation

### Load Testing

```bash
# Install Apache Bench
sudo apt install apache2-utils

# Run load test
ab -n 10000 -c 100 http://192.168.1.10/

# Or use wrk
wrk -t12 -c400 -d30s http://192.168.1.10/
```

### Failure Testing

Test various failure scenarios:
- [ ] Stop one web server (verify load balancer redirects)
- [ ] Stop database master (verify replica promotion)
- [ ] Clear Redis cache (verify application still works)
- [ ] Simulate high CPU load
- [ ] Test firewall rules
- [ ] Verify monitoring alerts

---

## Deliverables

### 1. Documentation

Create comprehensive documentation including:
- [ ] Architecture diagram
- [ ] Installation guide
- [ ] Configuration files
- [ ] Troubleshooting guide
- [ ] Disaster recovery plan
- [ ] Security policies
- [ ] Monitoring procedures

### 2. Scripts and Automation

- [ ] Infrastructure setup scripts
- [ ] Deployment automation
- [ ] Backup scripts
- [ ] Monitoring scripts
- [ ] Health check scripts

### 3. Demonstration

Prepare a presentation showing:
- [ ] Complete architecture
- [ ] Live system walkthrough
- [ ] Monitoring dashboards
- [ ] Load balancing in action
- [ ] Database replication
- [ ] Backup and recovery process
- [ ] Security measures

---

## Evaluation Criteria

Your project will be evaluated on:

✅ **Functionality** (30%): All components working as designed  
✅ **Security** (25%): Proper hardening and security measures  
✅ **Documentation** (20%): Clear, comprehensive documentation  
✅ **Automation** (15%): Degree of automation implemented  
✅ **Monitoring** (10%): Effective monitoring and alerting  

---

## Extensions and Enhancements

Take your project further:

1. **Containerization**: Dockerize all services
2. **Kubernetes**: Deploy on K8s cluster
3. **CI/CD**: Implement Jenkins/GitLab CI pipeline
4. **Cloud Deployment**: Deploy to AWS/GCP/Azure
5. **High Availability**: Implement automatic failover
6. **CDN Integration**: Add CloudFlare or similar
7. **Advanced Monitoring**: Add application performance monitoring
8. **Log Analysis**: Use ELK stack for centralized logging
9. **Configuration Management**: Use Terraform for infrastructure as code
10. **Service Mesh**: Implement Istio or Linkerd

---

## Troubleshooting Guide

### Common Issues

**Load balancer not distributing traffic:**
```bash
# Check Nginx status
sudo systemctl status nginx
sudo nginx -t

# View logs
sudo tail -f /var/log/nginx/error.log

# Test backend connectivity
curl -v http://192.168.1.21
```

**Database replication not working:**
```bash
# On replica, check status
sudo mysql -e "SHOW SLAVE STATUS\G"

# Look for errors
# Reset replication if needed
sudo mysql -e "STOP SLAVE; RESET SLAVE; START SLAVE;"
```

**High CPU usage:**
```bash
# Identify process
top
htop

# Check slow queries
sudo mysql -e "SHOW FULL PROCESSLIST;"

# Analyze slow query log
sudo mysqldumpslow /var/log/mysql/slow.log
```

---

## Final Checklist

Before submitting your capstone:

- [ ] All services running and accessible
- [ ] Load balancer properly distributing traffic
- [ ] Database replication working
- [ ] Redis caching operational
- [ ] Monitoring dashboards configured
- [ ] All servers hardened and secured
- [ ] Firewalls configured correctly
- [ ] Automated backups running
- [ ] Documentation complete
- [ ] Scripts tested and working
- [ ] Load testing performed
- [ ] Failure scenarios tested
- [ ] Presentation prepared
- [ ] Code committed to Git repository

---

## Congratulations! 🎉

By completing this capstone project, you have:

✅ Built a production-grade infrastructure  
✅ Demonstrated mastery of Linux administration  
✅ Implemented security best practices  
✅ Created comprehensive documentation  
✅ Automated critical operations  
✅ Proven your ability to handle real-world systems  

You are now ready for professional Linux system administration roles!

---

## Next Steps

**Career Paths:**
- Linux System Administrator
- DevOps Engineer
- Site Reliability Engineer (SRE)
- Cloud Infrastructure Engineer
- Security Engineer

**Certifications to Consider:**
- LFCS (Linux Foundation Certified System Administrator)
- RHCSA (Red Hat Certified System Administrator)
- AWS Certified Solutions Architect
- Certified Kubernetes Administrator (CKA)
- CompTIA Linux+

**Continue Learning:**
- Contribute to open source projects
- Build your own homelab
- Explore cloud platforms (AWS, GCP, Azure)
- Learn container orchestration (Kubernetes)
- Study infrastructure as code (Terraform, Ansible)
- Dive deeper into networking and security

---

**Workshop Complete**: You've mastered Linux from zero to hero!

---

*Last Updated: March 11, 2026*
