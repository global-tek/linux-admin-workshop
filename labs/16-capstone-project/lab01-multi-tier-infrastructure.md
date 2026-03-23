# Lab 01: Multi-Tier Application Infrastructure

## Objectives
- Deploy complete web application stack
- Configure multi-tier architecture
- Implement load balancing
- Configure database replication
- Set up shared storage
- Integrate monitoring and logging

## Prerequisites
- Completed Modules 01-15
- Strong Linux administration skills
- Network and security knowledge

## Estimated Time
90 minutes

## Overview

Build production-ready 3-tier web application infrastructure:
- **Web Tier**: Nginx load balancer + multiple web servers
- **Application Tier**: Python/Node.js application servers
- **Data Tier**: MySQL/PostgreSQL with replication

## Part 1: Infrastructure Planning

### 1.1 Architecture Design

```bash
cat > architecture-plan.md << 'ARCH'
# Infrastructure Architecture

## Network Layout

VLAN 10 - Web Tier (DMZ)        10.0.10.0/24
  - nginx-lb-01                  10.0.10.10
  - nginx-web-01                 10.0.10.11
  - nginx-web-02                 10.0.10.12

VLAN 20 - Application Tier      10.0.20.0/24
  - app-server-01                10.0.20.11
  - app-server-02                10.0.20.12
  - app-server-03                10.0.20.13

VLAN 30 - Data Tier             10.0.30.0/24
  - db-primary                   10.0.30.11
  - db-replica-01                10.0.30.12
  - db-replica-02                10.0.30.13

VLAN 40 - Management            10.0.40.0/24
  - monitoring                   10.0.40.10
  - logging                      10.0.40.11
  - backup                       10.0.40.12

## Service Ports

Web:        80 (HTTP), 443 (HTTPS)
App:        8000-8003
Database:   3306 (MySQL), 5432 (PostgreSQL)
Monitoring: 9090 (Prometheus), 3000 (Grafana)
Logging:    5601 (Kibana), 9200 (Elasticsearch)

## Storage Layout

/opt/app              - Application code
/var/www/static       - Static content (NFS shared)
/var/log/app          - Application logs
/data/mysql           - MySQL data directory
/backup               - Backup storage

ARCH

cat architecture-plan.md
```

### 1.2 Environment Setup

```bash
cat > setup-environment.sh << 'EOF'
#!/bin/bash

echo "=== Setting Up Lab Environment ==="

# Create directories
sudo mkdir -p /opt/{app,config,scripts}
sudo mkdir -p /var/www/{html,static,media}
sudo mkdir -p /var/log/{nginx,app,mysql}
sudo mkdir -p /data/{mysql,postgresql,backups}
sudo mkdir -p /etc/app

# Create demo environment (simulate multiple servers)
# In production, these would be separate VMs/containers

# Install required packages
sudo apt-get update
sudo apt-get install -y \
    nginx \
    python3 python3-pip python3-venv \
    mysql-server mysql-client \
    haproxy \
    nfs-kernel-server \
    keepalived \
    redis-server \
    memcached

# Python environment
python3 -m venv /opt/app/venv
source /opt/app/venv/bin/activate
pip install flask gunicorn pymysql redis

echo "Environment setup complete"

EOF

chmod +x setup-environment.sh
sudo ./setup-environment.sh
```

## Part 2: Database Tier

### 2.1 MySQL Primary Setup

```bash
cat > setup-mysql-primary.sh << 'EOF'
#!/bin/bash

echo "=== Configuring MySQL Primary ==="

# Create MySQL config for replication
sudo tee /etc/mysql/mysql.conf.d/replication.cnf << 'MYSQL'
[mysqld]
# Server identification
server-id = 1
log_bin = /var/log/mysql/mysql-bin.log
binlog_format = ROW
binlog_do_db = appdb

# Replication settings
max_binlog_size = 100M
expire_logs_days = 7
sync_binlog = 1

# InnoDB settings
innodb_buffer_pool_size = 1G
innodb_log_file_size = 256M
innodb_flush_log_at_trx_commit = 1
innodb_flush_method = O_DIRECT

# Connection settings
max_connections = 500
max_allowed_packet = 64M

# Performance
query_cache_type = 1
query_cache_size = 64M
MYSQL

sudo systemctl restart mysql

# Create application database
sudo mysql << 'SQL'
CREATE DATABASE IF NOT EXISTS appdb CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'appuser'@'%' IDENTIFIED BY 'AppPass123!';
GRANT ALL PRIVILEGES ON appdb.* TO 'appuser'@'%';

CREATE USER IF NOT EXISTS 'replicator'@'%' IDENTIFIED BY 'ReplPass123!';
GRANT REPLICATION SLAVE ON *.* TO 'replicator'@'%';

FLUSH PRIVILEGES;

USE appdb;

CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_username (username),
    INDEX idx_email (email)
) ENGINE=InnoDB;

CREATE TABLE sessions (
    id VARCHAR(64) PRIMARY KEY,
    user_id INT,
    data TEXT,
    expires_at TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    INDEX idx_expires (expires_at)
) ENGINE=InnoDB;

CREATE TABLE audit_log (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    action VARCHAR(50),
    details TEXT,
    ip_address VARCHAR(45),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_user_action (user_id, action),
    INDEX idx_created (created_at)
) ENGINE=InnoDB;

-- Insert sample data
INSERT INTO users (username, email) VALUES
    ('admin', 'admin@example.com'),
    ('user1', 'user1@example.com'),
    ('user2', 'user2@example.com');

SHOW MASTER STATUS\G
SQL

echo "MySQL primary configured"

EOF

chmod +x setup-mysql-primary.sh
sudo ./setup-mysql-primary.sh
```

### 2.2 MySQL Replica Setup

```bash
cat > setup-mysql-replica.sh << 'EOF'
#!/bin/bash

echo "=== Configuring MySQL Replica ==="

# Replica configuration
sudo tee /etc/mysql/mysql.conf.d/replica.cnf << 'REPLICA'
[mysqld]
server-id = 2
log_bin = /var/log/mysql/mysql-bin.log
binlog_format = ROW
relay_log = /var/log/mysql/mysql-relay-bin
read_only = 1

# Same InnoDB settings as primary
innodb_buffer_pool_size = 1G
innodb_log_file_size = 256M
REPLICA

# Note: In production, get MASTER_LOG_FILE and MASTER_LOG_POS from primary
# sudo mysql -h primary-host -u root -p -e "SHOW MASTER STATUS\G"

sudo mysql << 'SQL'
STOP SLAVE;

CHANGE MASTER TO
    MASTER_HOST='10.0.30.11',
    MASTER_USER='replicator',
    MASTER_PASSWORD='ReplPass123!',
    MASTER_LOG_FILE='mysql-bin.000001',
    MASTER_LOG_POS=0;

START SLAVE;

SHOW SLAVE STATUS\G
SQL

echo "MySQL replica configured"

EOF

chmod +x setup-mysql-replica.sh
```

### 2.3 Database Backup Script

```bash
cat > backup-mysql.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="/data/backups/mysql"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=7

mkdir -p "$BACKUP_DIR"

# Full backup
mysqldump --single-transaction --routines --triggers \
    --all-databases > "$BACKUP_DIR/full-backup-$DATE.sql"

# Compress backup
gzip "$BACKUP_DIR/full-backup-$DATE.sql"

# Individual database backup
mysqldump --single-transaction appdb > "$BACKUP_DIR/appdb-$DATE.sql"
gzip "$BACKUP_DIR/appdb-$DATE.sql"

# Binary log backup for point-in-time recovery
mysqlbinlog /var/log/mysql/mysql-bin.* > "$BACKUP_DIR/binlog-$DATE.sql"
gzip "$BACKUP_DIR/binlog-$DATE.sql"

# Remove old backups
find "$BACKUP_DIR" -name "*.gz" -mtime +$RETENTION_DAYS -delete

echo "Backup completed: $BACKUP_DIR"
ls -lh "$BACKUP_DIR" | tail -5

EOF

chmod +x backup-mysql.sh
```

## Part 3: Application Tier

### 3.1 Flask Application

```bash
cat > /opt/app/app.py << 'EOF'
from flask import Flask, request, jsonify, session
import pymysql
import redis
import os
import logging
from datetime import datetime

app = Flask(__name__)
app.secret_key = os.environ.get('SECRET_KEY', 'dev-secret-key')

# Logging
logging.basicConfig(
    filename='/var/log/app/application.log',
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)

# Database connection
def get_db():
    return pymysql.connect(
        host=os.environ.get('DB_HOST', 'localhost'),
        user=os.environ.get('DB_USER', 'appuser'),
        password=os.environ.get('DB_PASS', 'AppPass123!'),
        database=os.environ.get('DB_NAME', 'appdb'),
        cursorclass=pymysql.cursors.DictCursor
    )

# Redis cache
redis_client = redis.Redis(
    host=os.environ.get('REDIS_HOST', 'localhost'),
    port=6379,
    decode_responses=True
)

@app.route('/')
def index():
    return jsonify({
        'status': 'ok',
        'service': 'Application Server',
        'version': '1.0',
        'timestamp': datetime.now().isoformat()
    })

@app.route('/health')
def health():
    try:
        # Check database
        db = get_db()
        cursor = db.cursor()
        cursor.execute('SELECT 1')
        db.close()
        
        # Check Redis
        redis_client.ping()
        
        return jsonify({'status': 'healthy'}), 200
    except Exception as e:
        logging.error(f'Health check failed: {e}')
        return jsonify({'status': 'unhealthy', 'error': str(e)}), 500

@app.route('/users', methods=['GET', 'POST'])
def users():
    db = get_db()
    cursor = db.cursor()
    
    if request.method == 'GET':
        # Check cache
        cached = redis_client.get('users:all')
        if cached:
            import json
            return jsonify(json.loads(cached))
        
        cursor.execute('SELECT id, username, email, created_at FROM users')
        users = cursor.fetchall()
        
        # Cache results
        import json
        redis_client.setex('users:all', 300, json.dumps(users, default=str))
        
        db.close()
        return jsonify(users)
    
    elif request.method == 'POST':
        data = request.json
        try:
            cursor.execute(
                'INSERT INTO users (username, email) VALUES (%s, %s)',
                (data['username'], data['email'])
            )
            db.commit()
            user_id = cursor.lastrowid
            
            # Audit log
            cursor.execute(
                'INSERT INTO audit_log (user_id, action, details, ip_address) VALUES (%s, %s, %s, %s)',
                (user_id, 'user_created', f'Created user {data["username"]}', request.remote_addr)
            )
            db.commit()
            
            # Invalidate cache
            redis_client.delete('users:all')
            
            db.close()
            logging.info(f'Created user: {data["username"]}')
            return jsonify({'id': user_id, 'status': 'created'}), 201
        except Exception as e:
            db.rollback()
            db.close()
            logging.error(f'Error creating user: {e}')
            return jsonify({'error': str(e)}), 400

@app.route('/metrics')
def metrics():
    db = get_db()
    cursor = db.cursor()
    
    cursor.execute('SELECT COUNT(*) as count FROM users')
    user_count = cursor.fetchone()['count']
    
    cursor.execute('SELECT COUNT(*) as count FROM audit_log')
    audit_count = cursor.fetchone()['count']
    
    db.close()
    
    return jsonify({
        'users': user_count,
        'audit_logs': audit_count,
        'cache_keys': redis_client.dbsize()
    })

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8000)

EOF
```

### 3.2 Application Service

```bash
cat > /etc/systemd/system/flaskapp.service << 'EOF'
[Unit]
Description=Flask Application
After=network.target mysql.service redis.service

[Service]
Type=notify
User=www-data
Group=www-data
WorkingDirectory=/opt/app
Environment="DB_HOST=localhost"
Environment="DB_USER=appuser"
Environment="DB_PASS=AppPass123!"
Environment="REDIS_HOST=localhost"
ExecStart=/opt/app/venv/bin/gunicorn \
    --workers 4 \
    --bind 0.0.0.0:8000 \
    --access-logfile /var/log/app/access.log \
    --error-logfile /var/log/app/error.log \
    app:app
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable flaskapp
sudo systemctl start flaskapp
```

## Part 4: Web Tier

### 4.1 Nginx Load Balancer

```bash
cat > /etc/nginx/sites-available/loadbalancer << 'EOF'
upstream app_servers {
    least_conn;
    
server 127.0.0.1:8000 weight=1 max_fails=3 fail_timeout=30s;
    # In production: multiple app servers
    # server 10.0.20.11:8000 weight=1 max_fails=3 fail_timeout=30s;
    # server 10.0.20.12:8000 weight=1 max_fails=3 fail_timeout=30s;
    # server 10.0.20.13:8000 weight=1 max_fails=3 fail_timeout=30s;
    
    keepalive 32;
}

# Rate limiting
limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;
limit_conn_zone $binary_remote_addr zone=conn_limit:10m;

server {
    listen 80;
    server_name app.example.com;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    
    # Logging
    access_log /var/log/nginx/app-access.log combined;
    error_log /var/log/nginx/app-error.log warn;
    
    # Static content
    location /static/ {
        alias /var/www/static/;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }
    
    # API endpoints
    location /api/ {
        limit_req zone=api_limit burst=20 nodelay;
        limit_conn conn_limit 10;
        
        proxy_pass http://app_servers;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
        
        # Buffering
        proxy_buffering on;
        proxy_buffer_size 4k;
        proxy_buffers 8 4k;
        proxy_busy_buffers_size 8k;
    }
    
    # Health check endpoint
    location /health {
        proxy_pass http://app_servers;
        access_log off;
    }
    
    # Status page
    location /nginx_status {
        stub_status on;
        access_log off;
        allow 127.0.0.1;
        allow 10.0.0.0/8;
        deny all;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/loadbalancer /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

### 4.2 High Availability with Keepalived

```bash
cat > /etc/keepalived/keepalived.conf << 'EOF'
vrrp_script check_nginx {
    script "/usr/bin/killall -0 nginx"
    interval 2
    weight 2
}

vrrp_instance VI_1 {
    state MASTER
    interface eth0
    virtual_router_id 51
    priority 101
    advert_int 1
    
    authentication {
        auth_type PASS
        auth_pass secret123
    }
    
    virtual_ipaddress {
        10.0.10.100/24
    }
    
    track_script {
        check_nginx
    }
}
EOF

sudo systemctl enable keepalived
sudo systemctl start keepalived
```

## Part 5: Monitoring Integration

### 5.1 Application Metrics

```bash
cat > /opt/app/prometheus_metrics.py << 'EOF'
from prometheus_client import Counter, Histogram, Gauge, generate_latest
from flask import Response
import time

# Metrics
request_count = Counter('http_requests_total', 'Total HTTP requests', ['method', 'endpoint', 'status'])
request_duration = Histogram('http_request_duration_seconds', 'HTTP request duration', ['method', 'endpoint'])
active_users = Gauge('active_users_total', 'Active users')
db_connections = Gauge('database_connections', 'Active database connections')

def track_metrics(app):
    @app.before_request
    def before_request():
        request.start_time = time.time()
    
    @app.after_request
    def after_request(response):
        duration = time.time() - request.start_time
        request_duration.labels(request.method, request.endpoint).observe(duration)
        request_count.labels(request.method, request.endpoint, response.status_code).inc()
        return response
    
    @app.route('/metrics')
    def metrics():
        return Response(generate_latest(), mimetype='text/plain')

EOF
```

### 5.2 Health Monitoring Script

```bash
cat > /opt/scripts/monitor-stack.sh << 'EOF'
#!/bin/bash

echo "=== Infrastructure Health Check ==="
echo "Timestamp: $(date)"

# Check Nginx
if systemctl is-active --quiet nginx; then
    echo "✓ Nginx: Running"
    curl -s http://localhost/nginx_status | head -5
else
    echo "✗ Nginx: Stopped"
fi

# Check Application
if systemctl is-active --quiet flaskapp; then
    echo "✓ Application: Running"
    curl -s http://localhost:8000/health | jq .
else
    echo "✗ Application: Stopped"
fi

# Check MySQL
if systemctl is-active --quiet mysql; then
    echo "✓ MySQL: Running"
    mysql -e "SHOW PROCESSLIST" | wc -l
    echo "  Active connections: $(mysql -e 'SHOW PROCESSLIST' | wc -l)"
else
    echo "✗ MySQL: Stopped"
fi

# Check Redis
if systemctl is-active --quiet redis-server; then
    echo "✓ Redis: Running"
    redis-cli ping
    echo "  Keys: $(redis-cli dbsize)"
else
    echo "✗ Redis: Stopped"
fi

# Check disk space
echo -e "\n=== Disk Usage ==="
df -h | grep -E '(Filesystem|/dev/|/data|/var)'

# Check memory
echo -e "\n=== Memory Usage ==="
free -h

# Check load
echo -e "\n=== System Load ==="
uptime

EOF

chmod +x /opt/scripts/monitor-stack.sh
```

## Challenge Exercises

### Challenge 1: Complete HA Setup

**Task:** Implement full high availability:
1. Multiple load balancers with VIP
2. Application server pool (3+)
3. MySQL master-slave replication
4. Shared NFS storage
5. Automated failover

### Challenge 2: Performance Tuning

**Task:** Optimize the stack:
1. Tune MySQL for high load
2. Configure Nginx caching
3. Implement Redis caching layer
4. Set up CDN for static content
5. Load test and measure  improvements

### Challenge 3: Disaster Recovery

**Task:** Implement DR procedures:
1. Automated backups (DB + files)
2. Backup verification
3. Documented restore procedure
4. Test failover scenarios
5. RTO/RPO targets

## Verification Checklist

- [ ] Database tier operational with replication
- [ ] Application tier serving requests
- [ ] Load balancer distributing traffic
- [ ] Health checks functional
- [ ] Monitoring integrated
- [ ] Backups automated
- [ ] High availability tested

## Quick Reference

```bash
# Service management
sudo systemctl status mysql flaskapp nginx keepalived

# Check replication
sudo mysql -e "SHOW SLAVE STATUS\G"

# Test application
curl http://localhost/api/health
curl http://localhost/api/users

# Monitor logs
tail -f /var/log/{nginx,app,mysql}/*.log

# Backup
/opt/scripts/backup-mysql.sh

# Health check
/opt/scripts/monitor-stack.sh
```

## Cleanup

```bash
# Services
sudo systemctl stop flaskapp nginx mysql

# Reset for next lab
sudo mysql -e "DROP DATABASE IF EXISTS appdb"
```

## Next Steps

Continue to [Lab 02: Monitoring and Alerting](lab02-monitoring-alerting.md)

---

**Estimated Completion: 90 minutes**
