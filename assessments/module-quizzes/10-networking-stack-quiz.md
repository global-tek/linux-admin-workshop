# Module 10: Advanced Networking & The Network Stack - Quiz

**Time Limit**: 20 minutes  
**Passing Score**: 70% (21/30 correct)

---

## Section 1: Network Stack Layers (6 questions)

### Question 1
Which layer handles MAC addresses?

A) Network Layer  
B) Data Link Layer  
C) Transport Layer  
D) Application Layer  

**Answer**: B

### Question 2
What protocol operates at the Transport Layer?

A) IP  
B) Ethernet  
C) TCP  
D) ARP  

**Answer**: C

### Question 3
What is the purpose of the Network Layer?

A) Physical transmission  
B) Routing between networks  
C) Application data formatting  
D) Error detection  

**Answer**: B

### Question 4
Which command shows routing table?

A) `route -n` or `ip route show`  
B) `netstat -r`  
C) `routel`  
D) All of the above  

**Answer**: D

### Question 5
What does ARP do?

A) Routes packets  
B) Resolves IP to MAC addresses  
C) Assigns IP addresses  
D) Encrypts data  

**Answer**: B

### Question 6
How do you view ARP cache?

A) `arp -a`  
B) `ip neigh show`  
C) `arp -n`  
D) All of the above  

**Answer**: D

---

## Section 2: TCP/IP and Sockets (6 questions)

### Question 7
What is a socket?

A) A physical network port  
B) An endpoint for network communication  
C) A cable connector  
D) A network protocol  

**Answer**: B

### Question 8
Which system call creates a socket?

A) `socket()`  
B) `create_socket()`  
C) `new_socket()`  
D) `init_socket()`  

**Answer**: A

### Question 9
What does TCP's three-way handshake consist of?

A) SYN, SYN-ACK, ACK  
B) CONNECT, ACCEPT, OK  
C) INIT, READY, START  
D) REQUEST, RESPONSE, CONFIRM  

**Answer**: A

### Question 10
What command shows active connections?

A) `netstat -an`  
B) `ss -an`  
C) `lsof -i`  
D) All of the above  

**Answer**: D

### Question 11
What is the difference between TCP and UDP?

A) TCP is connection-oriented, UDP is connectionless  
B) UDP is faster than TCP  
C) TCP provides reliability, UDP doesn't  
D) All of the above  

**Answer**: D

### Question 12
Which port does HTTP typically use?

A) 21  
B) 22  
C) 80  
D) 443  

**Answer**: C

---

## Section 3: Network Tools & Diagnostics (6 questions)

### Question 13
What does `tcpdump` do?

A) Captures network packets  
B) Dumps TCP connections  
C) Analyzes bandwidth  
D) Tests connectivity  

**Answer**: A

### Question 14
How do you capture packets on eth0 to a file?

A) `tcpdump -i eth0 -w capture.pcap`  
B) `tcpdump -i eth0 > capture.pcap`  
C) `tcpdump eth0 -f capture.pcap`  
D) `capture -i eth0 -o capture.pcap`  

**Answer**: A

### Question 15
What tool traces the route packets take?

A) `traceroute`  
B) `tracepath`  
C) `mtr`  
D) All of the above  

**Answer**: D

### Question 16
How do you test DNS resolution?

A) `nslookup`  
B) `dig`  
C) `host`  
D) All of the above  

**Answer**: D

### Question 17
What does `nc` (netcat) do?

A) Network configuration  
B) Network calculator  
C) Network communication tool (read/write)  
D) Network counter  

**Answer**: C

### Question 18
How do you monitor network bandwidth?

A) `iftop`  
B) `nethogs`  
C) `iptraf-ng`  
D) All of the above  

**Answer**: D

---

## Section 4: Network Configuration (6 questions)

### Question 19
Where are network interface configs stored on modern systems?

A) `/etc/network/interfaces`  
B) `/etc/sysconfig/network-scripts/`  
C) `/etc/netplan/` (on Ubuntu)  
D) Depends on distribution  

**Answer**: D

### Question 20
How do you bring up interface eth0?

A) `ifup eth0`  
B) `ip link set eth0 up`  
C) `ifconfig eth0 up`  
D) All of the above  

**Answer**: D

### Question 21
What command assigns an IP address temporarily?

A) `ip addr add 192.168.1.10/24 dev eth0`  
B) `ifconfig eth0 192.168.1.10 netmask 255.255.255.0`  
C) Both A and B  
D) Neither A nor B  

**Answer**: C

### Question 22
How do you add a default gateway?

A) `ip route add default via 192.168.1.1`  
B) `route add default gw 192.168.1.1`  
C) Both A and B  
D) `gateway 192.168.1.1`  

**Answer**: C

### Question 23
What file configures DNS servers?

A) `/etc/hosts`  
B) `/etc/resolv.conf`  
C) `/etc/dns.conf`  
D) `/etc/network/dns`  

**Answer**: B

### Question 24
How do you make network changes permanent?

A) Edit distribution-specific config files  
B) Use network manager tools  
C) Use netplan configuration  
D) All of the above  

**Answer**: D

---

## Section 5: Advanced Concepts (6 questions)

### Question 25
What is a network namespace?

A) A DNS zone  
B) Isolated network stack instance  
C) A subnet designation  
D) A routing domain  

**Answer**: B

### Question 26
How do you create a network namespace?

A) `ip netns add mynamespace`  
B) `namespace create mynamespace`  
C) `netns mynamespace`  
D) `create-ns mynamespace`  

**Answer**: A

### Question 27
What is a virtual ethernet device (veth)?

A) A virtual network card  
B) A pair of connected virtual interfaces  
C) An emulated router  
D) A software switch  

**Answer**: B

### Question 28
What does a network bridge do?

A) Connects different networks  
B) Connects devices at Layer 2  
C) Routes packets  
D) Encrypts traffic  

**Answer**: B

### Question 29
How do you monitor socket buffers?

A) `ss -m`  
B) `netstat -s`  
C) `/proc/net/sockstat`  
D) All of the above  

**Answer**: D

### Question 30
What is the purpose of `/proc/sys/net` directory?

A) Network statistics  
B) Tunable network kernel parameters  
C) Network logs  
D) Network configuration files  

**Answer**: B

---

## Scoring Guide

- **27-30 (90-100%)**: Excellent networking knowledge
- **24-26 (80-89%)**: Good understanding  
- **21-23 (70-79%)**: Pass, more practice needed  
- **Below 21**: Review Module 10 thoroughly

## Areas to Review

- **Stack layers**: OSI model, protocols per layer
- **TCP/IP**: Sockets, connections, handshakes
- **Tools**: tcpdump, netstat, ss, ip commands
- **Configuration**: Interfaces, routing, DNS
- **Advanced**: Namespaces, bridges, kernel tuning

---

**Next Steps**: Practice with tcpdump and network namespaces before Module 11
