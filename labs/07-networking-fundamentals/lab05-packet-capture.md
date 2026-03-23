# Lab 05: Packet Capture and Analysis

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn how to capture and analyze network packets using `tcpdump` and `Wireshark`. You'll understand packet structure, filter traffic, and troubleshoot network issues at the packet level.

## Prerequisites
- Completion of Labs 01-04
- Understanding of TCP/IP protocols
- Basic knowledge of network headers
- Root or sudo access

## Part 1: Introduction to tcpdump

### 1.1 Install and Basic Usage

```bash
# Install tcpdump
sudo apt update
sudo apt install tcpdump

# Check version
tcpdump --version

# List available interfaces
tcpdump -D

# Basic capture (Ctrl+C to stop)
sudo tcpdump

# Capture on specific interface
sudo tcpdump -i eth0

# Limit number of packets
sudo tcpdump -c 10
```

**Question:** What interfaces are available for packet capture on your system?

### 1.2 Basic Capture Options

```bash
# Don't resolve hostnames (faster)
sudo tcpdump -n

# Don't resolve hostnames or port names
sudo tcpdump -nn

# Show more packet details
sudo tcpdump -v
sudo tcpdump -vv
sudo tcpdump -vvv

# Show packet data in ASCII
sudo tcpdump -A

# Show packet data in hex and ASCII
sudo tcpdump -X

# Combine options
sudo tcpdump -i eth0 -nn -vv -c 20
```

### 1.3 Capture to File

```bash
# Save capture to file
sudo tcpdump -i eth0 -w capture.pcap

# Save specific number of packets
sudo tcpdump -i eth0 -c 1000 -w capture.pcap

# Read from capture file
sudo tcpdump -r capture.pcap

# Read with detail
sudo tcpdump -r capture.pcap -nn -vv

# Create rotating captures (each 10MB)
sudo tcpdump -i eth0 -w capture.pcap -C 10

# Create time-based captures (60 seconds each)
sudo tcpdump -i eth0 -w capture.pcap -G 60
```

## Part 2: Filtering Traffic

### 2.1 Host Filtering

```bash
# Capture traffic to/from specific host
sudo tcpdump -i eth0 host 192.168.1.100

# Traffic from specific host
sudo tcpdump -i eth0 src host 192.168.1.100

# Traffic to specific host
sudo tcpdump -i eth0 dst host 192.168.1.100

# Exclude specific host
sudo tcpdump -i eth0 not host 192.168.1.100

# Multiple hosts
sudo tcpdump -i eth0 host 192.168.1.100 or host 192.168.1.101
```

### 2.2 Network Filtering

```bash
# Capture traffic for entire network
sudo tcpdump -i eth0 net 192.168.1.0/24

# Source network
sudo tcpdump -i eth0 src net 192.168.1.0/24

# Destination network
sudo tcpdump -i eth0 dst net 192.168.1.0/24

# Exclude network
sudo tcpdump -i eth0 not net 192.168.1.0/24
```

### 2.3 Port Filtering

```bash
# Specific port
sudo tcpdump -i eth0 port 80

# Source port
sudo tcpdump -i eth0 src port 80

# Destination port
sudo tcpdump -i eth0 dst port 80

# Port range
sudo tcpdump -i eth0 portrange 8000-9000

# Multiple ports
sudo tcpdump -i eth0 port 80 or port 443

# Exclude port
sudo tcpdump -i eth0 not port 22
```

**Question:** How would you capture only HTTP and HTTPS traffic?

### 2.4 Protocol Filtering

```bash
# TCP traffic only
sudo tcpdump -i eth0 tcp

# UDP traffic only
sudo tcpdump -i eth0 udp

# ICMP traffic only (ping)
sudo tcpdump -i eth0 icmp

# ARP traffic
sudo tcpdump -i eth0 arp

# IPv6 traffic
sudo tcpdump -i eth0 ip6

# Specific protocol number
sudo tcpdump -i eth0 proto 47  # GRE protocol
```

### 2.5 Complex Filters

```bash
# TCP traffic to port 80 from specific host
sudo tcpdump -i eth0 'tcp port 80 and src host 192.168.1.100'

# HTTP traffic not from local network
sudo tcpdump -i eth0 'tcp port 80 and not src net 192.168.1.0/24'

# All traffic except SSH and DNS
sudo tcpdump -i eth0 'not (port 22 or port 53)'

# SYN packets (TCP connection attempts)
sudo tcpdump -i eth0 'tcp[tcpflags] & tcp-syn != 0'

# TCP packets with RST flag
sudo tcpdump -i eth0 'tcp[tcpflags] & tcp-rst != 0'
```

## Part 3: Advanced Filtering

### 3.1 TCP Flag Filtering

```bash
# SYN packets only
sudo tcpdump -i eth0 'tcp[13] & 2 != 0'

# SYN-ACK packets
sudo tcpdump -i eth0 'tcp[13] & 18 = 18'

# FIN packets
sudo tcpdump -i eth0 'tcp[13] & 1 != 0'

# PSH-ACK packets (data transfer)
sudo tcpdump -i eth0 'tcp[13] & 24 = 24'

# All TCP flags set (XMAS scan)
sudo tcpdump -i eth0 'tcp[13] = 63'

# No flags set (NULL scan)
sudo tcpdump -i eth0 'tcp[13] = 0'
```

### 3.2 Payload Filtering

```bash
# HTTP GET requests
sudo tcpdump -i eth0 -A 'tcp port 80 and tcp[((tcp[12:1] & 0xf0) >> 2):4] = 0x47455420'

# HTTP POST requests
sudo tcpdump -i eth0 -A 'tcp port 80 and tcp[((tcp[12:1] & 0xf0) >> 2):4] = 0x504F5354'

# Packets containing  specific string (e.g., "password")
sudo tcpdump -i eth0 -A 'tcp and (tcp[((tcp[12:1] & 0xf0) >> 2)] & 0xff000000) = 0x70000000'

# DNS queries
sudo tcpdump -i eth0 -nn 'udp port 53'

# DNS responses
sudo tcpdump -i eth0 -nn 'udp port 53 and udp[10] & 0x80 = 0x80'
```

### 3.3 Size-Based Filtering

```bash
# Packets larger than 1000 bytes
sudo tcpdump -i eth0 greater 1000

# Packets smaller than 100 bytes
sudo tcpdump -i eth0 less 100

# Specific size
sudo tcpdump -i eth0 len = 60

# Jumbo frames
sudo tcpdump -i eth0 greater 1500
```

### 3.4 Time-Based Filtering

When reading from file:

```bash
# Packets after specific timestamp
sudo tcpdump -r capture.pcap 'greater 2024-01-01 00:00:00'

# Recent packets (last 60 seconds when capturing)
sudo tcpdump -i eth0 -tttt -c 100

# With microsecond precision
sudo tcpdump -i eth0 -ttttt
```

## Part 4: Reading Packet Output

### 4.1 Understanding TCP Output

Sample output:
```
12:34:56.789012 IP 192.168.1.100.54321 > 93.184.216.34.80: Flags [S], seq 123456789, win 65535, length 0
```

Breaking it down:
- `12:34:56.789012` - Timestamp
- `IP` - Protocol
- `192.168.1.100.54321` - Source IP:port
- `93.184.216.34.80` - Destination IP:port
- `Flags [S]` - TCP SYN flag
- `seq 123456789` - Sequence number
- `win 65535` - Window size
- `length 0` - Payload length

```bash
# Capture and examine TCP three-way handshake
sudo tcpdump -i eth0 -nn 'host google.com and tcp port 80' -c 3 &
sleep 1
curl http://google.com > /dev/null 2>&1
```

**Question:** Can you identify the SYN, SYN-ACK, and ACK packets in the handshake?

### 4.2 Understanding UDP Output

```bash
# Capture DNS query
sudo tcpdump -i eth0 -nn 'udp port 53' -c 2 &
sleep 1
nslookup google.com
```

Sample output:
```
12:34:56.789012 IP 192.168.1.100.54321 > 8.8.8.8.53: UDP, length 28
```

### 4.3 Understanding ICMP Output

```bash
# Capture ping
sudo tcpdump -i eth0 -nn icmp -c 4 &
sleep 1
ping -c 2 8.8.8.8
```

Sample output:
```
12:34:56.789012 IP 192.168.1.100 > 8.8.8.8: ICMP echo request, id 1234, seq 1, length 64
12:34:56.790012 IP 8.8.8.8 > 192.168.1.100: ICMP echo reply, id 1234, seq 1, length 64
```

## Part 5: Wireshark

### 5.1 Install Wireshark

```bash
# Install Wireshark (GUI version)
sudo apt update
sudo apt install wireshark

# Allow non-root users to capture packets
sudo dpkg-reconfigure wireshark-common  # Select "Yes"
sudo usermod -aG wireshark $USER

# Re-login or use:
newgrp wireshark

# For command-line version only
sudo apt install tshark
```

### 5.2 Using tshark (Command-Line Wireshark)

```bash
# Basic capture
tshark -i eth0

# Capture specific number of packets
tshark -i eth0 -c 100

# Save to file
tshark -i eth0 -w capture.pcapng

# Read from file
tshark -r capture.pcapng

# Display filters (similar to Wireshark)
tshark -i eth0 -f "tcp port 80"

# Show only specific fields
tshark -i eth0 -T fields -e ip.src -e ip.dst -e tcp.port

# Protocol statistics
tshark -r capture.pcapng -q -z io,phs
```

### 5.3 Display Filters in tshark

```bash
# HTTP traffic
tshark -r capture.pcapng -Y 'http'

# Specific IP
tshark -r capture.pcapng -Y 'ip.addr == 192.168.1.100'

# Specific port
tshark -r capture.pcapng -Y 'tcp.port == 80'

# TCP errors (retransmissions)
tshark -r capture.pcapng -Y 'tcp.analysis.retransmission'

# Slow responses
tshark -r capture.pcapng -Y 'http.time > 1'

# Export HTTP objects
tshark -r capture.pcapng --export-objects http,/tmp/http-objects
```

### 5.4 Protocol Analysis

```bash
# HTTP statistics
tshark -r capture.pcapng -q -z http,tree

# DNS statistics
tshark -r capture.pcapng -q -z dns,tree

# Conversation statistics
tshark -r capture.pcapng -q -z conv,tcp

# I/O statistics
tshark -r capture.pcapng -q -z io,stat,1

# Protocol hierarchy
tshark -r capture.pcapng -q -z io,phs
```

## Part 6: Practical Scenarios

### 6.1 Troubleshooting Connectivity

Diagnose connection issues:

```bash
# Capture connection attempts to web server
sudo tcpdump -i eth0 -nn 'host 93.184.216.34 and tcp port 80' -w web-debug.pcap

# In another terminal
curl http://93.184.216.34

# Analyze the capture
tshark -r web-debug.pcap -V

# Look for:
# - SYN sent but no SYN-ACK? (firewall/routing issue)
# - RST received? (port not listening)
# - Multiple retransmissions? (network issues)
```

### 6.2 Analyzing Slow Connections

```bash
# Capture traffic to slow server
sudo tcpdump -i eth0 -nn 'host slowserver.com' -w slow.pcap

# Analyze timing
tshark -r slow.pcap -T fields -e frame.number -e frame.time_relative \
    -e ip.src -e ip.dst -e tcp.analysis.ack_rtt

# Look for high RTT values or retransmissions
tshark -r slow.pcap -Y 'tcp.analysis.retransmission or tcp.analysis.fast_retransmission'
```

### 6.3 Security Analysis

```bash
# Detect port scans
sudo tcpdump -i eth0 -nn 'tcp[tcpflags] & (tcp-syn) != 0 and tcp[tcpflags] & (tcp-ack) = 0' \
    -w scan-detect.pcap

# Analyze source IPs hitting multiple ports
tshark -r scan-detect.pcap -T fields -e ip.src -e tcp.dstport | \
    sort | uniq -c | sort -rn

# Detect ARP spoofing
sudo tcpdump -i eth0 -nn arp -w arp-monitor.pcap

# Look for duplicate IPs
tshark -r arp-monitor.pcap -Y 'arp.opcode == 2' -T fields -e arp.src.proto_ipv4 -e arp.src.hw_mac | \
    sort | uniq -c
```

## Part 7: Best Practices

### 7.1 Efficient Capturing

```bash
# Capture only headers (first 96 bytes) to reduce file size
sudo tcpdump -i eth0 -s 96 -w headers.pcap

# Capture full packets (default is 262144 bytes)
sudo tcpdump -i eth0 -s 0 -w full.pcap

# Ring buffer: keep last 10 files of 100MB each
sudo tcpdump -i eth0 -w capture.pcap -C 100 -W 10

# Don't put interface in promiscuous mode
sudo tcpdump -i eth0 -p
```

### 7.2 Rotating Captures

Create a script for continuous capture:

```bash
#!/bin/bash
# continuous-capture.sh

INTERFACE="eth0"
OUTDIR="/var/captures"
PREFIX="capture"
SIZE_MB=100
FILES=50

mkdir -p "$OUTDIR"

sudo tcpdump -i "$INTERFACE" -nn -w "$OUTDIR/$PREFIX.pcap" \
    -C "$SIZE_MB" -W "$FILES" -Z root
```

### 7.3 Privacy Considerations

```bash
# Anonymize IP addresses in capture
tcpdump -r original.pcap -w - | tcprewrite --seed=42 --pnat=192.168.0.0/16:10.0.0.0/16 \
    -o anonymized.pcap

# Strip payload, keep headers only
tcprewrite --mtu=60 --mtu-trunc -i original.pcap -o headers-only.pcap

# Delete capture files securely
shred -vfz -n 10 sensitive.pcap
```

## Challenge Exercises

### Challenge 1: HTTP Session Analyzer

Create a tool to analyze HTTP sessions from a capture:

**Task:**
1. Capture HTTP traffic
2. Extract all HTTP requests and responses  
3. Match requests with responses
4. Calculate response times
5. Generate report

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# http-analyzer.sh

CAPTURE_FILE="$1"

if [ -z "$CAPTURE_FILE" ]; then
    echo "Usage: $0 <capture.pcap>"
    exit 1
fi

echo "=== HTTP Analysis Report ==="
echo ""

# Total HTTP requests
TOTAL_REQ=$(tshark -r "$CAPTURE_FILE" -Y 'http.request' -T fields -e frame.number | wc -l)
echo "Total HTTP Requests: $TOTAL_REQ"

# Total HTTP responses
TOTAL_RESP=$(tshark -r "$CAPTURE_FILE" -Y 'http.response' -T fields -e frame.number | wc -l)
echo "Total HTTP Responses: $TOTAL_RESP"

echo ""
echo "=== HTTP Methods ==="
tshark -r "$CAPTURE_FILE" -Y 'http.request.method' -T fields -e http.request.method | \
    sort | uniq -c | sort -rn

echo ""
echo "=== Response Codes ==="
tshark -r "$CAPTURE_FILE" -Y 'http.response.code' -T fields -e http.response.code | \
    sort | uniq -c | sort -rn

echo ""
echo "=== Top Requested URLs ==="
tshark -r "$CAPTURE_FILE" -Y 'http.request.uri' -T fields -e http.host -e http.request.uri | \
    awk '{print $1$2}' | sort | uniq -c | sort -rn | head -10

echo ""
echo "=== User Agents ==="
tshark -r "$CAPTURE_FILE" -Y 'http.user_agent' -T fields -e http.user_agent | \
    sort | uniq -c | sort -rn | head -5

echo ""
echo "=== Slow Requests (>1 second) ==="
tshark -r "$CAPTURE_FILE" -Y 'http.time > 1' -T fields \
    -e frame.number -e http.request.method -e http.host -e http.request.uri -e http.time | \
    head -10
```

Usage:
```bash
# Capture some HTTP traffic first
sudo tcpdump -i eth0 -w http-test.pcap tcp port 80 &
sleep 2
curl http://example.com
curl http://google.com
sudo pkill tcpdump

# Analyze
chmod +x http-analyzer.sh
./http-analyzer.sh http-test.pcap
```
</details>

### Challenge 2: Network Baseline Profiler

Build a tool that creates a traffic baseline:

**Task:**
1. Capture traffic for specified duration
2. Analyze protocols used
3. Identify top talkers
4. Detect unusual patterns
5. Generate visual report

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# network-profiler.sh

INTERFACE="${1:-eth0}"
DURATION="${2:-60}"
OUTPUT_DIR="network-profile-$(date +%Y%m%d-%H%M%S)"

mkdir -p "$OUTPUT_DIR"
CAPTURE="$OUTPUT_DIR/capture.pcap"

echo "Capturing traffic on $INTERFACE for $DURATION seconds..."
sudo timeout "$DURATION" tcpdump -i "$INTERFACE" -w "$CAPTURE" -nn 2>/dev/null

echo "Analyzing capture..."

# Protocol distribution
echo "=== Protocol Distribution ===" > "$OUTPUT_DIR/report.txt"
tshark -r "$CAPTURE" -q -z io,phs >> "$OUTPUT_DIR/report.txt"

echo "" >> "$OUTPUT_DIR/report.txt"
echo "=== Top Talkers (by packets) ===" >> "$OUTPUT_DIR/report.txt"
tshark -r "$CAPTURE" -T fields -e ip.src | sort | uniq -c | sort -rn | head -10 >> "$OUTPUT_DIR/report.txt"

echo "" >> "$OUTPUT_DIR/report.txt"
echo "=== Top Destinations ===" >> "$OUTPUT_DIR/report.txt"
tshark -r "$CAPTURE" -T fields -e ip.dst | sort | uniq -c | sort -rn | head -10 >> "$OUTPUT_DIR/report.txt"

echo "" >> "$OUTPUT_DIR/report.txt"
echo "=== Top Ports ===" >> "$OUTPUT_DIR/report.txt"
tshark -r "$CAPTURE" -T fields -e tcp.port -e udp.port | tr '\t' '\n' | grep -v '^$' | \
    sort | uniq -c | sort -rn | head -10 >> "$OUTPUT_DIR/report.txt"

echo "" >> "$OUTPUT_DIR/report.txt"
echo "=== TCP Conversations ===" >> "$OUTPUT_DIR/report.txt"
tshark -r "$CAPTURE" -q -z conv,tcp | head -20 >> "$OUTPUT_DIR/report.txt"

echo "" >> "$OUTPUT_DIR/report.txt"
echo "=== Bandwidth Statistics (1-second intervals) ===" >> "$OUTPUT_DIR/report.txt"
tshark -r "$CAPTURE" -q -z io,stat,1 >> "$OUTPUT_DIR/report.txt"

# Export statistics to CSV
tshark -r "$CAPTURE" -T fields -e frame.time -e ip.src -e ip.dst -e frame.len -e ip.proto \
    > "$OUTPUT_DIR/traffic.csv"

echo ""
echo "Profile generated in: $OUTPUT_DIR"
cat "$OUTPUT_DIR/report.txt"
```

Usage:
```bash
chmod +x network-profiler.sh
./network-profiler.sh eth0 120  # Profile eth0 for 120 seconds
```
</details>

### Challenge 3: Packet-Level Firewall Logger

Create a packet sniffer that logs and alerts on specific traffic patterns:

**Task:**
1. Monitor for specific packet patterns
2. Log suspicious activity
3. Alert on threshold violations
4. Generate real-time reports

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# packet-firewall-logger.sh

INTERFACE="eth0"
LOGFILE="/var/log/packet-firewall.log"
ALERT_FILE="/var/log/packet-alerts.log"
SYN_THRESHOLD=100  # SYN packets per minute per IP

declare -A syn_count
MINUTE_MARKER=$(date +%M)

# Function to log packet
log_packet() {
    local timestamp="$1"
    local src="$2"
    local dst="$3"
    local proto="$4"
    local info="$5"
    
    echo "[$timestamp] $proto: $src -> $dst | $info" >> "$LOGFILE"
}

# Function to check SYN flood
check_syn_flood() {
    local src_ip="$1"
    local current_minute=$(date +%M)
    
    # Reset counters each minute
    if [ "$current_minute" != "$MINUTE_MARKER" ]; then
        syn_count=()
        MINUTE_MARKER="$current_minute"
    fi
    
    # Increment counter
    ((syn_count[$src_ip]++))
    
    # Check threshold
    if [ "${syn_count[$src_ip]}" -gt "$SYN_THRESHOLD" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ALERT: Possible SYN flood from $src_ip (${syn_count[$src_ip]} SYNs this minute)" | \
            tee -a "$ALERT_FILE"
        syn_count[$src_ip]=0  # Reset to avoid spam
    fi
}

echo "Starting packet firewall logger on $INTERFACE..."
echo "Logs: $LOGFILE"
echo  "Alerts: $ALERT_FILE"

# Monitor packets
sudo tcpdump -i "$INTERFACE" -nn -l 2>/dev/null | while read line; do
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Parse tcpdump output
    if echo "$line" | grep -q "Flags \[S\]"; then
        # SYN packet detected
        src_ip=$(echo "$line" | awk '{print $3}' | cut -d. -f1-4)
        dst_ip=$(echo "$line" | awk '{print $5}' | cut -d. -f1-4 | tr -d ':')
        src_port=$(echo "$line" | awk '{print $3}' | cut -d. -f5)
        dst_port=$(echo "$line" | awk '{print $5}' | cut -d. -f5 | tr -d ':')
        
        log_packet "$timestamp" "$src_ip:$src_port" "$dst_ip:$dst_port" "TCP" "SYN"
        check_syn_flood "$src_ip"
    fi
    
    # Add more pattern checks as needed...
done
```

Usage:
```bash
chmod +x packet-firewall-logger.sh
sudo ./packet-firewall-logger.sh &
tail -f /var/log/packet-firewall.log
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Capture packets with tcpdump on any interface
- [ ] Save captures to files and read them back
- [ ] Filter traffic by host, port, network, and protocol
- [ ] Use complex boolean filters (and, or, not)
- [ ] Capture and analyze TCP handshakes
- [ ] Identify and filter by TCP flags
- [ ] Use tshark for command-line analysis
- [ ] Apply Wireshark display filters
- [ ] Extract protocol statistics from captures
- [ ] Troubleshoot connectivity using packet analysis
- [ ] Detect anomalous traffic patterns
- [ ] Create rotating packet captures

## Quick Reference

```bash
# Basic tcpdump
sudo tcpdump -i INTERFACE          # Capture on interface
sudo tcpdump -nn                   # Don't resolve names
sudo tcpdump -w file.pcap          # Write to file
sudo tcpdump -r file.pcap          # Read from file
sudo tcpdump -c 100                # Capture 100 packets

# Filters
sudo tcpdump host 192.168.1.1      # Specific host
sudo tcpdump port 80               # Specific port
sudo tcpdump net 192.168.1.0/24    # Network
sudo tcpdump tcp                   # Protocol
sudo tcpdump 'tcp port 80 and host 192.168.1.1'  # Complex

# TCP flags
sudo tcpdump 'tcp[13] & 2 != 0'    # SYN packets
sudo tcpdump 'tcp[13] & 1 != 0'    # FIN packets
sudo tcpdump 'tcp[13] & 4 != 0'    # RST packets

# tshark
tshark -i eth0                     # Live capture
tshark -r file.pcap                # Read file
tshark -Y 'http'                   # Display filter
tshark -T fields -e ip.src         # Specific fields
tshark -q -z io,phs                # Protocol stats

# Rotating captures
sudo tcpdump -w capture.pcap -C 100 -W 10  # 10 files of 100MB each
```

## Cleanup

```bash
# Remove capture files
rm -f *.pcap *.pcapng

# Stop any running background captures
sudo pkill tcpdump
sudo pkill tshark

# Remove test directories
rm -rf network-profile-*

# Clear logs (optional)
sudo truncate -s 0 /var/log/packet-firewall.log
sudo truncate -s 0 /var/log/packet-alerts.log
```

## Additional Resources

- `man tcpdump` - Comprehensive tcpdump manual
- `man tcpslice` - Extract parts of packet traces
- [tcpdump Tutorial](https://danielmiessler.com/study/tcpdump/)
- [Wireshark Display Filter Reference](https://www.wireshark.org/docs/dfref/)
- [Berkeley Packet Filter (BPF) Syntax](https://www.tcpdump.org/manpages/pcap-filter.7.html)
- Understanding common TCP/IP attack patterns in packet captures

---

**Module Complete!** Return to [Module 07 Overview](../07-networking-fundamentals/README.md)
