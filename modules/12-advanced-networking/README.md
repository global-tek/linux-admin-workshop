# Module 12: Advanced Networking & Performance Optimization

## Overview

Master advanced networking concepts, performance optimization, network troubleshooting, and deep packet inspection. This module builds on networking fundamentals to cover advanced topics including network stack internals, high-performance networking, network namespaces, traffic control, and comprehensive troubleshooting.

**Time to Complete**: 10-12 hours  
**Difficulty**: Advanced  
**Prerequisites**: Module 07 (Networking Fundamentals), Module 10 (Network Stack), Module 11 (Kernel Internals)

---

## Learning Objectives

By the end of this module, you will be able to:

- Understand Linux network stack internals
- Perform advanced packet analysis with tcpdump and Wireshark
- Configure and optimize network performance
- Implement Quality of Service (QoS) with tc
- Use network namespaces for isolation
- Configure advanced routing and policy-based routing
- Troubleshoot complex network issues
- Implement network bonding and bridging
- Optimize TCP/IP stack parameters
- Monitor and analyze network performance

---

## Table of Contents

1. [Network Stack Deep Dive](#1-network-stack-deep-dive)
2. [Packet Analysis](#2-packet-analysis)
3. [Advanced Routing](#3-advanced-routing)
4. [Traffic Control and QoS](#4-traffic-control-and-qos)
5. [Network Namespaces](#5-network-namespaces)
6. [Bonding and Bridging](#6-bonding-and-bridging)
7. [Performance Optimization](#7-performance-optimization)
8. [Network Troubleshooting](#8-network-troubleshooting)
9. [Network Security](#9-network-security)
10. [Monitoring and Tools](#10-monitoring-and-tools)

---

## 1. Network Stack Deep Dive

### Linux Network Stack Layers

```
┌─────────────────────────────────────┐
│      Application Layer              │
│  (Sockets API - BSD/POSIX)         │
└──────────────┬──────────────────────┘
               │
┌──────────────┴──────────────────────┐
│      Transport Layer                │
│  TCP | UDP | SCTP                   │
│  /proc/sys/net/ipv4/                │
└──────────────┬──────────────────────┘
               │
┌──────────────┴──────────────────────┐
│      Network Layer                  │
│  IP | ICMP | IPsec | Routing        │
│  Netfilter (iptables/nftables)      │
└──────────────┬──────────────────────┘
               │
┌──────────────┴──────────────────────┐
│      Link Layer                     │
│  Ethernet | WiFi | Traffic Control  │
│  Device Drivers                     │
└──────────────┬──────────────────────┘
               │
┌──────────────┴──────────────────────┐
│      Physical Layer                 │
│  Network Hardware (NIC)             │
└─────────────────────────────────────┘
```

### Network Stack Files

```bash
# View network stack statistics
cat /proc/net/netstat
cat /proc/net/snmp

# Socket statistics
cat /proc/net/sockstat

# TCP information
cat /proc/net/tcp
cat /proc/net/tcp6

# UDP information
cat /proc/net/udp

# Raw sockets
cat /proc/net/raw

# ARP cache
cat /proc/net/arp
# Or better:
ip neighbor show

# Routing table
cat /proc/net/route
# Or better:
ip route show
```

### Socket Buffers

```bash
# View socket buffer settings
sysctl net.core.rmem_default
sysctl net.core.rmem_max
sysctl net.core.wmem_default
sysctl net.core.wmem_max

# TCP-specific buffers (min, default, max in bytes)
sysctl net.ipv4.tcp_rmem
sysctl net.ipv4.tcp_wmem

# Example optimization
sudo sysctl -w net.core.rmem_max=134217728
sudo sysctl -w net.core.wmem_max=134217728
sudo sysctl -w net.ipv4.tcp_rmem="4096 87380 134217728"
sudo sysctl -w net.ipv4.tcp_wmem="4096 65536 134217728"
```

---

## 2. Packet Analysis

### tcpdump - Packet Capture

```bash
# Basic capture
sudo tcpdump

# Capture on specific interface
sudo tcpdump -i eth0

# Capture and show in ASCII
sudo tcpdump -A

# Capture and show in hex
sudo tcpdump -X

# Write to file
sudo tcpdump -i eth0 -w capture.pcap

# Read from file
tcpdump -r capture.pcap

# Limit number of packets
sudo tcpdump -c 100

# Verbose output
sudo tcpdump -v
sudo tcpdump -vv
sudo tcpdump -vvv
```

### tcpdump Filters

```bash
# Host filters
sudo tcpdump host 192.168.1.100
sudo tcpdump src host 192.168.1.100
sudo tcpdump dst host 192.168.1.100

# Network filters
sudo tcpdump net 192.168.1.0/24

# Port filters
sudo tcpdump port 80
sudo tcpdump src port 80
sudo tcpdump dst port 80
sudo tcpdump portrange 8000-9000

# Protocol filters
sudo tcpdump tcp
sudo tcpdump udp
sudo tcpdump icmp
sudo tcpdump arp

# Complex filters
sudo tcpdump 'tcp port 80 and host 192.168.1.100'
sudo tcpdump 'tcp port 443 or tcp port 80'
sudo tcpdump 'not port 22'

# TCP flags
sudo tcpdump 'tcp[tcpflags] & (tcp-syn) != 0'  # SYN packets
sudo tcpdump 'tcp[tcpflags] & (tcp-fin) != 0'  # FIN packets
sudo tcpdump 'tcp[tcpflags] == tcp-ack'        # Pure ACK
```

### Advanced tcpdump

```bash
# HTTP GET requests
sudo tcpdump -s 0 -A 'tcp dst port 80 and tcp[((tcp[12:1] & 0xf0) >> 2):4] = 0x47455420'

# DNS queries
sudo tcpdump -i any -s 0 port 53

# ICMP echo requests
sudo tcpdump 'icmp[icmptype] == icmp-echo'

# Large packets
sudo tcpdump 'ip[2:2] > 1500'

# Capture with timestamp
sudo tcpdump -tttt -i eth0

# Ring buffer (100MB files, keep 5)
sudo tcpdump -i eth0 -w /tmp/capture.pcap -C 100 -W 5
```

### Analyzing Captures

```bash
# Count packets by protocol
tcpdump -r capture.pcap -n | awk '{print $3}' | sort | uniq -c | sort -rn

# Extract HTTP hosts
tcpdump -r capture.pcap -n -A | grep "Host:" | sort | uniq

# Find large packets
tcpdump -r capture.pcap -n 'greater 1000'

# Time-based filtering
tcpdump -r capture.pcap 'greater 1500 and less 2000'
```

### Wireshark (GUI Alternative)

```bash
# Install
sudo apt install wireshark

# Allow non-root users
sudo dpkg-reconfigure wireshark-common  # Answer "Yes"
sudo usermod -a -G wireshark $USER

# Command-line version
tshark -i eth0

# Capture filters (same as tcpdump)
tshark -i eth0 -f "port 80"

# Display filters (more powerful)
tshark -r capture.pcap -Y "http.request.method == GET"

# Statistics
tshark -r capture.pcap -q -z io,stat,1  # 1-second intervals
```

---

## 3. Advanced Routing

### Policy-Based Routing

```bash
# Multiple routing tables
cat /etc/iproute2/rt_tables

# Add custom table
echo "200 custom" | sudo tee -a /etc/iproute2/rt_tables

# Add route to custom table
sudo ip route add default via 192.168.1.1 table custom

# Add rule to use custom table
sudo ip rule add from 192.168.100.0/24 table custom

# View rules
ip rule show

# View specific table
ip route show table custom

# Delete rule
sudo ip rule del from 192.168.100.0/24 table custom
```

### Source-Based Routing

```bash
# Route based on source IP
sudo ip rule add from 10.0.0.0/24 table 100
sudo ip route add default via 192.168.1.1 table 100

# Route based on input interface
sudo ip rule add iif eth0 table 100

# Route based on fwmark (firewall mark)
sudo iptables -t mangle -A PREROUTING -s 10.0.0.0/24 -j MARK --set-mark 1
sudo ip rule add fwmark 1 table 100
```

### Equal Cost Multi-Path (ECMP)

```bash
# Load balance across multiple gateways
sudo ip route add default \
    nexthop via 192.168.1.1 weight 1 \
    nexthop via 192.168.2.1 weight 1

# View ECMP routes
ip route show

# Test load balancing
for i in {1..10}; do
    ip route get 8.8.8.8
done
```

### Advanced Route Manipulation

```bash
# Route with specific metric
sudo ip route add 10.0.0.0/24 via 192.168.1.1 metric 100

# Route with specific MTU
sudo ip route add 10.0.0.0/24 via 192.168.1.1 mtu 1400

# Route with window size
sudo ip route add 10.0.0.0/24 via 192.168.1.1 window 840

# Blackhole route
sudo ip route add blackhole 192.168.99.0/24

# Unreachable route
sudo ip route add unreachable 192.168.98.0/24

# Prohibit route
sudo ip route add prohibit 192.168.97.0/24
```

---

## 4. Traffic Control and QoS

### tc (Traffic Control) Basics

```bash
# Show current qdiscs (queuing disciplines)
tc qdisc show

# Show classes
tc class show dev eth0

# Show filters
tc filter show dev eth0
```

### Bandwidth Limiting

```bash
# Limit interface to 1mbit
sudo tc qdisc add dev eth0 root tbf rate 1mbit burst 32kbit latency 400ms

# Show configuration
tc qdisc show dev eth0

# Remove qdisc
sudo tc qdisc del dev eth0 root
```

### HTB (Hierarchical Token Bucket)

```bash
# Create root qdisc
sudo tc qdisc add dev eth0 root handle 1: htb default 30

# Add class: 10mbit total
sudo tc class add dev eth0 parent 1: classid 1:1 htb rate 10mbit

# Add child classes
sudo tc class add dev eth0 parent 1:1 classid 1:10 htb rate 5mbit ceil 10mbit
sudo tc class add dev eth0 parent 1:1 classid 1:20 htb rate 3mbit ceil 10mbit
sudo tc class add dev eth0 parent 1:1 classid 1:30 htb rate 1mbit ceil 10mbit

# Add filters (classify traffic)
sudo tc filter add dev eth0 protocol ip parent 1: prio 1 u32 \
    match ip dport 80 0xffff flowid 1:10  # HTTP to class 1:10

sudo tc filter add dev eth0 protocol ip parent 1: prio 2 u32 \
    match ip dport 443 0xffff flowid 1:10  # HTTPS to class 1:10

sudo tc filter add dev eth0 protocol ip parent 1: prio 3 u32 \
    match ip dport 22 0xffff flowid 1:20  # SSH to class 1:20

# View statistics
tc -s class show dev eth0
```

### Delay and Packet Loss Simulation

```bash
# Add delay (network emulation)
sudo tc qdisc add dev eth0 root netem delay 100ms

# Add jitter
sudo tc qdisc add dev eth0 root netem delay 100ms 10ms

# Add packet loss
sudo tc qdisc add dev eth0 root netem loss 1%

# Combine effects
sudo tc qdisc add dev eth0 root netem delay 100ms 10ms loss 1%

# Packet corruption
sudo tc qdisc add dev eth0 root netem corrupt 0.1%

# Packet duplication
sudo tc qdisc add dev eth0 root netem duplicate 1%

# Remove
sudo tc qdisc del dev eth0 root
```

---

## 5. Network Namespaces

### Creating Network Namespaces

```bash
# List namespaces
ip netns list

# Create namespace
sudo ip netns add ns1
sudo ip netns add ns2

# Execute command in namespace
sudo ip netns exec ns1 ip link show

# Get shell in namespace
sudo ip netns exec ns1 bash
# Now you're inside namespace ns1
ip link show
exit
```

### Connecting Namespaces with veth

```bash
# Create veth pair
sudo ip link add veth0 type veth peer name veth1

# Move veth1 to namespace
sudo ip link set veth1 netns ns1

# Configure veth0 in default namespace
sudo ip addr add 10.0.0.1/24 dev veth0
sudo ip link set veth0 up

# Configure veth1 in ns1
sudo ip netns exec ns1 ip addr add 10.0.0.2/24 dev veth1
sudo ip netns exec ns1 ip link set veth1 up
sudo ip netns exec ns1 ip link set lo up

# Test connectivity
ping -c 3 10.0.0.2
sudo ip netns exec ns1 ping -c 3 10.0.0.1
```

### Advanced Namespace Configuration

```bash
# Create two connected namespaces
sudo ip netns add red
sudo ip netns add blue

# Create veth pairs
sudo ip link add veth-red type veth peer name veth-blue

# Assign to namespaces
sudo ip link set veth-red netns red
sudo ip link set veth-blue netns blue

# Configure red namespace
sudo ip netns exec red ip addr add 192.168.1.1/24 dev veth-red
sudo ip netns exec red ip link set veth-red up
sudo ip netns exec red ip link set lo up

# Configure blue namespace
sudo ip netns exec blue ip addr add 192.168.1.2/24 dev veth-blue
sudo ip netns exec blue ip link set veth-blue up
sudo ip netns exec blue ip link set lo up

# Test
sudo ip netns exec red ping -c 3 192.168.1.2

# Run services in namespace
sudo ip netns exec red python3 -m http.server 8000 &
sudo ip netns exec blue curl 192.168.1.1:8000
```

### Namespace with Internet Access

```bash
# Create namespace
sudo ip netns add isolated

# Create veth pair
sudo ip link add veth0 type veth peer name veth1

# Move one end to namespace
sudo ip link set veth1 netns isolated

# Configure host side
sudo ip addr add 10.200.1.1/24 dev veth0
sudo ip link set veth0 up

# Configure namespace side
sudo ip netns exec isolated ip addr add 10.200.1.2/24 dev veth1
sudo ip netns exec isolated ip link set veth1 up
sudo ip netns exec isolated ip link set lo up
sudo ip netns exec isolated ip route add default via 10.200.1.1

# Enable NAT
sudo iptables -t nat -A POSTROUTING -s 10.200.1.0/24 -o eth0 -j MASQUERADE
sudo sysctl -w net.ipv4.ip_forward=1

# Test internet access from namespace
sudo ip netns exec isolated ping -c 3 8.8.8.8
sudo ip netns exec isolated curl -I https://google.com
```

---

## 6. Bonding and Bridging

### Network Bonding (Link Aggregation)

```bash
# Install bonding module
sudo modprobe bonding

# Create bond interface
sudo ip link add bond0 type bond mode 802.3ad

# Add slaves
sudo ip link set eth0 down
sudo ip link set eth1 down
sudo ip link set eth0 master bond0
sudo ip link set eth1 master bond0

# Configure bond
sudo ip addr add 192.168.1.10/24 dev bond0
sudo ip link set bond0 up

# View bond status
cat /proc/net/bonding/bond0

# Bonding modes:
# mode=0 (balance-rr): Round-robin
# mode=1 (active-backup): Active-backup
# mode=2 (balance-xor): XOR
# mode=3 (broadcast): Broadcast
# mode=4 (802.3ad): LACP
# mode=5 (balance-tlb): Adaptive transmit load balancing
# mode=6 (balance-alb): Adaptive load balancing
```

### Network Bridging

```bash
# Create bridge
sudo ip link add br0 type bridge

# Add interfaces to bridge
sudo ip link set eth0 master br0
sudo ip link set eth1 master br0

# Configure bridge
sudo ip addr add 192.168.1.10/24 dev br0
sudo ip link set br0 up

# Bring up ports
sudo ip link set eth0 up
sudo ip link set eth1 up

# View bridge
ip link show master br0
bridge link show

# STP (Spanning Tree Protocol)
sudo ip link set br0 type bridge stp_state 1

# View bridge details
bridge -d link show
```

### OVS (Open vSwitch)

```bash
# Install (on Ubuntu)
sudo apt install openvswitch-switch

# Create bridge
sudo ovs-vsctl add-br ovsbr0

# Add ports
sudo ovs-vsctl add-port ovsbr0 eth0
sudo ovs-vsctl add-port ovsbr0 eth1

# Show configuration
sudo ovs-vsctl show

# List bridges
sudo ovs-vsctl list-br

# List ports
sudo ovs-vsctl list-ports ovsbr0

# Delete bridge
sudo ovs-vsctl del-br ovsbr0
```

---

## 7. Performance Optimization

### TCP Tuning

```bash
# Window scaling
sudo sysctl net.ipv4.tcp_window_scaling=1

# Timestamps
sudo sysctl net.ipv4.tcp_timestamps=1

# SACK (Selective Acknowledgment)
sudo sysctl net.ipv4.tcp_sack=1

# Fast retransmit/recovery
sudo sysctl net.ipv4.tcp_fack=1

# TCP congestion control algorithms
sysctl net.ipv4.tcp_available_congestion_control
sysctl net.ipv4.tcp_congestion_control
sudo sysctl -w net.ipv4.tcp_congestion_control=bbr

# TCP keepalive
sudo sysctl net.ipv4.tcp_keepalive_time=600
sudo sysctl net.ipv4.tcp_keepalive_intvl=60
sudo sysctl net.ipv4.tcp_keepalive_probes=3

# SYN cookies (DDoS protection)
sudo sysctl net.ipv4.tcp_syncookies=1

# Connection reuse
sudo sysctl net.ipv4.tcp_tw_reuse=1

# FIN timeout
sudo sysctl net.ipv4.tcp_fin_timeout=15
```

### Buffer Tuning

```bash
# Increase buffer sizes for high-bandwidth networks
sudo sysctl -w net.core.rmem_max=134217728
sudo sysctl -w net.core.wmem_max=134217728
sudo sysctl -w net.ipv4.tcp_rmem="4096 87380 134217728"
sudo sysctl -w net.ipv4.tcp_wmem="4096 65536 134217728"

# Connection backlog
sudo sysctl -w net.core.somaxconn=4096
sudo sysctl -w net.ipv4.tcp_max_syn_backlog=8192

# Device queue
sudo sysctl -w net.core.netdev_max_backlog=5000
```

### NIC Optimization

```bash
# View ring buffer settings
ethtool -g eth0

# Increase ring buffer
sudo ethtool -G eth0 rx 4096 tx 4096

# View offload settings
ethtool -k eth0

# Enable offloads
sudo ethtool -K eth0 tx on rx on tso on gso on gro on

# View driver settings
ethtool -i eth0

# View statistics
ethtool -S eth0

# Speed/duplex
sudo ethtool -s eth0 speed 1000 duplex full autoneg off

# Interrupt coalescing
sudo ethtool -C eth0 rx-usecs 50 tx-usecs 50
```

### IRQ Affinity

```bash
# View IRQ assignments
cat /proc/interrupts

# Get NIC IRQs
grep eth0 /proc/interrupts

# Set IRQ affinity (bind to specific CPU)
echo "2" | sudo tee /proc/irq/<IRQ_NUM>/smp_affinity

# Script to distribute NIC IRQs across CPUs
for irq in $(grep eth0 /proc/interrupts | cut -d: -f1); do
    echo "Setting IRQ $irq"
    echo "$((1 << (irq % $(nproc))))" | sudo tee /proc/irq/$irq/smp_affinity
done
```

### Receive Packet Steering (RPS)

```bash
# Enable RPS
echo "f" | sudo tee /sys/class/net/eth0/queues/rx-0/rps_cpus

# f = 1111 in binary = CPUs 0-3
# View current setting
cat /sys/class/net/eth0/queues/rx-0/rps_cpus
```

---

## 8. Network Troubleshooting

### Connection Issues

```bash
# Test connectivity
ping -c 4 8.8.8.8

# Trace route
traceroute 8.8.8.8
mtr 8.8.8.8  # Better alternative

# DNS resolution
nslookup google.com
dig google.com
host google.com

# Port connectivity
telnet google.com 80
nc -zv google.com 80
timeout 3 bash -c "</dev/tcp/google.com/80" && echo "Port open" || echo "Port closed"
```

### Socket Analysis

```bash
# All sockets
ss -tunapl

# TCP sockets
ss -t

# UDP sockets
ss -u

# Listening sockets
ss -tl

# Established connections
ss -t state established

# Sockets for specific port
ss -t '( dport = :22 or sport = :22 )'

# Memory usage
ss -tm

# Statistics
ss -s
```

### Bandwidth Testing

```bash
# Install iperf3
sudo apt install iperf3

# Server side
iperf3 -s

# Client side
iperf3 -c server_ip

# UDP test
iperf3 -c server_ip -u -b 100M

# Bidirectional test
iperf3 -c server_ip -d

# Multiple streams
iperf3 -c server_ip -P 10

# Reverse mode
iperf3 -c server_ip -R
```

### Packet Loss and Latency

```bash
# Ping statistics
ping -c 100 -i 0.2 8.8.8.8 | tail -3

# MTR (My TraceRoute)
mtr -r -c 100 8.8.8.8

# hping3 (advanced ping)
sudo hping3 -S -p 80 google.com  # SYN ping
sudo hping3 -c 10 -i u1000 8.8.8.8  # 1000 packets/sec
```

### DNS Troubleshooting

```bash
# Query specific DNS server
dig @8.8.8.8 google.com

# Full query trace
dig +trace google.com

# Reverse DNS
dig -x 8.8.8.8

# All records
dig google.com ANY

# Check DNS propagation
for ns in 8.8.8.8 1.1.1.1 208.67.222.222; do
    echo "=== $ns ==="
    dig @$ns google.com +short
done
```

---

## 9. Network Security

### Firewall (iptables)

```bash
# List rules
sudo iptables -L -v -n

# Allow SSH
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Allow HTTP/HTTPS
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Allow established connections
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Drop all other input
sudo iptables -A INPUT -j DROP

# Save rules
sudo iptables-save | sudo tee /etc/iptables/rules.v4

# Restore rules
sudo iptables-restore < /etc/iptables/rules.v4
```

### nftables (Modern Replacement)

```bash
# List rules
sudo nft list ruleset

# Create table
sudo nft add table inet filter

# Add chain
sudo nft add chain inet filter input { type filter hook input priority 0 \; policy drop \; }

# Add rules
sudo nft add rule inet filter input ct state established,related accept
sudo nft add rule inet filter input tcp dport 22 accept
sudo nft add rule inet filter input tcp dport 80 accept

# Save configuration
sudo nft list ruleset > /etc/nftables.conf
```

### Rate Limiting

```bash
# Limit SSH connections (iptables)
sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --set
sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --update --seconds 60 --hitcount 4 -j DROP

# SYN flood protection
sudo iptables -N syn_flood
sudo iptables -A INPUT -p tcp --syn -j syn_flood
sudo iptables -A syn_flood -m limit --limit 1/s --limit-burst 3 -j RETURN
sudo iptables -A syn_flood -j DROP
```

---

## 10. Monitoring and Tools

### netstat (Legacy)

```bash
# All connections
netstat -tunapl

# Routing table
netstat -rn

# Interface statistics
netstat -i

# Continuous monitoring
netstat -c
```

### ss (Modern Replacement)

```bash
# Socket summary
ss -s

# All TCP
ss -ta

# Listening ports
ss -tln

# Process info
ss -tlnp

# Detailed info
ss -ti

# Memory
ss -tm
```

### nload - Bandwidth Monitor

```bash
# Install
sudo apt install nload

# Monitor
nload eth0

# All interfaces
nload
```

### iftop - Realtime Bandwidth

```bash
# Install
sudo apt install iftop

# Monitor interface
sudo iftop -i eth0

# Show ports
sudo iftop -P

# No DNS resolution
sudo iftop -n
```

### nethogs - Per-Process Bandwidth

```bash
# Install
sudo apt install nethogs

# Monitor
sudo nethogs

# Specific interface
sudo nethogs eth0
```

---

## Hands-On Labs

### Lab 1: Packet Analysis

```bash
mkdir -p ~/network-labs/packet-analysis && cd ~/network-labs/packet-analysis

# Capture HTTP traffic
sudo tcpdump -i any -w http.pcap 'port 80' &
TCPDUMP_PID=$!

# Generate traffic
curl http://example.com

# Stop capture
sleep 2
sudo kill $TCPDUMP_PID

# Analyze
tcpdump -r http.pcap -A
tcpdump -r http.pcap -n | head -20

# Save analysis
tcpdump -r http.pcap -n > analysis.txt
```

---

### Lab 2: QoS with Traffic Control

```bash
# Test baseline speed
ping -c 10 8.8.8.8

# Add delay
sudo tc qdisc add dev eth0 root netem delay 100ms

# Test with delay
ping -c 10 8.8.8.8

# Add packet loss
sudo tc qdisc change dev eth0 root netem delay 100ms loss 5%

# Test with delay and loss
ping -c 20 8.8.8.8

# Remove qdisc
sudo tc qdisc del dev eth0 root

# Verify removal
ping -c 10 8.8.8.8
```

---

### Lab 3: Network Namespace Isolation

```bash
mkdir -p ~/network-labs/namespaces && cd ~/network-labs/namespaces

# Create script
cat > namespace_test.sh << 'EOF'
#!/bin/bash
set -e

# Cleanup
sudo ip netns del test1 2>/dev/null || true
sudo ip link del veth0 2>/dev/null || true

# Create namespace
sudo ip netns add test1

# Create veth pair
sudo ip link add veth0 type veth peer name veth1

# Move veth1 to namespace
sudo ip link set veth1 netns test1

# Configure veth0
sudo ip addr add 10.1.1.1/24 dev veth0
sudo ip link set veth0 up

# Configure veth1 in namespace
sudo ip netns exec test1 ip addr add 10.1.1.2/24 dev veth1
sudo ip netns exec test1 ip link set veth1 up
sudo ip netns exec test1 ip link set lo up

# Test connectivity
echo "=== Testing connectivity ==="
ping -c 3 10.1.1.2

echo
echo "=== Default namespace interfaces ==="
ip addr show | grep -E 'inet |^[0-9]:'

echo
echo "=== test1 namespace interfaces ==="
sudo ip netns exec test1 ip addr show | grep -E 'inet |^[0-9]:'

echo
echo "=== Run command in namespace ==="
sudo ip netns exec test1 hostname
EOF

chmod +x namespace_test.sh
./namespace_test.sh
```

---

### Lab 4: TCP Performance Tuning

```bash
mkdir -p ~/network-labs/tcp-tuning && cd ~/network-labs/tcp-tuning

# Create tuning script
cat > tune_tcp.sh << 'EOF'
#!/bin/bash

echo "=== Current TCP Settings ==="
sysctl net.ipv4.tcp_window_scaling
sysctl net.ipv4.tcp_timestamps
sysctl net.ipv4.tcp_sack
sysctl net.core.rmem_max
sysctl net.core.wmem_max
sysctl net.ipv4.tcp_congestion_control

echo
echo "=== Applying Optimizations ==="

# High-performance settings
sudo sysctl -w net.ipv4.tcp_window_scaling=1
sudo sysctl -w net.ipv4.tcp_timestamps=1
sudo sysctl -w net.ipv4.tcp_sack=1
sudo sysctl -w net.core.rmem_max=134217728
sudo sysctl -w net.core.wmem_max=134217728
sudo sysctl -w net.ipv4.tcp_rmem="4096 87380 134217728"
sudo sysctl -w net.ipv4.tcp_wmem="4096 65536 134217728"

echo "Optimizations applied!"
echo
echo "=== Testing with iperf3 ==="
echo "Start iperf3 server on another machine: iperf3 -s"
echo "Then run: iperf3 -c <server_ip>"
EOF

chmod +x tune_tcp.sh
./tune_tcp.sh
```

---

### Lab 5: Network Troubleshooting Toolkit

```bash
mkdir -p ~/network-labs/troubleshooting && cd ~/network-labs/troubleshooting

cat > network_check.sh << 'EOF'
#!/bin/bash

TARGET="${1:-8.8.8.8}"

echo "=== Network Troubleshooting Report ==="
echo "Target: $TARGET"
echo "Date: $(date)"
echo

echo "=== Interface Status ==="
ip -br addr show
echo

echo "=== Routing Table ==="
ip route show
echo

echo "=== DNS Resolution ==="
host $TARGET 2>/dev/null || echo "DNS lookup failed"
echo

echo "=== Ping Test ==="
ping -c 4 $TARGET 2>&1 | tail -3
echo

echo "=== Traceroute ==="
traceroute -m 10 $TARGET 2>&1 | head -15
echo

echo "=== Active Connections ==="
ss -s
echo

echo "=== Listening Services ==="
ss -tln | head -10
echo

echo "=== Firewall Rules ==="
sudo iptables -L -n | head -20 || echo "Cannot read iptables"
EOF

chmod +x network_check.sh
./network_check.sh
```

---

## Knowledge Check

1. What are the main layers of the Linux network stack?
2. How do you capture packets on port 80 with tcpdump?
3. What is policy-based routing?
4. What are the main uses of traffic control (tc)?
5. How do you create a network namespace?
6. What is the difference between bonding and bridging?
7. Which TCP congestion control algorithm is recommended for high-bandwidth networks?
8. How do you increase socket buffer sizes?
9. What is the difference between ss and netstat?
10. How do you test bandwidth between two systems?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. Physical, Link, Network (IP), Transport (TCP/UDP), Application (Sockets)

2. `sudo tcpdump -i any port 80`

3. Routing decisions based on criteria other than destination IP (source IP, interface, firewall marks)

4. Bandwidth limiting, QoS, packet delay/loss simulation, traffic shaping

5. `sudo ip netns add <name>`

6. Bonding: combines interfaces for redundancy/bandwidth (single logical interface). Bridging: connects interfaces at layer 2 (like a switch)

7. BBR (Bottleneck Bandwidth and RTT)

8. `sudo sysctl -w net.core.rmem_max=<bytes>` and `sudo sysctl -w net.core.wmem_max=<bytes>`

9. ss is faster, more modern, shows more details. netstat is legacy but still widely known

10. Use iperf3: Server: `iperf3 -s`, Client: `iperf3 -c <server_ip>`

</details>

---

## Advanced Challenges

1. **Custom QoS**: Implement HTB-based QoS prioritizing SSH over HTTP over everything else.

2. **Container Networking**: Build isolated network namespaces for containers with NAT.

3. **Performance Benchmark**: Compare TCP performance with different congestion control algorithms.

4. **Network Security**: Create a comprehensive firewall ruleset with rate limiting.

5. **Distributed Monitoring**: Build a network monitoring system collecting metrics from multiple interfaces.

---

## Additional Resources

- [Linux Advanced Routing & Traffic Control HOWTO](https://lartc.org/)
- [TCP/IP Illustrated](https://www.amazon.com/TCP-Illustrated-Vol-Addison-Wesley-Professional/dp/0201633469)
- [Wireshark Documentation](https://www.wireshark.org/docs/)
- [Red Hat Performance Tuning Guide](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/7/html/performance_tuning_guide/)
- man pages: tc, ip, iptables, tcpdump, ss

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Understand Linux network stack architecture
- [ ] Capture and analyze packets with tcpdump
- [ ] Configure advanced routing and policy-based routing
- [ ] Implement QoS with traffic control
- [ ] Create and manage network namespaces
- [ ] Configure bonding and bridging
- [ ] Optimize TCP/IP stack performance
- [ ] Troubleshoot network connectivity issues
- [ ] Implement basic network security
- [ ] Use network monitoring tools effectively

---

**Next Module**: [Module 13 - Device Drivers & Hardware](../13-device-drivers/README.md)

---

*Last Updated: March 11, 2026*
