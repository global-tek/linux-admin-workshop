# Module 07: Networking Fundamentals

## Overview

Network administration is essential for modern Linux systems. This module covers networking basics, IP configuration, routing, DNS, network troubleshooting tools, and firewall fundamentals using Ubuntu/Debian systems.

**Time to Complete**: 5-7 hours  
**Difficulty**: Intermediate  
**Prerequisites**: Module 01 (Linux Basics), Module 02 (Filesystem), Module 05 (Process Management)

---

## Learning Objectives

By the end of this module, you will be able to:

- Understand networking fundamentals (OSI model, TCP/IP)
- Configure network interfaces and IP addresses
- Work with routing tables and default gateways
- Configure DNS resolution
- Use essential networking tools (ping, traceroute, dig, netstat, ss)
- Troubleshoot common network connectivity issues
- Understand ports and sockets
- Configure basic firewall rules with UFW
- Monitor network traffic and connections
- Test network services with netcat and curl

---

## Table of Contents

1. [Networking Fundamentals](#1-networking-fundamentals)
2. [Network Configuration](#2-network-configuration)
3. [IP Addressing and Subnetting](#3-ip-addressing-and-subnetting)
4. [Routing](#4-routing)
5. [DNS Resolution](#5-dns-resolution)
6. [Network Diagnostic Tools](#6-network-diagnostic-tools)
7. [Ports and Sockets](#7-ports-and-sockets)
8. [Firewall Basics](#8-firewall-basics)
9. [Network Services](#9-network-services)
10. [Best Practices](#10-best-practices)

---

## 1. Networking Fundamentals

### OSI Model (7 Layers)

```
┌─────────────────────────────────┐
│ 7. Application  (HTTP, DNS, SSH)│
├─────────────────────────────────┤
│ 6. Presentation (SSL/TLS, ASCII)│
├─────────────────────────────────┤
│ 5. Session      (NetBIOS, RPC)  │
├─────────────────────────────────┤
│ 4. Transport    (TCP, UDP)      │
├─────────────────────────────────┤
│ 3. Network      (IP, ICMP)      │
├─────────────────────────────────┤
│ 2. Data Link    (Ethernet, WiFi)│
├─────────────────────────────────┤
│ 1. Physical     (Cables, Waves) │
└─────────────────────────────────┘
```

### TCP/IP Model (Simplified)

```
┌──────────────────────────────────┐
│ Application (HTTP, SSH, DNS)     │
├──────────────────────────────────┤
│ Transport (TCP, UDP)             │
├──────────────────────────────────┤
│ Internet (IP, ICMP)              │
├──────────────────────────────────┤
│ Link (Ethernet, WiFi)            │
└──────────────────────────────────┘
```

### Common Protocols

**Transport Layer:**
- **TCP** (Transmission Control Protocol): Reliable, connection-oriented
- **UDP** (User Datagram Protocol): Unreliable, connectionless, faster

**Application Layer:**
- **HTTP/HTTPS**: Web traffic (ports 80/443)
- **SSH**: Secure shell (port 22)
- **DNS**: Domain name resolution (port 53)
- **SMTP**: Email sending (port 25)
- **FTP**: File transfer (ports 20/21)

### IP Versions

**IPv4:**
- 32-bit addresses
- Format: `192.168.1.100`
- ~4.3 billion addresses
- Still dominant

**IPv6:**
- 128-bit addresses
- Format: `2001:0db8:85a3:0000:0000:8a2e:0370:7334`
- Virtually unlimited addresses
- Growing adoption

---

## 2. Network Configuration

### Viewing Network Interfaces

```bash
# Modern command (preferred)
ip link show

# Or shorter
ip link
ip l

# Show with addresses
ip address show
ip addr
ip a

# Specific interface
ip addr show dev eth0

# Old command (deprecated but still common)
ifconfig
ifconfig eth0
```

**Common interface names:**
- `lo` - Loopback (127.0.0.1)
- `eth0`, `eth1` - Wired Ethernet
- `wlan0`, `wlan1` - Wireless
- `enp0s3` - Predictable naming (Ethernet)
- `wlp2s0` - Predictable naming (Wireless)

### Network Interface Status

```bash
# Show interface state
ip link show eth0

# Bring interface up
sudo ip link set eth0 up

# Bring interface down
sudo ip link set eth0 down

# View statistics
ip -s link show eth0
```

### Configuring IP Addresses

**Temporary (lost on reboot):**
```bash
# Assign IP address
sudo ip addr add 192.168.1.100/24 dev eth0

# Remove IP address
sudo ip addr del 192.168.1.100/24 dev eth0

# Bring interface up
sudo ip link set eth0 up
```

**Permanent (Ubuntu/Debian with Netplan):**

Edit `/etc/netplan/01-netcfg.yaml`:
```yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    eth0:
      dhcp4: no
      addresses:
        - 192.168.1.100/24
      gateway4: 192.168.1.1
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]
```

Apply configuration:
```bash
sudo netplan apply

# Or test first (auto-rollback in 120s)
sudo netplan try

# View generated config
sudo netplan get
```

**Older System (/etc/network/interfaces):**
```bash
# Edit /etc/network/interfaces
auto eth0
iface eth0 inet static
    address 192.168.1.100
    netmask 255.255.255.0
    gateway 192.168.1.1
    dns-nameservers 8.8.8.8 8.8.4.4

# Restart networking
sudo systemctl restart networking
```

### DHCP Configuration

**Netplan (automatic IP):**
```yaml
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
```

```bash
sudo netplan apply
```

### Viewing Current Configuration

```bash
# IP addresses
ip addr show

# Routing table
ip route show

# DNS servers
cat /etc/resolv.conf

# Network connections
ss -tunap
```

---

## 3. IP Addressing and Subnetting

### IPv4 Address Classes

| Class | Range | Default Subnet | Private Ranges |
|-------|-------|----------------|----------------|
| A | 1.0.0.0 - 126.255.255.255 | /8 | 10.0.0.0/8 |
| B | 128.0.0.0 - 191.255.255.255 | /16 | 172.16.0.0/12 |
| C | 192.0.0.0 - 223.255.255.255 | /24 | 192.168.0.0/16 |

### Special Addresses

- **127.0.0.1**: Loopback (localhost)
- **0.0.0.0**: All addresses / any address
- **255.255.255.255**: Broadcast
- **169.254.x.x**: Link-local (auto-assigned when DHCP fails)

### CIDR Notation

**CIDR**: Classless Inter-Domain Routing

```
192.168.1.0/24
           ↑
           24 bits for network, 8 bits for hosts
```

**Common subnet masks:**
```
/8  = 255.0.0.0       = 16,777,216 hosts
/16 = 255.255.0.0     = 65,536 hosts
/24 = 255.255.255.0   = 256 hosts (254 usable)
/25 = 255.255.255.128 = 128 hosts (126 usable)
/26 = 255.255.255.192 = 64 hosts (62 usable)
/27 = 255.255.255.224 = 32 hosts (30 usable)
/28 = 255.255.255.240 = 16 hosts (14 usable)
/30 = 255.255.255.252 = 4 hosts (2 usable, for point-to-point)
/32 = 255.255.255.255 = Single host
```

### Subnet Calculation

**Example: 192.168.1.0/24**
- **Network address**: 192.168.1.0
- **Broadcast address**: 192.168.1.255
- **Usable range**: 192.168.1.1 - 192.168.1.254
- **Total hosts**: 256 (254 usable)

**Example: 10.0.0.0/8**
- **Network**: 10.0.0.0
- **Broadcast**: 10.255.255.255
- **Usable**: 10.0.0.1 - 10.255.255.254

### Calculate Subnet with `ipcalc`

```bash
# Install ipcalc
sudo apt install ipcalc

# Calculate subnet
ipcalc 192.168.1.100/24

# Output shows:
# Address, Netmask, Network, Broadcast, HostMin, HostMax
```

---

## 4. Routing

### Viewing Routing Table

```bash
# Modern command
ip route show
ip route
ip r

# Old command (deprecated)
route -n
netstat -rn
```

**Example output:**
```
default via 192.168.1.1 dev eth0 proto static
192.168.1.0/24 dev eth0 proto kernel scope link src 192.168.1.100
```

**Explanation:**
- **default via 192.168.1.1**: Default gateway (0.0.0.0/0)
- **192.168.1.0/24 dev eth0**: Direct connection to local network
- **proto kernel**: Route added by kernel
- **src 192.168.1.100**: Source address to use

### Adding Routes

```bash
# Add default gateway
sudo ip route add default via 192.168.1.1

# Add specific route
sudo ip route add 10.0.0.0/8 via 192.168.1.254

# Add route through specific interface
sudo ip route add 172.16.0.0/12 dev eth1

# Delete route
sudo ip route del 10.0.0.0/8

# Delete default gateway
sudo ip route del default
```

### Persistent Routes

**With Netplan:**
```yaml
network:
  version: 2
  ethernets:
    eth0:
      addresses: [192.168.1.100/24]
      gateway4: 192.168.1.1
      routes:
        - to: 10.0.0.0/8
          via: 192.168.1.254
```

### Testing Routing

```bash
# Show route to specific destination
ip route get 8.8.8.8
# Output: 8.8.8.8 via 192.168.1.1 dev eth0 src 192.168.1.100

# Trace path to destination
traceroute google.com
tracepath google.com  # Doesn't require root

# Or use mtr for continuous monitoring
mtr google.com
```

---

## 5. DNS Resolution

### Understanding DNS

**DNS** (Domain Name System) translates domain names to IP addresses.

```
www.example.com → 93.184.216.34
```

### DNS Configuration Files

**`/etc/resolv.conf`** - DNS servers to query:
```bash
cat /etc/resolv.conf
```

**Example:**
```
nameserver 8.8.8.8
nameserver 8.8.4.4
nameserver 192.168.1.1
search example.com
```

**`/etc/hosts`** - Static hostname-to-IP mappings:
```bash
cat /etc/hosts
```

**Example:**
```
127.0.0.1   localhost
127.0.1.1   myhostname
192.168.1.10  server1.local server1
::1         localhost ip6-localhost
```

### DNS Query Tools

**Using `dig` (DNS lookup utility):**
```bash
# Install dig
sudo apt install dnsutils

# Query domain
dig example.com

# Query specific record type
dig example.com A      # IPv4 address
dig example.com AAAA   # IPv6 address
dig example.com MX     # Mail servers
dig example.com NS     # Name servers
dig example.com TXT    # Text records

# Short answer only
dig +short example.com

# Query specific DNS server
dig @8.8.8.8 example.com

# Reverse lookup (IP to hostname)
dig -x 8.8.8.8
```

**Using `nslookup`:**
```bash
# Simple lookup
nslookup example.com

# Query specific server
nslookup example.com 8.8.8.8

# Interactive mode
nslookup
> server 8.8.8.8
> example.com
> exit
```

**Using `host`:**
```bash
# Simple lookup
host example.com

# Verbose output
host -v example.com

# Reverse lookup
host 8.8.8.8
```

### Configuring DNS

**With Netplan:**
```yaml
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4, 1.1.1.1]
        search: [example.com, internal.local]
```

**Using systemd-resolved:**
```bash
# View DNS configuration
systemd-resolve --status

# Or newer syntax
resolvectl status

# Query DNS using systemd
resolvectl query example.com

# Flush DNS cache
sudo resolvectl flush-caches
```

### DNS Resolution Order

Linux checks in order:
1. `/etc/hosts` (static entries)
2. DNS servers from `/etc/resolv.conf`
3. mDNS, LLMNR (for local network)

Configure order in `/etc/nsswitch.conf`:
```
hosts: files dns myhostname
```

---

## 6. Network Diagnostic Tools

### `ping` - Test Connectivity

```bash
# Ping host
ping google.com

# Ping IP address
ping 8.8.8.8

# Send count of packets
ping -c 4 google.com

# Set packet size
ping -s 1400 google.com

# Set interval (0.2 seconds)
ping -i 0.2 google.com

# Flood ping (requires root)
sudo ping -f google.com

# IPv6
ping6 google.com
```

### `traceroute` / `tracepath` - Trace Route

```bash
# Install traceroute
sudo apt install traceroute

# Trace path to host
traceroute google.com

# Use ICMP instead of UDP
traceroute -I google.com

# Don't resolve hostnames (faster)
traceroute -n 8.8.8.8

# Tracepath (no root required)
tracepath google.com
```

### `mtr` - Enhanced Monitoring

Combines ping and traceroute:
```bash
# Install mtr
sudo apt install mtr

# Interactive mode
mtr google.com

# Report mode (10 cycles)
mtr -r -c 10 google.com

# No DNS resolution
mtr -n google.com
```

### `netstat` - Network Statistics (Legacy)

```bash
# Install net-tools
sudo apt install net-tools

# All listening ports
netstat -tuln

# All connections
netstat -tuna

# With process names
sudo netstat -tunap

# Routing table
netstat -rn

# Interface statistics
netstat -i
```

**Options:**
- `-t`: TCP
- `-u`: UDP
- `-l`: Listening
- `-n`: Numeric (no name resolution)
- `-a`: All
- `-p`: Show process

### `ss` - Socket Statistics (Modern)

Replacement for netstat:
```bash
# All TCP sockets
ss -ta

# All listening TCP sockets
ss -tl

# All listening with process
sudo ss -tlnp

# All UDP sockets
ss -ua

# Show summary statistics
ss -s

# Filter by state
ss state established

# Filter by port
ss sport = :80
ss dport = :443

# Show socket memory usage
ss -tm

# IPv4 only
ss -4

# IPv6 only
ss -6
```

### `ip` - Network Configuration

```bash
# Show all interfaces
ip link

# Show IP addresses
ip addr

# Show routing table
ip route

# Show ARP cache
ip neigh

# Show network statistics
ip -s link
```

### `tcpdump` - Packet Capture

```bash
# Install tcpdump
sudo apt install tcpdump

# Capture on interface
sudo tcpdump -i eth0

# Capture specific host
sudo tcpdump host 192.168.1.100

# Capture specific port
sudo tcpdump port 80

# Capture and save to file
sudo tcpdump -i eth0 -w capture.pcap

# Read from file
tcpdump -r capture.pcap

# Verbose output
sudo tcpdump -v

# Show ASCII content
sudo tcpdump -A

# Filter expression
sudo tcpdump 'tcp port 80 and host 192.168.1.100'
```

### `nmap` - Network Scanner

```bash
# Install nmap
sudo apt install nmap

# Scan single host
nmap example.com

# Scan network range
nmap 192.168.1.0/24

# Scan specific ports
nmap -p 22,80,443 example.com

# Scan all ports
nmap -p- example.com

# Fast scan (top 100 ports)
nmap -F example.com

# Service version detection
nmap -sV example.com

# OS detection
sudo nmap -O example.com

# Aggressive scan
nmap -A example.com
```

---

## 7. Ports and Sockets

### Understanding Ports

- **Port**: Logical endpoint for communication
- **Range**: 0-65535
- **Well-known**: 0-1023 (require root)
- **Registered**: 1024-49151
- **Dynamic/Private**: 49152-65535

### Common Ports

| Port | Service | Protocol |
|------|---------|----------|
| 20/21 | FTP | TCP |
| 22 | SSH | TCP |
| 23 | Telnet | TCP |
| 25 | SMTP | TCP |
| 53 | DNS | TCP/UDP |
| 80 | HTTP | TCP |
| 110 | POP3 | TCP |
| 143 | IMAP | TCP |
| 443 | HTTPS | TCP |
| 3306 | MySQL | TCP |
| 5432 | PostgreSQL | TCP |
| 6379 | Redis | TCP |
| 8080 | HTTP Alt | TCP |

### Checking Open Ports

```bash
# List listening ports
sudo ss -tlnp

# Check specific port
sudo ss -tlnp | grep :80

# Check if port is in use
sudo lsof -i :80

# netstat version
sudo netstat -tlnp | grep :80
```

### Testing Port Connectivity

**Using `telnet`:**
```bash
telnet example.com 80
# Type: GET / HTTP/1.0
# Press Enter twice
```

**Using `nc` (netcat):**
```bash
# Install netcat
sudo apt install netcat

# Test TCP connection
nc -zv example.com 80

# Test port range
nc -zv example.com 20-100

# Listen on port (server)
nc -l 1234

# Connect to port (client)
nc localhost 1234

# Transfer file
# Server: nc -l 1234 > file.txt
# Client: nc server 1234 < file.txt
```

### Using `curl` and `wget`

```bash
# HTTP GET request
curl http://example.com

# View headers
curl -I http://example.com

# Follow redirects
curl -L http://example.com

# Save to file
curl -o output.html http://example.com

# Download file
wget http://example.com/file.tar.gz

# Resume download
wget -c http://example.com/largefile.iso

# Spider (check links)
wget --spider http://example.com
```

---

## 8. Firewall Basics

### UFW - Uncomplicated Firewall

Simple firewall management for Ubuntu/Debian:

```bash
# Install UFW
sudo apt install ufw

# Check status
sudo ufw status
sudo ufw status verbose

# Enable firewall
sudo ufw enable

# Disable firewall
sudo ufw disable

# Allow service
sudo ufw allow ssh
sudo ufw allow http
sudo ufw allow https

# Allow specific port
sudo ufw allow 8080

# Allow port with protocol
sudo ufw allow 53/udp

# Allow port range
sudo ufw allow 6000:6100/tcp

# Allow from specific IP
sudo ufw allow from 192.168.1.100

# Allow from subnet
sudo ufw allow from 192.168.1.0/24

# Allow to specific port
sudo ufw allow from 192.168.1.0/24 to any port 22

# Deny access
sudo ufw deny 23

# Delete rule
sudo ufw delete allow 80

# Reset firewall
sudo ufw reset

# View numbered rules
sudo ufw status numbered

# Delete by number
sudo ufw delete 2
```

### Default Policies

```bash
# Set default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow routed traffic
sudo ufw default allow routed
```

### Application Profiles

```bash
# List available profiles
sudo ufw app list

# Show profile info
sudo ufw app info 'Apache Full'

# Allow application
sudo ufw allow 'Apache Full'
```

### Logging

```bash
# Enable logging
sudo ufw logging on

# Set log level
sudo ufw logging medium  # off, low, medium, high, full

# View logs
sudo tail -f /var/log/ufw.log
```

---

## 9. Network Services

### Checking Service Status

```bash
# SSH service
sudo systemctl status ssh

# Apache web server
sudo systemctl status apache2

# Network Manager
sudo systemctl status NetworkManager

# systemd-resolved (DNS)
sudo systemctl status systemd-resolved
```

### Testing Local Services

```bash
# Check if SSH is listening
sudo ss -tlnp | grep :22

# Test SSH connection
ssh localhost

# Check web server
curl http://localhost

# List all listening services
sudo ss -tlnp
```

### Remote Service Testing

```bash
# Test SSH connectivity
ssh user@remote-host

# Test with specific port
ssh -p 2222 user@remote-host

# HTTP service
curl http://remote-host

# HTTPS with certificate check
curl -v https://remote-host

# Test SMTP
telnet mail.example.com 25
```

---

## 10. Best Practices

### Network Configuration
✅ Use static IPs for servers  
✅ Document network configuration  
✅ Test config before applying (`netplan try`)  
✅ Keep backup of network configs  
✅ Use predictable interface names  
✅ Configure redundant DNS servers

### Security
✅ Enable firewall (UFW)  
✅ Default deny incoming traffic  
✅ Only open necessary ports  
✅ Regularly audit open ports  
✅ Keep services to minimum necessary  
✅ Use SSH keys instead of passwords  
✅ Change default service ports if possible

### Troubleshooting
✅ Use `ping` to test basic connectivity  
✅ Use `traceroute` to find routing issues  
✅ Check DNS resolution separately  
✅ Verify firewall rules aren't blocking  
✅ Test from both directions  
✅ Check service logs (`journalctl`)

### Monitoring
✅ Monitor network interface errors  
✅ Track bandwidth usage  
✅ Set up alerts for interface down  
✅ Monitor connection count  
✅ Log firewall denies  
✅ Regular security audits

---

## Hands-On Labs

### Lab 1: Network Configuration

**Objective**: Configure network interfaces and test connectivity.

```bash
# 1. View current network configuration
ip addr show
ip route show
cat /etc/resolv.conf

# 2. View network statistics
ip -s link show

# 3. Test loopback
ping -c 3 127.0.0.1
ping -c 3 localhost

# 4. Test default gateway
GATEWAY=$(ip route | grep default | awk '{print $3}')
ping -c 3 $GATEWAY

# 5. Test external connectivity
ping -c 3 8.8.8.8

# 6. Test DNS resolution
ping -c 3 google.com

# 7. View network neighbors (ARP cache)
ip neigh show

# 8. Calculate subnet
ipcalc $(ip -4 addr show | grep inet | grep -v 127 | head -1 | awk '{print $2}')

# 9. View all listening ports
sudo ss -tlnp

# 10. Check firewall status
sudo ufw status
```

---

### Lab 2: DNS Troubleshooting

**Objective**: Practice DNS queries and troubleshooting.

```bash
# 1. Query A record
dig google.com A +short

# 2. Query MX (mail) records
dig google.com MX +short

# 3. Query NS (nameserver) records
dig google.com NS +short

# 4. Full DNS query
dig google.com

# 5. Query specific DNS server
dig @8.8.8.8 google.com +short
dig @1.1.1.1 google.com +short

# 6. Reverse DNS lookup
dig -x 8.8.8.8 +short

# 7. Trace DNS resolution
dig +trace google.com

# 8. Check local hostname resolution
cat /etc/hosts
getent hosts localhost

# 9. Test with nslookup
nslookup google.com

# 10. View systemd-resolved config
resolvectl status

# 11. Flush DNS cache
sudo resolvectl flush-caches

# 12. Custom /etc/hosts entry
echo "127.0.0.1 mytest.local" | sudo tee -a /etc/hosts
ping -c 2 mytest.local
sudo sed -i '/mytest.local/d' /etc/hosts
```

---

### Lab 3: Port Scanning and Testing

**Objective**: Scan and test network ports.

```bash
# 1. View listening ports
sudo ss -tlnp | grep LISTEN

# 2. Check specific service
sudo ss -tlnp | grep :22    # SSH

# 3. Test with netcat - start listener
nc -l 9999 &
NC_PID=$!

# 4. Test connection
nc -zv localhost 9999

# 5. Send data (in another terminal or script)
echo "Hello" | nc localhost 9999

# 6. Stop listener
kill $NC_PID

# 7. Scan localhost ports
nmap -p 1-1000 localhost

# 8. Check if port is in use
sudo lsof -i :22

# 9. Test HTTP port
curl -I http://localhost

# 10. Test with telnet
telnet localhost 22
# Ctrl+] then type 'quit'

# 11. View all connections
sudo ss -tuanp
```

---

### Lab 4: Routing and Traceroute

**Objective**: Understand routing paths.

```bash
# 1. View routing table
ip route show

# 2. Find route to specific destination
ip route get 8.8.8.8
ip route get google.com

# 3. Traceroute to Google
traceroute -n 8.8.8.8

# 4. Traceroute with ICMP
traceroute -I google.com

# 5. MTR for continuous monitoring
mtr -r -c 10 google.com

# 6. Test different paths
traceroute cloudflare.com
traceroute github.com

# 7. View ARP table
ip neigh show
arp -a

# 8. Ping with route recording
ping -c 1 -R 8.8.8.8 2>/dev/null || echo "Route recording not supported"

# 9. Test IPv6 route (if available)
ip -6 route show
ping6 -c 3 google.com 2>/dev/null || echo "IPv6 not available"

# 10. View interface MTU
ip link show | grep mtu
```

---

### Lab 5: Firewall Configuration

**Objective**: Configure UFW firewall.

```bash
# 1. Check UFW status
sudo ufw status verbose

# 2. If disabled, enable it
sudo ufw --force enable

# 3. Set default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# 4. Allow SSH (important before enabling!)
sudo ufw allow 22/tcp

# 5. Allow HTTP and HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# 6. Allow from specific IP
sudo ufw allow from 192.168.1.0/24 to any port 22

# 7. View numbered rules
sudo ufw status numbered

# 8. Enable logging
sudo ufw logging on

# 9. Test rule
sudo ufw deny 23
sudo ufw status | grep 23

# 10. Delete test rule
sudo ufw delete deny 23

# 11. View available app profiles
sudo ufw app list

# 12. Check logs
sudo tail -20 /var/log/ufw.log

# Note: Be careful with firewall rules on remote systems!
# Always allow SSH before enabling firewall
```

---

## Knowledge Check

Test your understanding:

1. What are the 4 layers of the TCP/IP model?
2. What is the difference between TCP and UDP?
3. How many usable host addresses are in a /24 subnet?
4. What is the default gateway?
5. What does DNS resolve?
6. What command shows all listening TCP ports?
7. What is the difference between `ping` and `traceroute`?
8. What port does SSH use by default?
9. How do you test if a specific port is open?
10. What is the purpose of UFW?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. Application, Transport, Internet, Link (or Network Access)

2. TCP: reliable, connection-oriented, guarantees delivery. UDP: unreliable, connectionless, faster, no delivery guarantee

3. 254 usable addresses (256 total - network address - broadcast address)

4. Default gateway is the router IP that forwards traffic to other networks/internet

5. DNS resolves domain names (like google.com) to IP addresses (like 172.217.14.206)

6. `sudo ss -tlnp` or `sudo netstat -tlnp`

7. ping tests basic connectivity to a host; traceroute shows the path packets take hop-by-hop

8. Port 22/TCP

9. `nc -zv host port` or `telnet host port` or `nmap -p port host`

10. UFW (Uncomplicated Firewall) is a simple interface for managing netfilter/iptables firewall rules

</details>

---

## Advanced Challenges

1. **Network Monitor**: Create a script that monitors network interfaces and alerts when packet loss exceeds 5%.

2. **Port Scanner**: Write a bash script that scans a range of ports and identifies open services.

3. **DNS Failover**: Configure multiple DNS servers and test automatic failover.

4. **Bandwidth Monitor**: Set up continuous monitoring of network bandwidth per interface.

5. **Custom Firewall**: Create a complex UFW ruleset for a multi-tier web application (web, app, database servers).

---

## Additional Resources

- `man ip` - IP command manual
- `man ss` - Socket statistics
- `man ufw` - Uncomplicated Firewall
- `man dig` - DNS lookup
- [TCP/IP Guide](http://www.tcpipguide.com/)
- [Linux networking stack](https://wiki.linuxfoundation.org/networking/start)
- [Netplan Documentation](https://netplan.io/)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Understand OSI and TCP/IP models
- [ ] Configure IP addresses and routing
- [ ] Perform subnetting calculations
- [ ] Configure DNS resolution
- [ ] Use ping, traceroute, and mtr
- [ ] View and analyze network connections with ss
- [ ] Query DNS with dig
- [ ] Test port connectivity
- [ ] Configure basic firewall rules with UFW
- [ ] Troubleshoot common network connectivity issues
- [ ] Monitor network traffic and connections

---

**Next Module**: [Module 08 - Shell Scripting & Automation](../08-shell-scripting/README.md)

Or review: [Module 10 - Network Stack Deep Dive](../10-network-stack/README.md) ✅ Already Complete

---

*Last Updated: March 11, 2026*
