# Lab 04: Automation and Orchestration

## Objectives
- Implement infrastructure as code
- Build CI/CD pipelines
- Automate deployment workflows
- Configure orchestration
- Implement GitOps practices
- Create self-healing systems

## Prerequisites
- Completed Lab 01-03
- Git proficiency
- Shell scripting skills
- Understanding of DevOps principles

## Estimated Time
90 minutes

## Overview

Build complete automation stack:
- **IaC**: Ansible, Terraform
- **CI/CD**: Jenkins, GitLab CI, GitHub Actions
- **Configuration Management**: Ansible playbooks
- **Container Orchestration**: Docker Compose, basics of Kubernetes concepts
- **GitOps**: Automated deployments from Git
- **Self-Healing**: Automated recovery and scaling

## Part 1: Infrastructure as Code with Ansible

### 1.1 Install Ansible

```bash
cat > install-ansible.sh << 'EOF'
#!/bin/bash

echo "=== Installing Ansible ==="

sudo apt-get update
sudo apt-get install -y software-properties-common
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt-get install -y ansible

# Verify installation
ansible --version

EOF

chmod +x install-ansible.sh
sudo ./install-ansible.sh
```

### 1.2 Ansible Inventory

```bash
mkdir -p ~/automation/ansible
cd ~/automation/ansible

cat > inventory/hosts.ini << 'INI'
[web]
web01 ansible_host=10.0.10.11
web02 ansible_host=10.0.10.12

[app]
app01 ansible_host=10.0.20.11
app02 ansible_host=10.0.20.12
app03 ansible_host=10.0.20.13

[db]
db-primary ansible_host=10.0.30.11
db-replica-01 ansible_host=10.0.30.12
db-replica-02 ansible_host=10.0.30.13

[monitoring]
monitor01 ansible_host=10.0.40.10

[all:vars]
ansible_user=admin
ansible_become=yes
ansible_become_method=sudo
INI

# For local testing
cat > inventory/local.ini << 'LOCAL'
[local]
localhost ansible_connection=local

[local:vars]
ansible_python_interpreter=/usr/bin/python3
LOCAL
```

### 1.3 Ansible Playbook - Web Tier

```bash
cat > playbooks/deploy-web.yml << 'EOF'
---
- name: Deploy and configure web tier
  hosts: web
  become: yes
  
  vars:
    nginx_version: "1.22.*"
    app_backend_servers:
      - "10.0.20.11:8000"
      - "10.0.20.12:8000"
      - "10.0.20.13:8000"
  
  tasks:
    - name: Install Nginx
      apt:
        name: nginx={{ nginx_version }}
        state: present
        update_cache: yes
    
    - name: Create Nginx configuration directory
      file:
        path: /etc/nginx/conf.d
        state: directory
        mode: '0755'
    
    - name: Deploy Nginx load balancer configuration
      template:
        src: templates/nginx-lb.conf.j2
        dest: /etc/nginx/sites-available/loadbalancer
        mode: '0644'
      notify: Reload Nginx
    
    - name: Enable load balancer site
      file:
        src: /etc/nginx/sites-available/loadbalancer
        dest: /etc/nginx/sites-enabled/loadbalancer
        state: link
      notify: Reload Nginx
    
    - name: Ensure Nginx is running
      service:
        name: nginx
        state: started
        enabled: yes
    
    - name: Configure firewall for HTTP/HTTPS
      ufw:
        rule: allow
        port: "{{ item }}"
        proto: tcp
      loop:
        - '80'
        - '443'
  
  handlers:
    - name: Reload Nginx
      service:
        name: nginx
        state: reloaded

EOF

# Nginx template
mkdir -p templates

cat > templates/nginx-lb.conf.j2 << 'EOF'
upstream app_servers {
    least_conn;
    {% for server in app_backend_servers %}
    server {{ server }} max_fails=3 fail_timeout=30s;
    {% endfor %}
    keepalive 32;
}

server {
    listen 80;
    server_name {{ ansible_fqdn }};
    
    location / {
        proxy_pass http://app_servers;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
    
    location /health {
        access_log off;
        return 200 "healthy\n";
    }
}
EOF
```

### 1.4 Ansible Playbook - Application Tier

```bash
cat > playbooks/deploy-app.yml << 'EOF'
---
- name: Deploy application tier
  hosts: app
  become: yes
  
  vars:
    app_dir: /opt/app
    app_user: appuser
    db_host: "10.0.30.11"
    redis_host: "10.0.30.15"
  
  tasks:
    - name: Create application user
      user:
        name: "{{ app_user }}"
        system: yes
        shell: /bin/bash
        home: "{{ app_dir }}"
    
    - name: Install Python and dependencies
      apt:
        name:
          - python3
          - python3-pip
          - python3-venv
          - git
        state: present
        update_cache: yes
    
    - name: Create application directory
      file:
        path: "{{ app_dir }}"
        state: directory
        owner: "{{ app_user }}"
        group: "{{ app_user }}"
        mode: '0755'
    
    - name: Clone application repository
      git:
        repo: https://github.com/example/app.git
        dest: "{{ app_dir }}/code"
        version: main
      become_user: "{{ app_user }}"
    
    - name: Create Python virtual environment
      command: python3 -m venv {{ app_dir }}/venv
      args:
        creates: "{{ app_dir }}/venv"
      become_user: "{{ app_user }}"
    
    - name: Install Python packages
      pip:
        requirements: "{{ app_dir }}/code/requirements.txt"
        virtualenv: "{{ app_dir }}/venv"
      become_user: "{{ app_user }}"
    
    - name: Deploy application configuration
      template:
        src: templates/app-config.env.j2
        dest: "{{ app_dir }}/.env"
        owner: "{{ app_user }}"
        mode: '0600'
      notify: Restart application
    
    - name: Deploy systemd service
      template:
        src: templates/app.service.j2
        dest: /etc/systemd/system/app.service
        mode: '0644'
      notify:
        - Reload systemd
        - Restart application
    
    - name: Ensure application is running
      service:
        name: app
        state: started
        enabled: yes
  
  handlers:
    - name: Reload systemd
      systemd:
        daemon_reload: yes
    
    - name: Restart application
      service:
        name: app
        state: restarted

EOF

# Application config template
cat > templates/app-config.env.j2 << 'EOF'
DB_HOST={{ db_host }}
DB_PORT=3306
DB_NAME=appdb
DB_USER=appuser
DB_PASS={{ vault_db_password }}
REDIS_HOST={{ redis_host }}
REDIS_PORT=6379
SECRET_KEY={{ vault_secret_key }}
ENVIRONMENT=production
EOF

# Systemd service template
cat > templates/app.service.j2 << 'EOF'
[Unit]
Description=Application Service
After=network.target

[Service]
Type=notify
User={{ app_user }}
Group={{ app_user }}
WorkingDirectory={{ app_dir }}/code
EnvironmentFile={{ app_dir }}/.env
ExecStart={{ app_dir }}/venv/bin/gunicorn --workers 4 --bind 0.0.0.0:8000 app:app
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
```

### 1.5 Ansible Vault for Secrets

```bash
# Create encrypted vault
cat > group_vars/all/vault.yml << 'EOF'
---
vault_db_password: "SecureDBPassword123!"
vault_secret_key: "super-secret-key-change-in-production"
vault_api_key: "api-key-12345"
EOF

# Encrypt vault
ansible-vault encrypt group_vars/all/vault.yml

# Create vault password file (secure this!)
echo "vault-password" > .vault_pass
chmod 600 .vault_pass

# Run playbook with vault
cat > run-playbook.sh << 'SCRIPT'
#!/bin/bash
ansible-playbook -i inventory/local.ini \
    --vault-password-file .vault_pass \
    playbooks/deploy-app.yml
SCRIPT

chmod +x run-playbook.sh
```

## Part 2: CI/CD Pipeline

### 2.1 GitLab CI Configuration

```bash
cat > .gitlab-ci.yml << 'EOF'
stages:
  - test
  - build
  - deploy
  - verify

variables:
  APP_NAME: "web-application"
  DOCKER_REGISTRY: "registry.example.com"
  DEPLOY_ENV: "production"

# Test stage
test:unit:
  stage: test
  image: python:3.9
  script:
    - pip install -r requirements.txt
    - pytest tests/unit --cov=app
  artifacts:
    reports:
      coverage_report:
        coverage_format: cobertura
        path: coverage.xml

test:integration:
  stage: test
  image: python:3.9
  services:
    - mysql:8.0
    - redis:latest
  variables:
    MYSQL_DATABASE: testdb
    MYSQL_ROOT_PASSWORD: testpass
  script:
    - pip install -r requirements.txt
    - pytest tests/integration

test:security:
  stage: test
  image: python:3.9
  script:
    - pip install safety bandit
    - safety check --json
    - bandit -r app/ -f json

# Build stage
build:docker:
  stage: build
  image: docker:latest
  services:
    - docker:dind
  script:
    - docker login -u $CI_REGISTRY_USER -p $CI_REGISTRY_PASSWORD $DOCKER_REGISTRY
    - docker build -t $DOCKER_REGISTRY/$APP_NAME:$CI_COMMIT_SHA .
    - docker tag $DOCKER_REGISTRY/$APP_NAME:$CI_COMMIT_SHA $DOCKER_REGISTRY/$APP_NAME:latest
    - docker push $DOCKER_REGISTRY/$APP_NAME:$CI_COMMIT_SHA
    - docker push $DOCKER_REGISTRY/$APP_NAME:latest
  only:
    - main
    - develop

# Deploy stage
deploy:staging:
  stage: deploy
  image: alpine:latest
  before_script:
    - apk add --no-cache ansible openssh
  script:
    - ansible-playbook -i inventory/staging.ini playbooks/deploy.yml
  environment:
    name: staging
    url: https://staging.example.com
  only:
    - develop

deploy:production:
  stage: deploy
  image: alpine:latest
  before_script:
    - apk add --no-cache ansible openssh
  script:
    - ansible-playbook -i inventory/production.ini playbooks/deploy.yml
  environment:
    name: production
    url: https://example.com
  when: manual
  only:
    - main

# Verify stage
verify:health:
  stage: verify
  image: curlimages/curl
  script:
    - curl --fail https://example.com/health || exit 1
    - curl --fail https://example.com/api/health || exit 1

verify:smoke:
  stage: verify
  image: python:3.9
  script:
    - pip install pytest requests
    - pytest tests/smoke --base-url=https://example.com

EOF
```

### 2.2 GitHub Actions Workflow

```bash
mkdir -p .github/workflows

cat > .github/workflows/deploy.yml << 'EOF'
name: CI/CD Pipeline

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]

env:
  PYTHON_VERSION: '3.9'
  NODE_VERSION: '16'

jobs:
  test:
    runs-on: ubuntu-latest
    
    services:
      mysql:
        image: mysql:8.0
        env:
          MYSQL_ROOT_PASSWORD: testpass
          MYSQL_DATABASE: testdb
        options: >-
          --health-cmd "mysqladmin ping"
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
      
      redis:
        image: redis:latest
        options: >-
          --health-cmd "redis-cli ping"
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Python
        uses: actions/setup-python@v4
        with:
          python-version: ${{ env.PYTHON_VERSION }}
      
      - name: Cache dependencies
        uses: actions/cache@v3
        with:
          path: ~/.cache/pip
          key: ${{ runner.os }}-pip-${{ hashFiles('**/requirements.txt') }}
      
      - name: Install dependencies
        run: |
          pip install -r requirements.txt
          pip install pytest pytest-cov
      
      - name: Run tests
        run: |
          pytest tests/ --cov=app --cov-report=xml
      
      - name: Upload coverage
        uses: codecov/codecov-action@v3
        with:
          file: ./coverage.xml

  security:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Run Trivy vulnerability scanner
        uses: aquasecurity/trivy-action@master
        with:
          scan-type: 'fs'
          scan-ref: '.'
          format: 'sarif'
          output: 'trivy-results.sarif'
      
      - name: Upload Trivy results
        uses: github/codeql-action/upload-sarif@v2
        with:
          sarif_file: 'trivy-results.sarif'

  build:
    needs: [test, security]
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v2
      
      - name: Login to registry
        uses: docker/login-action@v2
        with:
          registry: ${{ secrets.DOCKER_REGISTRY }}
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}
      
      - name: Build and push
        uses: docker/build-push-action@v4
        with:
          context: .
          push: true
          tags: |
            ${{ secrets.DOCKER_REGISTRY }}/app:${{ github.sha }}
            ${{ secrets.DOCKER_REGISTRY }}/app:latest
          cache-from: type=gha
          cache-to: type=gha,mode=max

  deploy:
    needs: build
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'
    
    steps:
      - uses: actions/checkout@v3
      
      - name: Deploy to production
        uses: appleboy/ssh-action@master
        with:
          host: ${{ secrets.DEPLOY_HOST }}
          username: ${{ secrets.DEPLOY_USER }}
          key: ${{ secrets.DEPLOY_KEY }}
          script: |
            cd /opt/deployment
            ansible-playbook -i inventory/production.ini deploy.yml
      
      - name: Verify deployment
        run: |
          sleep 30
          curl --fail https://example.com/health

EOF
```

## Part 3: Container Orchestration

### 3.1 Docker Compose Setup

```bash
cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  web:
    image: nginx:latest
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf:ro
      - ./nginx/sites:/etc/nginx/sites-enabled:ro
      - static_data:/var/www/static
    depends_on:
      - app
    networks:
      - frontend
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  app:
    image: ${DOCKER_REGISTRY}/app:${VERSION:-latest}
    environment:
      - DB_HOST=db
      - DB_PORT=3306
      - DB_NAME=appdb
      - REDIS_HOST=redis
      - REDIS_PORT=6379
    env_file:
      - .env.production
    volumes:
      - app_logs:/var/log/app
      - static_data:/var/www/static
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started
    networks:
      - frontend
      - backend
    deploy:
      replicas: 3
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
      resources:
        limits:
          cpus: '1'
          memory: 1G
        reservations:
          cpus: '0.5'
          memory: 512M
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8000/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  db:
    image: mysql:8.0
    environment:
      - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD}
      - MYSQL_DATABASE=appdb
      - MYSQL_USER=appuser
      - MYSQL_PASSWORD=${MYSQL_PASSWORD}
    volumes:
      - db_data:/var/lib/mysql
      - ./mysql/conf.d:/etc/mysql/conf.d:ro
      - ./mysql/init:/docker-entrypoint-initdb.d:ro
    networks:
      - backend
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]
      interval: 10s
      timeout: 5s
      retries: 5

  redis:
    image: redis:latest
    command: redis-server --appendonly yes
    volumes:
      - redis_data:/data
    networks:
      - backend
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5

  prometheus:
    image: prom/prometheus:latest
    volumes:
      - ./prometheus:/etc/prometheus
      - prometheus_data:/prometheus
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
    ports:
      - "9090:9090"
    networks:
      - monitoring
    restart: unless-stopped

  grafana:
    image: grafana/grafana:latest
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=${GRAFANA_PASSWORD}
    volumes:
      - grafana_data:/var/lib/grafana
      - ./grafana/provisioning:/etc/grafana/provisioning
    ports:
      - "3000:3000"
    depends_on:
      - prometheus
    networks:
      - monitoring
    restart: unless-stopped

networks:
  frontend:
    driver: bridge
  backend:
    driver: bridge
    internal: true
  monitoring:
    driver: bridge

volumes:
  db_data:
  redis_data:
  app_logs:
  static_data:
  prometheus_data:
  grafana_data:

EOF

# Deployment script
cat > deploy-compose.sh << 'SCRIPT'
#!/bin/bash

set -e

echo "=== Deploying with Docker Compose ==="

# Pull latest images
docker-compose pull

# Build custom images if needed
docker-compose build

# Deploy with zero downtime
docker-compose up -d --remove-orphans

# Wait for health checks
echo "Waiting for services to be healthy..."
sleep 30

# Verify deployment
docker-compose ps
docker-compose logs --tail=50

echo "Deployment complete"
SCRIPT

chmod +x deploy-compose.sh
```

## Part 4: Automated Deployment Scripts

### 4.1 Blue-Green Deployment

```bash
cat > /opt/scripts/blue-green-deploy.sh << 'EOF'
#!/bin/bash

set -e

APP_NAME="webapp"
NGINX_CONF="/etc/nginx/sites-available/loadbalancer"
BLUE_PORT=8001
GREEN_PORT=8002

# Determine current active environment
if nginx -T 2>/dev/null | grep -q "proxy_pass.*:$BLUE_PORT"; then
    CURRENT="blue"
    CURRENT_PORT=$BLUE_PORT
    NEW="green"
    NEW_PORT=$GREEN_PORT
else
    CURRENT="green"
    CURRENT_PORT=$GREEN_PORT
    NEW="blue"
    NEW_PORT=$BLUE_PORT
fi

echo "Current environment: $CURRENT ($CURRENT_PORT)"
echo "Deploying to: $NEW ($NEW_PORT)"

# Deploy to inactive environment
echo "Starting $NEW environment..."
docker-compose -f docker-compose-$NEW.yml up -d

# Health check
echo "Running health checks..."
MAX_ATTEMPTS=30
ATTEMPT=0

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    if curl -f http://localhost:$NEW_PORT/health > /dev/null 2>&1; then
        echo "Health check passed"
        break
    fi
    echo "Waiting for $NEW environment to be ready..."
    sleep 2
    ATTEMPT=$((ATTEMPT + 1))
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
    echo "Health check failed. Rolling back..."
    docker-compose -f docker-compose-$NEW.yml down
    exit 1
fi

# Smoke tests
echo "Running smoke tests..."
if ! pytest tests/smoke --base-url=http://localhost:$NEW_PORT; then
    echo "Smoke tests failed. Rolling back..."
    docker-compose -f docker-compose-$NEW.yml down
    exit 1
fi

# Switch traffic
echo "Switching traffic to $NEW environment..."
sed -i "s/:$CURRENT_PORT/:$NEW_PORT/g" $NGINX_CONF
nginx -t && systemctl reload nginx

echo "Traffic switched successfully"

# Monitor for issues
echo "Monitoring for 60 seconds..."
sleep 60

# Check error rate
ERROR_RATE=$(grep -c "HTTP/[0-9.]* 5[0-9][0-9]" /var/log/nginx/access.log || echo "0")
if [ $ERROR_RATE -gt 10 ]; then
    echo "High error rate detected. Rolling back..."
    sed -i "s/:$NEW_PORT/:$CURRENT_PORT/g" $NGINX_CONF
    nginx -t && systemctl reload nginx
    exit 1
fi

# Shutdown old environment
echo "Shutting down $CURRENT environment..."
docker-compose -f docker-compose-$CURRENT.yml down

echo "Deployment complete!"

EOF

chmod +x /opt/scripts/blue-green-deploy.sh
```

### 4.2 Rolling Update Script

```bash
cat > /opt/scripts/rolling-update.sh << 'EOF'
#!/bin/bash

set -e

SERVERS=("app01" "app02" "app03")
NEW_VERSION=$1

if [ -z "$NEW_VERSION" ]; then
    echo "Usage: $0 <version>"
    exit 1
fi

echo "Rolling update to version: $NEW_VERSION"

for SERVER in "${SERVERS[@]}"; do
    echo "=== Updating $SERVER ==="
    
    # Remove from load balancer
    echo "Removing $SERVER from load balancer..."
    ssh lb01 "sed -i '/$SERVER/s/^/#/' /etc/nginx/conf.d/upstream.conf && nginx -s reload"
    
    # Wait for connections to drain
    echo "Waiting for connections to drain..."
    sleep 30
    
    # Deploy new version
    echo "Deploying version $NEW_VERSION..."
    ssh $SERVER << REMOTE
        cd /opt/app
        git fetch
        git checkout $NEW_VERSION
        source venv/bin/activate
        pip install -r requirements.txt
        sudo systemctl restart app
REMOTE
    
    # Health check
    echo "Running health check..."
    MAX_ATTEMPTS=10
    ATTEMPT=0
    
    while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
        if ssh $SERVER "curl -f http://localhost:8000/health" > /dev/null 2>&1; then
            echo "Health check passed"
            break
        fi
        sleep 3
        ATTEMPT=$((ATTEMPT + 1))
    done
    
    if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
        echo "Health check failed. Rolling back $SERVER..."
        ssh $SERVER "cd /opt/app && git checkout - && sudo systemctl restart app"
        exit 1
    fi
    
    # Add back to load balancer
    echo "Adding $SERVER back to load balancer..."
    ssh lb01 "sed -i '/$SERVER/s/^#//' /etc/nginx/conf.d/upstream.conf && nginx -s reload"
    
    echo "$SERVER updated successfully"
    sleep 10
done

echo "Rolling update complete!"

EOF

chmod +x /opt/scripts/rolling-update.sh
```

## Part 5: Self-Healing and Auto-Scaling

### 5.1 Service Health Monitor

```bash
cat > /opt/scripts/health-monitor.sh << 'EOF'
#!/bin/bash

SERVICES=("nginx" "app" "mysql" "redis")
MAX_RESTARTS=3
RESTART_WINDOW=300  # 5 minutes

# Track restart attempts
declare -A restart_counts
declare -A last_restart_time

check_and_heal() {
    local service=$1
    local current_time=$(date +%s)
    
    # Initialize if not set
    if [ -z "${restart_counts[$service]}" ]; then
        restart_counts[$service]=0
        last_restart_time[$service]=$current_time
    fi
    
    # Reset counter if window expired
    if [ $((current_time - last_restart_time[$service])) -gt $RESTART_WINDOW ]; then
        restart_counts[$service]=0
        last_restart_time[$service]=$current_time
    fi
    
    # Check if service is running
    if ! systemctl is-active --quiet $service; then
        echo "$(date): $service is down"
        
        if [ ${restart_counts[$service]} -lt $MAX_RESTARTS ]; then
            echo "Attempting to restart $service (attempt $((restart_counts[$service] + 1))/$MAX_RESTARTS)"
            systemctl restart $service
            restart_counts[$service]=$((restart_counts[$service] + 1))
            
            # Send alert
            echo "$service restarted automatically" | mail -s "Service Auto-Heal: $service" admin@example.com
        else
            echo "Max restart attempts reached for $service. Manual intervention required."
            # Send critical alert
            echo "$service failed $MAX_RESTARTS times. Needs manual intervention." | \
                mail -s "CRITICAL: $service Failed" admin@example.com
        fi
    fi
}

# Main loop
while true; do
    for service in "${SERVICES[@]}"; do
        check_and_heal $service
    done
    sleep 30
done

EOF

chmod +x /opt/scripts/health-monitor.sh

# Systemd service for health monitor
cat > /etc/systemd/system/health-monitor.service << 'SERVICE'
[Unit]
Description=Service Health Monitor
After=network.target

[Service]
Type=simple
ExecStart=/opt/scripts/health-monitor.sh
Restart=always

[Install]
WantedBy=multi-user.target
SERVICE

sudo systemctl enable health-monitor
sudo systemctl start health-monitor
```

### 5.2 Auto-Scaling Script

```bash
cat > /opt/scripts/auto-scale.sh << 'EOF'
#!/bin/bash

CPU_THRESHOLD=80
SCALE_UP_COUNT=1
SCALE_DOWN_COUNT=1
MIN_INSTANCES=2
MAX_INSTANCES=10

get_current_load() {
    uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | sed 's/,//'
}

get_instance_count() {
    docker-compose ps app | grep -c "Up"
}

scale_up() {
    local current=$(get_instance_count)
    local new=$((current + SCALE_UP_COUNT))
    
    if [ $new -le $MAX_INSTANCES ]; then
        echo "Scaling up to $new instances"
        docker-compose up -d --scale app=$new
        echo "$(date): Scaled up to $new instances" >> /var/log/autoscale.log
    else
        echo "Already at maximum instances ($MAX_INSTANCES)"
    fi
}

scale_down() {
    local current=$(get_instance_count)
    local new=$((current - SCALE_DOWN_COUNT))
    
    if [ $new -ge $MIN_INSTANCES ]; then
        echo "Scaling down to $new instances"
        docker-compose up -d --scale app=$new
        echo "$(date): Scaled down to $new instances" >> /var/log/autoscale.log
    else
        echo "Already at minimum instances ($MIN_INSTANCES)"
    fi
}

# Monitor and scale
while true; do
    CPU_LOAD=$(awk '{print int($1)}' /proc/loadavg)
    INSTANCE_COUNT=$(get_instance_count)
    
    echo "CPU Load: $CPU_LOAD%, Instances: $INSTANCE_COUNT"
    
    if [ $CPU_LOAD -gt $CPU_THRESHOLD ]; then
        scale_up
    elif [ $CPU_LOAD -lt $((CPU_THRESHOLD / 2)) ] && [ $INSTANCE_COUNT -gt $MIN_INSTANCES ]; then
        scale_down
    fi
    
    sleep 60
done

EOF

chmod +x /opt/scripts/auto-scale.sh
```

## Challenge Exercises

### Challenge 1: Complete GitOps

**Task:** Implement full GitOps workflow:
1. All infrastructure defined in Git
2. Automated deployments on Git push
3. Drift detection and correction
4. Rollback capabilities
5. Multi-environment management

### Challenge 2: Advanced CI/CD

**Task:** Build enterprise CI/CD:
1. Multi-stage deployments
2. Canary releases
3. A/B testing infrastructure
4. Automated rollbacks
5. Performance regression detection

### Challenge 3: Chaos Engineering

**Task:** Implement chaos testing:
1. Random service failures
2. Network latency injection
3. Resource exhaustion tests
4. Verify self-healing
5. Document recovery times

## Verification Checklist

- [ ] Ansible playbooks executable
- [ ] CI/CD pipeline running
- [ ] Docker Compose deployment working
- [ ] Blue-green deployment functional
- [ ] Self-healing active
- [ ] Auto-scaling tested
- [ ] Secrets management secure

## Quick Reference

```bash
# Ansible
ansible-playbook -i inventory/hosts.ini playbook.yml
ansible-vault encrypt/decrypt file.yml
ansible all -m ping

# Docker Compose
docker-compose up -d
docker-compose scale app=5
docker-compose logs -f

# Deployments
./deploy-compose.sh
./blue-green-deploy.sh
./rolling-update.sh v2.0

# Monitoring
systemctl status health-monitor
tail -f /var/log/autoscale.log
```

## Cleanup

```bash
# Stop services
docker-compose down
systemctl stop health-monitor
```

## Next Steps

Continue to [Lab 05: Troubleshooting Scenarios](lab05-troubleshooting-scenarios.md)

---

**Estimated Completion: 90 minutes**
