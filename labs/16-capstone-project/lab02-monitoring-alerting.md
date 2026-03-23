# Lab 02: Comprehensive Monitoring and Alerting

## Objectives
- Deploy complete monitoring stack
- Implement metrics collection
- Configure centralized logging
- Set up alerting system
- Create dashboards
- Implement distributed tracing

## Prerequisites
- Completed Lab 01
- Running multi-tier infrastructure
- Understanding of observability concepts

## Estimated Time
85 minutes

## Overview

Implement complete observability stack:
- **Metrics**: Prometheus + Grafana
- **Logging**: ELK Stack (Elasticsearch, Logstash, Kibana)
- **Tracing**: Jaeger
- **Alerting**: Alertmanager + PagerDuty/Email

## Part 1: Prometheus Setup

### 1.1 Install Prometheus

```bash
cat > install-prometheus.sh << 'EOF'
#!/bin/bash

echo "=== Installing Prometheus ==="

PROM_VERSION="2.45.0"
cd /tmp
wget https://github.com/prometheus/prometheus/releases/download/v${PROM_VERSION}/prometheus-${PROM_VERSION}.linux-amd64.tar.gz
tar xzf prometheus-${PROM_VERSION}.linux-amd64.tar.gz
sudo mv prometheus-${PROM_VERSION}.linux-amd64 /opt/prometheus
sudo ln -sf /opt/prometheus/prometheus /usr/local/bin/
sudo ln -sf /opt/prometheus/promtool /usr/local/bin/

# Create user and directories
sudo useradd --no-create-home --shell /bin/false prometheus || true
sudo mkdir -p /etc/prometheus /var/lib/prometheus
sudo chown prometheus:prometheus /var/lib/prometheus

EOF

chmod +x install-prometheus.sh
./install-prometheus.sh
```

### 1.2 Configure Prometheus

```bash
cat > /etc/prometheus/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s
  evaluation_interval: 15s
  external_labels:
    cluster: 'production'
    environment: 'lab'

# Alertmanager configuration
alerting:
  alertmanagers:
    - static_configs:
        - targets:
            - localhost:9093

# Load rules
rule_files:
  - '/etc/prometheus/rules/*.yml'

# Scrape configurations
scrape_configs:
  # Prometheus itself
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  # Node exporters
  - job_name: 'node'
    static_configs:
      - targets:
          - 'localhost:9100'
          # - '10.0.10.11:9100'  # web-01
          # - '10.0.20.11:9100'  # app-01
          # - '10.0.30.11:9100'  # db-01

  # MySQL exporter
  - job_name: 'mysql'
    static_configs:
      - targets: ['localhost:9104']

  # Nginx
  - job_name: 'nginx'
    static_configs:
      - targets: ['localhost:9113']

  # Application metrics
  - job_name: 'application'
    metrics_path: '/metrics'
    static_configs:
      - targets: ['localhost:8000']

  # Blackbox monitoring (HTTP checks)
  - job_name: 'blackbox'
    metrics_path: /probe
    params:
      module: [http_2xx]
    static_configs:
      - targets:
          - http://localhost/health
          - http://localhost/api/health
    relabel_configs:
      - source_labels: [__address__]
        target_label: __param_target
      - source_labels: [__param_target]
        target_label: instance
      - target_label: __address__
        replacement: localhost:9115

EOF
```

### 1.3 Prometheus Service

```bash
cat > /etc/systemd/system/prometheus.service << 'EOF'
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
    --config.file=/etc/prometheus/prometheus.yml \
    --storage.tsdb.path=/var/lib/prometheus/ \
    --web.console.templates=/opt/prometheus/consoles \
    --web.console.libraries=/opt/prometheus/console_libraries \
    --web.listen-address=0.0.0.0:9090 \
    --storage.tsdb.retention.time=30d

Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable prometheus
sudo systemctl start prometheus
```

### 1.4 Alert Rules

```bash
sudo mkdir -p /etc/prometheus/rules

cat > /etc/prometheus/rules/application.yml << 'EOF'
groups:
  - name: application_alerts
    interval: 30s
    rules:
      # High error rate
      - alert: HighErrorRate
        expr: rate(http_requests_total{status=~"5.."}[5m]) > 0.05
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "High error rate detected"
          description: "Error rate is {{ $value }} errors/second"

      # Application down
      - alert: ApplicationDown
        expr: up{job="application"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Application is down"
          description: "Application {{ $labels.instance }} is not responding"

      # High response time
      - alert: HighResponseTime
        expr: histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m])) > 1
        for: 10m
        labels:
          severity: warning
        annotations:
          summary: "High response time"
          description: "95th percentile response time is {{ $value }}s"

      # Database connections
      - alert: HighDatabaseConnections
        expr: mysql_global_status_threads_connected > 100
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "High database connection count"
          description: "MySQL has {{ $value }} active connections"

  - name: infrastructure_alerts
    interval: 30s
    rules:
      # High CPU
      - alert: HighCPU
        expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
        for: 10m
        labels:
          severity: warning
        annotations:
          summary: "High CPU usage"
          description: "CPU usage is {{ $value }}% on {{ $labels.instance }}"

      # High memory
      - alert: HighMemory
        expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 90
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "High memory usage"
          description: "Memory usage is {{ $value }}% on {{ $labels.instance }}"

      # Disk space
      - alert: LowDiskSpace
        expr: (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"}) * 100 < 10
        for: 5m
        labels:
          severity: critical
        annotations:
          summary: "Low disk space"
          description: "Only {{ $value }}% disk space remaining on {{ $labels.instance }}"

      # Instance down
      - alert: InstanceDown
        expr: up == 0
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "Instance down"
          description: "{{ $labels.job }} instance {{ $labels.instance }} is down"

EOF

sudo systemctl reload prometheus
```

## Part 2: Exporters

### 2.1 Node Exporter

```bash
cat > install-node-exporter.sh << 'EOF'
#!/bin/bash

NODE_EXPORTER_VERSION="1.6.1"
cd /tmp
wget https://github.com/prometheus/node_exporter/releases/download/v${NODE_EXPORTER_VERSION}/node_exporter-${NODE_EXPORTER_VERSION}.linux-amd64.tar.gz
tar xzf node_exporter-${NODE_EXPORTER_VERSION}.linux-amd64.tar.gz
sudo cp node_exporter-${NODE_EXPORTER_VERSION}.linux-amd64/node_exporter /usr/local/bin/

# Service
cat > /etc/systemd/system/node_exporter.service << 'SERVICE'
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/node_exporter \
    --collector.filesystem.mount-points-exclude="^/(sys|proc|dev|run)($|/)" \
    --collector.textfile.directory=/var/lib/node_exporter

Restart=always

[Install]
WantedBy=multi-user.target
SERVICE

sudo systemctl daemon-reload
sudo systemctl enable node_exporter
sudo systemctl start node_exporter

EOF

chmod +x install-node-exporter.sh
sudo ./install-node-exporter.sh
```

### 2.2 MySQL Exporter

```bash
cat > install-mysql-exporter.sh << 'EOF'
#!/bin/bash

MYSQL_EXPORTER_VERSION="0.15.0"
cd /tmp
wget https://github.com/prometheus/mysqld_exporter/releases/download/v${MYSQL_EXPORTER_VERSION}/mysqld_exporter-${MYSQL_EXPORTER_VERSION}.linux-amd64.tar.gz
tar xzf mysqld_exporter-${MYSQL_EXPORTER_VERSION}.linux-amd64.tar.gz
sudo cp mysqld_exporter-${MYSQL_EXPORTER_VERSION}.linux-amd64/mysqld_exporter /usr/local/bin/

# Create MySQL user for exporter
sudo mysql << SQL
CREATE USER IF NOT EXISTS 'exporter'@'localhost' IDENTIFIED BY 'ExporterPass123!' WITH MAX_USER_CONNECTIONS 3;
GRANT PROCESS, REPLICATION CLIENT, SELECT ON *.* TO 'exporter'@'localhost';
FLUSH PRIVILEGES;
SQL

# Exporter configuration
cat > /etc/.mysqld_exporter.cnf << 'CONF'
[client]
user=exporter
password=ExporterPass123!
CONF

sudo chmod 600 /etc/.mysqld_exporter.cnf

# Service
cat > /etc/systemd/system/mysql_exporter.service << 'SERVICE'
[Unit]
Description=MySQL Exporter
After=network.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/mysqld_exporter \
    --config.my-cnf=/etc/.mysqld_exporter.cnf \
    --collect.info_schema.tablestats \
    --collect.info_schema.innodb_metrics \
    --collect.perf_schema.file_events

Restart=always

[Install]
WantedBy=multi-user.target
SERVICE

sudo systemctl daemon-reload
sudo systemctl enable mysql_exporter
sudo systemctl start mysql_exporter

EOF

chmod +x install-mysql-exporter.sh
sudo ./install-mysql-exporter.sh
```

## Part 3: Grafana Setup

### 3.1 Install Grafana

```bash
cat > install-grafana.sh << 'EOF'
#!/bin/bash

# Add Grafana repository
sudo apt-get install -y software-properties-common
sudo add-apt-repository "deb https://packages.grafana.com/oss/deb stable main"
wget -q -O - https://packages.grafana.com/gpg.key | sudo apt-key add -

# Install
sudo apt-get update
sudo apt-get install -y grafana

# Enable and start
sudo systemctl enable grafana-server
sudo systemctl start grafana-server

echo "Grafana installed. Access at http://localhost:3000"
echo "Default credentials: admin/admin"

EOF

chmod +x install-grafana.sh
sudo ./install-grafana.sh
```

### 3.2 Configure Prometheus Data Source

```bash
cat > /etc/grafana/provisioning/datasources/prometheus.yml << 'EOF'
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://localhost:9090
    isDefault: true
    editable: true

EOF

sudo systemctl restart grafana-server
```

### 3.3 Dashboard Configuration

```bash
cat > /etc/grafana/provisioning/dashboards/dashboard.yml << 'EOF'
apiVersion: 1

providers:
  - name: 'Default'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    updateIntervalSeconds: 10
    allowUiUpdates: true
    options:
      path: /var/lib/grafana/dashboards

EOF

# Create sample dashboard JSON
sudo mkdir -p /var/lib/grafana/dashboards

cat > /var/lib/grafana/dashboards/overview.json << 'EOF'
{
  "dashboard": {
    "title": "Infrastructure Overview",
    "panels": [
      {
        "title": "CPU Usage",
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 0},
        "targets": [
          {
            "expr": "100 - (avg(rate(node_cpu_seconds_total{mode=\"idle\"}[5m])) * 100)"
          }
        ]
      },
      {
        "title": "Memory Usage",
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 0},
        "targets": [
          {
            "expr": "(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100"
          }
        ]
      },
      {
        "title": "HTTP Requests",
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 8},
        "targets": [
          {
            "expr": "rate(http_requests_total[5m])"
          }
        ]
      },
      {
        "title": "MySQL Connections",
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 8},
        "targets": [
          {
            "expr": "mysql_global_status_threads_connected"
          }
        ]
      }
    ]
  }
}
EOF

sudo chown -R grafana:grafana /var/lib/grafana/dashboards
sudo systemctl restart grafana-server
```

## Part 4: Centralized Logging

### 4.1 Install ELK Stack

```bash
cat > install-elk.sh << 'EOF'
#!/bin/bash

echo "=== Installing ELK Stack ===" 

# Add Elastic repository
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo apt-key add -
echo "deb https://artifacts.elastic.co/packages/8.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-8.x.list

sudo apt-get update

# Install Elasticsearch
sudo apt-get install -y elasticsearch
sudo systemctl enable elasticsearch
sudo systemctl start elasticsearch

# Install Logstash
sudo apt-get install -y logstash
sudo systemctl enable logstash

# Install Kibana
sudo apt-get install -y kibana
sudo systemctl enable kibana
sudo systemctl start kibana

# Install Filebeat
sudo apt-get install -y filebeat
sudo systemctl enable filebeat

echo "ELK Stack installed"

EOF

chmod +x install-elk.sh
# sudo ./install-elk.sh  # Uncomment to run
```

### 4.2 Filebeat Configuration

```bash
cat > /etc/filebeat/filebeat.yml << 'EOF'
filebeat.inputs:
  # Nginx logs
  - type: log
    enabled: true
    paths:
      - /var/log/nginx/access.log
    fields:
      service: nginx
      log_type: access

  - type: log
    enabled: true
    paths:
      - /var/log/nginx/error.log
    fields:
      service: nginx
      log_type: error

  # Application logs
  - type: log
    enabled: true
    paths:
      - /var/log/app/*.log
    fields:
      service: application
    multiline.pattern: '^[0-9]{4}-[0-9]{2}-[0-9]{2}'
    multiline.negate: true
    multiline.match: after

  # MySQL logs
  - type: log
    enabled: true
    paths:
      - /var/log/mysql/error.log
    fields:
      service: mysql

  # System logs
  - type: log
    enabled: true
    paths:
      - /var/log/syslog
    fields:
      service: system

# Processors
processors:
  - add_host_metadata:
      when.not.contains.tags: forwarded
  - add_cloud_metadata: ~
  - add_docker_metadata: ~

# Output to Logstash
output.logstash:
  hosts: ["localhost:5044"]

# Output directly to Elasticsearch (alternative)
# output.elasticsearch:
#   hosts: ["localhost:9200"]
#   index: "filebeat-%{[agent.version]}-%{+yyyy.MM.dd}"

EOF
```

### 4.3 Logstash Pipeline

```bash
cat > /etc/logstash/conf.d/application.conf << 'EOF'
input {
  beats {
    port => 5044
  }
}

filter {
  # Parse Nginx access logs
  if [fields][service] == "nginx" and [fields][log_type] == "access" {
    grok {
      match => { "message" => "%{COMBINEDAPACHELOG}" }
    }
    date {
      match => [ "timestamp", "dd/MMM/yyyy:HH:mm:ss Z" ]
    }
    geoip {
      source => "clientip"
    }
  }

  # Parse application logs
  if [fields][service] == "application" {
    grok {
      match => { "message" => "%{TIMESTAMP_ISO8601:timestamp} - %{DATA:logger} - %{LOGLEVEL:level} - %{GREEDYDATA:msg}" }
    }
    date {
      match => [ "timestamp", "ISO8601" ]
    }
  }

  # Parse MySQL error logs
  if [fields][service] == "mysql" {
    grok {
      match => { "message" => "%{TIMESTAMP_ISO8601:timestamp} %{NUMBER:thread_id} \[%{DATA:level}\] %{GREEDYDATA:msg}" }
    }
  }

  # Add custom fields
  mutate {
    add_field => {
      "environment" => "production"
      "cluster" => "lab"
    }
  }
}

output {
  elasticsearch {
    hosts => ["localhost:9200"]
    index => "%{[fields][service]}-%{+YYYY.MM.dd}"
  }

  # Debug output
  # stdout { codec => rubydebug }
}

EOF

sudo systemctl start logstash
sudo systemctl start filebeat
```

## Part 5: Alertmanager

### 5.1 Install Alertmanager

```bash
cat > install-alertmanager.sh << 'EOF'
#!/bin/bash

ALERTMANAGER_VERSION="0.26.0"
cd /tmp
wget https://github.com/prometheus/alertmanager/releases/download/v${ALERTMANAGER_VERSION}/alertmanager-${ALERTMANAGER_VERSION}.linux-amd64.tar.gz
tar xzf alertmanager-${ALERTMANAGER_VERSION}.linux-amd64.tar.gz
sudo cp alertmanager-${ALERTMANAGER_VERSION}.linux-amd64/alertmanager /usr/local/bin/
sudo cp alertmanager-${ALERTMANAGER_VERSION}.linux-amd64/amtool /usr/local/bin/

sudo mkdir -p /etc/alertmanager /var/lib/alertmanager

EOF

chmod +x install-alertmanager.sh
./install-alertmanager.sh
```

### 5.2 Configure Alertmanager

```bash
cat > /etc/alertmanager/alertmanager.yml << 'EOF'
global:
  resolve_timeout: 5m
  smtp_smarthost: 'localhost:25'
  smtp_from: 'alertmanager@example.com'

# Templates
templates:
  - '/etc/alertmanager/templates/*.tmpl'

# Route tree
route:
  receiver: 'default'
  group_by: ['alertname', 'cluster', 'service']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 12h
  
  routes:
    # Critical alerts
    - match:
        severity: critical
      receiver: 'pagerduty'
      continue: true
    
    # Warning alerts
    - match:
        severity: warning
      receiver: 'email'

# Inhibition rules
inhibit_rules:
  - source_match:
      severity: 'critical'
    target_match:
      severity: 'warning'
    equal: ['alertname', 'instance']

# Receivers
receivers:
  - name: 'default'
    email_configs:
      - to: 'team@example.com'
        headers:
          Subject: '{{ .GroupLabels.alertname }} - {{ .Status | toUpper }}'

  - name: 'email'
    email_configs:
      - to: 'oncall@example.com'
        send_resolved: true

  - name: 'pagerduty'
    pagerduty_configs:
      - service_key: 'YOUR_PAGERDUTY_KEY'
        description: '{{ .CommonAnnotations.summary }}'

  - name: 'slack'
    slack_configs:
      - api_url: 'YOUR_SLACK_WEBHOOK'
        channel: '#alerts'
        title: '{{ .CommonAnnotations.summary }}'
        text: '{{ .CommonAnnotations.description }}'

EOF
```

### 5.3 Alertmanager Service

```bash
cat > /etc/systemd/system/alertmanager.service << 'EOF'
[Unit]
Description=Alertmanager
After=network.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/alertmanager \
    --config.file=/etc/alertmanager/alertmanager.yml \
    --storage.path=/var/lib/alertmanager/ \
    --web.listen-address=0.0.0.0:9093

Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable alertmanager
sudo systemctl start alertmanager
```

## Part 6: Monitoring Scripts

### 6.1 Custom Metrics Script

```bash
cat > /opt/scripts/custom-metrics.sh << 'EOF'
#!/bin/bash

TEXTFILE_DIR="/var/lib/node_exporter"
mkdir -p "$TEXTFILE_DIR"

# Application-specific metrics
cat > "$TEXTFILE_DIR/custom_metrics.prom" << METRICS
# HELP app_users_total Total number of users
# TYPE app_users_total gauge
app_users_total $(mysql -N -e "SELECT COUNT(*) FROM appdb.users")

# HELP app_sessions_active Active sessions
# TYPE app_sessions_active gauge
app_sessions_active $(mysql -N -e "SELECT COUNT(*) FROM appdb.sessions WHERE expires_at > NOW()")

# HELP app_audit_logs_total Total audit log entries
# TYPE app_audit_logs_total counter
app_audit_logs_total $(mysql -N -e "SELECT COUNT(*) FROM appdb.audit_log")
METRICS

EOF

chmod +x /opt/scripts/custom-metrics.sh

# Add to cron
(crontab -l 2>/dev/null; echo "*/5 * * * * /opt/scripts/custom-metrics.sh") | crontab -
```

### 6.2 Service Discovery Script

```bash
cat > /opt/scripts/service-discovery.sh << 'EOF'
#!/bin/bash

# Generate Prometheus file-based service discovery
cat > /etc/prometheus/targets.json << JSON
[
  {
    "targets": ["localhost:9100"],
    "labels": {
      "job": "node",
      "environment": "production",
      "tier": "infrastructure"
    }
  },
  {
    "targets": ["localhost:8000"],
    "labels": {
      "job": "application",
      "environment": "production",
      "tier": "application"
    }
  }
]
JSON

EOF

chmod +x /opt/scripts/service-discovery.sh
```

## Challenge Exercises

### Challenge 1: Advanced Dashboards

**Task:** Create comprehensive Grafana dashboards:
1. Infrastructure overview (CPU, memory, disk, network)
2. Application performance (requests, errors, latency)
3. Database metrics (connections, queries, replication)
4. Business metrics (users, sessions, revenue)
5. Alert overview

### Challenge 2: Log Analysis

**Task:** Implement advanced log analysis:
1. Parse and index all application logs
2. Create Kibana visualizations
3. Set up log-based alerts
4. Implement log retention policies
5. Create security audit dashboard

### Challenge 3: On-Call System

**Task:** Build complete on-call workflow:
1. Configure PagerDuty/Opsgenie integration
2. Define escalation policies
3. Create runbooks for common alerts
4. implement ChatOps (Slack integration)
5. Test end-to-end alerting

## Verification Checklist

- [ ] Prometheus collecting metrics
- [ ] Grafana dashboards displaying data
- [ ] Exporters running (node, MySQL, nginx)
- [ ] Alerts configured and firing
- [ ] Centralized logging functional
- [ ] Alertmanager routing alerts
- [ ] Custom metrics collecting

## Quick Reference

```bash
# Check Prometheus
curl http://localhost:9090/metrics
curl http://localhost:9090/api/v1/targets

# Check Grafana
curl http://localhost:3000/api/health

# Check exporters
curl http://localhost:9100/metrics  # Node exporter
curl http://localhost:9104/metrics  # MySQL exporter

# Check Alertmanager
curl http://localhost:9093/api/v1/alerts

# Query Prometheus
promtool query instant http://localhost:9090 'up'

# View logs in Kibana
# http://localhost:5601
```

## Cleanup

```bash
# Stop services if needed
sudo systemctl stop prometheus grafana-server alertmanager
sudo systemctl stop filebeat logstash elasticsearch kibana
```

## Next Steps

Continue to [Lab 03: Security Integration](lab03-security-integration.md)

---

**Estimated Completion: 85 minutes**
