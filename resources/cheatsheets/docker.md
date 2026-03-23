# Docker Cheatsheet

Comprehensive reference for Docker container platform.

---

## Installation

### Linux (Ubuntu/Debian)
```bash
# Install dependencies
sudo apt update
sudo apt install apt-transport-https ca-certificates curl software-properties-common

# Add Docker's official GPG key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Add repository
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list

# Install Docker
sudo apt update
sudo apt install docker-ce docker-ce-cli containerd.io

# Add user to docker group
sudo usermod -aG docker $USER
newgrp docker

# Verify
docker --version
docker run hello-world
```

---

## Container Lifecycle

### Run Containers
```bash
# Basic run
docker run nginx

# Run in background (detached)
docker run -d nginx

# Run with name
docker run --name my-nginx nginx

# Run with port mapping
docker run -p 8080:80 nginx

# Run with environment variables
docker run -e "ENV=production" nginx

# Run with volume
docker run -v /host/path:/container/path nginx

# Run interactively
docker run -it ubuntu bash

# Run with automatic removal
docker run --rm nginx

# Complete example
docker run -d \
  --name webapp \
  -p 8080:80 \
  -v $(pwd)/html:/usr/share/nginx/html \
  -e "NGINX_HOST=example.com" \
  --restart unless-stopped \
  nginx:latest
```

### Container Management
```bash
# List running containers
docker ps

# List all containers (including stopped)
docker ps -a

# List with size
docker ps -s

# Stop container
docker stop container_name

# Start stopped container
docker start container_name

# Restart container
docker restart container_name

# Pause/unpause
docker pause container_name
docker unpause container_name

# Kill container (force stop)
docker kill container_name

# Remove container
docker rm container_name

# Remove running container (force)
docker rm -f container_name

# Remove all stopped containers
docker container prune
```

---

## Images

### Getting Images
```bash
# Pull image from Docker Hub
docker pull nginx

# Pull specific tag
docker pull nginx:1.21

# Pull from specific registry
docker pull gcr.io/project/image:tag

# Search images
docker search nginx
```

### Building Images
```bash
# Build from Dockerfile
docker build -t myapp:1.0 .

# Build with build args
docker build --build-arg VERSION=1.0 -t myapp:1.0 .

# Build without cache
docker build --no-cache -t myapp:1.0 .

# Build from specific Dockerfile
docker build -f Dockerfile.prod -t myapp:1.0 .

# Multi-stage build example (Dockerfile):
FROM node:16 AS builder
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
RUN npm run build

FROM nginx:alpine
COPY --from=builder /app/dist /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

### Managing Images
```bash
# List images
docker images

# List with digests
docker images --digests

# Remove image
docker rmi image_name:tag

# Remove unused images
docker image prune

# Remove all images
docker image prune -a

# Tag image
docker tag source_image:tag target_image:tag

# Push to registry
docker push myregistry.com/myapp:1.0

# Save image to tar file
docker save -o myapp.tar myapp:1.0

# Load image from tar file
docker load -i myapp.tar

# Export container to tar
docker export container_name > container.tar

# Import tar as image
cat container.tar | docker import - myapp:imported
```

### Image Inspection
```bash
# Inspect image
docker inspect image_name

# Show image history
docker history image_name

# Show image layers
docker history --no-trunc image_name
```

---

## Dockerfile

### Basic Dockerfile
```dockerfile
# Base image
FROM ubuntu:20.04

# Metadata
LABEL maintainer="your@email.com"
LABEL version="1.0"
LABEL description="My application"

# Set environment variables
ENV APP_HOME=/app \
    NODE_ENV=production

# Set working directory
WORKDIR $APP_HOME

# Copy files
COPY package*.json ./
COPY . .

# Run commands
RUN apt-get update && \
    apt-get install -y nodejs npm && \
    rm -rf /var/lib/apt/lists/* && \
    npm install --production

# Expose ports
EXPOSE 3000

# Define volume mount points
VOLUME ["/app/data"]

# Set user
USER node

# Healthcheck
HEALTHCHECK --interval=30s --timeout=3s \
  CMD curl -f http://localhost:3000/health || exit 1

# Default command
CMD ["node", "server.js"]

# Or use ENTRYPOINT for immutable command
ENTRYPOINT ["node"]
CMD ["server.js"]
```

### Best Practices
```dockerfile
# 1. Use specific base image tags
FROM node:16-alpine  # Not just 'node'

# 2. Multi-stage builds to reduce size
FROM node:16 AS builder
WORKDIR /app
COPY . .
RUN npm run build

FROM node:16-alpine
COPY --from=builder /app/dist ./dist

# 3. Minimize layers (combine RUN commands)
RUN apt-get update && \
    apt-get install -y package1 package2 && \
    rm -rf /var/lib/apt/lists/*

# 4. Use .dockerignore
# Create .dockerignore file:
# node_modules
# .git
# *.log

# 5. Don't run as root
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
USER appuser

# 6. Use COPY instead of ADD unless you need tar extraction
COPY file.txt /app/

# 7. Leverage build cache (order matters!)
# Dependencies change less frequently - copy them first
COPY package*.json ./
RUN npm install
# Code changes frequently - copy last
COPY . .
```

---

## Volumes and Storage

### Volumes
```bash
# Create volume
docker volume create mydata

# List volumes
docker volume ls

# Inspect volume
docker volume inspect mydata

# Remove volume
docker volume rm mydata

# Remove unused volumes
docker volume prune

# Use volume with container
docker run -v mydata:/app/data nginx

# Use bind mount (host directory)
docker run -v /host/path:/container/path nginx
docker run -v $(pwd):/app nginx  # Current directory

# Read-only mount
docker run -v $(pwd):/app:ro nginx

# Anonymous volume (auto-created)
docker run -v /app/data nginx
```

### tmpfs Mounts (Memory)
```bash
# Mount tmpfs (stored in memory, not persisted)
docker run --tmpfs /app/cache:rw,size=100m nginx
```

---

## Networking

### Network Types
```bash
# Bridge (default) - isolated network
# Host - use host network stack
# None - no networking
# Container - share another container's network
# Custom bridge - user-defined network

# List networks
docker network ls

# Inspect network
docker network inspect bridge

# Create network
docker network create mynetwork
docker network create --driver bridge --subnet 172.18.0.0/16 mynetwork

# Remove network
docker network rm mynetwork
```

### Container Networking
```bash
# Run on specific network
docker run --network mynetwork nginx

# Connect running container to network
docker network connect mynetwork container_name

# Disconnect from network
docker network disconnect mynetwork container_name

# Run on host network (no isolation)
docker run --network host nginx

# Connect two containers
docker run -d --name db postgres
docker run -d --name app --link db:database myapp
# Or better, use custom network (links are legacy):
docker network create appnet
docker run -d --name db --network appnet postgres
docker run -d --name app --network appnet myapp
# Now 'app' can access 'db' by name
```

### Port Mapping
```bash
# Map port
docker run -p 8080:80 nginx      # host:container

# Map to specific IP
docker run -p 127.0.0.1:8080:80 nginx

# Map random port
docker run -P nginx               # Auto-map exposed ports

# Map multiple ports
docker run -p 8080:80 -p 8443:443 nginx

# Map UDP port
docker run -p 8080:80/udp nginx

# Show port mappings
docker port container_name
```

---

## Docker Compose

### Installation
```bash
# Linux
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify
docker-compose --version
```

### docker-compose.yml
```yaml
version: '3.8'

services:
  # Web service
  web:
    image: nginx:alpine
    container_name: web
    ports:
      - "8080:80"
    volumes:
      - ./html:/usr/share/nginx/html:ro
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
    networks:
      - frontend
    depends_on:
      - api
    restart: unless-stopped
    environment:
      - NGINX_HOST=example.com
      - NGINX_PORT=80
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  # API service (built from Dockerfile)
  api:
    build:
      context: ./api
      dockerfile: Dockerfile
      args:
        - NODE_ENV=production
    container_name: api
    ports:
      - "3000:3000"
    volumes:
      - ./api:/app
      - /app/node_modules
    networks:
      - frontend
      - backend
    depends_on:
      - db
      - redis
    environment:
      - DATABASE_URL=postgresql://user:pass@db:5432/mydb
      - REDIS_URL=redis://redis:6379
    restart: unless-stopped

  # Database
  db:
    image: postgres:14-alpine
    container_name: db
    volumes:
      - db_data:/var/lib/postgresql/data
      - ./init.sql:/docker-entrypoint-initdb.d/init.sql
    networks:
      - backend
    environment:
      - POSTGRES_USER=user
      - POSTGRES_PASSWORD=pass
      - POSTGRES_DB=mydb
    restart: unless-stopped

  # Cache
  redis:
    image: redis:7-alpine
    container_name: redis
    volumes:
      - redis_data:/data
    networks:
      - backend
    command: redis-server --appendonly yes
    restart: unless-stopped

networks:
  frontend:
    driver: bridge
  backend:
    driver: bridge

volumes:
  db_data:
    driver: local
  redis_data:
    driver: local
```

### Compose Commands
```bash
# Start services
docker-compose up

# Start in background
docker-compose up -d

# Start specific service
docker-compose up web

# Build/rebuild images
docker-compose build
docker-compose up --build

# Stop services
docker-compose stop

# Stop and remove containers
docker-compose down

# Stop and remove containers, volumes
docker-compose down -v

# View logs
docker-compose logs
docker-compose logs -f          # Follow
docker-compose logs web         # Specific service
docker-compose logs --tail=100  # Last 100 lines

# List containers
docker-compose ps

# Execute command in service
docker-compose exec web sh
docker-compose exec api npm test

# Scale service
docker-compose up -d --scale api=3

# Restart services
docker-compose restart

# Pull latest images
docker-compose pull

# Validate compose file
docker-compose config
```

---

## Logging

### View Logs
```bash
# View logs
docker logs container_name

# Follow logs
docker logs -f container_name

# Last N lines
docker logs --tail 100 container_name

# Logs since timestamp
docker logs --since 2023-01-01T00:00:00 container_name

# Logs with timestamps
docker logs -t container_name
```

### Logging Drivers
```bash
# Configure logging driver
docker run --log-driver json-file \
           --log-opt max-size=10m \
           --log-opt max-file=3 \
           nginx

# Available drivers:
# - json-file (default)
# - syslog
# - journald
# - gelf
# - fluentd
# - awslogs
# - splunk
# - none
```

---

## Monitoring and Stats

### Resource Usage
```bash
# Live stats
docker stats

# Stats for specific container
docker stats container_name

# Stats without streaming
docker stats --no-stream

# Show container processes
docker top container_name

# Show all processes
docker top container_name aux
```

### Inspection
```bash
# Inspect container (JSON output)
docker inspect container_name

# Get specific field
docker inspect -f '{{.State.Running}}' container_name
docker inspect -f '{{.NetworkSettings.IPAddress}}' container_name
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' container_name

# Show changes to container filesystem
docker diff container_name
```

---

## Exec and Attach

### Execute Commands
```bash
# Execute command in running container
docker exec container_name ls -la

# Interactive shell
docker exec -it container_name bash
docker exec -it container_name sh      # If bash not available

# Execute as specific user
docker exec -u root -it container_name bash

# Execute with environment variable
docker exec -e "VAR=value" container_name env

# Execute in specific directory
docker exec -w /app container_name ls
```

### Attach
```bash
# Attach to container (stdin/stdout)
docker attach container_name

# Attach without stdin
docker attach --no-stdin container_name

# Detach: Ctrl+P, Ctrl+Q
```

### Copy Files
```bash
# Copy from container to host
docker cp container_name:/path/to/file /host/path

# Copy from host to container
docker cp /host/path container_name:/path/to/file

# Copy entire directory
docker cp container_name:/app/logs ./logs
```

---

## Registry and Hub

### Docker Hub
```bash
# Login
docker login

# Login to specific registry
docker login registry.example.com

# Logout
docker logout

# Tag for registry
docker tag myapp:latest username/myapp:latest

# Push to Docker Hub
docker push username/myapp:latest

# Pull from Docker Hub
docker pull username/myapp:latest
```

### Private Registry
```bash
# Run private registry
docker run -d -p 5000:5000 --name registry registry:2

# Tag for private registry
docker tag myapp:latest localhost:5000/myapp:latest

# Push to private registry
docker push localhost:5000/myapp:latest

# Pull from private registry
docker pull localhost:5000/myapp:latest
```

---

## Security

### Best Practices
```bash
# 1. Don't run as root
USER node

# 2. Use specific tags
FROM node:16.14.0-alpine  # Not 'latest'

# 3. Scan images for vulnerabilities
docker scan myapp:latest

# 4. Limit resources
docker run --memory=512m --cpus=0.5 nginx

# 5. Read-only root filesystem
docker run --read-only --tmpfs /tmp nginx

# 6. Drop capabilities
docker run --cap-drop ALL --cap-add NET_BIND_SERVICE nginx

# 7. Use secrets for sensitive data
docker secret create db_password password.txt
docker service create --secret db_password myapp

# 8. Enable Content Trust
export DOCKER_CONTENT_TRUST=1
docker pull nginx  # Only pulls signed images
```

### Resource Limits
```bash
# Memory limit
docker run --memory=512m nginx

# CPU limit
docker run --cpus=0.5 nginx         # 50% of one CPU
docker run --cpus=2 nginx           # 2 CPUs

# CPU shares (relative weight)
docker run --cpu-shares=512 nginx

# Block I/O
docker run --device-read-bps /dev/sda:1mb nginx
docker run --device-write-bps /dev/sda:1mb nginx

# PID limit
docker run --pids-limit=100 nginx
```

---

## Cleanup

### Remove Resources
```bash
# Remove all stopped containers
docker container prune

# Remove all unused images
docker image prune

# Remove all unused volumes
docker volume prune

# Remove all unused networks
docker network prune

# Remove everything unused
docker system prune

# Remove everything (including volumes)
docker system prune -a --volumes

# Show disk usage
docker system df

# Detailed disk usage
docker system df -v
```

---

## Troubleshooting

### Common Issues
```bash
# Container exits immediately
docker logs container_name                  # Check logs
docker inspect container_name               # Check exit code
docker run -it --entrypoint /bin/sh image  # Override entrypoint

# Cannot connect to Docker daemon
sudo systemctl status docker
sudo systemctl start docker
sudo usermod -aG docker $USER

# Port already in use
docker ps -a | grep 8080                    # Find conflicting container
netstat -tulpn | grep 8080                  # Find process using port

# Out of disk space
docker system df                            # Check usage
docker system prune -a --volumes            # Clean up

# Container has no network
docker inspect container_name | grep NetworkMode
docker run --network host image             # Use host network for testing

# DNS issues
docker run --dns 8.8.8.8 image
# Or add to /etc/docker/daemon.json:
# {
#   "dns": ["8.8.8.8", "8.8.4.4"]
# }
```

### Debugging
```bash
# Debug build with --progress=plain
docker build --progress=plain -t myapp .

# Keep container running for debugging
docker run -d --entrypoint tail myapp -f /dev/null

# Check events
docker events

# Check system info
docker info

# Check version
docker version
```

---

## Advanced Topics

### Multi-platform Builds
```bash
# Enable buildx
docker buildx create --use

# Build for multiple platforms
docker buildx build --platform linux/amd64,linux/arm64 -t myapp:latest .

# Build and push
docker buildx build --platform linux/amd64,linux/arm64 -t myapp:latest --push .
```

### Healthchecks
```dockerfile
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost/ || exit 1
```

```bash
# Check health status
docker inspect --format='{{.State.Health.Status}}' container_name
```

---

## Quick Reference

| Task | Command |
|------|---------|
| Run container | `docker run -d nginx` |
| List running | `docker ps` |
| Stop container | `docker stop name` |
| Remove container | `docker rm name` |
| Pull image | `docker pull nginx` |
| Build image | `docker build -t tag .` |
| View logs | `docker logs -f name` |
| Exec command | `docker exec -it name bash` |
| Compose up | `docker-compose up -d` |
| Compose down | `docker-compose down` |
| Clean up | `docker system prune -a` |

---

## Resources

- Official Docs: https://docs.docker.com/
- Docker Hub: https://hub.docker.com/
- Dockerfile Reference: https://docs.docker.com/engine/reference/builder/
- Compose Reference: https://docs.docker.com/compose/compose-file/
- Best Practices: https://docs.docker.com/develop/dev-best-practices/
