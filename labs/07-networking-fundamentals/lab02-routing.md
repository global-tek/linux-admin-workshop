# Lab 02: Routing and Gateway Configuration

## Objectives

By the end of this lab, you will be able to:
- Understand how routing tables work
- View and interpret routing information
- Add and remove static routes
- Configure default gateways
- Trace packet paths with traceroute and mtr
- Understand routing metrics and priorities
- Make routing changes persistent

**Time to Complete**: 45-60 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Lab 01 (Network Interfaces)

---

## Part 1: Understanding Routing

### 1.1 What is Routing?

**Routing** determines the path network packets take from source to destination.

```
┌──────────┐      ┌─────────┐      ┌──────────┐
│ Source   │─────→│ Router  │─────→│  Dest    │
│192.168.1 │      │Gateway  │      │ Internet │
└──────────┘      └─────────┘      └──────────┘
```

**Key concepts:**
- **Default Gateway**: Router used when no specific route matches
- **Static Route**: Manually configured route
- **Dynamic Route**: Automatically learned via routing protocols (BGP, OSPF)
- **Route Metric**: Priority value (lower = higher priority)

### 1.2 Routing Decision Process

When sending a packet to destination IP:

1. Check for **exact match** (host route /32)
2. Check for **subnet match** (network routes)
3. Use **default route** (0.0.0.0/0)
4. If no route: "Network unreachable"

**Most specific route wins!**

---

## Part 2: Viewing Routing Information

### 2.1 Display Routing Table

```bash
# Modern command
ip route show
ip route
ip r

# Colored output
ip -c route

# IPv6 routes
ip -6 route show
```

**Example output:**
```
default via 192.168.1.1 dev eth0 proto static metric 100
10.0.0.0/8 via 192.168.1.254 dev eth0 proto static metric 200
192.168.1.0/24 dev eth0 proto kernel scope link src 192.168.1.100 metric 100
```

**Understanding the fields:**
- `default` = 0.0.0.0/0 (matches everything)
- `via 192.168.1.1` = Gateway/next-hop IP
- `dev eth0` = Outgoing interface
- `proto static` = Route source (static, kernel, dhcp, boot)
- `metric 100` = Route priority (lower is preferred)
- `scope link` = Direct connection (no gateway needed)
- `src 192.168.1.100` = Source IP to use

### 2.2 Old-Style Route Commands

```bash
# Install net-tools if needed
sudo apt install net-tools

# Display routing table (old)
route -n
netstat -rn
```

**Output format:**
```
Destination     Gateway         Genmask         Flags Metric Ref    Use Iface
0.0.0.0         192.168.1.1     0.0.0.0         UG    100    0        0 eth0
192.168.1.0     0.0.0.0         255.255.255.0   U     100    0        0 eth0
```

**Flags:**
- `U` = Up (active)
- `G` = Gateway (uses router)
- `H` = Host (specific host route)
- `!` = Reject route

### 2.3 Find Route to Specific Destination

```bash
# What route will be used for 8.8.8.8?
ip route get 8.8.8.8

# Example output:
# 8.8.8.8 via 192.168.1.1 dev eth0 src 192.168.1.100 uid 1000

# Query multiple destinations
ip route get google.com
ip route get 10.0.0.1
ip route get 192.168.1.50
```

---

## Part 3: Configuring Routes Temporarily

Temporary routes are lost on reboot. Useful for testing.

### 3.1 Adding a Default Gateway

```bash
# Add default route
sudo ip route add default via 192.168.1.1

# Verify
ip route | grep default

# Add with specific metric
sudo ip route add default via 192.168.1.1 metric 100

# Add backup default gateway (higher metric)
sudo ip route add default via 192.168.1.2 metric 200
```

### 3.2 Adding Specific Routes

```bash
# Route to specific network via gateway
sudo ip route add 10.0.0.0/8 via 192.168.1.254

# Route through specific interface (no gateway)
sudo ip route add 172.16.0.0/12 dev eth1

# Host route (single IP)
sudo ip route add 8.8.8.8 via 192.168.1.1

# Route with metric
sudo ip route add 10.10.0.0/16 via 192.168.1.254 metric 50
```

### 3.3 Deleting Routes

```bash
# Delete default route
sudo ip route del default

# Delete specific route
sudo ip route del 10.0.0.0/8

# Delete via specific gateway
sudo ip route del default via 192.168.1.1

# Delete all routes through interface
sudo ip route flush dev eth0
```

### 3.4 Replacing Routes

```bash
# Replace existing route
sudo ip route replace default via 192.168.1.100

# Or delete then add
sudo ip route del default
sudo ip route add default via 192.168.1.1
```

---

## Part 4: Persistent Routing with Netplan

Make routes survive reboots using Netplan.

### 4.1 Static Route Configuration

Edit `/etc/netplan/01-netcfg.yaml`:

```yaml
network:
  version: 2
  ethernets:
    eth0:
      addresses:
        - 192.168.1.100/24
      routes:
        - to: default
          via: 192.168.1.1
        - to: 10.0.0.0/8
          via: 192.168.1.254
          metric: 100
        - to: 172.16.0.0/12
          via: 192.168.1.253
```

**Apply:**
```bash
sudo netplan try    # Test with auto-rollback
sudo netplan apply  # Make permanent
```

### 4.2 Multiple Default Gateways

Configure primary and backup gateways:

```yaml
network:
  version: 2
  ethernets:
    eth0:
      addresses:
        - 192.168.1.100/24
      routes:
        - to: default
          via: 192.168.1.1
          metric: 100
        - to: default
          via: 192.168.1.2
          metric: 200
```

Lower metric = higher priority.

### 4.3 Interface-Specific Routes

```yaml
network:
  version: 2
  ethernets:
    eth0:
      addresses:
        - 192.168.1.100/24
      routes:
        - to: default
          via: 192.168.1.1
    eth1:
      addresses:
        - 10.0.0.10/24
      routes:
        - to: 10.0.0.0/8
          via: 10.0.0.1
```

---

## Part 5: Traceroute - Tracing Packet Paths

### 5.1 Basic Traceroute

```bash
# Install traceroute
sudo apt install traceroute -y

# Trace path to destination
traceroute google.com

# Numeric output (no DNS lookup, faster)
traceroute -n 8.8.8.8

# Set max hops
traceroute -m 15 google.com
```

**Example output:**
```
traceroute to google.com (172.217.14.206), 30 hops max, 60 byte packets
 1  192.168.1.1 (192.168.1.1)  1.234 ms  1.112 ms  1.089 ms
 2  10.0.0.1 (10.0.0.1)  5.234 ms  5.123 ms  5.098 ms
 3  203.0.113.1 (203.0.113.1)  10.456 ms  10.234 ms  10.123 ms
 4  * * *
 5  172.217.14.206 (172.217.14.206)  15.789 ms  15.654 ms  15.543 ms
```

**Understanding output:**
- Each line = one "hop" (router)
- Three time measurements (3 probes sent)
- `* * *` = Hop didn't respond (firewall/timeout)

### 5.2 Traceroute with ICMP

By default, traceroute uses UDP. Use ICMP for better firewall penetration:

```bash
# ICMP traceroute (requires root)
sudo traceroute -I google.com

# TCP traceroute to port 80
sudo traceroute -T -p 80 google.com
```

### 5.3 Tracepath (No Root Required)

```bash
# Built-in alternative
tracepath google.com

# IPv6
tracepath -6 google.com

# Set max hops
tracepath -m 20 8.8.8.8
```

---

## Part 6: MTR - Enhanced Route Tracing

**MTR** (My TraceRoute) combines ping and traceroute with continuous monitoring.

### 6.1 Interactive MTR

```bash
# Install mtr
sudo apt install mtr -y

# Interactive mode
mtr google.com

# No DNS resolution (faster)
mtr -n 8.8.8.8
```

**Interactive keys:**
- `q` - Quit
- `r` - Reset statistics
- `p` - Pause
- `d` - Toggle display mode

### 6.2 Report Mode

```bash
# Generate report (10 cycles)
mtr -r -c 10 google.com

# Report with specific interval
mtr -r -c 20 -i 2 8.8.8.8

# Save to file
mtr -r -c 50 google.com > mtr-report.txt
```

**Example report:**
```
HOST: myhost                      Loss%   Snt   Last   Avg  Best  Wrst StDev
  1.|-- 192.168.1.1                0.0%    10    1.2   1.3   1.1   1.5   0.1
  2.|-- 10.0.0.1                   0.0%    10    5.4   5.5   5.2   6.1   0.3
  3.|-- 203.0.113.1               10.0%    10   10.5  10.8   9.9  12.3   0.8
  4.|-- 172.217.14.206             0.0%    10   15.2  15.5  15.0  16.2   0.4
```

**Metrics:**
- `Loss%` - Packet loss percentage
- `Snt` - Packets sent
- `Last` - Last round trip time
- `Avg` - Average RTT
- `Best/Wrst` - Best/worst RTT
- `StDev` - Standard deviation

### 6.3 Advanced MTR Options

```bash
# Use TCP instead of ICMP
mtr --tcp -P 80 google.com

# UDP mode
mtr --udp google.com

# Set packet size
mtr -s 1400 google.com

# JSON output
mtr -j -c 10 google.com

# CSV output
mtr -C -c 10 google.com
```

---

## Part 7: Advanced Routing Concepts

### 7.1 Source-Based Routing

Route based on source address:

```bash
# Add route from specific source
sudo ip route add 10.0.0.0/8 via 192.168.1.254 src 192.168.1.100
```

### 7.2 Routing Tables

Linux supports multiple routing tables:

```bash
# View all routing tables
ip route show table all

# Main table (default)
ip route show table main

# Local table
ip route show table local

# List available tables
cat /etc/iproute2/rt_tables
```

### 7.3 Default Route Priority

When multiple default routes exist:

```bash
# Add two default gateways
sudo ip route add default via 192.168.1.1 metric 100
sudo ip route add default via 192.168.1.2 metric 200

# View both
ip route | grep default

# Lower metric wins (100 < 200, so .1 is used)
ip route get 8.8.8.8
```

---

## Exercises

### Exercise 1: Route Discovery
```bash
# 1. View current routing table
ip route show

# 2. Find default gateway
ip route | grep default | awk '{print $3}'

# 3. Count number of routes
ip route | wc -l

# 4. Find all gateway routes
ip route | grep via

# 5. Test route to common destinations
ip route get 8.8.8.8
ip route get 1.1.1.1
ip route get google.com
```

### Exercise 2: Path Tracing
```bash
# 1. Traceroute to Google DNS
traceroute -n 8.8.8.8

# 2. Traceroute to Cloudflare DNS
traceroute -n 1.1.1.1

# 3. Compare paths
echo "=== Path to Google ==="
traceroute -n -m 10 8.8.8.8
echo "=== Path to Cloudflare ==="
traceroute -n -m 10 1.1.1.1

# 4. MTR report
mtr -r -c 10 google.com
```

### Exercise 3: Route Testing
```bash
# Save current routes
ip route show > /tmp/routes-backup.txt

# Add test route
sudo ip route add 10.99.0.0/16 via $(ip route | grep default | awk '{print $3}')

# Verify addition
ip route | grep 10.99

# Test route
ip route get 10.99.1.1

# Remove test route
sudo ip route del 10.99.0.0/16

# Verify removal
ip route | grep 10.99 || echo "Route removed successfully"
```

---

## Challenge: Multi-Path Routing Script

Create a script to compare paths to multiple destinations:

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash
# route-compare.sh - Compare routes to multiple destinations

DESTINATIONS=(
    "8.8.8.8:Google DNS"
    "1.1.1.1:Cloudflare DNS"
    "9.9.9.9:Quad9 DNS"
)

echo "=================================="
echo "  Multi-Destination Route Report"
echo "=================================="
echo

for entry in "${DESTINATIONS[@]}"; do
    IP="${entry%%:*}"
    NAME="${entry##*:}"
    
    echo "Destination: $NAME ($IP)"
    echo "---"
    
    # Get route info
    ROUTE_INFO=$(ip route get $IP 2>/dev/null)
    
    if [ $? -eq 0 ]; then
        GATEWAY=$(echo "$ROUTE_INFO" | grep -o 'via [0-9.]*' | awk '{print $2}')
        INTERFACE=$(echo "$ROUTE_INFO" | grep -o 'dev [a-z0-9]*' | awk '{print $2}')
        SRC=$(echo "$ROUTE_INFO" | grep -o 'src [0-9.]*' | awk '{print $2}')
        
        echo "  Gateway: ${GATEWAY:-direct}"
        echo "  Interface: $INTERFACE"
        echo "  Source IP: $SRC"
        
        # Ping test
        PING_RESULT=$(ping -c 3 -W 2 $IP 2>/dev/null | grep 'rtt\|time')
        if [ -n "$PING_RESULT" ]; then
            AVG_RTT=$(echo "$PING_RESULT" | grep -o 'avg = [0-9.]*' | awk '{print $3}')
            [ -n "$AVG_RTT" ] && echo "  Avg RTT: ${AVG_RTT}ms"
        fi
    else
        echo "  No route available"
    fi
    
    echo
done

echo "Default Gateway: $(ip route | grep default | awk '{print $3}')"
echo "Report generated: $(date)"
```

**Usage:**
```bash
chmod +x route-compare.sh
./route-compare.sh
```

</details>

---

## Challenge: Route Monitoring

Create a script that monitors routing table changes:

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash
# route-monitor.sh - Monitor routing table changes

LOGFILE="/tmp/route-monitor.log"
CHECK_INTERVAL=10

echo "Starting routing table monitor..."
echo "Logging to: $LOGFILE"
echo "Press Ctrl+C to stop"
echo

# Get initial state
ip route show > /tmp/routes-current.txt

log_event() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOGFILE"
}

while true; do
    sleep $CHECK_INTERVAL
    
    # Get current routes
    ip route show > /tmp/routes-new.txt
    
    # Compare
    if ! diff -q /tmp/routes-current.txt /tmp/routes-new.txt > /dev/null 2>&1; then
        log_event "ROUTING TABLE CHANGED"
        
        # Added routes
        ADDED=$(comm -13 <(sort /tmp/routes-current.txt) <(sort /tmp/routes-new.txt))
        if [ -n "$ADDED" ]; then
            log_event "ADDED:"
            echo "$ADDED" | while read line; do
                log_event "  + $line"
            done
        fi
        
        # Removed routes
        REMOVED=$(comm -23 <(sort /tmp/routes-current.txt) <(sort /tmp/routes-new.txt))
        if [ -n "$REMOVED" ]; then
            log_event "REMOVED:"
            echo "$REMOVED" | while read line; do
                log_event "  - $line"
            done
        fi
        
        # Update current state
        cp /tmp/routes-new.txt /tmp/routes-current.txt
        echo
    fi
done
```

**Usage:**
```bash
chmod +x route-monitor.sh
./route-monitor.sh &
MONITOR_PID=$!

# Do some route changes
sudo ip route add 10.99.0.0/16 via $(ip route | grep default | awk '{print $3}')
sleep 15
sudo ip route del 10.99.0.0/16

# Stop monitor
kill $MONITOR_PID
cat /tmp/route-monitor.log
```

</details>

---

## Verification Checklist

Before proceeding, ensure you can:

- [ ] View routing table with `ip route show`
- [ ] Find default gateway
- [ ] Determine route for specific destination with `ip route get`
- [ ] Add temporary static routes
- [ ] Delete routes
- [ ] Configure persistent routes in Netplan
- [ ] Use traceroute to trace packet paths
- [ ] Interpret traceroute output
- [ ] Use mtr for continuous route monitoring
- [ ] Generate mtr reports
- [ ] Understand route metrics and priorities

---

## Quick Reference

```bash
# View routes
ip route show                    # All routes
ip route | grep default          # Default gateway
ip route get 8.8.8.8             # Route to IP

# Add routes (temporary)
sudo ip route add default via GW            # Default route
sudo ip route add NET/MASK via GW           # Static route
sudo ip route add NET/MASK dev IF           # Route via interface

# Delete routes
sudo ip route del default                   # Remove default
sudo ip route del NET/MASK                  # Remove specific

# Tracing
traceroute HOST                  # Trace route
traceroute -n IP                 # No DNS lookup
tracepath HOST                   # Alternative (no root)
mtr HOST                         # Interactive monitor
mtr -r -c 10 HOST                # Generate report

# Persistent (Netplan)
sudo nano /etc/netplan/*.yaml    # Edit config
sudo netplan try                 # Test config
sudo netplan apply               # Apply config
```

---

## Cleanup

Remove any test routes:

```bash
# List current routes
ip route show

# Remove test routes (if any)
sudo ip route del 10.99.0.0/16 2>/dev/null
sudo ip route del 172.99.0.0/16 2>/dev/null

# Verify default gateway is present
ip route | grep default

# If no default gateway, add it (replace IP with your gateway)
# sudo ip route add default via 192.168.1.1
```

---

**Next Lab**: [Lab 03 - DNS Configuration and Resolution](lab03-dns.md)  
**Previous Lab**: [Lab 01 - Network Interfaces](lab01-interfaces.md)

---

*Master the Route!* 🛣️
