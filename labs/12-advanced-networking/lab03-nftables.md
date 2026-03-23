# Lab 03: nftables - Next Generation Firewall

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn to use nftables as a modern replacement for iptables, understand nftables syntax and structure, configure firewall rules using nftables, and migrate from iptables to nftables.

## Prerequisites
- Completion of Labs 01-02
- Understanding of packet filtering concepts
- Root/sudo access
- nftables installed: `sudo apt install nftables`

## Part 1: nftables Fundamentals

### 1.1 Introduction to nftables

```bash
# Install nftables
sudo apt install -y nftables

# Start nftables service
sudo systemctl enable nftables
sudo systemctl start nftables
sudo systemctl status nftables

# View current ruleset
sudo nft list ruleset

# View specific table
sudo nft list table inet filter 2>/dev/null || echo "No filter table yet"

# Check nftables version
nft --version
```

**Question:** How does nftables differ from iptables in terms of architecture?

### 1.2 Basic nftables Structure

```bash
# Create first nftables configuration
cat > first-ruleset.nft << 'EOF'
#!/usr/sbin/nft -f

# Flush existing rules
flush ruleset

# Create inet family table (handles both IPv4 and IPv6)
table inet filter {
    # Input chain
    chain input {
        type filter hook input priority 0; policy accept;
        
        # Accept loopback traffic
        iif lo accept
        
        # Accept established/related connections
        ct state established,related accept
        
        # Accept SSH
        tcp dport 22 accept
        
        # Drop everything else
        drop
    }
    
    # Forward chain
    chain forward {
        type filter hook forward priority 0; policy drop;
    }
    
    # Output chain
    chain output {
        type filter hook output priority 0; policy accept;
    }
}
EOF

chmod +x first-ruleset.nft

# Load ruleset
sudo nft -f first-ruleset.nft

# Verify
sudo nft list ruleset
```

### 1.3 nftables Command Syntax

```bash
# Create syntax examples script
cat > nft-syntax.sh << 'EOF'
#!/bin/bash

echo "=== nftables Syntax Examples ==="

echo -e "\n1. Tables:"
echo "nft add table inet mytable             # Create table"
echo "nft list table inet mytable            # List table"
echo "nft delete table inet mytable          # Delete table"
echo "nft flush table inet mytable           # Flush table rules"

echo -e "\n2. Chains:"
echo "nft add chain inet mytable input { type filter hook input priority 0 \\; }"
echo "nft add chain inet mytable mychain     # Create regular chain"
echo "nft delete chain inet mytable mychain  # Delete chain"

echo -e "\n3. Rules:"
echo "nft add rule inet mytable input tcp dport 22 accept"
echo "nft insert rule inet mytable input tcp dport 80 accept"
echo "nft list chain inet mytable input"

echo -e "\n4. Sets:"
echo "nft add set inet mytable myset { type ipv4_addr \\; }"
echo "nft add element inet mytable myset { 192.168.1.1, 192.168.1.2 }"

echo -e "\n5. Maps:"
echo "nft add map inet mytable mymap { type ipv4_addr : verdict \\; }"

echo -e "\n6. Families:"
echo "inet   - IPv4 and IPv6"
echo "ip     - IPv4 only"
echo "ip6    - IPv6 only"
echo "arp    - ARP"
echo "bridge - Bridge"
echo "netdev - Ingress (very early)"

EOF

chmod +x nft-syntax.sh
./nft-syntax.sh
```

## Part 2: Building Firewall Rules with nftables

### 2.1 Basic Firewall Configuration

```bash
# Create comprehensive firewall
cat > basic-firewall.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
    # Define allowed ports as a set
    set tcp_ports {
        type inet_service
        elements = { 22, 80, 443 }
    }
    
    chain input {
        type filter hook input priority filter; policy drop;
        
        # Allow loopback
        iif lo accept comment "Accept loopback"
        
        # Allow established and related connections
        ct state established,related accept comment "Accept established"
        
        # Drop invalid connections
        ct state invalid drop comment "Drop invalid"
        
        # Allow ICMPv4
        ip protocol icmp accept comment "Accept ICMPv4"
        
        # Allow ICMPv6
        meta l4proto ipv6-icmp accept comment "Accept ICMPv6"
        
        # Allow specific TCP ports
        tcp dport @tcp_ports accept comment "Accept services"
        
        # Rate limit and log drops
        limit rate 5/minute log prefix "nftables drop: "
        
        # Count dropped packets
        counter drop
    }
    
    chain forward {
        type filter hook forward priority filter; policy drop;
        counter
    }
    
    chain output {
        type filter hook output priority filter; policy accept;
        counter
    }
}
EOF

chmod +x basic-firewall.nft

# Test configuration
sudo nft -c -f basic-firewall.nft

# Apply
# sudo nft -f basic-firewall.nft
```

### 2.2 Using Sets and Maps

```bash
# Create configuration with sets and maps
cat > sets-and-maps.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
    # IP address set
    set allowed_ips {
        type ipv4_addr
        elements = { 192.168.1.100, 192.168.1.101 }
    }
    
    # Port set
    set web_ports {
        type inet_service
        elements = { 80, 443, 8080, 8443 }
    }
    
    # Network range set
    set private_nets {
        type ipv4_addr
        flags interval
        elements = { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 }
    }
    
    # Map for port forwarding
    map port_forward {
        type inet_service : ipv4_addr
        elements = { 8080 : 192.168.1.10, 8443 : 192.168.1.11 }
    }
    
    chain input {
        type filter hook input priority filter; policy drop;
        
        # Accept from allowed IPs
        ip saddr @allowed_ips accept comment "Allowed IPs"
        
        # Accept web traffic from anywhere
        tcp dport @web_ports accept comment "Web services"
        
        # Accept from private networks
        ip saddr @private_nets accept comment "Private networks"
        
        ct state established,related accept
    }
    
    chain forward {
        type filter hook forward priority filter; policy drop;
    }
    
    chain output {
        type filter hook output priority filter; policy accept;
    }
}
EOF

chmod +x sets-and-maps.nft

# Show sets and maps syntax
echo "=== Working with Sets ==="
echo "Add element:    nft add element inet filter allowed_ips { 192.168.1.102 }"
echo "Delete element: nft delete element inet filter allowed_ips { 192.168.1.100 }"
echo "List set:       nft list set inet filter allowed_ips"
```

### 2.3 Connection Tracking and Stateful Rules

```bash
# Create stateful firewall
cat > stateful.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
    # Connection tracking helper for FTP
    ct helper ftp {
        type "ftp" protocol tcp
    }
    
    chain input {
        type filter hook input priority filter; policy drop;
        
        # Loopback
        iif lo accept
        
        # Connection tracking
        ct state invalid drop comment "Drop invalid"
        ct state established,related accept comment "Accept established"
        
        # New connections
        ct state new tcp dport 22 accept comment "SSH"
        ct state new tcp dport { 80, 443 } accept comment "HTTP/HTTPS"
        
        # FTP with connection tracking
        ct state new tcp dport 21 ct helper set "ftp" accept comment "FTP"
        
        # ICMP
        ip protocol icmp icmp type { echo-request, echo-reply } limit rate 5/second accept
        
        # Log remaining
        limit rate 3/minute log prefix "INPUT DROP: "
        counter drop
    }
    
    chain forward {
        type filter hook forward priority filter; policy drop;
        
        # Allow established/related
        ct state established,related accept
        
        counter
    }
    
    chain output {
        type filter hook output priority filter; policy accept;
        counter
    }
}
EOF

chmod +x stateful.nft
```

## Part 3: NAT with nftables

### 3.1 Source NAT (Masquerading)

```bash
# Create NAT configuration
cat > nat-masquerade.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet nat {
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        
        # Masquerade traffic from local network
        ip saddr 192.168.1.0/24 oif eth0 masquerade comment "Masquerade LAN"
    }
}

table inet filter {
    chain forward {
        type filter hook forward priority filter; policy drop;
        
        # Allow forwarding for established/related
        ct state established,related accept
        
        # Allow forwarding from LAN to internet
        ip saddr 192.168.1.0/24 oif eth0 accept
        
        counter
    }
}
EOF

chmod +x nat-masquerade.nft

# Enable IP forwarding
echo "net.ipv4.ip_forward=1" | sudo tee /etc/sysctl.d/99-forwarding.conf
sudo sysctl -p /etc/sysctl.d/99-forwarding.conf
```

### 3.2 Destination NAT (Port Forwarding)

```bash
# Create port forwarding configuration
cat > nat-portforward.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet nat {
    chain prerouting {
        type nat hook prerouting priority dstnat; policy accept;
        
        # Forward external port 8080 to internal server
        iif eth0 tcp dport 8080 dnat to 192.168.1.10:80 comment "Web server"
        
        # Forward external port 2222 to internal SSH
        iif eth0 tcp dport 2222 dnat to 192.168.1.10:22 comment "SSH"
    }
    
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        
        # Masquerade return traffic
        ip daddr 192.168.1.0/24 oif eth1 masquerade
    }
}

table inet filter {
    chain forward {
        type filter hook forward priority filter; policy drop;
        
        # Allow forwarded traffic to internal server
        ip daddr 192.168.1.10 tcp dport { 22, 80 } ct state new,established,related accept
        
        counter
    }
}
EOF

chmod +x nat-portforward.nft
```

### 3.3 Full NAT Example with Multiple Services

```bash
# Create comprehensive NAT setup
cat > nat-complete.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet nat {
    # Port forwarding map
    map tcp_dnat_map {
        type inet_service : ipv4_addr . inet_service
        elements = {
            8080 : 192.168.1.10 . 80,
            8443 : 192.168.1.10 . 443,
            2222 : 192.168.1.11 . 22
        }
    }
    
    chain prerouting {
        type nat hook prerouting priority dstnat; policy accept;
        
        # Port forwarding using map
        iif eth0 dnat tcp dport map @tcp_dnat_map comment "Port forwarding"
    }
    
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        
        # Masquerade outgoing traffic
        oif eth0 masquerade comment "Masquerade to internet"
    }
}

table inet filter {
    set internal_servers {
        type ipv4_addr
        elements = { 192.168.1.10, 192.168.1.11 }
    }
    
    chain input {
        type filter hook input priority filter; policy drop;
        
        iif lo accept
        ct state established,related accept
        
        # Management access
        tcp dport 22 accept
        
        counter drop
    }
    
    chain forward {
        type filter hook forward priority filter; policy drop;
        
        # Allow established
        ct state established,related accept
        
        # Allow to internal servers
        ip daddr @internal_servers accept
        
        # Allow from internal network
        ip saddr 192.168.1.0/24 accept
        
        counter
    }
    
    chain output {
        type filter hook output priority filter; policy accept;
        counter
    }
}
EOF

chmod +x nat-complete.nft
```

## Part 4: Advanced nftables Features

### 4.1 Rate Limiting and Quotas

```bash
# Create rate limiting configuration
cat > rate-limit.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
    chain input {
        type filter hook input priority filter; policy drop;
        
        iif lo accept
        ct state established,related accept
        
        # Rate limit new SSH connections (anti brute-force)
        tcp dport 22 ct state new limit rate 3/minute accept
        tcp dport 22 ct state new drop comment "SSH rate limit exceeded"
        
        # Burst limit for HTTP
        tcp dport 80 limit rate over 100/second burst 200 packets drop
        tcp dport 80 accept
        
        # Quota for specific service (1GB)
        tcp dport 8080 quota over 1 gbytes drop comment "Quota exceeded"
        tcp dport 8080 accept
        
        # Time-based rules (work hours only)
        tcp dport 9000 meta hour "09:00"-"17:00" accept comment "Business hours only"
        
        counter drop
    }
    
    chain forward {
        type filter hook forward priority filter; policy drop;
    }
    
    chain output {
        type filter hook output priority filter; policy accept;
    }
}
EOF

chmod +x rate-limit.nft
```

### 4.2 Logging and Monitoring

```bash
# Create logging configuration
cat > logging.nft << 'EOF'
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
    chain input {
        type filter hook input priority filter; policy drop;
        
        iif lo accept
        ct state established,related accept
        
        # Log new SSH connections
        tcp dport 22 ct state new log prefix "SSH new: " level info accept
        
        # Log HTTP with specific fields
        tcp dport 80 log prefix "HTTP: " group 2 accept
        
        # Log rejected packets (rate limited)
        limit rate 5/minute log prefix "INPUT REJECT: " level warn
        
        counter drop
    }
    
    chain forward {
        type filter hook forward priority filter; policy drop;
        
        # Log forwarded traffic
        log prefix "FORWARD: " group 3
        
        ct state established,related accept
        counter
    }
    
    chain output {
        type filter hook output priority filter; policy accept;
    }
}
EOF

chmod +x logging.nft

# View logs
echo "View nftables logs:"
echo "sudo journalctl -k | grep nft"
echo "sudo dmesg | grep nft"

# Can also use nflog with ulogd for more advanced logging
```

### 4.3 Dynamic Rule Management

```bash
# Create script for dynamic rule management
cat > manage-rules.sh << 'EOF'
#!/bin/bash

# Dynamic nftables rule management

# Add IP to blocklist
block_ip() {
    local ip=$1
    echo "Blocking IP: $ip"
    sudo nft add element inet filter blocklist { $ip }
}

# Remove IP from blocklist
unblock_ip() {
    local ip=$1
    echo "Unblocking IP: $ip"
    sudo nft delete element inet filter blocklist { $ip }
}

# List blocked IPs
list_blocked() {
    echo "Blocked IPs:"
    sudo nft list set inet filter blocklist
}

# Create blocklist set if it doesn't exist
init_blocklist() {
    sudo nft add table inet filter 2>/dev/null
    sudo nft add set inet filter blocklist { type ipv4_addr\; } 2>/dev/null
    
    # Add rule to use blocklist
    sudo nft add rule inet filter input ip saddr @blocklist drop 2>/dev/null || true
}

# Main
case "$1" in
    block)
        init_blocklist
        block_ip "$2"
        ;;
    unblock)
        unblock_ip "$2"
        ;;
    list)
        list_blocked
        ;;
    *)
        echo "Usage: $0 {block|unblock|list} [IP]"
        exit 1
        ;;
esac

EOF

chmod +x manage-rules.sh

echo "Usage examples:"
echo "  ./manage-rules.sh block 192.168.1.100"
echo "  ./manage-rules.sh unblock 192.168.1.100"
echo "  ./manage-rules.sh list"
```

## Part 5: Migration and Management

### 5.1 iptables to nftables Migration

```bash
# Create migration helper
cat > migrate-iptables.sh << 'EOF'
#!/bin/bash

echo "=== Migrating iptables to nftables ==="

# Translate iptables rules
echo "1. Using iptables-translate:"
echo "iptables-translate -A INPUT -p tcp --dport 22 -j ACCEPT"
iptables-translate -A INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null || \
    echo "iptables-translate not available"

# Save current iptables rules
sudo iptables-save > /tmp/iptables-rules.txt

# Translate full ruleset
echo -e "\n2. Using iptables-restore-translate:"
sudo iptables-restore-translate -f /tmp/iptables-rules.txt > /tmp/nftables-migrated.nft 2>/dev/null || \
    echo "iptables-restore-translate not available"

if [ -f /tmp/nftables-migrated.nft ]; then
    echo "Migrated ruleset saved to /tmp/nftables-migrated.nft"
    echo "Review and adjust before applying:"
    echo "  sudo nft -f /tmp/nftables-migrated.nft"
fi

EOF

chmod +x migrate-iptables.sh
# ./migrate-iptables.sh
```

### 5.2 Saving and Loading Configurations

```bash
# Create save/load scripts
cat > save-nftables.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="/var/backups/nftables"
DATE=$(date +%Y%m%d-%H%M%S)

sudo mkdir -p $BACKUP_DIR

# Save current ruleset
sudo nft list ruleset > $BACKUP_DIR/ruleset-$DATE.nft

echo "nftables ruleset saved to: $BACKUP_DIR/ruleset-$DATE.nft"

# Keep only last 10 backups
cd $BACKUP_DIR
ls -t ruleset-*.nft | tail -n +11 | xargs -r rm

# Save to system location
sudo nft list ruleset > /etc/nftables.conf

echo "Ruleset also saved to /etc/nftables.conf"

EOF

chmod +x save-nftables.sh

cat > load-nftables.sh << 'EOF'
#!/bin/bash

RULESET=${1:-/etc/nftables.conf}

if [ ! -f "$RULESET" ]; then
    echo "Ruleset file not found: $RULESET"
    exit 1
fi

echo "Loading nftables ruleset from: $RULESET"

# Test configuration first
sudo nft -c -f "$RULESET"

if [ $? -eq 0 ]; then
    echo "Configuration valid, applying..."
    sudo nft -f "$RULESET"
    echo "Ruleset loaded successfully"
else
    echo "Configuration has errors, not applying"
    exit 1
fi

EOF

chmod +x load-nftables.sh
```

## Challenge Exercises

### Challenge 1: Multi-Zone Firewall

Create a multi-zone firewall with nftables:

**Task:**
1. Define three zones: WAN, LAN, DMZ
2. Create appropriate forwarding rules
3. Implement inter-zone policies
4. Add logging for denied traffic
5. Use sets for zone definitions

<details>
<summary>Hint</summary>

Create separate chains for each zone, use sets to define zone members, configure FORWARD chain to route between zones with appropriate policies.
</details>

### Challenge 2: Service-Specific Rules

Build a service-specific firewall:

**Task:**
1. Create rules for web server (ports 80, 443)
2. Add database server rules (port 3306, specific IPs only)
3. Implement SSH with fail2ban-like protection
4. Add FTP with connection tracking
5. Monitor with appropriate logging

<details>
<summary>Hint</summary>

Use sets for allowed IPs, implement rate limiting for SSH, use ct helper for FTP, create separate chains for each service.
</details>

### Challenge 3: Dynamic Blacklist

Implement a dynamic IP blacklist system:

**Task:**
1. Create named set for blacklisted IPs
2. Build script to add/remove IPs
3. Implement automatic timeout (optional)
4. Add logging when blocking
5. Create web interface (bonus)

<details>
<summary>Hint</summary>

Use nft set with timeout flag, create management script, use `nft add element` with timeout, integrate with fail2ban or custom detection.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Understand nftables architecture
- [ ] Create tables and chains
- [ ] Add and delete rules
- [ ] Use sets and maps
- [ ] Implement NAT with nftables
- [ ] Configure rate limiting
- [ ] Set up logging
- [ ] Save and load rulesets
- [ ] Migrate from iptables
- [ ] Manage rules dynamically

## Quick Reference

```bash
# Basic Commands
nft list ruleset                     # Show all rules
nft list table inet filter           # Show specific table
nft flush ruleset                    # Delete all rules
nft -f file.nft                      # Load from file
nft -c -f file.nft                   # Check syntax

# Tables and Chains
nft add table inet filter
nft add chain inet filter input { type filter hook input priority 0 \; }
nft delete table inet filter

# Rules
nft add rule inet filter input tcp dport 22 accept
nft insert rule inet filter input tcp dport 80 accept
nft delete rule inet filter input handle 5

# Sets
nft add set inet filter myset { type ipv4_addr \; }
nft add element inet filter myset { 192.168.1.1 }
nft delete element inet filter myset { 192.168.1.1 }

# Families
inet    # IPv4 and IPv6
ip      # IPv4
ip6     # IPv6
arp     # ARP
bridge  # Bridge
```

## Cleanup

```bash
# Reset nftables
sudo nft flush ruleset

# Remove scripts
rm -f first-ruleset.nft nft-syntax.sh
rm -f basic-firewall.nft sets-and-maps.nft stateful.nft
rm -f nat-masquerade.nft nat-portforward.nft nat-complete.nft
rm -f rate-limit.nft logging.nft
rm -f manage-rules.sh migrate-iptables.sh
rm -f save-nftables.sh load-nftables.sh
```

## Additional Resources

- `man nft` - nftables documentation
- nftables wiki: https://wiki.nftables.org/
- Netfilter documentation
- Migration guide: https://wiki.nftables.org/wiki-nftables/index.php/Moving_from_iptables_to_nftables

---

**Next Lab:** [Lab 04: Network Namespaces](lab04-network-namespaces.md)
