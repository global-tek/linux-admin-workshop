# Networking Commands Cheatsheet

## Network Interface Configuration

### View Network Interfaces

```bash
# Modern ip command
ip addr show                    # Show all interfaces
ip a                           # Short form
ip addr show eth0              # Show specific interface
ip -s link                     # Show statistics

# Legacy ifconfig
ifconfig                       # Show all interfaces
ifconfig eth0                  # Show specific interface
```

### Configure IP Address

```bash
# Temporary (lost on reboot)
ip addr add 192.168.1.100/24 dev eth0
ip link set eth0 up

# Remove IP
ip addr del 192.168.1.100/24 dev eth0

# Legacy
ifconfig eth0 192.168.1.100 netmask 255.255.255.0 up
```

### Interface Up/Down

```bash
# Modern
ip link set eth0 up
ip link set eth0 down

# Legacy
ifconfig eth0 up
ifconfig eth0 down
ifup eth0
ifdown eth0
```

## Routing

### View Routes

```bash
ip route show                  # Show routing table
ip r                          # Short form
ip route get 8.8.8.8          # Show route to specific IP

# Legacy
route -n                      # Numeric routing table
netstat -rn                   # Routing table
```

### Add/Delete Routes

```bash
# Add default gateway
ip route add default via 192.168.1.1

# Add specific route
ip route add 10.0.0.0/8 via 192.168.1.254

# Delete route
ip route del 10.0.0.0/8

# Legacy
route add default gw 192.168.1.1
route add -net 10.0.0.0/8 gw 192.168.1.254
route del -net 10.0.0.0/8
```

## DNS Resolution

```bash
# Query DNS
nslookup google.com
nslookup google.com 8.8.8.8   # Use specific DNS server

# Detailed DNS query
dig google.com
dig @8.8.8.8 google.com       # Use specific DNS server
dig google.com MX             # Mail servers
dig google.com NS             # Name servers
dig +short google.com         # Short output
dig -x 8.8.8.8               # Reverse lookup

# Simple hostname lookup
host google.com
host 8.8.8.8                  # Reverse lookup

# System resolver test
getent hosts google.com
```

## Connectivity Testing

### Ping

```bash
ping google.com               # Continuous ping
ping -c 4 google.com         # 4 packets
ping -i 0.2 google.com       # 0.2s interval
ping -s 1000 google.com      # 1000 byte packets
ping -W 2 google.com         # 2 second timeout
```

### Traceroute

```bash
traceroute google.com        # Trace route
tracepath google.com         # Similar, no root needed
mtr google.com              # Combined ping/traceroute
```

### Test Port Connectivity

```bash
# Telnet (if available)
telnet google.com 80

# Netcat
nc -zv google.com 80         # Test TCP connection
nc -zuv google.com 53        # Test UDP connection
nc -l 8080                   # Listen on port 8080

# Using /dev/tcp (bash)
timeout 2 bash -c "</dev/tcp/google.com/80" && echo "Port open"
```

## Network Statistics

### Active Connections

```bash
# Modern ss command
ss -tuln                     # TCP/UDP listening
ss -tan                      # TCP all numeric
ss -tua                      # TCP/UDP all
ss -s                        # Summary statistics
ss -tp                       # Show process
ss dst 192.168.1.1          # Filter by destination

# Legacy netstat
netstat -tuln                # TCP/UDP listening
netstat -tan                 # TCP all numeric
netstat -r                   # Routing table
netstat -i                   # Interface statistics
netstat -s                   # Protocol statistics
```

### Socket Options

| Option | Description |
|--------|-------------|
| -t | TCP sockets |
| -u | UDP sockets |
| -l | Listening sockets |
| -a | All sockets |
| -n | Numeric (no DNS resolution) |
| -p | Process using socket |
| -e | Extended information |

## Packet Capture

### tcpdump

```bash
# Capture on interface
tcpdump -i eth0

# Save to file
tcpdump -i eth0 -w capture.pcap

# Read from file
tcpdump -r capture.pcap

# Filter by host
tcpdump host 192.168.1.1

# Filter by port
tcpdump port 80

# Filter by protocol
tcpdump tcp
tcpdump udp
tcpdump icmp

# Complex filters
tcpdump 'tcp port 80 and host 192.168.1.1'
tcpdump 'src net 192.168.1.0/24'
tcpdump 'dst port 443'

# Show packet contents
tcpdump -X                   # Hex and ASCII
tcpdump -A                   # ASCII only

# Limit packets
tcpdump -c 100              # Capture 100 packets
```

## ARP (Address Resolution Protocol)

```bash
# View ARP cache
arp -a                       # All entries
arp -n                       # Numeric
ip neigh show               # Modern command

# Add static ARP entry
arp -s 192.168.1.1 00:11:22:33:44:55
ip neigh add 192.168.1.1 lladdr 00:11:22:33:44:55 dev eth0

# Delete ARP entry
arp -d 192.168.1.1
ip neigh del 192.168.1.1 dev eth0

# Clear ARP cache
ip neigh flush all
```

## Network Services

### Check Service Status

```bash
# systemd
systemctl status networking
systemctl status NetworkManager

# Check if port is in use
lsof -i :80                  # What's using port 80
fuser 80/tcp                 # Process using TCP port 80
```

## Bandwidth and Traffic

```bash
# Monitor bandwidth
iftop                        # Interactive bandwidth monitor
iftop -i eth0               # Specific interface

# Traffic by process
nethogs                      # Bandwidth by process

# Interface statistics
iptraf-ng                    # Interactive stats
iptraf-ng -i eth0           # Specific interface

# Simple stats
watch -n 1 'ifconfig eth0'   # Watch interface stats
ip -s link show eth0        # Link statistics
```

## Firewall

### iptables

```bash
# List rules
iptables -L                  # List all rules
iptables -L -n              # Numeric output
iptables -L -v              # Verbose
iptables -t nat -L          # NAT table

# Add rule
iptables -A INPUT -p tcp --dport 22 -j ACCEPT
iptables -I INPUT 1 -s 192.168.1.0/24 -j ACCEPT

# Delete rule
iptables -D INPUT -p tcp --dport 22 -j ACCEPT
iptables -D INPUT 1         # Delete by number

# Save/Restore
iptables-save > /etc/iptables/rules.v4
iptables-restore < /etc/iptables/rules.v4
```

### firewalld

```bash
# Status
firewall-cmd --state

# List zones and services
firewall-cmd --get-zones
firewall-cmd --get-active-zones
firewall-cmd --list-all

# Add service
firewall-cmd --add-service=http
firewall-cmd --permanent --add-service=http

# Add port
firewall-cmd --add-port=8080/tcp
firewall-cmd --permanent --add-port=8080/tcp

# Reload
firewall-cmd --reload
```

## Network Namespaces

```bash
# List namespaces
ip netns list

# Create namespace
ip netns add myns

# Execute in namespace
ip netns exec myns bash
ip netns exec myns ip addr

# Delete namespace
ip netns del myns

# Add interface to namespace
ip link set eth0 netns myns
```

## WiFi

```bash
# List WiFi devices
iw dev

# Scan for networks
iw dev wlan0 scan | grep SSID

# Connection info
iw dev wlan0 link

# Using NetworkManager
nmcli device wifi list
nmcli device wifi connect SSID password PASSWORD
```

## Common Ports Reference

| Port | Service | Protocol |
|------|---------|----------|
| 20, 21 | FTP | TCP |
| 22 | SSH | TCP |
| 23 | Telnet | TCP |
| 25 | SMTP | TCP |
| 53 | DNS | TCP/UDP |
| 67, 68 | DHCP | UDP |
| 80 | HTTP | TCP |
| 110 | POP3 | TCP |
| 143 | IMAP | TCP |
| 443 | HTTPS | TCP |
| 3306 | MySQL | TCP |
| 5432 | PostgreSQL | TCP |
| 6379 | Redis | TCP |
| 8080 | HTTP Alt | TCP |

## Troubleshooting Workflow

1. **Check interface**: `ip addr show`
2. **Check link**: `ip link show`
3. **Test connectivity**: `ping gateway`
4. **Check routing**: `ip route show`
5. **Test DNS**: `dig google.com`
6. **Check listening ports**: `ss -tuln`
7. **Check firewall**: `iptables -L` or `firewall-cmd --list-all`
8. **Trace route**: `traceroute destination`
9. **Capture packets**: `tcpdump -i eth0`
10. **Check logs**: `journalctl -u NetworkManager`

## Network Configuration Files

### Debian/Ubuntu
```
/etc/network/interfaces       # Interface configuration
/etc/netplan/*.yaml          # Netplan configuration
/etc/systemd/network/         # systemd-networkd
```

### RedHat/CentOS
```
/etc/sysconfig/network-scripts/ifcfg-eth0
/etc/NetworkManager/system-connections/
```

### Common to All
```
/etc/hosts                   # Static hostname mapping
/etc/resolv.conf            # DNS configuration
/etc/hostname               # System hostname
/etc/nsswitch.conf          # Name service switch
```

## Performance Tuning

```bash
# View network parameters
sysctl -a | grep net

# Common tuning parameters
sysctl -w net.core.rmem_max=16777216
sysctl -w net.core.wmem_max=16777216
sysctl -w net.ipv4.tcp_rmem='4096 87380 16777216'
sysctl -w net.ipv4.tcp_wmem='4096 65536 16777216'

# Make permanent
echo "net.core.rmem_max = 16777216" >> /etc/sysctl.conf
sysctl -p
```

## Quick Diagnostics

```bash
# One-liner network check
ping -c 1 8.8.8.8 && echo "Internet OK" || echo "No internet"

# Quick port scan
nc -zv hostname 20-100       # Scan ports 20-100

# Show all listening ports
ss -tuln | grep LISTEN

# Find process using port
lsof -i :80
ss -tlnp | grep :80

# Network speed test (if iperf installed)
iperf3 -s                    # Server
iperf3 -c server_ip         # Client
```

---

**Pro Tip**: Use `ip` commands instead of legacy `ifconfig`/`route` when possible!
