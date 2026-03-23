# Lab 01: Network Interfaces and Configuration

## Objectives

By the end of this lab, you will be able to:
- View and understand network interface information
- Configure IP addresses using modern `ip` command
- Work with Netplan for persistent network configuration
- Monitor network interface statistics and errors
- Understand interface naming conventions
- Test basic network connectivity
- Calculate subnet information

**Time to Complete**: 45-60 minutes  
**Difficulty**: Beginner  
**Prerequisites**: Module 01 (Linux Basics)

---

## Part 1: Viewing Network Interfaces

### 1.1 List All Network Interfaces

The modern `ip` command replaces the deprecated `ifconfig`:

```bash
# List all interfaces (link layer)
ip link show

# Shorter version
ip link
ip l

# View with color
ip -c link
```

**Example output:**
```
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN mode DEFAULT
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP mode DEFAULT
3: wlan0: <BROADCAST,MULTICAST> mtu 1500 qdisc noop state DOWN mode DEFAULT
```

**Understanding interface names:**
- `lo` - Loopback interface (localhost, 127.0.0.1)
- `eth0`, `eth1` - Old-style Ethernet naming
- `enp0s3` - Predictable naming: **en** (ethernet) **p0** (PCI bus 0) **s3** (slot 3)
- `wlp2s0` - Wireless: **wl** (wireless) **p2** (PCI bus 2) **s0** (slot 0)
- `wwan0` - Wireless WAN (cellular modems)

**Interface states:**
- `UP` - Interface is enabled
- `DOWN` - Interface is disabled
- `LOWER_UP` - Physical link detected
- `BROADCAST` - Supports broadcasting
- `MULTICAST` - Supports multicasting

### 1.2 View IP Addresses

```bash
# View all IP addresses
ip address show
ip addr show
ip addr
ip a

# Specific interface
ip addr show dev eth0

# IPv4 only
ip -4 addr

# IPv6 only
ip -6 addr
```

**Example output:**
```
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP group default qlen 1000
    link/ether 08:00:27:3f:19:85 brd ff:ff:ff:ff:ff:ff
    inet 192.168.1.100/24 brd 192.168.1.255 scope global eth0
       valid_lft forever preferred_lft forever
    inet6 fe80::a00:27ff:fe3f:1985/64 scope link
       valid_lft forever preferred_lft forever
```

**Understanding the output:**
- `link/ether` - MAC address (hardware address)
- `inet` - IPv4 address with CIDR notation (/24 = 255.255.255.0)
- `brd` - Broadcast address
- `scope global` - Globally routable
- `scope link` - Link-local only (not routed)
- `inet6` - IPv6 address

### 1.3 Interface Statistics

```bash
# View statistics for all interfaces
ip -s link

# Specific interface
ip -s link show dev eth0

# More detailed statistics
ip -s -s link show dev eth0
```

**Key metrics:**
- `RX` - Received (incoming)
- `TX` - Transmitted (outgoing)
- `errors` - Transmission/reception errors
- `dropped` - Packets dropped
- `overruns` - FIFO buffer overruns
- `carrier` - Carrier signal issues

---

## Part 2: Basic Interface Management

### 2.1 Bringing Interfaces Up and Down

```bash
# Bring interface down (requires sudo)
sudo ip link set dev eth0 down

# Verify state
ip link show dev eth0 | grep state

# Bring interface up
sudo ip link set dev eth0 up

# Verify state
ip link show dev eth0 | grep state
```

⚠️ **Warning**: Don't disable your primary network interface on a remote system!

### 2.2 Viewing Interface Details

```bash
# Get detailed info about eth0
ip link show dev eth0

# Check MTU (Maximum Transmission Unit)
ip link show | grep mtu

# View MAC address
ip link show dev eth0 | grep link/ether
```

### 2.3 Old vs New Commands

Legacy commands still work but are deprecated:

```bash
# Old way (requires net-tools package)
sudo apt install net-tools
ifconfig
ifconfig eth0

# New way (always use this)
ip addr
ip addr show dev eth0
```

---

## Part 3: Temporary IP Configuration

Temporary configurations are lost on reboot. Useful for testing.

### 3.1 Adding an IP Address

```bash
# Add IP address to interface
sudo ip addr add 192.168.10.50/24 dev eth0

# Verify
ip addr show dev eth0

# Add secondary IP
sudo ip addr add 192.168.10.51/24 dev eth0

# View all IPs on interface
ip addr show dev eth0 | grep inet
```

### 3.2 Removing an IP Address

```bash
# Remove specific IP
sudo ip addr del 192.168.10.50/24 dev eth0

# Verify removal
ip addr show dev eth0 | grep 192.168.10
```

### 3.3 Flushing All IPs

```bash
# Remove all IP addresses from interface
sudo ip addr flush dev eth0

# Verify (should show no IPs)
ip addr show dev eth0

# Re-enable DHCP to get IP back
sudo dhclient eth0
```

---

## Part 4: Permanent Configuration with Netplan

Ubuntu uses **Netplan** for network configuration (YAML format).

### 4.1 View Current Netplan Configuration

```bash
# List netplan files
ls -la /etc/netplan/

# View configuration
cat /etc/netplan/*.yaml

# Get current applied config
sudo netplan get
```

### 4.2 Static IP Configuration

Create or edit `/etc/netplan/01-netcfg.yaml`:

```bash
sudo nano /etc/netplan/01-netcfg.yaml
```

**Example static IP configuration:**
```yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    eth0:
      dhcp4: no
      addresses:
        - 192.168.1.100/24
      routes:
        - to: default
          via: 192.168.1.1
      nameservers:
        addresses:
          - 8.8.8.8
          - 8.8.4.4
```

**Apply configuration:**
```bash
# Test first (auto-rollback in 120 seconds)
sudo netplan try

# Press ENTER to accept or wait for rollback

# Apply permanently
sudo netplan apply
```

### 4.3 DHCP Configuration

```yaml
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
      dhcp6: false
```

### 4.4 Multiple Network Interfaces

```yaml
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
    eth1:
      addresses:
        - 10.0.0.10/24
      routes:
        - to: 10.0.0.0/8
          via: 10.0.0.1
```

### 4.5 Netplan Commands

```bash
# Validate syntax
sudo netplan --debug generate

# Test before applying (120s timeout)
sudo netplan try

# Apply configuration
sudo netplan apply

# Get current config
sudo netplan get

# Set specific value
sudo netplan set ethernets.eth0.dhcp4=true
```

---

## Part 5: Network Connectivity Testing

### 5.1 Test Loopback

```bash
# Ping loopback IP
ping -c 3 127.0.0.1

# Ping loopback hostname
ping -c 3 localhost
```

**Expected**: 0% packet loss, <1ms latency

### 5.2 Test Default Gateway

```bash
# Find default gateway
ip route show | grep default
GW=$(ip route | grep default | awk '{print $3}')

# Ping gateway
ping -c 3 $GW
```

### 5.3 Test External Connectivity

```bash
# Ping a public DNS server
ping -c 3 8.8.8.8

# Ping with timestamp
ping -c 5 -D 8.8.8.8

# Continuous ping (Ctrl+C to stop)
ping 8.8.8.8
```

### 5.4 Advanced Ping Options

```bash
# Set packet size
ping -c 3 -s 1400 8.8.8.8

# Set interval (faster pings)
ping -c 5 -i 0.2 8.8.8.8

# Set deadline (total time)
ping -w 5 8.8.8.8

# Flood ping (requires root)
sudo ping -f -c 100 8.8.8.8

# IPv6 ping
ping6 google.com
```

---

## Part 6: Subnet Calculation

### 6.1 Understanding CIDR Notation

**CIDR**: Classless Inter-Domain Routing

```
192.168.1.0/24
           ^^
           Subnet mask: 24 bits for network, 8 bits for hosts
```

**Common subnets:**
- `/8` = 255.0.0.0 = 16,777,216 addresses
- `/16` = 255.255.0.0 = 65,536 addresses
- `/24` = 255.255.255.0 = 256 addresses (254 usable)
- `/30` = 255.255.255.252 = 4 addresses (2 usable, point-to-point)
- `/32` = 255.255.255.255 = 1 address (single host)

### 6.2 Using ipcalc

```bash
# Install ipcalc
sudo apt install ipcalc -y

# Calculate subnet info
ipcalc 192.168.1.100/24

# Get your current IP and calculate
MY_IP=$(ip -4 addr show | grep inet | grep -v 127 | head -1 | awk '{print $2}')
ipcalc $MY_IP
```

**Example output:**
```
Address:   192.168.1.100
Netmask:   255.255.255.0 = 24
Wildcard:  0.0.0.255
Network:   192.168.1.0/24
HostMin:   192.168.1.1
HostMax:   192.168.1.254
Broadcast: 192.168.1.255
Hosts/Net: 254
```

### 6.3 Manual Subnet Calculation

Calculate /26 subnet (192.168.1.0/26):

```bash
# /26 = 255.255.255.192
# 256 - 192 = 64 addresses
# 64 - 2 = 62 usable hosts

ipcalc 192.168.1.0/26
```

**Subnets:**
- 192.168.1.0/26 (0-63)
- 192.168.1.64/26 (64-127)
- 192.168.1.128/26 (128-191)
- 192.168.1.192/26 (192-255)

---

## Part 7: ARP and Neighbor Discovery

### 7.1 View ARP Cache

ARP (Address Resolution Protocol) maps IP addresses to MAC addresses:

```bash
# View neighbor cache (modern)
ip neigh show
ip n

# Specific interface
ip neigh show dev eth0

# Old command
arp -a
```

### 7.2 Clear ARP Cache

```bash
# Flush neighbor cache
sudo ip neigh flush all

# Flush specific interface
sudo ip neigh flush dev eth0
```

---

## Exercises

### Exercise 1: Interface Discovery
```bash
# 1. List all network interfaces
ip link show

# 2. Find your primary interface name
PRIMARY_IF=$(ip route | grep default | awk '{print $5}')
echo "Primary interface: $PRIMARY_IF"

# 3. Show only UP interfaces
ip link show | grep -B1 "state UP"

# 4. Count total interfaces
ip link show | grep -c "^[0-9]"

# 5. View MAC addresses only
ip link show | grep link/ether
```

### Exercise 2: IP Address Analysis
```bash
# 1. Get your IPv4 address
ip -4 addr show | grep inet | grep -v 127

# 2. Extract just the IP/CIDR
ip -4 addr show | grep inet | grep -v 127 | awk '{print $2}'

# 3. Get broadcast address
ip addr show | grep brd | awk '{print $4}'

# 4. Calculate subnet info
ipcalc $(ip -4 addr show | grep inet | grep -v 127 | head -1 | awk '{print $2}')
```

### Exercise 3: Statistics Monitoring
```bash
# 1. View RX/TX packets
ip -s link show | grep -A3 "eth0:"

# 2. Monitor for errors
ip -s link show | grep errors

# 3. Watch interface stats (updates every 2 seconds)
watch -n 2 'ip -s link show dev eth0'
```

---

## Challenge: Network Configuration Script

Create a script that displays comprehensive network information:

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash
# network-info.sh - Display comprehensive network information

echo "================================"
echo "  Network Configuration Report"
echo "================================"
echo

# Hostname
echo "Hostname: $(hostname)"
echo "FQDN: $(hostname -f 2>/dev/null || echo 'N/A')"
echo

# Interfaces
echo "Network Interfaces:"
ip -br link show | awk '{printf "  %-10s %s\n", $1, $2}'
echo

# IP Addresses
echo "IP Addresses:"
ip -4 addr show | grep inet | grep -v "127.0.0" | while read line; do
    IP=$(echo $line | awk '{print $2}')
    DEV=$(echo $line | awk '{print $NF}')
    echo "  $DEV: $IP"
done
echo

# Default Gateway
echo "Default Gateway:"
ip route | grep default | awk '{print "  via", $3, "dev", $5}'
echo

# DNS Servers
echo "DNS Servers:"
grep nameserver /etc/resolv.conf | awk '{print "  "$2}'
echo

# Active Connections
echo "Active Connections:"
CONN_COUNT=$(ss -tun | grep -c ESTAB)
echo "  TCP/UDP Established: $CONN_COUNT"
echo

# Interface Statistics
echo "Interface Statistics (Primary):"
PRIMARY_IF=$(ip route | grep default | awk '{print $5}')
ip -s link show $PRIMARY_IF | grep -A2 "RX:" | tail -2
ip -s link show $PRIMARY_IF | grep -A2 "TX:" | tail -2
echo

# ARP Cache
echo "ARP Cache Entries:"
ARP_COUNT=$(ip neigh show | grep -c REACHABLE)
echo "  Reachable: $ARP_COUNT"
echo

echo "Report generated: $(date)"
```

**Make it executable and run:**
```bash
chmod +x network-info.sh
./network-info.sh
```

</details>

---

## Challenge: Interface Monitor

Create a monitoring script that alerts on interface changes:

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash
# interface-monitor.sh - Monitor interface status changes

INTERFACE="${1:-eth0}"
CHECK_INTERVAL=5

echo "Monitoring interface: $INTERFACE (checking every ${CHECK_INTERVAL}s)"
echo "Press Ctrl+C to stop"
echo

get_status() {
    ip link show dev "$1" 2>/dev/null | grep -o "state [A-Z]*" | awk '{print $2}'
}

get_ip() {
    ip -4 addr show dev "$1" 2>/dev/null | grep inet | awk '{print $2}' | head -1
}

LAST_STATUS=$(get_status $INTERFACE)
LAST_IP=$(get_ip $INTERFACE)

while true; do
    CURRENT_STATUS=$(get_status $INTERFACE)
    CURRENT_IP=$(get_ip $INTERFACE)
    
    if [ "$CURRENT_STATUS" != "$LAST_STATUS" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] STATUS CHANGE: $LAST_STATUS → $CURRENT_STATUS"
        LAST_STATUS=$CURRENT_STATUS
    fi
    
    if [ "$CURRENT_IP" != "$LAST_IP" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] IP CHANGE: $LAST_IP → $CURRENT_IP"
        LAST_IP=$CURRENT_IP
    fi
    
    sleep $CHECK_INTERVAL
done
```

**Usage:**
```bash
chmod +x interface-monitor.sh
./interface-monitor.sh eth0
```

</details>

---

## Verification Checklist

Before proceeding, ensure you can:

- [ ] List all network interfaces using `ip link`
- [ ] View IP addresses with `ip addr`
- [ ] Understand interface states (UP, DOWN, LOWER_UP)
- [ ] Check interface statistics
- [ ] Temporarily add/remove IP addresses
- [ ] Configure static IP with Netplan
- [ ] Test Netplan changes safely with `netplan try`
- [ ] Ping localhost, gateway, and external hosts
- [ ] Calculate subnet information with `ipcalc`
- [ ] View ARP/neighbor cache
- [ ] Identify your primary network interface

---

## Quick Reference

```bash
# View interfaces
ip link                          # List all interfaces
ip addr                          # Show IP addresses
ip -s link                       # Show statistics

# Manage interfaces
sudo ip link set eth0 up         # Enable interface
sudo ip link set eth0 down       # Disable interface

# Temporary IP config
sudo ip addr add IP/MASK dev IF  # Add IP address
sudo ip addr del IP/MASK dev IF  # Remove IP address
sudo ip addr flush dev IF        # Remove all IPs

# Netplan
sudo netplan try                 # Test config
sudo netplan apply               # Apply config
sudo netplan get                 # Show config

# Testing
ping -c 3 HOST                   # Ping 3 times
ipcalc IP/MASK                   # Calculate subnet

# ARP cache
ip neigh show                    # View ARP cache
sudo ip neigh flush all          # Clear ARP cache
```

---

## Cleanup

If you made any test configurations, restore defaults:

```bash
# If you added test IPs, remove them
sudo ip addr flush dev eth0

# Restore DHCP
sudo dhclient eth0

# Or restore netplan config
sudo netplan apply

# Verify connectivity
ping -c 3 8.8.8.8
```

---

**Next Lab**: [Lab 02 - Routing and Gateway Configuration](lab02-routing.md)  
**Previous Module**: [Module 06 - Memory Architecture](../../modules/06-memory-architecture/README.md)

---

*Happy Networking!* 🌐
