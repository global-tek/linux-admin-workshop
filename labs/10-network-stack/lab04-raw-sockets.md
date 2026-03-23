# Lab 04: Raw Sockets and Packet Manipulation

**Estimated Time:** 85 minutes

## Objective
In this lab, you will learn to work with raw sockets, construct and parse network packets manually, implement custom protocols at the IP layer, and understand packet-level network operations including ICMP and packet sniffing.

## Prerequisites
- Completion of Labs 01-03
- Understanding of IP, TCP, UDP, and ICMP protocols
- Knowledge of packet structure and headers
- Root/sudo access (required for raw sockets)
- GCC compiler installed

## Part 1: Raw Socket Basics

### 1.1 Creating Raw Sockets

```c
// raw-socket-basic.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/ip.h>
#include <netinet/udp.h>
#include <arpa/inet.h>

int main() {
    int raw_sock;
    
    // Create raw socket (requires root)
    raw_sock = socket(AF_INET, SOCK_RAW, IPPROTO_UDP);
    if (raw_sock < 0) {
        perror("socket (are you root?)");
        exit(EXIT_FAILURE);
    }
    
    printf("Raw socket created successfully (fd=%d)\n", raw_sock);
    
    // Get socket type
    int type;
    socklen_t len = sizeof(type);
    getsockopt(raw_sock, SOL_SOCKET, SO_TYPE, &type, &len);
    printf("Socket type: %d (SOCK_RAW=%d)\n", type, SOCK_RAW);
    
    // Raw sockets receive all packets
    char buffer[65536];
    struct sockaddr_in source_addr;
    socklen_t addr_len = sizeof(source_addr);
    
    printf("\nCapturing packets (Ctrl+C to stop)...\n");
    
    for (int count = 0; count < 5; count++) {
        ssize_t bytes = recvfrom(raw_sock, buffer, sizeof(buffer), 0,
                                (struct sockaddr *)&source_addr, &addr_len);
        
        if (bytes < 0) {
            perror("recvfrom");
            break;
        }
        
        struct ip *iph = (struct ip *)buffer;
        
        char src_ip[INET_ADDRSTRLEN], dst_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &iph->ip_src, src_ip, sizeof(src_ip));
        inet_ntop(AF_INET, &iph->ip_dst, dst_ip, sizeof(dst_ip));
        
        printf("\nPacket %d:\n", count + 1);
        printf("  Size: %zd bytes\n", bytes);
        printf("  Protocol: %d\n", iph->ip_p);
        printf("  Source: %s\n", src_ip);
        printf("  Destination: %s\n", dst_ip);
    }
    
    close(raw_sock);
    return 0;
}
```

Compile and run:
```bash
gcc -o raw-socket-basic raw-socket-basic.c
sudo ./raw-socket-basic
```

**Question:** Why do raw sockets require root privileges?

### 1.2 Packet Capture and Analysis

```c
// packet-sniffer.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/ip.h>
#include <netinet/tcp.h>
#include <netinet/udp.h>
#include <netinet/ip_icmp.h>
#include <arpa/inet.h>
#include <net/ethernet.h>

void print_tcp_packet(const char *buffer, int size) {
    struct ip *iph = (struct ip *)buffer;
    unsigned short iphdrlen = iph->ip_hl * 4;
    
    struct tcphdr *tcph = (struct tcphdr *)(buffer + iphdrlen);
    
    printf("\n=== TCP Packet ===\n");
    printf("Source Port: %u\n", ntohs(tcph->th_sport));
    printf("Dest Port: %u\n", ntohs(tcph->th_dport));
    printf("Sequence: %u\n", ntohl(tcph->th_seq));
    printf("Ack: %u\n", ntohl(tcph->th_ack));
    printf("Flags: ");
    if (tcph->th_flags & TH_FIN) printf("FIN ");
    if (tcph->th_flags & TH_SYN) printf("SYN ");
    if (tcph->th_flags & TH_RST) printf("RST ");
    if (tcph->th_flags & TH_PUSH) printf("PUSH ");
    if (tcph->th_flags & TH_ACK) printf("ACK ");
    if (tcph->th_flags & TH_URG) printf("URG ");
    printf("\n");
    printf("Window: %u\n", ntohs(tcph->th_win));
}

void print_udp_packet(const char *buffer, int size) {
    struct ip *iph = (struct ip *)buffer;
    unsigned short iphdrlen = iph->ip_hl * 4;
    
    struct udphdr *udph = (struct udphdr *)(buffer + iphdrlen);
    
    printf("\n=== UDP Packet ===\n");
    printf("Source Port: %u\n", ntohs(udph->uh_sport));
    printf("Dest Port: %u\n", ntohs(udph->uh_dport));
    printf("Length: %u\n", ntohs(udph->uh_ulen));
}

void print_icmp_packet(const char *buffer, int size) {
    struct ip *iph = (struct ip *)buffer;
    unsigned short iphdrlen = iph->ip_hl * 4;
    
    struct icmp *icmph = (struct icmp *)(buffer + iphdrlen);
    
    printf("\n=== ICMP Packet ===\n");
    printf("Type: %u ", icmph->icmp_type);
    
    switch (icmph->icmp_type) {
        case ICMP_ECHO:
            printf("(Echo Request)\n");
            break;
        case ICMP_ECHOREPLY:
            printf("(Echo Reply)\n");
            break;
        case ICMP_UNREACH:
            printf("(Destination Unreachable)\n");
            break;
        case ICMP_TIMXCEED:
            printf("(Time Exceeded)\n");
            break;
        default:
            printf("(Other)\n");
            break;
    }
    
    printf("Code: %u\n", icmph->icmp_code);
}

int main() {
    int raw_sock;
    char buffer[65536];
    struct sockaddr_in source_addr;
    socklen_t addr_len;
    
    int tcp_count = 0, udp_count = 0, icmp_count = 0, other_count = 0;
    
    raw_sock = socket(AF_INET, SOCK_RAW, IPPROTO_RAW);
    if (raw_sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Enable IP_HDRINCL to receive all IP packets
    int one = 1;
    if (setsockopt(raw_sock, IPPROTO_IP, IP_HDRINCL, &one, sizeof(one)) < 0) {
        perror("setsockopt");
    }
    
    printf("Packet Sniffer Started\n");
    printf("Press Ctrl+C to stop\n\n");
    
    while (1) {
        addr_len = sizeof(source_addr);
        ssize_t size = recvfrom(raw_sock, buffer, sizeof(buffer), 0,
                               (struct sockaddr *)&source_addr, &addr_len);
        
        if (size < 0) {
            perror("recvfrom");
            continue;
        }
        
        struct ip *iph = (struct ip *)buffer;
        
        char src_ip[INET_ADDRSTRLEN], dst_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &iph->ip_src, src_ip, sizeof(src_ip));
        inet_ntop(AF_INET, &iph->ip_dst, dst_ip, sizeof(dst_ip));
        
        printf("\n--- Packet Captured ---\n");
        printf("Size: %zd bytes\n", size);
        printf("Source IP: %s\n", src_ip);
        printf("Dest IP: %s\n", dst_ip);
        printf("TTL: %u\n", iph->ip_ttl);
        printf("Protocol: ");
        
        switch (iph->ip_p) {
            case IPPROTO_TCP:
                printf("TCP\n");
                print_tcp_packet(buffer, size);
                tcp_count++;
                break;
                
            case IPPROTO_UDP:
                printf("UDP\n");
                print_udp_packet(buffer, size);
                udp_count++;
                break;
                
            case IPPROTO_ICMP:
                printf("ICMP\n");
                print_icmp_packet(buffer, size);
                icmp_count++;
                break;
                
            default:
                printf("%u\n", iph->ip_p);
                other_count++;
                break;
        }
        
        printf("\nStatistics: TCP=%d, UDP=%d, ICMP=%d, Other=%d\n",
               tcp_count, udp_count, icmp_count, other_count);
    }
    
    close(raw_sock);
    return 0;
}
```

Compile and run:
```bash
gcc -o packet-sniffer packet-sniffer.c
sudo ./packet-sniffer
# Generate traffic in another terminal
```

## Part 2: Custom ICMP Implementation

### 2.1 ICMP Ping Implementation

```c
// custom-ping.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <netinet/ip.h>
#include <netinet/ip_icmp.h>
#include <arpa/inet.h>
#include <errno.h>

#define PACKET_SIZE 64
#define TIMEOUT_SEC 2

unsigned short checksum(void *b, int len) {
    unsigned short *buf = b;
    unsigned int sum = 0;
    unsigned short result;
    
    for (sum = 0; len > 1; len -= 2) {
        sum += *buf++;
    }
    
    if (len == 1) {
        sum += *(unsigned char *)buf;
    }
    
    sum = (sum >> 16) + (sum & 0xFFFF);
    sum += (sum >> 16);
    result = ~sum;
    
    return result;
}

int ping(const char *ip_addr, int count) {
    int sock;
    struct sockaddr_in addr;
    struct icmp *icmp_pkt;
    char packet[PACKET_SIZE];
    char recv_buf[1024];
    struct timeval timeout, start, end;
    int seq = 0;
    
    sock = socket(AF_INET, SOCK_RAW, IPPROTO_ICMP);
    if (sock < 0) {
        perror("socket");
        return -1;
    }
    
    // Set timeout
    timeout.tv_sec = TIMEOUT_SEC;
    timeout.tv_usec = 0;
    setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    inet_pton(AF_INET, ip_addr, &addr.sin_addr);
    
    printf("PING %s (%s): %d data bytes\n", ip_addr, ip_addr, PACKET_SIZE);
    
    for (int i = 0; i < count; i++) {
        memset(packet, 0, PACKET_SIZE);
        icmp_pkt = (struct icmp *)packet;
        
        // Build ICMP echo request
        icmp_pkt->icmp_type = ICMP_ECHO;
        icmp_pkt->icmp_code = 0;
        icmp_pkt->icmp_id = getpid();
        icmp_pkt->icmp_seq = seq++;
        
        // Fill data
        for (int j = 0; j < PACKET_SIZE - sizeof(struct icmp); j++) {
            packet[sizeof(struct icmp) + j] = j;
        }
        
        icmp_pkt->icmp_cksum = 0;
        icmp_pkt->icmp_cksum = checksum(icmp_pkt, PACKET_SIZE);
        
        // Send packet
        gettimeofday(&start, NULL);
        
        if (sendto(sock, packet, PACKET_SIZE, 0,
                   (struct sockaddr *)&addr, sizeof(addr)) < 0) {
            perror("sendto");
            continue;
        }
        
        // Receive reply
        struct sockaddr_in from;
        socklen_t from_len = sizeof(from);
        
        ssize_t bytes = recvfrom(sock, recv_buf, sizeof(recv_buf), 0,
                                (struct sockaddr *)&from, &from_len);
        
        gettimeofday(&end, NULL);
        
        if (bytes < 0) {
            if (errno == EAGAIN || errno == EWOULDBLOCK) {
                printf("Request timeout for icmp_seq %d\n", seq - 1);
            } else {
                perror("recvfrom");
            }
            continue;
        }
        
        // Parse response
        struct ip *ip_hdr = (struct ip *)recv_buf;
        int ip_hdr_len = ip_hdr->ip_hl * 4;
        struct icmp *icmp_reply = (struct icmp *)(recv_buf + ip_hdr_len);
        
        if (icmp_reply->icmp_type == ICMP_ECHOREPLY &&
            icmp_reply->icmp_id == getpid()) {
            
            double rtt = (end.tv_sec - start.tv_sec) * 1000.0 +
                        (end.tv_usec - start.tv_usec) / 1000.0;
            
            char from_ip[INET_ADDRSTRLEN];
            inet_ntop(AF_INET, &from.sin_addr, from_ip, sizeof(from_ip));
            
            printf("%zd bytes from %s: icmp_seq=%d ttl=%d time=%.2f ms\n",
                   bytes - ip_hdr_len, from_ip, icmp_reply->icmp_seq,
                   ip_hdr->ip_ttl, rtt);
        }
        
        sleep(1);
    }
    
    close(sock);
    return 0;
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <ip_address>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    ping(argv[1], 5);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o custom-ping custom-ping.c
sudo ./custom-ping 8.8.8.8
sudo ./custom-ping 127.0.0.1
```

### 2.2 ICMP Traceroute

```c
// custom-traceroute.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <netinet/ip.h>
#include <netinet/ip_icmp.h>
#include <arpa/inet.h>
#include <errno.h>

#define MAX_HOPS 30
#define PACKET_SIZE 64
#define TIMEOUT_SEC 2

unsigned short checksum(void *b, int len) {
    unsigned short *buf = b;
    unsigned int sum = 0;
    
    for (sum = 0; len > 1; len -= 2) {
        sum += *buf++;
    }
    if (len == 1) {
        sum += *(unsigned char *)buf;
    }
    sum = (sum >> 16) + (sum & 0xFFFF);
    sum += (sum >> 16);
    
    return ~sum;
}

int traceroute(const char *dest_ip) {
    int send_sock, recv_sock;
    struct sockaddr_in dest_addr, from_addr;
    struct icmp *icmp_pkt;
    char packet[PACKET_SIZE];
    char recv_buf[1024];
    struct timeval timeout, start, end;
    socklen_t from_len;
    
    send_sock = socket(AF_INET, SOCK_RAW, IPPROTO_ICMP);
    recv_sock = socket(AF_INET, SOCK_RAW, IPPROTO_ICMP);
    
    if (send_sock < 0 || recv_sock < 0) {
        perror("socket");
        return -1;
    }
    
    timeout.tv_sec = TIMEOUT_SEC;
    timeout.tv_usec = 0;
    setsockopt(recv_sock, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    
    memset(&dest_addr, 0, sizeof(dest_addr));
    dest_addr.sin_family = AF_INET;
    inet_pton(AF_INET, dest_ip, &dest_addr.sin_addr);
    
    printf("traceroute to %s, %d hops max\n", dest_ip, MAX_HOPS);
    
    for (int ttl = 1; ttl <= MAX_HOPS; ttl++) {
        // Set TTL
        setsockopt(send_sock, IPPROTO_IP, IP_TTL, &ttl, sizeof(ttl));
        
        memset(packet, 0, PACKET_SIZE);
        icmp_pkt = (struct icmp *)packet;
        
        icmp_pkt->icmp_type = ICMP_ECHO;
        icmp_pkt->icmp_code = 0;
        icmp_pkt->icmp_id = getpid();
        icmp_pkt->icmp_seq = ttl;
        icmp_pkt->icmp_cksum = 0;
        icmp_pkt->icmp_cksum = checksum(icmp_pkt, PACKET_SIZE);
        
        printf("%2d  ", ttl);
        fflush(stdout);
        
        gettimeofday(&start, NULL);
        
        if (sendto(send_sock, packet, PACKET_SIZE, 0,
                   (struct sockaddr *)&dest_addr, sizeof(dest_addr)) < 0) {
            perror("sendto");
            continue;
        }
        
        from_len = sizeof(from_addr);
        ssize_t bytes = recvfrom(recv_sock, recv_buf, sizeof(recv_buf), 0,
                                (struct sockaddr *)&from_addr, &from_len);
        
        gettimeofday(&end, NULL);
        
        if (bytes < 0) {
            printf("*\n");
            continue;
        }
        
        double rtt = (end.tv_sec - start.tv_sec) * 1000.0 +
                    (end.tv_usec - start.tv_usec) / 1000.0;
        
        char from_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &from_addr.sin_addr, from_ip, sizeof(from_ip));
        
        struct ip *ip_hdr = (struct ip *)recv_buf;
        int ip_hdr_len = ip_hdr->ip_hl * 4;
        struct icmp *icmp_reply = (struct icmp *)(recv_buf + ip_hdr_len);
        
        printf("%s  %.2f ms", from_ip, rtt);
        
        if (icmp_reply->icmp_type == ICMP_ECHOREPLY) {
            printf("  (reached)\n");
            break;
        } else {
            printf("\n");
        }
    }
    
    close(send_sock);
    close(recv_sock);
    return 0;
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <ip_address>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    traceroute(argv[1]);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o custom-traceroute custom-traceroute.c
sudo ./custom-traceroute 8.8.8.8
```

## Part 3: Custom Packet Crafting

### 3.1 Crafting Custom IP/UDP Packets

```c
// custom-packet.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/ip.h>
#include <netinet/udp.h>
#include <arpa/inet.h>

#define PACKET_SIZE 4096

struct pseudo_header {
    uint32_t source_address;
    uint32_t dest_address;
    uint8_t placeholder;
    uint8_t protocol;
    uint16_t udp_length;
};

unsigned short checksum(void *b, int len) {
    unsigned short *buf = b;
    unsigned int sum = 0;
    
    for (sum = 0; len > 1; len -= 2) {
        sum += *buf++;
    }
    if (len == 1) {
        sum += *(unsigned char *)buf;
    }
    sum = (sum >> 16) + (sum & 0xFFFF);
    sum += (sum >> 16);
    
    return ~sum;
}

int send_custom_packet(const char *src_ip, const char *dst_ip,
                       uint16_t src_port, uint16_t dst_port,
                       const char *payload) {
    int sock;
    char packet[PACKET_SIZE];
    struct sockaddr_in dest_addr;
    struct ip *iph;
    struct udphdr *udph;
    char *data;
    int one = 1;
    
    sock = socket(AF_INET, SOCK_RAW, IPPROTO_RAW);
    if (sock < 0) {
        perror("socket");
        return -1;
    }
    
    // Tell kernel we provide IP header
    if (setsockopt(sock, IPPROTO_IP, IP_HDRINCL, &one, sizeof(one)) < 0) {
        perror("setsockopt");
        close(sock);
        return -1;
    }
    
    memset(packet, 0, PACKET_SIZE);
    
    iph = (struct ip *)packet;
    udph = (struct udphdr *)(packet + sizeof(struct ip));
    data = packet + sizeof(struct ip) + sizeof(struct udphdr);
    
    // Copy payload
    int payload_len = strlen(payload);
    memcpy(data, payload, payload_len);
    
    // Fill UDP header
    udph->uh_sport = htons(src_port);
    udph->uh_dport = htons(dst_port);
    udph->uh_ulen = htons(sizeof(struct udphdr) + payload_len);
    udph->uh_sum = 0;  // Will calculate later
    
    // Fill IP header
    iph->ip_hl = 5;
    iph->ip_v = 4;
    iph->ip_tos = 0;
    iph->ip_len = sizeof(struct ip) + sizeof(struct udphdr) + payload_len;
    iph->ip_id = htonl(54321);
    iph->ip_off = 0;
    iph->ip_ttl = 64;
    iph->ip_p = IPPROTO_UDP;
    iph->ip_sum = 0;
    inet_pton(AF_INET, src_ip, &iph->ip_src);
    inet_pton(AF_INET, dst_ip, &iph->ip_dst);
    
    iph->ip_sum = checksum((unsigned short *)packet, iph->ip_len);
    
    // Calculate UDP checksum with pseudo-header
    struct pseudo_header psh;
    char *pseudo_packet;
    int psize;
    
    psh.source_address = iph->ip_src.s_addr;
    psh.dest_address = iph->ip_dst.s_addr;
    psh.placeholder = 0;
    psh.protocol = IPPROTO_UDP;
    psh.udp_length = htons(sizeof(struct udphdr) + payload_len);
    
    psize = sizeof(struct pseudo_header) + sizeof(struct udphdr) + payload_len;
    pseudo_packet = malloc(psize);
    
    memcpy(pseudo_packet, &psh, sizeof(struct pseudo_header));
    memcpy(pseudo_packet + sizeof(struct pseudo_header), udph,
           sizeof(struct udphdr) + payload_len);
    
    udph->uh_sum = checksum((unsigned short *)pseudo_packet, psize);
    free(pseudo_packet);
    
    // Send packet
    memset(&dest_addr, 0, sizeof(dest_addr));
    dest_addr.sin_family = AF_INET;
    dest_addr.sin_addr.s_addr = iph->ip_dst.s_addr;
    
    if (sendto(sock, packet, iph->ip_len, 0,
               (struct sockaddr *)&dest_addr, sizeof(dest_addr)) < 0) {
        perror("sendto");
        close(sock);
        return -1;
    }
    
    printf("Sent custom packet:\n");
    printf("  %s:%d -> %s:%d\n", src_ip, src_port, dst_ip, dst_port);
    printf("  Payload: %s\n", payload);
    printf("  Size: %d bytes\n", iph->ip_len);
    
    close(sock);
    return 0;
}

int main(int argc, char *argv[]) {
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <source_ip> <dest_ip>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    send_custom_packet(argv[1], argv[2], 12345, 8080, "Hello from custom packet!");
    
    return 0;
}
```

Compile and run:
```bash
gcc -o custom-packet custom-packet.c
sudo ./custom-packet 192.168.1.100 192.168.1.1
```

## Part 4: Packet Filtering

### 4.1 BPF (Berkeley Packet Filter) with Raw Sockets

```c
// packet-filter.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <linux/if_packet.h>
#include <linux/if_ether.h>
#include <linux/ip.h>
#include <linux/tcp.h>
#include <linux/udp.h>
#include <arpa/inet.h>
#include <net/if.h>
#include <sys/ioctl.h>

void process_packet(unsigned char *buffer, int size) {
    struct ethhdr *eth = (struct ethhdr *)buffer;
    struct iphdr *iph = (struct iphdr *)(buffer + sizeof(struct ethhdr));
    
    if (ntohs(eth->h_proto) != ETH_P_IP) {
        return;  // Not IP packet
    }
    
    char src_ip[INET_ADDRSTRLEN], dst_ip[INET_ADDRSTRLEN];
    inet_ntop(AF_INET, &iph->saddr, src_ip, sizeof(src_ip));
    inet_ntop(AF_INET, &iph->daddr, dst_ip, sizeof(dst_ip));
    
    printf("\n--- Packet ---\n");
    printf("Protocol: ");
    
    switch (iph->protocol) {
        case IPPROTO_TCP: {
            struct tcphdr *tcph = (struct tcphdr *)(buffer + sizeof(struct ethhdr) + iph->ihl * 4);
            printf("TCP\n");
            printf("  %s:%d -> %s:%d\n",
                   src_ip, ntohs(tcph->source),
                   dst_ip, ntohs(tcph->dest));
            break;
        }
        
        case IPPROTO_UDP: {
            struct udphdr *udph = (struct udphdr *)(buffer + sizeof(struct ethhdr) + iph->ihl * 4);
            printf("UDP\n");
            printf("  %s:%d -> %s:%d\n",
                   src_ip, ntohs(udph->source),
                   dst_ip, ntohs(udph->dest));
            break;
        }
        
        case IPPROTO_ICMP:
            printf("ICMP\n");
            printf("  %s -> %s\n", src_ip, dst_ip);
            break;
            
        default:
            printf("%d\n", iph->protocol);
            printf("  %s -> %s\n", src_ip, dst_ip);
            break;
    }
}

int main(int argc, char *argv[]) {
    int sock;
    unsigned char buffer[65536];
    struct sockaddr saddr;
    socklen_t saddr_len = sizeof(saddr);
    
    const char *interface = argc > 1 ? argv[1] : "eth0";
    
    // Create packet socket
    sock = socket(AF_PACKET, SOCK_RAW, htons(ETH_P_ALL));
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Bind to specific interface
    struct ifreq ifr;
    memset(&ifr, 0, sizeof(ifr));
    strncpy(ifr.ifr_name, interface, IFNAMSIZ - 1);
    
    if (ioctl(sock, SIOCGIFINDEX, &ifr) < 0) {
        perror("ioctl");
        printf("Available interfaces:\n");
        printf("  Try 'lo' for loopback or check with 'ip link'\n");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    struct sockaddr_ll sll;
    memset(&sll, 0, sizeof(sll));
    sll.sll_family = AF_PACKET;
    sll.sll_ifindex = ifr.ifr_ifindex;
    sll.sll_protocol = htons(ETH_P_ALL);
    
    if (bind(sock, (struct sockaddr *)&sll, sizeof(sll)) < 0) {
        perror("bind");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    printf("Packet filter on interface %s\n", interface);
    printf("Press Ctrl+C to stop\n\n");
    
    while (1) {
        ssize_t size = recvfrom(sock, buffer, sizeof(buffer), 0, &saddr, &saddr_len);
        
        if (size < 0) {
            perror("recvfrom");
            break;
        }
        
        process_packet(buffer, size);
    }
    
    close(sock);
    return 0;
}
```

Compile and run:
```bash
gcc -o packet-filter packet-filter.c
sudo ./packet-filter lo
```

## Challenge Exercises

### Challenge 1: Port Scanner

Build a TCP SYN port scanner using raw sockets:

**Task:**
1. Send TCP SYN packets to target ports
2. Listen for SYN-ACK responses
3. Identify open ports
4. Handle closed ports (RST)
5. Scan multiple ports efficiently

<details>
<summary>Hint</summary>

Craft TCP packets with SYN flag set, random source port. Listen for responses with SYN+ACK flags indicating open port.
</details>

### Challenge 2: ARP Spoofer

Implement ARP request/response handling:

**Task:**
1. Send ARP requests
2. Receive ARP responses
3. Build ARP cache
4. Detect ARP spoofing attempts
5. Display MAC-IP mappings

<details>
<summary>Hint</summary>

Use `AF_PACKET` socket with `ETH_P_ARP` protocol. Parse Ethernet frames to extract ARP headers.
</details>

### Challenge 3: Bandwidth Monitor

Create a real-time bandwidth monitoring tool:

**Task:**
1. Capture all packets on interface
2. Track bytes per second
3. Separate upload/download
4. Per-protocol statistics
5. Display in real-time

<details>
<summary>Hint</summary>

Use packet socket, track packet sizes and timestamps. Update statistics every second using timers.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create and use raw sockets
- [ ] Capture and parse IP packets
- [ ] Decode TCP, UDP, and ICMP headers
- [ ] Implement custom ICMP ping
- [ ] Build ICMP traceroute
- [ ] Craft custom IP/UDP packets
- [ ] Calculate IP and UDP checksums
- [ ] Use packet sockets for link-layer access
- [ ] Filter packets by protocol
- [ ] Understand security implications of raw sockets

## Quick Reference

```c
// Raw Socket Creation
socket(AF_INET, SOCK_RAW, IPPROTO_TCP)    // TCP packets
socket(AF_INET, SOCK_RAW, IPPROTO_UDP)    // UDP packets
socket(AF_INET, SOCK_RAW, IPPROTO_ICMP)   // ICMP packets
socket(AF_INET, SOCK_RAW, IPPROTO_RAW)    // All IP packets

// Packet Socket (Link Layer)
socket(AF_PACKET, SOCK_RAW, htons(ETH_P_ALL))   // All packets
socket(AF_PACKET, SOCK_RAW, htons(ETH_P_IP))    // IP only

// Socket Options
int one = 1;
setsockopt(sock, IPPROTO_IP, IP_HDRINCL, &one, sizeof(one));  // Include IP header

// Permissions
// Raw sockets require CAP_NET_RAW capability or root access

// Header Structures
struct ip        // netinet/ip.h
struct tcphdr    // netinet/tcp.h
struct udphdr    // netinet/udp.h
struct icmp      // netinet/ip_icmp.h
struct ethhdr    // linux/if_ether.h
```

## Cleanup

```bash
rm -f raw-socket-basic packet-sniffer
rm -f custom-ping custom-traceroute
rm -f custom-packet packet-filter
```

## Additional Resources

- `man 7 raw` - Raw sockets
- `man 7 packet` - Packet sockets
- `man 4 ip` - IP protocol
- RFC 791 - Internet Protocol
- RFC 792 - ICMP
- "TCP/IP Illustrated" Volume 1

---

**Next Lab:** [Lab 05: Network Performance and Optimization](lab05-network-performance.md)
