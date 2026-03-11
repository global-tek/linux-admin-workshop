# Module 10: Linux Network Stack Deep Dive

**Duration**: 2 weeks | **Difficulty**: Advanced | **Track**: Advanced

## 📋 Module Overview

Explore the Linux kernel networking stack from hardware to application layer. Understand packet flow, sk_buff structures, interrupt handling, and network performance optimization techniques.

## 🎯 Learning Objectives

By completing this module, you will:

- Understand the complete packet journey through the Linux kernel
- Grasp TX (transmit) and RX (receive) paths
- Learn about sk_buff (socket buffer) data structure
- Understand interrupt processing (IRQ, softIRQ, NAPI)
- Explore network performance optimization techniques
- Understand queue disciplines (qdisc)
- Learn about DPDK, SmartNICs, and modern networking

## 📚 Topics Covered

### 1. Linux Network Stack Architecture

```
┌─────────────────────────────────────────────┐
│         Application Layer                   │
│         (User Space)                        │
└────────────────┬────────────────────────────┘
                 │ System Call (send/recv)
┌────────────────▼────────────────────────────┐
│         Socket Layer                        │
│         (BSD Socket API)                    │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│         Transport Layer (L4)                │
│         TCP / UDP                           │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│         Network Layer (L3)                  │
│         IPv4 / IPv6 / ICMP                  │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│         Link Layer (L2)                     │
│         Ethernet / WiFi                     │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│         NIC Driver                          │
│         (Kernel Module)                     │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│         Network Interface Card (NIC)        │
│         (Hardware)                          │
└─────────────────────────────────────────────┘
```

**Key Directories in Kernel Source:**
- `/net/core/` - Core networking (dev.c, skbuff.c, dst.c)
- `/net/ipv4/` - IPv4 stack
- `/net/ipv6/` - IPv6 stack
- `/drivers/net/` - Network drivers

### 2. Packet Transmission (TX Path)

#### Queue System in TX:

1. **Queue #1: Send Socket Buffer**
   - Application does `write()` on socket
   - Data copied from user space to kernel send socket buffer

2. **Queue #2: NIC Egress Buffer (qdisc)**
   - Packet goes through TCP/IP stack
   - Packet scheduler (qdisc) manages transmission order
   - Default length: 1000 packets

3. **Queue #3: TX Ring Buffer**
   - Driver transmission procedure called
   - Packet copied into tx_ring (shared with NIC)
   - NIC transmits packet via DMA

#### TX Flow Diagram:

```
Application
    │ write()
    ▼
┌──────────────────┐
│  Send Socket     │ Queue #1
│  Buffer          │
└────────┬─────────┘
         │ TCP/IP Stack Processing
         ▼
┌──────────────────┐
│  Qdisc           │ Queue #2
│  (Egress Buffer) │ (Packet Scheduler)
└────────┬─────────┘
         │ dequeue()
         ▼
┌──────────────────┐
│  TX Ring         │ Queue #3
│  (Driver-NIC)    │
└────────┬─────────┘
         │ DMA
         ▼
    [NIC Hardware]
         │
         ▼
    Network Wire
```

### 3. Packet Reception (RX Path)

#### Queue System in RX:

1. **Queue #1: RX Ring Buffer**
   - NIC receives packet from network
   - Stores in rx_ring via DMA
   - IRQ generated

2. **Queue #2: Ingress Buffer (Backlog Queue)**
   - IRQ handler processes packet
   - Creates sk_buff structure
   - Schedules softIRQ for processing
   - Default size: 1000 packets (`/proc/sys/net/core/netdev_max_backlog`)

3. **Queue #3: Receive Socket Buffer**
   - TCP/IP stack processing
   - Packet queued to socket receive buffer
   - Application reads via `read()`

#### RX Flow Diagram:

```
Network Wire
    │
    ▼
[NIC Hardware]
    │ DMA
    ▼
┌──────────────────┐
│  RX Ring         │ Queue #1
│  (NIC-Driver)    │
└────────┬─────────┘
         │ Hardware IRQ
         ▼
┌──────────────────┐
│  Backlog Queue   │ Queue #2
│  (Ingress)       │ (softIRQ)
└────────┬─────────┘
         │ Network Stack (L2→L4)
         ▼
┌──────────────────┐
│  Receive Socket  │ Queue #3
│  Buffer          │
└────────┬─────────┘
         │ read() system call
         ▼
    Application
```

### 4. Network Interface Card (NIC) Operations

#### When a Packet Arrives:

1. **NIC matches MAC address**
   - Checks against Access Table
   - Validates checksum

2. **DMA (Direct Memory Access)**
   - NIC copies packet to pre-allocated kernel buffers
   - Location pointed to by RX ring slot
   - Reduces CPU wait time

3. **Interrupt Generation**
   - NIC raises hardware interrupt
   - CPU pauses current process
   - Switches to kernel mode

4. **Interrupt Descriptor Table (IDT)**
   - CPU looks up interrupt handler
   - Jumps to Interrupt Service Routine (ISR)

### 5. Interrupt Processing Model

#### Two-Half Approach:

```
Hardware IRQ
    │
    ▼
┌─────────────────────┐
│   Top Half          │ ← Fast, minimal work
│   (Hard IRQ)        │   - Acknowledge interrupt
│                     │   - Schedule bottom half
│   - Minimal impact  │   - Switch back to user space
└──────────┬──────────┘
           │ Schedule
           ▼
┌─────────────────────┐
│   Bottom Half       │ ← Heavy lifting
│   (Soft IRQ/NAPI)   │   - Allocate sk_buff
│                     │   - Process packet
│   - Heavy work      │   - Call protocol handlers
└─────────────────────┘
```

**Why Split?**
- Minimize time in interrupt context
- Reduce system latency
- Allow prioritization

#### NAPI (New API)

Before Linux 2.6:
- One IRQ per packet
- High overhead under load

With NAPI (since 2.6):
- Polling mode under high load
- One IRQ for batch of packets
- Better performance

```bash
# Check NAPI budget
cat /proc/sys/net/core/netdev_budget
# Default: 300 packets per softirq
```

### 6. The sk_buff Structure

**sk_buff** (socket buffer) is the kernel's packet representation:

```c
struct sk_buff {
    // Pointers to different headers
    unsigned char  *head;        // Start of buffer
    unsigned char  *data;        // Start of data
    unsigned char  *tail;        // End of data
    unsigned char  *end;         // End of buffer
    
    // Protocol headers
    struct tcphdr  *tcp_header;
    struct iphdr   *ip_header;
    struct ethhdr  *eth_header;
    
    // Metadata
    __u32          len;          // Length of data
    __u16          protocol;     // Layer 3 protocol
    struct net_device *dev;      // Network device
    
    // And much more...
};
```

**sk_buff Operations:**
- Dynamically allocated for each packet
- Passed through network stack layers
- Each layer adjusts pointers to headers
- Freed after processing complete

### 7. Queue Disciplines (qdisc)

**Qdisc** = Queue Discipline = Packet Scheduler

```bash
# View current qdisc
tc qdisc show

# Common output:
# qdisc fq_codel 0: ...
```

#### Common Queue Disciplines:

1. **FIFO** (First In, First Out)
   - Simple, no prioritization
   - Default for most interfaces

2. **fq_codel** (Fair Queue Controlled Delay)
   - Default on modern Linux
   - Reduces bufferbloat
   - Fair bandwidth sharing

3. **HTB** (Hierarchical Token Bucket)
   - Traffic shaping
   - Bandwidth limits
   - Priority queues

4. **TBF** (Token Bucket Filter)
   - Rate limiting
   - Burst control

#### View Queue Details:

```bash
# Default qdisc
cat /proc/sys/net/core/default_qdisc

# Current qdisc for interface
tc qdisc show dev eth0

# Queue length (default: 1000)
ip link show eth0 | grep qlen
```

### 8. Socket Buffers Configuration

#### Send/Receive Buffer Sizes:

```bash
# Default receive buffer
cat /proc/sys/net/core/rmem_default
# Default send buffer
cat /proc/sys/net/core/wmem_default

# Maximum sizes
cat /proc/sys/net/core/rmem_max
cat /proc/sys/net/core/wmem_max

# TCP specific
cat /proc/sys/net/ipv4/tcp_rmem  # min default max
cat /proc/sys/net/ipv4/tcp_wmem
```

#### Tuning for Performance:

```bash
# Increase buffer sizes
sudo sysctl -w net.core.rmem_max=16777216
sudo sysctl -w net.core.wmem_max=16777216

# Increase backlog queue
sudo sysctl -w net.core.netdev_max_backlog=5000

# Make permanent
echo "net.core.rmem_max = 16777216" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

### 9. Performance Optimization Techniques

#### RSS (Receive Side Scaling)
- **Hardware-based**
- NIC distributes packets across multiple RX queues
- Each queue has own interrupt
- Packets distributed by hash of:
  - Source IP/Port
  - Destination IP/Port

```bash
# Check RSS settings
ethtool -l eth0

# Configure RSS queues
sudo ethtool -L eth0 combined 4
```

#### RPS (Receive Packet Steering)
- **Software-based** RSS
- For NICs without multi-queue support
- Steers packets to different CPUs

```bash
# Configure RPS
echo "f" | sudo tee /sys/class/net/eth0/queues/rx-0/rps_cpus
# 'f' = binary 1111 = use CPUs 0-3
```

#### RFS (Receive Flow Steering)
- Extension of RPS
- Routes packets to CPU running application
- Improves cache locality

```bash
# Enable RFS
echo 32768 | sudo tee /proc/sys/net/core/rps_sock_flow_entries
echo 2048 | sudo tee /sys/class/net/eth0/queues/rx-0/rps_flow_cnt
```

#### XPS (Transmit Packet Steering)
- Opposite of RPS for TX
- Assigns TX queues to CPUs

#### GRO/GSO (Generic Receive/Segmentation Offload)

**GRO** (Generic Receive Offload):
- Combines multiple packets of same stream
- Reduces processing overhead
- One combined packet through stack

**GSO** (Generic Segmentation Offload):
- Delays segmentation until last moment
- Large packets through stack
- Segmented just before transmission

```bash
# Check offload settings
ethtool -k eth0

# Enable GRO
sudo ethtool -K eth0 gro on

# Enable GSO
sudo ethtool -K eth0 gso on
```

### 10. DPDK (Data Plane Development Kit)

**User-Space Networking** for high performance:

#### Why DPDK?
- Bypass kernel networking stack
- Poll mode (no interrupts)
- Huge pages (reduce TLB misses)
- Direct NIC access from user space

#### DPDK Architecture:

```
Traditional:
App → Socket → Kernel → Driver → NIC

DPDK:
App → DPDK Library → PMD → NIC
(All in user space, zero-copy)
```

**Key Concepts:**
- **PMD** (Poll Mode Driver): No interrupts, continuous polling
- **Huge Pages**: 2MB/1GB pages vs 4KB (reduces TLB misses)
- **Memory Pool**: Pre-allocated buffers (no dynamic allocation)
- **rte_mbuf**: Similar to sk_buff, but user-space

```bash
# Check huge pages
cat /proc/meminfo | grep Huge

# Deploy huge pages
sudo sysctl -w vm.nr_hugepages=1024
```

### 11. SmartNICs and Offloading

#### SmartNIC Features:
- **On-board processor** (ARM/x86)
- **FPGA** (Field Programmable Gate Arrays)
- **Custom ASIC** accelerators
- High-speed memory

#### Use Cases:
- Encryption/decryption offload
- Deep packet inspection
- Routing and load balancing
- Virtual switching (OVS)

#### Programming Models:
- **P4**: Domain-specific language for packet processing
- **eBPF**: Extended Berkeley Packet Filter
- **VHDL**: hardware description

#### Performance:
- 20x faster than CPU for specific tasks
- 22 nanoseconds per packet (SmartNIC)
- Frees CPU for applications

### 12. Tools for Network Stack Analysis

```bash
# View network statistics
netstat -s
ss -s

# Monitor packet counts
watch -n 1 'cat /proc/net/dev'

# Interrupt statistics
cat /proc/interrupts | grep eth0

# Softirq statistics
watch -n 1 'cat /proc/softirqs'

# Detailed interface stats
ethtool -S eth0

# Capture packets
tcpdump -i eth0 -w capture.pcap
wireshark capture.pcap

# Monitor backlog drops
netstat -s | grep -i "backlog"

# Check ring buffer sizes
ethtool -g eth0
```

## 🔧 Hands-On Labs

### Lab 1: Trace a Packet

```bash
# Install bpftrace (for eBPF tracing)
sudo apt install bpftrace

# Trace network receive path
sudo bpftrace -e '
kprobe:__netif_receive_skb_core {
    printf("Packet received on CPU %d\n", cpu);
}'

# Trace TCP transmission
sudo bpftrace -e '
kprobe:tcp_sendmsg {
    printf("TCP send: size=%d\n", arg2);
}'
```

### Lab 2: Monitor Queue Disciplines

```bash
# Install traffic control tools
sudo apt install iproute2

# View current qdisc
tc -s qdisc show dev eth0

# Change to different qdisc (careful!)
sudo tc qdisc add dev eth0 root fq_codel

# Add rate limiting
sudo tc qdisc add dev eth0 root tbf \
    rate 1mbit burst 32kbit latency 400ms

# Remove qdisc
sudo tc qdisc del dev eth0 root
```

### Lab 3: Test Network Performance

```bash
# Install iperf3
sudo apt install iperf3

# On server:
iperf3 -s

# On client:
iperf3 -c <server-ip>

# Test with different socket buffer sizes
iperf3 -c <server-ip> -w 256K

# Monitor during test
watch -n 1 'ss -ti | grep iperf'
```

### Lab 4: Analyze Socket Buffers

```bash
# Create a simple server
nc -l 8080 > /dev/null &
SERVER_PID=$!

# Send data
yes "test data" | nc localhost 8080 &
CLIENT_PID=$!

# Monitor socket buffers
watch -n 1 "ss -tm | grep 8080"

# Cleanup
kill $SERVER_PID $CLIENT_PID
```

### Lab 5: Interrupt Affinity

```bash
# Find NIC IRQ number
cat /proc/interrupts | grep eth0

# Set IRQ affinity to CPU 2
echo 4 | sudo tee /proc/irq/<IRQ_NUM>/smp_affinity

# Monitor interrupt distribution
watch -n 1 'cat /proc/interrupts | grep eth0'
```

## ✅ Knowledge Check

1. What are the three main queues in the packet TX path?
2. What is the purpose of sk_buff?
3. Why is interrupt processing split into top and bottom halves?
4. What's the difference between IRQ and softIRQ?
5. What problem does NAPI solve?
6. What is qdisc and what does it do?
7. How does RSS improve network performance?
8. What's the difference between GRO and GSO?
9. Why is DPDK faster than kernel networking?
10. What is the default backlog queue size?

## 🚀 Advanced Challenges

1. **Custom Queue Discipline**: Implement a simple priority queue using tc
2. **Packet Tracer**: Write an eBPF program to trace and time packet path through the stack
3. **Performance Tuning**: Optimize network settings for a specific workload
4. **Zero-Copy**: Implement a zero-copy network application
5. **DPDK Application**: Build a simple DPDK packet forwarder

## 📖 Additional Resources

- [Linux Network Stack Walkthrough](https://wiki.linuxfoundation.org/networking/kernel_flow)
- [Understanding tc (Traffic Control)](https://tldp.org/HOWTO/Traffic-Control-HOWTO/)
- [DPDK Documentation](https://doc.dpdk.org/)
- [Kernel Network Stack Monitoring](https://www.brendangregg.com/linuxperf.html)
- [eBPF for Network Performance](https://ebpf.io/)

## 📋 Module Checklist

- [ ] Understand complete RX/TX packet paths
- [ ] Grasp sk_buff structure and usage
- [ ] Understand interrupt processing
- [ ] Configure queue disciplines
- [ ] Tune socket buffers
- [ ] Use RSS/RPS/RFS
- [ ] Understand GRO/GSO
- [ ] Explore DPDK concepts
- [ ] Complete all labs
- [ ] Pass knowledge check

---

**Next Module**: [11: Kernel Internals](../11-kernel-internals/README.md)

**Previous Module**: [09: System Programming in C](../09-system-programming/README.md)
