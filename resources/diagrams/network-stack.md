# TCP/IP Network Stack Diagrams

Detailed visual representations of the Linux network stack.

---

## OSI Model vs TCP/IP Model

```
┌─────────────────────────┐     ┌─────────────────────────┐
│      OSI Model          │     │     TCP/IP Model        │
├─────────────────────────┤     ├─────────────────────────┤
│  7. Application         │ ─┐  │                         │
├─────────────────────────┤  ├──│    Application          │
│  6. Presentation        │  │  │   (HTTP, FTP, SSH,      │
├─────────────────────────┤  │  │    DNS, SMTP, etc.)     │
│  5. Session             │ ─┘  │                         │
├─────────────────────────┤     ├─────────────────────────┤
│  4. Transport           │ ────│    Transport            │
│     (TCP, UDP)          │     │   (TCP, UDP)            │
├─────────────────────────┤     ├─────────────────────────┤
│  3. Network             │ ────│    Internet             │
│     (IP, ICMP)          │     │   (IP, ICMP, ARP)       │
├─────────────────────────┤     ├─────────────────────────┤
│  2. Data Link           │ ─┐  │                         │
│     (Ethernet, WiFi)    │  ├──│    Network Access       │
├─────────────────────────┤  │  │   (Ethernet, WiFi,      │
│  1. Physical            │ ─┘  │    Device Drivers)      │
│     (Cables, Signals)   │     │                         │
└─────────────────────────┘     └─────────────────────────┘
```

---

## Linux Network Stack Architecture

```
┌───────────────────────────────────────────────────────────┐
│                    User Space                             │
├───────────────────────────────────────────────────────────┤
│  Application Layer                                        │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐    │
│  │  curl   │  │  ssh    │  │  nginx  │  │  mysql  │    │
│  └────┬────┘  └────┬────┘  └────┬────┘  └────┬────┘    │
│       │            │            │            │          │
│       └────────────┴────────────┴────────────┘          │
│                          │                               │
│                          ▼                               │
│  ┌───────────────────────────────────────────────────┐  │
│  │        Socket API (BSD Sockets)                   │  │
│  │   socket(), bind(), listen(), connect(),          │  │
│  │   accept(), send(), recv(), close()               │  │
│  └───────────────────────┬───────────────────────────┘  │
└──────────────────────────┼───────────────────────────────┘
═══════════════════════════╪════════════════════════════════ System Call Boundary
┌──────────────────────────┼───────────────────────────────┐
│                          ▼                                │
│  ┌───────────────────────────────────────────────────┐  │
│  │          Socket Layer (Kernel)                    │  │
│  │   struct socket, socket buffers, socket options   │  │
│  └───────────────────────┬───────────────────────────┘  │
│                          │                               │
│         ┌────────────────┴────────────────┐             │
│         ▼                                 ▼              │
│  ┌─────────────┐                   ┌─────────────┐     │
│  │   TCP       │                   │    UDP      │     │
│  │  (STREAM)   │                   │ (DATAGRAM)  │     │
│  │             │                   │             │     │
│  │ Segments    │                   │ Datagrams   │     │
│  │ Seq/Ack     │                   │ Stateless   │     │
│  │ Flow Ctrl   │                   │ No Ordering │     │
│  │ Congestion  │                   │ Fast        │     │
│  └──────┬──────┘                   └──────┬──────┘     │
│         │                                 │              │
│         └────────────────┬────────────────┘             │
│                          ▼                               │
│  ┌───────────────────────────────────────────────────┐  │
│  │              IP Layer (IPv4/IPv6)                 │  │
│  │   Routing, Fragmentation, Reassembly              │  │
│  │   TTL, Protocol field, Checksums                  │  │
│  └───────────────────────┬───────────────────────────┘  │
│                          │                               │
│         ┌────────────────┼────────────────┐             │
│         │                │                │              │
│         ▼                ▼                ▼              │
│  ┌──────────┐     ┌──────────┐    ┌──────────┐         │
│  │ Routing  │     │ Netfilter│    │   ICMP   │         │
│  │  Table   │     │(iptables)│    │  ping,   │         │
│  │ Decision │     │ Firewall │    │traceroute│         │
│  └──────────┘     └──────────┘    └──────────┘         │
│                          │                               │
│                          ▼                               │
│  ┌───────────────────────────────────────────────────┐  │
│  │           Network Device Layer                    │  │
│  │   Queuing Disciplines (QDisc)                     │  │
│  │   Traffic Control (tc)                            │  │
│  └───────────────────────┬───────────────────────────┘  │
│                          │                               │
│         ┌────────────────┼────────────────┐             │
│         ▼                ▼                ▼              │
│  ┌──────────┐     ┌──────────┐    ┌──────────┐         │
│  │   eth0   │     │   wlan0  │    │    lo    │         │
│  │ Driver   │     │  Driver  │    │ Loopback │         │
│  └────┬─────┘     └────┬─────┘    └────┬─────┘         │
└───────┼──────────────────┼──────────────┼───────────────┘
        │                  │              │
        ▼                  ▼              ▼
┌───────────────────────────────────────────────────────────┐
│                  Hardware (NIC)                           │
│        Ethernet Card     WiFi Adapter     Virtual         │
└───────────────────────────────────────────────────────────┘
```

---

## Packet Journey: Send Path

```
Application (nginx sends HTTP response)
    │
    │ write() system call
    │
    ▼
┌────────────────────────────────────────┐
│  Socket Buffer (sk_buff)               │
│  - Data copied from user space         │
│  - TCP socket in established state     │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  TCP Layer                             │
│  - Create TCP segment                  │
│  - Add TCP header                      │
│    • Source port: 80                   │
│    • Dest port: 54321                  │
│    • Sequence number                   │
│    • ACK number                        │
│    • Flags (PSH, ACK)                  │
│    • Window size                       │
│    • Checksum                          │
│  - Update TCP state                    │
│  - Congestion control                  │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  IP Layer                              │
│  - Create IP packet                    │
│  - Add IP header                       │
│    • Source IP: 192.168.1.10          │
│    • Dest IP: 192.168.1.100           │
│    • Protocol: TCP (6)                 │
│    • TTL: 64                           │
│    • Header checksum                   │
│  - Routing decision (route lookup)     │
│  - Fragmentation if needed             │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Netfilter (iptables)                  │
│  - OUTPUT chain                        │
│  - POSTROUTING chain (NAT)             │
│  - Check firewall rules                │
│  - Possibly modify packet (NAT/SNAT)   │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Network Device (eth0)                 │
│  - Queue packet (QDisc)                │
│  - Add Ethernet header                 │
│    • Source MAC: aa:bb:cc:dd:ee:ff    │
│    • Dest MAC: 11:22:33:44:55:66      │
│    • EtherType: 0x0800 (IPv4)         │
│  - DMA to network card                 │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  NIC (Network Interface Card)          │
│  - Packet placed in TX ring buffer     │
│  - CRC/FCS calculated                  │
│  - Physical transmission on wire       │
└────────────────────────────────────────┘
             │
             ▼
         Network Wire
```

---

## Packet Journey: Receive Path

```
         Network Wire
             │
             ▼
┌────────────────────────────────────────┐
│  NIC (Network Interface Card)          │
│  - Packet arrives on wire              │
│  - DMA to RX ring buffer in RAM        │
│  - Verify CRC/FCS                      │
│  - Generate hardware interrupt (IRQ)   │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Interrupt Handler (Hard IRQ)          │
│  - Disable interrupts briefly          │
│  - Schedule NET_RX_SOFTIRQ             │
│  - Re-enable interrupts                │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  SoftIRQ / NAPI                        │
│  - Poll packets from RX ring           │
│  - Allocate sk_buff                    │
│  - Copy packet data                    │
│  - Pass to network stack               │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Network Device Layer                  │
│  - Remove Ethernet header              │
│  - Identify EtherType (0x0800 = IPv4)  │
│  - Pass to appropriate handler         │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Netfilter (iptables)                  │
│  - PREROUTING chain (NAT/DNAT)         │
│  - Check firewall rules                │
│  - Possibly drop or modify packet      │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  IP Layer                              │
│  - Verify IP checksum                  │
│  - Check TTL (decrement)               │
│  - Reassemble fragments if needed      │
│  - Routing decision:                   │
│    • Local delivery?                   │
│    • Forward to another interface?     │
│  - Extract protocol field (6 = TCP)    │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Netfilter INPUT chain                 │
│  - Final firewall check                │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  TCP Layer                             │
│  - Verify TCP checksum                 │
│  - Parse TCP header                    │
│  - Find socket by (src IP, src port,   │
│    dst IP, dst port) 4-tuple           │
│  - Process flags (SYN, ACK, FIN, etc.) │
│  - Update sequence numbers             │
│  - Send ACK back if needed             │
│  - Handle retransmissions              │
│  - Flow control (window management)    │
│  - Add data to socket receive buffer   │
└────────────┬───────────────────────────┘
             │
             ▼
┌────────────────────────────────────────┐
│  Socket Layer                          │
│  - Queue data in socket buffer         │
│  - Wake up sleeping process            │
│  - Data ready for application          │
└────────────┬───────────────────────────┘
             │
             ▼
Application (nginx reads with read() syscall)
```

---

## TCP Three-Way Handshake

```
Client                                  Server
  │                                       │
  │       SYN (seq=1000)                  │
  │─────────────────────────────────────▶ │ [LISTEN]
  │                                       │
  │                                       │ Create connection
  │                                       │ Allocate buffers
  │                                       │
  │       SYN-ACK (seq=5000, ack=1001)    │
  │ ◀───────────────────────────────────── │ [SYN_RECEIVED]
  │                                       │
  │                                       │
  │       ACK (seq=1001, ack=5001)        │
  │─────────────────────────────────────▶ │
  │                                       │
[ESTABLISHED]                      [ESTABLISHED]
  │                                       │
  │       Data exchange                   │
  │ ◀────────────────────────────────────▶│
  │                                       │
```

---

## TCP Connection Termination (Four-Way Handshake)

```
Client                                  Server
  │                                       │
[ESTABLISHED]                      [ESTABLISHED]
  │                                       │
  │       FIN (seq=2000)                  │
  │─────────────────────────────────────▶ │
[FIN_WAIT_1]                              │
  │                                       │
  │                                       │ Application closes
  │       ACK (ack=2001)                  │
  │ ◀───────────────────────────────────── │ [CLOSE_WAIT]
[FIN_WAIT_2]                              │
  │                                       │
  │                                       │
  │       FIN (seq=6000)                  │
  │ ◀───────────────────────────────────── │ [LAST_ACK]
[TIME_WAIT]                               │
  │                                       │
  │       ACK (ack=6001)                  │
  │─────────────────────────────────────▶ │
  │                                       │ [CLOSED]
  │                                       │
  │  (Wait 2*MSL = 120 seconds)           │
  │                                       │
[CLOSED]                                  │
```

---

## Network Namespaces

```
┌─────────────────────────────────────────────────────────────┐
│                     Host Network Stack                       │
│                                                              │
│  Network Namespace: default                                 │
│  ┌────────────────────────────────────────────────────┐    │
│  │  Interfaces: eth0, lo                              │    │
│  │  Routing Table: default via 192.168.1.1            │    │
│  │  iptables Rules: <host firewall>                   │    │
│  │  Processes: sshd, systemd, ...                     │    │
│  └────────────────────────────────────────────────────┘    │
│                                                              │
│  Network Namespace: container1                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │  Interfaces: veth0, lo                             │    │
│  │  IP: 172.17.0.2                                    │    │
│  │  Routing Table: default via 172.17.0.1             │    │
│  │  iptables Rules: <isolated>                        │    │
│  │  Processes: nginx (containerized)                  │    │
│  └────────────────────────────────────────────────────┘    │
│                           │                                  │
│                           │ veth pair                        │
│                           │                                  │
│  ┌────────────────────────┴───────────────────────────┐    │
│  │  Bridge: docker0                                   │    │
│  │  IP: 172.17.0.1                                    │    │
│  └────────────────────────┬───────────────────────────┘    │
│                           │                                  │
│                      Connected to host eth0                 │
└─────────────────────────────────────────────────────────────┘
```

---

## DNS Resolution Flow

```
Application wants to connect to www.example.com

1. Check local cache
   ├─▶ /etc/hosts (static mappings)
   └─▶ nscd / systemd-resolved cache
       │
       │ Not found in cache
       ▼
2. Query recursive resolver (in /etc/resolv.conf)
   Query: www.example.com A record
   │
   │ Send to nameserver 8.8.8.8
   ▼
3. Google DNS Recursive Resolver
   │
   │ Check cache
   │ Not found, start recursive lookup
   ▼
4. Query Root DNS Server (.)
   Response: "Ask .com nameservers"
   │
   ▼
5. Query .com TLD Nameserver
   Response: "Ask example.com nameservers"
   │
   ▼
6. Query example.com Authoritative Nameserver
   Response: www.example.com = 93.184.216.34
   │
   ▼
7. Return to client
   Cache result (TTL)
   │
   ▼
8. Application connects to 93.184.216.34

Timeline:
┌────────────┬──────────────┬────────────┬──────────────┐
│   Client   │  Recursive   │    TLD     │ Authoritative│
│            │   Resolver   │  Server    │   Server     │
├────────────┼──────────────┼────────────┼──────────────┤
│   Query ───┼─────────────▶│            │              │
│            │  Query ──────┼───────────▶│              │
│            │ ◀─────────────┼ (Referral) │              │
│            │  Query ───────┼────────────┼────────────▶ │
│            │ ◀─────────────┼────────────┼── Answer     │
│ ◀──────────┼─ Answer      │            │              │
└────────────┴──────────────┴────────────┴──────────────┘
```

---

## Netfilter / iptables Packet Flow

```
                         Incoming Packet
                               │
                               ▼
                    ┌──────────────────┐
                    │   PREROUTING     │──────┐ (nat)
                    │   (mangle, nat)  │      │ DNAT
                    └─────────┬────────┘      │
                              │               │
                              ▼               │
                    ┌──────────────────┐      │
                    │  Routing         │      │
                    │  Decision        │      │
                    └─────────┬────────┘      │
                              │               │
                ┌─────────────┴─────────────┐ │
                │                           │ │
       ┌────────▼────────┐        ┌────────▼─▼──────┐
       │    INPUT        │        │    FORWARD      │
       │  (filter, nat)  │        │  (filter, mangle│
       └────────┬────────┘        └────────┬────────┘
                │                          │
                ▼                          │
        ┌───────────────┐                  │
        │ Local Process │                  │
        │  (nginx, etc) │                  │
        └───────┬───────┘                  │
                │                          │
                ▼                          │
       ┌────────────────┐                  │
       │    OUTPUT      │                  │
       │  (filter, nat) │                  │
       └────────┬───────┘                  │
                │                          │
                ▼                          │
       ┌────────────────┐                  │
       │  Routing       │                  │
       │  Decision      │                  │
       └────────┬───────┘                  │
                │                          │
                └──────────┬───────────────┘
                           │
                           ▼
                ┌──────────────────┐
                │  POSTROUTING     │──────┐ (nat)
                │  (mangle, nat)   │      │ SNAT/Masquerade
                └─────────┬────────┘      │
                          │               │
                          ▼               │
                    Outgoing Packet       │

Tables Processing Order:
1. raw
2. mangle
3. nat (DNAT)
4. filter
5. nat (SNAT)
```

---

## Socket States (TCP)

```
                                    ┌───────────┐
                                    │  CLOSED   │
                                    └─────┬─────┘
                                          │
                       ┌──────────────────┼──────────────────┐
                       │ passive open     │    active open   │
                       │ (server)         │    (client)      │
                       ▼                  ▼                  │
                  ┌──────────┐      ┌──────────┐           │
                  │  LISTEN  │      │SYN_SENT  │           │
                  └─────┬────┘      └────┬─────┘           │
                        │ receive        │ receive         │
                        │ SYN            │ SYN+ACK         │
                        │ send SYN+ACK   │ send ACK        │
                        ▼                ▼                  │
                  ┌──────────┐      ┌──────────┐           │
                  │SYN_RCVD  │      │          │           │
                  └─────┬────┘      │          │           │
                        │ receive   │          │           │
                        │ ACK       │          │           │
                        ▼           ▼          │           │
                  ┌────────────────────┐       │           │
                  │   ESTABLISHED      │       │           │
                  │  (data transfer)   │       │           │
                  └─────┬──────────────┬───────┘           │
                        │              │                    │
              ┌─────────┴───┐      ┌──┴────────────┐      │
              │ active close│      │ passive close │      │
              │ send FIN    │      │ receive FIN   │      │
              ▼             │      │ send ACK      │      │
        ┌──────────┐        │      ▼               │      │
        │FIN_WAIT_1│        │  ┌──────────┐        │      │
        └─────┬────┘        │  │CLOSE_WAIT│        │      │
              │ receive ACK │  └────┬─────┘        │      │
              ▼             │       │ close        │      │
        ┌──────────┐        │       │ send FIN     │      │
        │FIN_WAIT_2│        │       ▼              │      │
        └─────┬────┘        │  ┌──────────┐        │      │
              │ receive FIN │  │ LAST_ACK │        │      │
              │ send ACK    │  └────┬─────┘        │      │
              ▼             │       │ receive ACK  │      │
        ┌──────────┐        │       │              │      │
        │TIME_WAIT │        │       ▼              ▼      │
        └─────┬────┘        │  ┌──────────────────────┐   │
              │ timeout     └─▶│      CLOSED          │◀──┘
              │ (2*MSL)        └──────────────────────┘
              ▼
          [CLOSED]
```

---

These diagrams illustrate the complex journey of network packets through the Linux network stack and the various states and transformations they undergo.
