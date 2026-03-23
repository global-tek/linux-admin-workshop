# Lab 02: Network Security

## Objectives
- Configure firewall rules with iptables and nftables
- Implement network isolation
- Secure network services
- Monitor network traffic

## Prerequisites
- Root/sudo access
- Understanding of networking basics
- Completed Lab 01

## Estimated Time
75 minutes

## Part 1: Firewall Configuration

### 1.1 iptables Basics

```bash
# Create lab directory
mkdir -p ~/netsec-lab
cd ~/netsec-lab

# Check current iptables rules
cat > check-firewall.sh << 'EOF'
#!/bin/bash

echo "=== Current Firewall Status ==="

echo "1. iptables rules:"
sudo iptables -L -n -v

echo -e "\n2. NAT rules:"
sudo iptables -t nat -L -n -v

echo -e "\n3. IPv6 rules:"
sudo ip6tables -L -n -v

echo -e "\n4. Active connections:"
sudo ss -tunap | head -20

EOF

chmod +x check-firewall.sh
./check-firewall.sh
```

### 1.2 Basic Firewall Rules

```bash
cat > basic-firewall.sh << 'EOF'
#!/bin/bash
# Basic iptables firewall

echo "=== Setting up Basic Firewall ==="

# Flush existing rules
sudo iptables -F
sudo iptables -X
sudo iptables -t nat -F
sudo iptables -t nat -X

# Set default policies
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# Allow loopback
sudo iptables -A INPUT -i lo -j ACCEPT

# Allow established connections
sudo iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Allow SSH (change port if needed)
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Allow HTTP/HTTPS
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Allow ping
sudo iptables -A INPUT -p icmp --icmp-type echo-request -j ACCEPT

# Log dropped packets
sudo iptables -A INPUT -m limit --limit 5/min -j LOG --log-prefix "iptables-INPUT-dropped: " --log-level 7

# Save rules
if command -v netfilter-persistent &> /dev/null; then
    sudo netfilter-persistent save
elif [ -d /etc/iptables ]; then
    sudo iptables-save | sudo tee /etc/iptables/rules.v4
fi

echo "Firewall configured"
sudo iptables -L -n -v

EOF

chmod +x basic-firewall.sh
```

## Part 2: Advanced Firewall Rules

### 2.1 Rate Limiting and Protection

```bash
cat > advanced-firewall.sh << 'EOF'
#!/bin/bash
# Advanced protection rules

echo "=== Advanced Firewall Protection ==="

# Protection against SYN flood
sudo iptables -A INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j ACCEPT
sudo iptables -A INPUT -p tcp --syn -j DROP

# Protection against port scanning
sudo iptables -N port-scanning
sudo iptables -A port-scanning -p tcp --tcp-flags SYN,ACK,FIN,RST RST -m limit --limit 1/s --limit-burst 2 -j RETURN
sudo iptables -A port-scanning -j DROP

# Block invalid packets
sudo iptables -A INPUT -m conntrack --ctstate INVALID -j DROP

# Block fragmented packets
sudo iptables -A INPUT -f -j DROP

# Limit connections per IP
sudo iptables -A INPUT -p tcp --dport 80 -m connlimit --connlimit-above 20 -j REJECT

# Geographic blocking (requires xtables-addons)
# sudo iptables -A INPUT -m geoip --src-cc CN,RU -j DROP

echo "Advanced rules applied"

EOF

chmod +x advanced-firewall.sh
```

### 2.2 Application-Specific Rules

```bash
cat > app-specific-firewall.sh << 'EOF'
#!/bin/bash

echo "=== Application-Specific Firewall Rules ==="

# Web server protection
cat > web-server-fw.sh << 'WEB'
#!/bin/bash
# Allow HTTP/HTTPS with rate limiting
sudo iptables -A INPUT -p tcp --dport 80 -m limit --limit 25/minute --limit-burst 100 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -m limit --limit 25/minute --limit-burst 100 -j ACCEPT

# Block common attack patterns
sudo iptables -A INPUT -p tcp --dport 80 -m string --string "GET /../" --algo bm -j DROP
sudo iptables -A INPUT -p tcp --dport 80 -m string --string "../" --algo bm -j DROP
WEB

# Database protection
cat > db-firewall.sh << 'DB'
#!/bin/bash
# Allow database only from app server
APP_SERVER="192.168.1.100"

sudo iptables -A INPUT -p tcp -s $APP_SERVER --dport 3306 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 3306 -j DROP

sudo iptables -A INPUT -p tcp -s $APP_SERVER --dport 5432 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 5432 -j DROP
DB

# SSH hardening
cat > ssh-firewall.sh << 'SSH'
#!/bin/bash
# Limit SSH connections
sudo iptables -A INPUT -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --set --name SSH
sudo iptables -A INPUT -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --update --seconds 60 --hitcount 4 --name SSH -j DROP

# Allow SSH only from specific network
ADMIN_NET="192.168.1.0/24"
sudo iptables -A INPUT -p tcp -s $ADMIN_NET --dport 22 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 22 -j DROP
SSH

chmod +x web-server-fw.sh db-firewall.sh ssh-firewall.sh
echo "Application firewall scripts created"

EOF

chmod +x app-specific-firewall.sh
./app-specific-firewall.sh
```

## Part 3: nftables

### 3.1 nftables Configuration

```bash
cat > nftables-setup.sh << 'EOF'
#!/bin/bash

echo "=== nftables Configuration ==="

# Install nftables
if ! command -v nft &> /dev/null; then
    echo "Install: sudo apt-get install nftables"
    exit 1
fi

# Create basic nftables configuration
cat > basic-nftables.conf << 'NFT'
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
    chain input {
        type filter hook input priority 0; policy drop;
        
        # Allow established/related connections
        ct state established,related accept
        
        # Allow loopback
        iif lo accept
        
        # Allow ICMP
        ip protocol icmp accept
        ip6 nexthdr ipv6-icmp accept
        
        # Allow SSH
        tcp dport 22 accept
        
        # Allow HTTP/HTTPS
        tcp dport { 80, 443 } accept
        
        # Log and drop
        log prefix "nftables-drop: " drop
    }
    
    chain forward {
        type filter hook forward priority 0; policy drop;
    }
    
    chain output {
        type filter hook output priority 0; policy accept;
    }
}

# Rate limiting
table inet ratelimit {
    chain input {
        type filter hook input priority -10;
        
        # SSH rate limit
        tcp dport 22 ct state new limit rate 3/minute accept
        
        # HTTP rate limit
        tcp dport 80 limit rate 100/second accept
    }
}
NFT

echo "nftables configuration created: basic-nftables.conf"
echo "Load with: sudo nft -f basic-nftables.conf"

EOF

chmod +x nftables-setup.sh
./nftables-setup.sh
```

## Part 4: Network Monitoring

### 4.1 Traffic Monitoring

```bash
cat > monitor-network.sh << 'EOF'
#!/bin/bash

echo "=== Network Traffic Monitoring ==="

echo "1. Real-time connection monitoring:"
echo "  watch -n 1 'ss -tunap | head -20'"

echo -e "\n2. Monitor specific port:"
echo "  sudo tcpdump -i any port 80"

echo -e "\n3. Monitor traffic by host:"
echo "  sudo iftop -i eth0"

echo -e "\n4. Network statistics:"
netstat -s | head -30

echo -e "\n5. Active connections:"
ss -s

# Create monitoring script
cat > network-monitor.sh << 'MONITOR'
#!/bin/bash

while true; do
    clear
    echo "=== Network Monitoring Dashboard ==="
    echo "Time: $(date)"
    echo
    
    echo "Active Connections:"
    ss -tunap | wc -l
    
    echo -e "\nTop Connections by IP:"
    ss -tunap | awk '{print $6}' | cut -d: -f1 | sort | uniq -c | sort -rn | head -5
    
    echo -e "\nRecent Dropped Packets:"
    sudo dmesg | grep -i "iptables" | tail -5
    
    sleep 5
done
MONITOR

chmod +x network-monitor.sh
echo "Created network-monitor.sh"

EOF

chmod +x monitor-network.sh
./monitor-network.sh
```

### 4.2 Intrusion Detection

```bash
cat > basic-ids.sh << 'EOF'
#!/bin/bash

echo "=== Basic Intrusion Detection ==="

# Monitor for port scans
cat > detect-portscan.sh << 'SCAN'
#!/bin/bash

LOG="/var/log/syslog"
ALERT_LOG="/var/log/portscan-alerts.log"

tail -Fn0 "$LOG" | while read line; do
    if echo "$line" | grep -q "iptables.*SRC="; then
        SRC=$(echo "$line" | grep -oP 'SRC=\K[^ ]+')
        COUNT=$(grep "$SRC" "$LOG" | wc -l)
        
        if [ "$COUNT" -gt 20 ]; then
            echo "$(date): Possible port scan from $SRC" | tee -a "$ALERT_LOG"
            logger -t portscan "Port scan detected from $SRC"
            
            # Auto-block
            # sudo iptables -A INPUT -s $SRC -j DROP
        fi
    fi
done
SCAN

# Monitor for failed login attempts
cat > detect-bruteforce.sh << 'BRUTE'
#!/bin/bash

LOG="/var/log/auth.log"

tail -Fn0 "$LOG" | while read line; do
    if echo "$line" | grep -q "Failed password"; then
        IP=$(echo "$line" | grep -oP 'from \K[0-9.]+')
        COUNT=$(grep "Failed password.*from $IP" "$LOG" | wc -l)
        
        if [ "$COUNT" -gt 5 ]; then
            echo "$(date): Brute force attempt from $IP"
            logger -t bruteforce "Attack detected from $IP"
            
            # Auto-block
            sudo iptables -A INPUT -s $IP -j DROP
        fi
    fi
done
BRUTE

chmod +x detect-portscan.sh detect-bruteforce.sh
echo "IDS scripts created"

EOF

chmod +x basic-ids.sh
./basic-ids.sh
```

## Challenge Exercises

### Challenge 1: DMZ Setup

Create DMZ network:

**Task:**
1. Setup network zones
2. Configure forwarding rules
3. Isolate web servers
4. Test connectivity

<details>
<summary>Solution</summary>

```bash
# Enable forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# DMZ rules
sudo iptables -N DMZ
sudo iptables -A FORWARD -i eth0 -o eth1 -j DMZ
sudo iptables -A DMZ -p tcp --dport 80 -j ACCEPT
sudo iptables -A DMZ -p tcp --dport 443 -j ACCEPT
sudo iptables -A DMZ -j DROP
```
</details>

### Challenge 2: DDoS Protection

Implement DDoS mitigation:

**Task:**
1. Rate limit SYN packets
2. Limit connections per IP
3. Drop invalid packets
4. Monitor attack patterns

<details>
<summary>Solution</summary>

```bash
# SYN flood protection
sudo iptables -A INPUT -p tcp --syn -m limit --limit 1/s -j ACCEPT

# Connection limiting
sudo iptables -A INPUT -p tcp --dport 80 \
  -m connlimit --connlimit-above 10 --connlimit-mask 32 -j REJECT

# ICMP flood
sudo iptables -A INPUT -p icmp -m limit --limit 1/s -j ACCEPT
```
</details>

### Challenge 3: Automated Blocking

Create automated threat response:

**Task:**
1. Monitor for attacks
2. Auto-block malicious IPs
3. Maintain block list
4. Periodic cleanup

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
BLOCKLIST="/etc/firewall/blocklist.txt"

# Monitor and block
tail -Fn0 /var/log/auth.log | while read line; do
    if echo "$line" | grep -q "Failed password"; then
        IP=$(echo "$line" | awk '{print $NF}')
        echo "$IP" >> "$BLOCKLIST"
        sudo iptables -A INPUT -s "$IP" -j DROP
    fi
done
```
</details>

## Verification Checklist

- [ ] Configure basic firewall
- [ ] Implement rate limiting
- [ ] Setup application-specific rules
- [ ] Configure nftables
- [ ] Monitor network traffic
- [ ] Detect intrusion attempts

## Quick Reference

```bash
# iptables
sudo iptables -L -n -v
sudo iptables -A INPUT -p tcp --dport PORT -j ACCEPT
sudo iptables -D INPUT rule_number
sudo iptables- save > /etc/iptables/rules.v4

# nftables
sudo nft list ruleset
sudo nft add rule inet filter input tcp dport 80 accept
sudo nft -f config sự file

# Monitoring
ss -tunap
netstat -tunap
tcpdump -i any port 80
iftop
```

## Cleanup

```bash
cd ~/netsec-lab
rm -f *.sh *.conf

# Optional: Reset firewall (CAUTION!)
# sudo iptables -F
# sudo iptables -P INPUT ACCEPT
```

## Additional Resources

- iptables Tutorial: https://www.netfilter.org/
- nftables Wiki: https://wiki.nftables.org/
- Linux Firewall: `man iptables`
- Network Security Guide

---

**Next Lab:** [Lab 03: Application Security](lab03-application-security.md)
