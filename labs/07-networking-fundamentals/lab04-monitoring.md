# Lab 04: Network Monitoring and Analysis

**Estimated Time:** 70 minutes

## Objective
In this lab, you will learn how to monitor network connections, analyze network traffic, and troubleshoot network issues using tools like `ss`, `netstat`, `lsof`, and various network monitoring utilities.

## Prerequisites
- Completion of Labs 01-03
- Basic understanding of TCP/IP, ports, and sockets
- Root or sudo access
- Network connectivity

## Part 1: Socket Statistics with ss

### 1.1 Introduction to ss

The `ss` (socket statistics) command is the modern replacement for `netstat`:

```bash
# Display all sockets
ss

# Display all TCP sockets
ss -t

# Display all UDP sockets
ss -u

# Display all listening sockets
ss -l

# Combine options: all TCP listening sockets
ss -tl

# Include numeric ports (don't resolve service names)
ss -tln

# Show all established connections
ss -tn state established
```

**Question:** How many TCP connections are currently established on your system?

### 1.2 Detailed Socket Information

Get comprehensive socket details:

```bash
# Show process information
ss -tlnp

# Show extended  information
ss -e

# Show socket memory usage
ss -m

# Show timer information
ss -o

# Combine all options
ss -tlnpemo
```

### 1.3 Filtering Connections

Filter by port, address, or state:

```bash
# Show connections on port 22 (SSH)
ss -tn sport = :22

# Show connections to port 80
ss -tn dport = :80

# Show connections from specific IP
ss -tn src 192.168.1.0/24

# Show connections to specific IP
ss -tn dst 8.8.8.8

# Multiple conditions
ss -tn '( sport = :22 or sport = :80 )'

# Show listening sockets on ports 1-1024
ss -tln sport lt :1024
```

**Question:** Which processes are listening on privileged ports (1-1024)?

### 1.4 Connection States

Examine different TCP states:

```bash
# All possible states
ss -t state all

# Established connections
ss -t state established

# Listening sockets
ss -t state listening

# Time-wait state
ss -t state time-wait

# Multiple states
ss -t state established state syn-sent state syn-recv

# Exclude certain states
ss -t exclude established
```

## Part 2: Network Statistics

### 2.1 Protocol Statistics

View detailed protocol statistics:

```bash
# Display summary statistics
ss -s

# Network statistics with netstat
netstat -s

# Specific protocol stats
netstat -st  # TCP
netstat -su  # UDP
netstat -si  # Interface statistics
```

### 2.2 Analyze Statistics

```bash
# Check for errors and drops
netstat -i

# Watch interface statistics
watch -n 1 'netstat -i'

# Detailed interface stats with ip
ip -s link

# Even more detailed stats
ip -s -s link show eth0
```

**Question:** Are there any packet drops or errors on your network interfaces?

### 2.3 Monitoring Connection Count

Track the number of connections:

```bash
# Count connections by state
ss -tan | awk '{print $1}' | sort | uniq -c

# Count connections per IP
ss -tn | awk '{print $5}' | cut -d: -f1 | sort | uniq -c | sort -rn

# Watch connection counts
watch -n 2 'ss -s'
```

## Part 3: Using netstat (Legacy)

### 3.1 Basic netstat Usage

While `ss` is preferred, `netstat` is still widely used:

```bash
# Install if not present
sudo apt install net-tools

# All listening TCP ports
netstat -tln

# All listening UDP ports
netstat -uln

# All listening sockets (TCP and UDP)
netstat -tuln

# Show programs
netstat -tulnp

# Show all connections
netstat -tuna
```

### 3.2 Routing and Interface Info

```bash
# Display routing table
netstat -rn

# Interface statistics
netstat -i

# Continuous interface monitor
netstat -ic

# Multicast group memberships
netstat -gn
```

### 3.3 Network Timers

```bash
# Show timers
netstat -to

# Show all with PID and timers
netstat -tunpo
```

## Part 4: Process and Network Connections

### 4.1 Using lsof for Network Analysis

`lsof` (list open files) can show network connections per process:

```bash
# Install if needed
sudo apt install lsof

# Show all network connections
sudo lsof -i

# Show specific protocol
sudo lsof -i tcp
sudo lsof -i udp

# Show specific port
sudo lsof -i :80
sudo lsof -i :22

# Show connections for specific IP
sudo lsof -i @192.168.1.100

# Combine criteria
sudo lsof -i tcp:22

# Show by process
sudo lsof -c ssh
sudo lsof -c firefox
```

**Question:** What network connections is your web browser currently using?

### 4.2 Process Network Activity

Monitor specific processes:

```bash
# Find process using a port
sudo lsof -i :8080

# Find all files opened by a specific process
sudo lsof -p <PID>

# Network files for specific user
sudo lsof -u username -i

# Show connections with repeat
sudo lsof -i -r 2  # Repeat every 2 seconds
```

### 4.3 Finding Port Usage

Determine what's using a port:

```bash
# Method 1: lsof
sudo lsof -i :80

# Method 2: ss
ss -tlnp | grep :80

# Method 3: netstat
sudo netstat -tlnp | grep :80

# Method 4: fuser
sudo fuser 80/tcp
```

## Part 5: Bandwidth Monitoring

### 5.1 Install Monitoring Tools

```bash
# Install various monitoring utilities
sudo apt update
sudo apt install iftop nethogs iptraf-ng speedtest-cli bmon
```

### 5.2 Real-Time Bandwidth by Interface

**iftop** - Shows bandwidth usage by connection:

```bash
# Monitor specific interface
sudo iftop -i eth0

# Show ports
sudo iftop -P

# No hostname resolution
sudo iftop -n

# Show bytes instead of bits
sudo iftop -B
```

**bmon** - Graphical bandwidth monitor:

```bash
# Monitor all interfaces
bmon

# Specific interface
bmon -p eth0

# Different display format
bmon -o format:fmt='$(element:name) $(attr:rxrate:bytes) $(attr:txrate:bytes)\n'
```

### 5.3 Real-Time Bandwidth by Process

**nethogs** - Shows bandwidth per process:

```bash
# Monitor specific device
sudo nethogs eth0

# Monitor multiple devices
sudo nethogs eth0 wlan0

# Trace mode (more detail)
sudo nethogs -t
```

### 5.4 Detailed Traffic Analysis

**iptraf-ng** - Interactive IP traffic monitor:

```bash
# Start iptraf-ng
sudo iptraf-ng

# Command line options:
# -i eth0  : Monitor specific interface
# -g       : General interface statistics
# -d       : Detailed interface statistics
# -s       : TCP/UDP service statistics
# -l       : LAN station monitor

# Example: Monitor eth0 traffic
sudo iptraf-ng -i eth0
```

## Part 6: Connection Testing

### 6.1 TCP Connection Testing

Test if ports are open and reachable:

```bash
# Using netcat (nc)
nc -zv google.com 80
nc -zv 192.168.1.1 22

# Port range scan
nc -zv 192.168.1.1 20-25

# Using telnet
telnet google.com 80

# Using nmap (if installed)
nmap -p 22,80,443 192.168.1.1
```

### 6.2 UDP Testing

```bash
# Send UDP packet
echo "test" | nc -u 8.8.8.8 53

# Listen on UDP port
nc -lu -p 12345

# From another terminal, send data
echo "Hello UDP" | nc -u localhost 12345
```

### 6.3 Bandwidth Testing

```bash
# Test internet speed
speedtest-cli

# More detailed output
speedtest-cli --simple

# List nearest servers
speedtest-cli --list

# Test with specific server
speedtest-cli --server 12345
```

## Part 7: Network Performance Analysis

### 7.1 Latency Monitoring

```bash
# Continuous ping with statistics
ping -c 100 8.8.8.8 | tail -n 3

# Ping with timestamp
ping -D 8.8.8.8

# Flood ping (root required) - use carefully!
# sudo ping -f 8.8.8.8

# Interval ping
ping -i 0.5 8.8.8.8  # Every 0.5 seconds
```

### 7.2 Connection Quality

```bash
# MTR - combines ping and traceroute
mtr google.com

# Report mode (10 cycles)
mtr --report --report-cycles 10 8.8.8.8

# CSV output for analysis
mtr --csv --report-cycles 50 8.8.8.8 > network-report.csv
```

### 7.3 TCP Performance

```bash
# View TCP parameters
sysctl net.ipv4.tcp_congestion_control
sysctl net.ipv4.tcp_window_scaling
sysctl net.core.rmem_max
sysctl net.core.wmem_max

# Monitor TCP metrics for connection
ss -ti dst 8.8.8.8

# Watch TCP stats
watch -n 1 'ss -ti'
```

## Challenge Exercises

### Challenge 1: Connection Monitor Script

Create a script that monitors and alerts on unusual connection activity:

**Task:**
1. Monitor total number of connections
2. Alert if connections exceed threshold (e.g., 100)
3. Log top 10 IPs by connection count
4. Save alerts to log file

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# connection-monitor.sh

THRESHOLD=100
LOGFILE="/var/log/connection-monitor.log"
ALERT_FILE="/var/log/connection-alerts.log"

while true; do
    # Get total connection count
    TOTAL=$(ss -tn | tail -n +2 | wc -l)
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$TIMESTAMP] Total connections: $TOTAL" >> "$LOGFILE"
    
    # Check threshold
    if [ $TOTAL -gt $THRESHOLD ]; then
        echo "[$TIMESTAMP] ALERT: Connection count ($TOTAL) exceeds threshold ($THRESHOLD)" | \
            tee -a "$ALERT_FILE"
        
        # Log top 10 IPs
        echo "Top 10 IPs by connection count:" >> "$ALERT_FILE"
        ss -tn | awk '{print $5}' | cut -d: -f1 | sort | uniq -c | \
            sort -rn | head -10 >> "$ALERT_FILE"
        echo "---" >> "$ALERT_FILE"
    fi
    
    sleep 30
done
```

Usage:
```bash
chmod +x connection-monitor.sh
./connection-monitor.sh &
tail -f /var/log/connection-monitor.log
```
</details>

### Challenge 2: Port Scanner Detector

Create a script that detects potential port scanning activity:

**Task:**
1. Monitor incoming SYN packets
2. Detect if single IP tries many ports
3. Flag IPs attempting >20 ports in 60 seconds
4. Log suspicious activity

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# scan-detector.sh

TEMP_DIR="/tmp/scan-detect"
THRESHOLD=20
TIME_WINDOW=60
LOGFILE="/var/log/scan-detector.log"

mkdir -p "$TEMP_DIR"

# Clean old data
find "$TEMP_DIR" -type f -mmin +2 -delete

while IFS= read -r line; do
    # Extract source IP and destination port from ss output
    SRC_IP=$(echo "$line" | awk '{print $5}' | cut -d: -f1)
    DST_PORT=$(echo "$line" | awk '{print $4}' | cut -d: -f2)
    
    [ -z "$SRC_IP" ] || [ "$SRC_IP" = "Address" ] && continue
    
    # Create file for this IP if it doesn't exist
    IP_FILE="$TEMP_DIR/$(echo $SRC_IP | tr '.' '_')"
    
    # Record timestamp and port
    echo "$(date +%s):$DST_PORT" >> "$IP_FILE"
    
    # Clean entries older than TIME_WINDOW
    CUTOFF=$(($(date +%s) - TIME_WINDOW))
    grep -v "^[0-9]*:" "$IP_FILE" > "${IP_FILE}.tmp" 2>/dev/null
    awk -F: -v cutoff="$CUTOFF" '$1 > cutoff' "$IP_FILE" > "${IP_FILE}.tmp"
    mv "${IP_FILE}.tmp" "$IP_FILE"
    
    # Count unique ports accessed
    PORT_COUNT=$(cut -d: -f2 "$IP_FILE" | sort -u | wc -l)
    
    if [ "$PORT_COUNT" -gt "$THRESHOLD" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] SCAN DETECTED: $SRC_IP accessed $PORT_COUNT unique ports in $TIME_WINDOW seconds" | \
            tee -a "$LOGFILE"
        # Reset counter for this IP
        > "$IP_FILE"
    fi
    
done < <(ss -tn state syn-sent state syn-recv 2>/dev/null)
```
</details>

### Challenge 3: Network Traffic Baseline

Create a script that establishes network baseline metrics:

**Task:**
1. Collect bandwidth usage every minute
2. Calculate average, min, max over 1 hour
3. Generate report showing normal traffic patterns
4. Export to CSV for analysis

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# traffic-baseline.sh

INTERFACE="eth0"
DURATION=60  # minutes
INTERVAL=60  # seconds
OUTPUT="network-baseline.csv"

echo "Timestamp,RX_Bytes,TX_Bytes,RX_Packets,TX_Packets,RX_Errors,TX_Errors" > "$OUTPUT"

for i in $(seq 1 $DURATION); do
    # Get interface statistics
    STATS=$(ip -s link show $INTERFACE | grep -A1 "RX:" | tail -1)
    RX_BYTES=$(echo $STATS | awk '{print $1}')
    RX_PACKETS=$(echo $STATS | awk '{print $2}')
    RX_ERRORS=$(echo $STATS | awk '{print $3}')
    
    STATS=$(ip -s link show $INTERFACE | grep -A1 "TX:" | tail -1)
    TX_BYTES=$(echo $STATS | awk '{print $1}')
    TX_PACKETS=$(echo $STATS | awk '{print $2}')
    TX_ERRORS=$(echo $STATS | awk '{print $3}')
    
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "$TIMESTAMP,$RX_BYTES,$TX_BYTES,$RX_PACKETS,$TX_PACKETS,$RX_ERRORS,$TX_ERRORS" >> "$OUTPUT"
    
    echo "[$i/$DURATION] Collected: RX=$RX_BYTES TX=$TX_BYTES"
    
    sleep $INTERVAL
done

# Generate summary
echo ""
echo "=== Traffic Baseline Summary ==="
awk -F, 'NR>1 {
    rx_sum+=$2; tx_sum+=$3;
    if(NR==2 || $2<rx_min) rx_min=$2;
    if(NR==2 || $2>rx_max) rx_max=$2;
    if(NR==2 || $3<tx_min) tx_min=$3;
    if(NR==2 || $3>tx_max) tx_max=$3;
    count++
}
END {
    print "RX - Avg:", rx_sum/count, "Min:", rx_min, "Max:", rx_max;
    print "TX - Avg:", tx_sum/count, "Min:", tx_min, "Max:", tx_max;
}' "$OUTPUT"

echo "Detailed data saved to: $OUTPUT"
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Display all network connections with `ss`
- [ ] Filter connections by port, state, or address
- [ ] Show which processes are using which ports
- [ ] Monitor real-time bandwidth usage with iftop/nethogs
- [ ] Find which process is using a specific port
- [ ] Use lsof to analyze network connections
- [ ] Test TCP and UDP connectivity
- [ ] Monitor network statistics and detect errors
- [ ] Use netstat for compatibility with legacy systems
- [ ] Perform bandwidth testing
- [ ] Monitor network latency with mtr
- [ ] Analyze connection patterns and detect anomalies

## Quick Reference

```bash
# Socket statistics (modern)
ss -tuln                    # All TCP/UDP listening
ss -tlnp                    # TCP listening with processes
ss -tn state established    # Established TCP connections
ss -tn sport = :22          # Connections on port 22

# Netstat (legacy)
netstat -tuln              # All TCP/UDP listening
netstat -tulnp             # Include process info
netstat -s                 # Protocol statistics
netstat -i                 # Interface statistics

# Process network usage
sudo lsof -i               # All network connections
sudo lsof -i :80           # Specific port
sudo lsof -i tcp           # TCP only
sudo lsof -c firefox       # Specific process

# Find what's using a port
sudo lsof -i :PORT
sudo ss -tlnp | grep :PORT
sudo netstat -tlnp | grep :PORT
sudo fuser PORT/tcp

# Bandwidth monitoring
sudo iftop -i eth0         # Real-time by connection
sudo nethogs eth0          # Real-time by process
bmon                       # Graphical monitor
sudo iptraf-ng             # Interactive analysis

# Testing
nc -zv HOST PORT           # Test TCP connection
speedtest-cli              # Internet speed test
mtr HOST                   # Latency analysis
ping -c 100 HOST           # Packet loss test
```

## Cleanup

Stop any monitoring processes:

```bash
# Kill background monitoring scripts
pkill -f connection-monitor
pkill -f scan-detector
pkill -f traffic-baseline

# Stop interactive tools (Ctrl+C if running)
# iftop, nethogs, bmon, iptraf-ng

# Remove test data
rm -rf /tmp/scan-detect
```

## Additional Resources

- `man ss` - Socket statistics
- `man netstat` - Network statistics
- `man lsof` - List open files
- Understanding TCP states and their meanings
- Network performance tuning with sysctl
- [Linux Network Administrators Guide](https://www.tldp.org/LDP/nag2/index.html)

---

**Next Lab:** [Lab 05: Packet Capture and Analysis](lab05-packet-capture.md)
