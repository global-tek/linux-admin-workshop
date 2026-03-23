# Lab 02: iptables and Packet Filtering

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn to configure iptables firewall rules, understand packet filtering concepts, implement NAT (Network Address Translation), create port forwarding rules, and build comprehensive firewall policies for different network scenarios.

## Prerequisites
- Completion of Lab 01
- Understanding of TCP/IP protocols
- Root/sudo access
- iptables installed (usually included by default)

## Part 1: iptables Fundamentals

### 1.1 Understanding iptables Structure

```bash
# View current iptables rules
sudo iptables -L -v -n

# View with line numbers
sudo iptables -L -v -n --line-numbers

# View filter table (default)
sudo iptables -t filter -L -v -n

# View NAT table
sudo iptables -t nat -L -v -n

# View mangle table
sudo iptables -t mangle -L -v -n

# View raw table
sudo iptables -t raw -L -v -n

# Show all tables
for table in filter nat mangle raw; do
    echo "=== Table: $table ==="
    sudo iptables -t $table -L -v -n
    echo
done
```

**Question:** What are the default chains in the filter table?

### 1.2 Basic Rule Operations

```bash
# Append rule to INPUT chain (accept SSH)
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Insert rule at specific position
sudo iptables -I INPUT 1 -p tcp --dport 80 -j ACCEPT

# Delete rule by specification
sudo iptables -D INPUT -p tcp --dport 80 -j ACCEPT

# Delete rule by line number
sudo iptables -D INPUT 1

# Replace rule
sudo iptables -R INPUT 1 -p tcp --dport 443 -j ACCEPT

# Flush all rules in chain
sudo iptables -F INPUT

# Flush all rules in all chains
sudo iptables -F

# View rules in specific chain
sudo iptables -L INPUT -v -n
```

### 1.3 Default Policies

```bash
# View current policies
sudo iptables -L | grep policy

# Set default policies
sudo iptables -P INPUT ACCEPT
sudo iptables -P FORWARD ACCEPT
sudo iptables -P OUTPUT ACCEPT

# Restrictive policies (be careful with these!)
# Make sure you have a rule to allow existing connections first
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A INPUT -i lo -j ACCEPT

# Now set restrictive policy (WARNING: can lock you out if remote!)
# sudo iptables -P INPUT DROP
# sudo iptables -P FORWARD DROP
# sudo iptables -P OUTPUT ACCEPT

# Reset to permissive (safe)
sudo iptables -P INPUT ACCEPT
sudo iptables -P FORWARD ACCEPT
sudo iptables -P OUTPUT ACCEPT
```

## Part 2: Building Firewall Rules

### 2.1 Basic Firewall Setup

```bash
# Create basic firewall script
cat > basic-firewall.sh << 'EOF'
#!/bin/bash

# Basic firewall configuration
set -e

echo "=== Configuring Basic Firewall ==="

# Flush existing rules
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X

# Set default policies
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

# Allow loopback
iptables -A INPUT -i lo -j ACCEPT

# Allow established and related connections
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow SSH (IMPORTANT: adjust port if using non-standard)
iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Allow HTTP and HTTPS
iptables -A INPUT -p tcp --dport 80 -j ACCEPT
iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Allow ping (ICMP echo request)
iptables -A INPUT -p icmp --icmp-type echo-request -j ACCEPT

# Log dropped packets (optional)
iptables -A INPUT -m limit --limit 5/min -j LOG --log-prefix "iptables INPUT DROP: " --log-level 7

# Drop everything else (redundant with policy but explicit)
iptables -A INPUT -j DROP

echo "Firewall configured successfully"

# Show rules
iptables -L -v -n

EOF

chmod +x basic-firewall.sh

# IMPORTANT: Review before running
cat basic-firewall.sh
# sudo ./basic-firewall.sh  # Uncomment when ready
```

### 2.2 Connection State Matching

```bash
# Create stateful firewall script
cat > stateful-firewall.sh << 'EOF'
#!/bin/bash

echo "=== Stateful Firewall Configuration ==="

# Don't apply in production without testing!
DRY_RUN=${DRY_RUN:-1}

run_cmd() {
    if [ $DRY_RUN -eq 1 ]; then
        echo "[DRY RUN] $@"
    else
        sudo $@
    fi
}

# Flush rules
run_cmd iptables -F

# Default policies
run_cmd iptables -P INPUT DROP
run_cmd iptables -P FORWARD DROP
run_cmd iptables -P OUTPUT ACCEPT

# Loopback
run_cmd iptables -A INPUT -i lo -j ACCEPT

# Stateful rules
run_cmd iptables -A INPUT -m state --state INVALID -j DROP
run_cmd iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow new connections to specific ports
run_cmd iptables -A INPUT -p tcp --dport 22 -m state --state NEW -j ACCEPT
run_cmd iptables -A INPUT -p tcp --dport 80 -m state --state NEW -j ACCEPT
run_cmd iptables -A INPUT -p tcp --dport 443 -m state --state NEW -j ACCEPT

# ICMP
run_cmd iptables -A INPUT -p icmp -j ACCEPT

echo ""
echo "To apply: DRY_RUN=0 sudo -E ./stateful-firewall.sh"
echo "To reset: sudo iptables -F && sudo iptables -P INPUT ACCEPT"

EOF

chmod +x stateful-firewall.sh
./stateful-firewall.sh
```

### 2.3 Advanced Matching

```bash
# Create advanced rules script
cat > advanced-rules.sh << 'EOF'
#!/bin/bash

echo "=== Advanced iptables Rules ==="

# Source IP matching
echo "1. Match by source IP"
echo "sudo iptables -A INPUT -s 192.168.1.100 -j ACCEPT"

# Destination IP matching
echo "sudo iptables -A INPUT -d 192.168.1.1 -j ACCEPT"

# Network range matching
echo "sudo iptables -A INPUT -s 192.168.1.0/24 -j ACCEPT"

# Multiple ports
echo -e "\n2. Match multiple ports"
echo "sudo iptables -A INPUT -p tcp -m multiport --dports 80,443,8080 -j ACCEPT"

# Port range
echo "sudo iptables -A INPUT -p tcp --dport 1024:65535 -j ACCEPT"

# Rate limiting
echo -e "\n3. Rate limiting"
echo "sudo iptables -A INPUT -p tcp --dport 22 -m limit --limit 3/min -j ACCEPT"
echo "sudo iptables -A INPUT -p tcp --dport 22 -j DROP"

# Connection limit
echo -e "\n4. Connection limit"
echo "sudo iptables -A INPUT -p tcp --dport 80 -m connlimit --connlimit-above 10 -j REJECT"

# Time-based rules
echo -e "\n5. Time-based rules"
echo "sudo iptables -A INPUT -p tcp --dport 80 -m time --timestart 09:00 --timestop 17:00 -j ACCEPT"

# MAC address filtering
echo -e "\n6. MAC address filtering"
echo "sudo iptables -A INPUT -m mac --mac-source 00:11:22:33:44:55 -j ACCEPT"

# String matching
echo -e "\n7. String matching (block specific content)"
echo "sudo iptables -A FORWARD -p tcp --dport 80 -m string --string 'blocked_word' --algo bm -j DROP"

# Recent module (prevent brute force)
echo -e "\n8. Brute force protection"
echo "sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --set"
echo "sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --update --seconds 60 --hitcount 4 -j DROP"

# Owner matching (OUTPUT chain)
echo -e "\n9. Match by process owner"
echo "sudo iptables -A OUTPUT -m owner --uid-owner 1000 -j ACCEPT"

# Comment
echo -e "\n10. Add comments to rules"
echo "sudo iptables -A INPUT -p tcp --dport 22 -m comment --comment 'Allow SSH' -j ACCEPT"

EOF

chmod +x advanced-rules.sh
./advanced-rules.sh
```

## Part 3: NAT (Network Address Translation)

### 3.1 Source NAT (SNAT) / Masquerading

```bash
# Enable IP forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# Verify
sysctl net.ipv4.ip_forward

# Make permanent
echo "net.ipv4.ip_forward = 1" | sudo tee -a /etc/sysctl.conf

# SNAT example (when you have static public IP)
# sudo iptables -t nat -A POSTROUTING -o eth0 -s 192.168.1.0/24 -j SNAT --to-source 203.0.113.1

# Masquerading (for dynamic IP, e.g., DHCP)
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

# View NAT table
sudo iptables -t nat -L -v -n

# Test NAT (create a private network scenario)
cat > setup-nat.sh << 'EOF'
#!/bin/bash

# Setup NAT scenario with network namespaces
set -e

echo "=== Setting up NAT Test Environment ==="

# Create namespace for "internal" network
sudo ip netns add internal

# Create veth pair
sudo ip link add veth0 type veth peer name veth1

# Move veth1 to internal namespace
sudo ip link set veth1 netns internal

# Configure host side (veth0) - acts as gateway
sudo ip addr add 10.0.0.1/24 dev veth0
sudo ip link set veth0 up

# Configure internal side (veth1)
sudo ip netns exec internal ip addr add 10.0.0.2/24 dev veth1
sudo ip netns exec internal ip link set veth1 up
sudo ip netns exec internal ip link set lo up

# Set default route in internal namespace
sudo ip netns exec internal ip route add default via 10.0.0.1

# Enable IP forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# Setup NAT (masquerading)
sudo iptables -t nat -A POSTROUTING -s 10.0.0.0/24 -o eth0 -j MASQUERADE
sudo iptables -A FORWARD -i veth0 -j ACCEPT
sudo iptables -A FORWARD -o veth0 -m state --state RELATED,ESTABLISHED -j ACCEPT

echo ""
echo "NAT setup complete!"
echo "Test with: sudo ip netns exec internal ping -c 3 8.8.8.8"
echo "Cleanup with: sudo ip netns delete internal && sudo iptables -t nat -F && sudo iptables -F FORWARD"

EOF

chmod +x setup-nat.sh
# ./setup-nat.sh  # Run when ready to test
```

### 3.2 Destination NAT (DNAT) / Port Forwarding

```bash
# Port forwarding example
cat > port-forward.sh << 'EOF'
#!/bin/bash

echo "=== Port Forwarding Examples ==="

# Forward external port 8080 to internal server port 80
echo "1. Basic port forward:"
echo "sudo iptables -t nat -A PREROUTING -p tcp --dport 8080 -j DNAT --to-destination 192.168.1.100:80"

# Forward with specific interface
echo -e "\n2. Forward on specific interface:"
echo "sudo iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 8080 -j DNAT --to-destination 192.168.1.100:80"

# Allow forwarded traffic
echo -e "\n3. Allow in FORWARD chain:"
echo "sudo iptables -A FORWARD -p tcp -d 192.168.1.100 --dport 80 -j ACCEPT"

# Redirect local port
echo -e "\n4. Local port redirect:"
echo "sudo iptables -t nat -A OUTPUT -p tcp --dport 80 -j REDIRECT --to-ports 8080"

# Complete example script
cat > /tmp/dnat-example.sh << 'DNAT'
#!/bin/bash
# Complete DNAT example

# Flush NAT rules
iptables -t nat -F

# Enable forwarding
sysctl -w net.ipv4.ip_forward=1

# External IP: 203.0.113.1 (example)
# Internal server: 192.168.1.100:80

# DNAT rule
iptables -t nat -A PREROUTING -d 203.0.113.1 -p tcp --dport 80 -j DNAT --to-destination 192.168.1.100:80

# SNAT return traffic
iptables -t nat -A POSTROUTING -d 192.168.1.100 -p tcp --dport 80 -j SNAT --to-source 192.168.1.1

# Allow forwarding
iptables -A FORWARD -p tcp -d 192.168.1.100 --dport 80 -m state --state NEW,ESTABLISHED,RELATED -j ACCEPT

echo "DNAT configured"
DNAT

chmod +x /tmp/dnat-example.sh

EOF

chmod +x port-forward.sh
./port-forward.sh
```

### 3.3 NAT Troubleshooting

```bash
# Create NAT debugging script
cat > debug-nat.sh << 'EOF'
#!/bin/bash

echo "=== NAT Troubleshooting ==="

echo -e "\n1. Check IP forwarding:"
sysctl net.ipv4.ip_forward

echo -e "\n2. NAT table rules:"
sudo iptables -t nat -L -v -n

echo -e "\n3. Connection tracking:"
sudo cat /proc/net/nf_conntrack | head -20

echo -e "\n4. NAT statistics:"
sudo iptables -t nat -L -v -n | grep -E "Chain|pkts"

echo -e "\n5. Active connections being NATed:"
sudo conntrack -L 2>/dev/null | head -10 || echo "conntrack-tools not installed"

echo -e "\n6. Verify source NAT:"
echo "Look for MASQUERADE or SNAT in POSTROUTING chain"
sudo iptables -t nat -L POSTROUTING -n -v

echo -e "\n7. Verify destination NAT:"
echo "Look for DNAT in PREROUTING chain"
sudo iptables -t nat -L PREROUTING -n -v

EOF

chmod +x debug-nat.sh
./debug-nat.sh
```

## Part 4: Logging and Monitoring

### 4.1 Logging Rules

```bash
# Create logging configuration
cat > firewall-logging.sh << 'EOF'
#!/bin/bash

echo "=== Firewall Logging Configuration ==="

# Create logging chain
sudo iptables -N LOGGING

# Log dropped packets
sudo iptables -A INPUT -j LOGGING
sudo iptables -A LOGGING -m limit --limit 2/min -j LOG --log-prefix "IPTables-Dropped: " --log-level 4
sudo iptables -A LOGGING -j DROP

# Alternative: Log before DROP/REJECT
echo -e "\nAlternative logging approach:"
echo "sudo iptables -I INPUT 1 -j LOG --log-prefix 'INPUT: ' --log-level 4"

# View logged packets
echo -e "\nView logs:"
echo "sudo tail -f /var/log/kern.log | grep IPTables"
echo "sudo dmesg | grep IPTables | tail -20"
echo "sudo journalctl -k -f | grep IPTables"

# Limit logging to prevent log spam
echo -e "\nRate-limited logging (recommended):"
echo "sudo iptables -A INPUT -m limit --limit 5/min -j LOG --log-prefix 'INPUT: '"

EOF

chmod +x firewall-logging.sh
./firewall-logging.sh
```

### 4.2 Monitoring Script

```bash
# Create monitoring script
cat > monitor-firewall.sh << 'EOF'
#!/bin/bash

# Firewall monitoring script

while true; do
    clear
    echo "=== Firewall Rules and Counters ==="
    echo "Updated: $(date)"
    echo
    
    echo "=== FILTER TABLE ==="
    sudo iptables -L -v -n
    
    echo -e "\n=== NAT TABLE ==="
    sudo iptables -t nat -L -v -n
    
    echo -e "\n=== Connection Tracking ==="
    echo "Total tracked connections: $(sudo cat /proc/net/nf_conntrack | wc -l)"
    
    echo -e "\n=== Recent Drops (last 10) ==="
    sudo dmesg | grep -i "iptables\|drop" | tail -10
    
    echo -e "\nPress Ctrl+C to exit"
    sleep 5
done

EOF

chmod +x monitor-firewall.sh
# ./monitor-firewall.sh  # Run when ready to monitor
```

## Part 5: Saving and Restoring Rules

### 5.1 Persistent Rules

```bash
# Install iptables-persistent
sudo apt install -y iptables-persistent

# Save current rules
sudo iptables-save > /tmp/iptables-backup.rules
cat /tmp/iptables-backup.rules

# For persistent storage
sudo iptables-save > /etc/iptables/rules.v4
sudo ip6tables-save > /etc/iptables/rules.v6

# Restore rules
sudo iptables-restore < /tmp/iptables-backup.rules

# Alternative: Using netfilter-persistent
sudo netfilter-persistent save
sudo netfilter-persistent reload

# Create backup script
cat > backup-firewall.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="/var/backups/firewall"
DATE=$(date +%Y%m%d-%H%M%S)

sudo mkdir -p $BACKUP_DIR

sudo iptables-save > $BACKUP_DIR/iptables-$DATE.rules
sudo ip6tables-save > $BACKUP_DIR/ip6tables-$DATE.rules

echo "Firewall rules backed up to:"
echo "  $BACKUP_DIR/iptables-$DATE.rules"
echo "  $BACKUP_DIR/ip6tables-$DATE.rules"

# Keep only last 10 backups
cd $BACKUP_DIR
ls -t iptables-*.rules | tail -n +11 | xargs -r rm
ls -t ip6tables-*.rules | tail -n +11 | xargs -r rm

EOF

chmod +x backup-firewall.sh
# sudo ./backup-firewall.sh
```

### 5.2 Firewall Reset Script

```bash
# Create reset script
cat > reset-firewall.sh << 'EOF'
#!/bin/bash

echo "=== Resetting Firewall to Default ==="

# Flush all rules
sudo iptables -F
sudo iptables -X
sudo iptables -t nat -F
sudo iptables -t nat -X
sudo iptables -t mangle -F
sudo iptables -t mangle -X
sudo iptables -t raw -F
sudo iptables -t raw -X

# Set default policies to ACCEPT
sudo iptables -P INPUT ACCEPT
sudo iptables -P FORWARD ACCEPT
sudo iptables -P OUTPUT ACCEPT

# Disable IP forwarding (if desired)
# sudo sysctl -w net.ipv4.ip_forward=0

echo "Firewall reset complete"

# Show empty rules
sudo iptables -L -v -n

EOF

chmod +x reset-firewall.sh
```

## Challenge Exercises

### Challenge 1: Web Server Firewall

Configure a firewall for a web server:

**Task:**
1. Allow HTTP (80) and HTTPS (443)
2. Allow SSH only from specific IP range
3. Enable rate limiting for HTTP
4. Block all other incoming traffic
5. Log dropped packets

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# Flush rules
iptables -F

# Default policies
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

# Loopback
iptables -A INPUT -i lo -j ACCEPT

# Established connections
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# SSH from specific network
iptables -A INPUT -p tcp -s 192.168.1.0/24 --dport 22 -j ACCEPT

# HTTP/HTTPS with rate limiting
iptables -A INPUT -p tcp --dport 80 -m limit --limit 25/minute --limit-burst 100 -j ACCEPT
iptables -A INPUT -p tcp --dport 443 -m limit --limit 25/minute --limit-burst 100 -j ACCEPT

# Log drops
iptables -A INPUT -m limit --limit 5/min -j LOG --log-prefix "DROPPED: "

# Drop all else
iptables -A INPUT -j DROP
```
</details>

### Challenge 2: Network Gateway

Configure a Linux box as a NAT gateway:

**Task:**
1. Enable IP forwarding
2. Configure SNAT/masquerading
3. Set up port forwarding (80 → internal server)
4. Block outgoing traffic to specific sites
5. Monitor NAT connections

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# Enable forwarding
sysctl -w net.ipv4.ip_forward=1

# NAT for internal network
iptables -t nat -A POSTROUTING -s 192.168.1.0/24 -o eth0 -j MASQUERADE

# Port forward
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 80 -j DNAT --to 192.168.1.10:80
iptables -A FORWARD -p tcp -d 192.168.1.10 --dport 80 -j ACCEPT

# Block specific site
iptables -A FORWARD -d badsite.com -j REJECT

# Allow forwarding for established connections
iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT
```
</details>

### Challenge 3: DDoS Protection

Implement basic DDoS protection rules:

**Task:**
1. Rate limit SYN packets
2. Limit concurrent connections per IP
3. Block invalid packets
4. Prevent ping floods
5. Log and alert on suspicious activity

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# SYN flood protection
iptables -A INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j ACCEPT
iptables -A INPUT -p tcp --syn -j DROP

# Connection limit per IP
iptables -A INPUT -p tcp --dport 80 -m connlimit --connlimit-above 20 -j REJECT

# Drop invalid packets
iptables -A INPUT -m state --state INVALID -j DROP

# Ping flood protection
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT
iptables -A INPUT -p icmp --icmp-type echo-request -j DROP

# Brute force SSH protection
iptables -A INPUT -p tcp --dport 22 -m recent --name ssh --set
iptables -A INPUT -p tcp --dport 22 -m recent --name ssh --update --seconds 60 --hitcount 4 -j LOG --log-prefix "SSH-BRUTE: "
iptables -A INPUT -p tcp --dport 22 -m recent --name ssh --update --seconds 60 --hitcount 4 -j DROP
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] View and understand iptables rules
- [ ] Add and remove firewall rules
- [ ] Set default policies
- [ ] Use connection state matching
- [ ] Configure NAT and masquerading
- [ ] Set up port forwarding
- [ ] Implement logging
- [ ] Save and restore firewall rules
- [ ] Troubleshoot NAT issues
- [ ] Build comprehensive firewall policies

## Quick Reference

```bash
# Basic Commands
iptables -L -v -n                    # List rules
iptables -A CHAIN -j TARGET          # Append rule
iptables -I CHAIN NUM -j TARGET      # Insert rule
iptables -D CHAIN NUM                # Delete rule
iptables -F                          # Flush rules
iptables -P CHAIN TARGET             # Set policy

# Tables
-t filter    # Default (INPUT, OUTPUT, FORWARD)
-t nat       # NAT (PREROUTING, POSTROUTING, OUTPUT)
-t mangle    # Packet alteration
-t raw       # Connection tracking exemptions

# Matching
-p tcp|udp|icmp              # Protocol
-s IP                        # Source IP
-d IP                        # Destination IP
--sport PORT                 # Source port
--dport PORT                 # Destination port
-m state --state STATE       # Connection state
-m limit --limit RATE        # Rate limit

# Targets
ACCEPT       # Allow packet
DROP         # Silently drop
REJECT       # Drop and send error
LOG          # Log packet
SNAT         # Source NAT
DNAT         # Destination NAT
MASQUERADE   # Dynamic SNAT

# Save/Restore
iptables-save > file
iptables-restore < file
```

## Cleanup

```bash
./reset-firewall.sh
rm -f basic-firewall.sh stateful-firewall.sh advanced-rules.sh
rm -f setup-nat.sh port-forward.sh debug-nat.sh
rm -f firewall-logging.sh monitor-firewall.sh
rm -f backup-firewall.sh reset-firewall.sh
```

## Additional Resources

- `man iptables` - iptables documentation
- `man iptables-extensions` - Match extensions
- Netfilter project: https://www.netfilter.org/
- iptables tutorial: https://www.frozentux.net/iptables-tutorial/
- Linux firewall best practices

---

**Next Lab:** [Lab 03: nftables](lab03-nftables.md)
