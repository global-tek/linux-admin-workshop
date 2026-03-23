# Lab 03: UDP and Multicast Programming

**Estimated Time:** 75 minutes

## Objective
In this lab, you will master UDP socket programming, understand connectionless communication patterns, implement multicast and broadcast protocols, and learn techniques for reliable data transfer over UDP.

## Prerequisites
- Completion of Labs 01-02
- Understanding of UDP protocol characteristics
- Knowledge of IP multicast concepts
- GCC compiler installed

## Part 1: Advanced UDP Patterns

### 1.1 Request-Response Pattern

```c
// udp-request-response-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <time.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024

typedef enum {
    REQ_ECHO = 1,
    REQ_TIME = 2,
    REQ_RANDOM = 3,
    REQ_STATS = 4
} request_type_t;

typedef struct {
    uint16_t type;
    uint16_t id;
    uint32_t data_len;
    char data[];
} __attribute__((packed)) request_t;

typedef struct {
    uint16_t type;
    uint16_t id;
    uint32_t data_len;
    char data[];
} __attribute__((packed)) response_t;

static unsigned long requests_processed = 0;
static unsigned long bytes_received = 0;

int main() {
    int sock;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[BUFFER_SIZE];
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    if (bind(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("bind");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    printf("UDP Request-Response Server listening on port %d\n", PORT);
    
    while (1) {
        client_len = sizeof(client_addr);
        ssize_t bytes = recvfrom(sock, buffer, BUFFER_SIZE, 0,
                                 (struct sockaddr *)&client_addr, &client_len);
        
        if (bytes < sizeof(request_t)) continue;
        
        request_t *req = (request_t *)buffer;
        req->type = ntohs(req->type);
        req->id = ntohs(req->id);
        req->data_len = ntohl(req->data_len);
        
        requests_processed++;
        bytes_received += bytes;
        
        char response_buf[BUFFER_SIZE];
        response_t *resp = (response_t *)response_buf;
        resp->type = htons(req->type);
        resp->id = htons(req->id);
        
        char client_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &client_addr.sin_addr, client_ip, sizeof(client_ip));
        printf("Request %d from %s:%d (type=%d)\n",
               req->id, client_ip, ntohs(client_addr.sin_port), req->type);
        
        switch (req->type) {
            case REQ_ECHO: {
                memcpy(resp->data, req->data, req->data_len);
                resp->data_len = htonl(req->data_len);
                sendto(sock, resp, sizeof(response_t) + req->data_len, 0,
                       (struct sockaddr *)&client_addr, client_len);
                break;
            }
            
            case REQ_TIME: {
                time_t now = time(NULL);
                snprintf(resp->data, BUFFER_SIZE - sizeof(response_t),
                        "%s", ctime(&now));
                size_t len = strlen(resp->data);
                resp->data_len = htonl(len);
                sendto(sock, resp, sizeof(response_t) + len, 0,
                       (struct sockaddr *)&client_addr, client_len);
                break;
            }
            
            case REQ_RANDOM: {
                int random_num = rand() % 1000;
                snprintf(resp->data, BUFFER_SIZE - sizeof(response_t),
                        "%d", random_num);
                size_t len = strlen(resp->data);
                resp->data_len = htonl(len);
                sendto(sock, resp, sizeof(response_t) + len, 0,
                       (struct sockaddr *)&client_addr, client_len);
                break;
            }
            
            case REQ_STATS: {
                snprintf(resp->data, BUFFER_SIZE - sizeof(response_t),
                        "Requests: %lu, Bytes: %lu",
                        requests_processed, bytes_received);
                size_t len = strlen(resp->data);
                resp->data_len = htonl(len);
                sendto(sock, resp, sizeof(response_t) + len, 0,
                       (struct sockaddr *)&client_addr, client_len);
                break;
            }
            
            default:
                printf("Unknown request type: %d\n", req->type);
                break;
        }
    }
    
    close(sock);
    return 0;
}
```

```c
// udp-request-response-client.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define SERVER_IP "127.0.0.1"
#define SERVER_PORT 8080
#define BUFFER_SIZE 1024
#define TIMEOUT_SEC 2

typedef enum {
    REQ_ECHO = 1,
    REQ_TIME = 2,
    REQ_RANDOM = 3,
    REQ_STATS = 4
} request_type_t;

typedef struct {
    uint16_t type;
    uint16_t id;
    uint32_t data_len;
    char data[];
} __attribute__((packed)) request_t;

typedef struct {
    uint16_t type;
    uint16_t id;
    uint32_t data_len;
    char data[];
} __attribute__((packed)) response_t;

int send_request(int sock, struct sockaddr_in *server_addr, 
                uint16_t type, uint16_t id, const char *data) {
    char buffer[BUFFER_SIZE];
    request_t *req = (request_t *)buffer;
    
    size_t data_len = data ? strlen(data) : 0;
    
    req->type = htons(type);
    req->id = htons(id);
    req->data_len = htonl(data_len);
    if (data_len > 0) {
        memcpy(req->data, data, data_len);
    }
    
    ssize_t sent = sendto(sock, req, sizeof(request_t) + data_len, 0,
                         (struct sockaddr *)server_addr, sizeof(*server_addr));
    
    return sent > 0 ? 0 : -1;
}

int recv_response(int sock, uint16_t expected_id, char *data, size_t max_len) {
    char buffer[BUFFER_SIZE];
    
    ssize_t bytes = recvfrom(sock, buffer, BUFFER_SIZE, 0, NULL, NULL);
    
    if (bytes < sizeof(response_t)) {
        return -1;
    }
    
    response_t *resp = (response_t *)buffer;
    resp->type = ntohs(resp->type);
    resp->id = ntohs(resp->id);
    resp->data_len = ntohl(resp->data_len);
    
    if (resp->id != expected_id) {
        fprintf(stderr, "ID mismatch: expected %d, got %d\n", 
                expected_id, resp->id);
        return -1;
    }
    
    size_t copy_len = resp->data_len < max_len ? resp->data_len : max_len - 1;
    memcpy(data, resp->data, copy_len);
    data[copy_len] = '\0';
    
    return 0;
}

int main() {
    int sock;
    struct sockaddr_in server_addr;
    struct timeval timeout;
    char response_data[BUFFER_SIZE];
    uint16_t request_id = 1;
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Set receive timeout
    timeout.tv_sec = TIMEOUT_SEC;
    timeout.tv_usec = 0;
    setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(SERVER_PORT);
    inet_pton(AF_INET, SERVER_IP, &server_addr.sin_addr);
    
    printf("UDP Request-Response Client\n\n");
    
    // ECHO request
    printf("Sending ECHO request...\n");
    send_request(sock, &server_addr, REQ_ECHO, request_id, "Hello, UDP!");
    if (recv_response(sock, request_id, response_data, BUFFER_SIZE) == 0) {
        printf("Response: %s\n", response_data);
    } else {
        printf("Timeout or error\n");
    }
    request_id++;
    
    sleep(1);
    
    // TIME request
    printf("\nSending TIME request...\n");
    send_request(sock, &server_addr, REQ_TIME, request_id, NULL);
    if (recv_response(sock, request_id, response_data, BUFFER_SIZE) == 0) {
        printf("Response: %s", response_data);
    } else {
        printf("Timeout or error\n");
    }
    request_id++;
    
    sleep(1);
    
    // RANDOM request
    printf("\nSending RANDOM request...\n");
    send_request(sock, &server_addr, REQ_RANDOM, request_id, NULL);
    if (recv_response(sock, request_id, response_data, BUFFER_SIZE) == 0) {
        printf("Response: %s\n", response_data);
    } else {
        printf("Timeout or error\n");
    }
    request_id++;
    
    sleep(1);
    
    // STATS request
    printf("\nSending STATS request...\n");
    send_request(sock, &server_addr, REQ_STATS, request_id, NULL);
    if (recv_response(sock, request_id, response_data, BUFFER_SIZE) == 0) {
        printf("Response: %s\n", response_data);
    } else {
        printf("Timeout or error\n");
    }
    
    close(sock);
    return 0;
}
```

Compile and test:
```bash
gcc -o udp-req-resp-server udp-request-response-server.c
gcc -o udp-req-resp-client udp-request-response-client.c

# Terminal 1:
./udp-req-resp-server

# Terminal 2:
./udp-req-resp-client
```

**Question:** How does UDP request-response differ from TCP?

## Part 2: Broadcast Communication

### 2.1 UDP Broadcast

```c
// broadcast-sender.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define BROADCAST_PORT 9999
#define BROADCAST_ADDR "255.255.255.255"

int main() {
    int sock;
    struct sockaddr_in broadcast_addr;
    int broadcast_enable = 1;
    int message_num = 0;
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Enable broadcast
    if (setsockopt(sock, SOL_SOCKET, SO_BROADCAST, 
                   &broadcast_enable, sizeof(broadcast_enable)) < 0) {
        perror("setsockopt SO_BROADCAST");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    memset(&broadcast_addr, 0, sizeof(broadcast_addr));
    broadcast_addr.sin_family = AF_INET;
    broadcast_addr.sin_port = htons(BROADCAST_PORT);
    inet_pton(AF_INET, BROADCAST_ADDR, &broadcast_addr.sin_addr);
    
    printf("Broadcasting on port %d\n", BROADCAST_PORT);
    printf("Press Ctrl+C to stop\n\n");
    
    while (1) {
        char message[256];
        snprintf(message, sizeof(message), 
                "Broadcast message #%d from sender", message_num++);
        
        ssize_t sent = sendto(sock, message, strlen(message), 0,
                             (struct sockaddr *)&broadcast_addr, 
                             sizeof(broadcast_addr));
        
        if (sent < 0) {
            perror("sendto");
        } else {
            printf("Sent: %s\n", message);
        }
        
        sleep(2);
    }
    
    close(sock);
    return 0;
}
```

```c
// broadcast-receiver.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define BROADCAST_PORT 9999
#define BUFFER_SIZE 1024

int main() {
    int sock;
    struct sockaddr_in receiver_addr, sender_addr;
    socklen_t sender_len;
    char buffer[BUFFER_SIZE];
    int reuse = 1;
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Allow multiple receivers on same port
    setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    
    memset(&receiver_addr, 0, sizeof(receiver_addr));
    receiver_addr.sin_family = AF_INET;
    receiver_addr.sin_addr.s_addr = INADDR_ANY;
    receiver_addr.sin_port = htons(BROADCAST_PORT);
    
    if (bind(sock, (struct sockaddr *)&receiver_addr, sizeof(receiver_addr)) < 0) {
        perror("bind");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    printf("Listening for broadcasts on port %d\n", BROADCAST_PORT);
    printf("Press Ctrl+C to stop\n\n");
    
    while (1) {
        sender_len = sizeof(sender_addr);
        ssize_t bytes = recvfrom(sock, buffer, BUFFER_SIZE - 1, 0,
                                (struct sockaddr *)&sender_addr, &sender_len);
        
        if (bytes < 0) {
            perror("recvfrom");
            continue;
        }
        
        buffer[bytes] = '\0';
        
        char sender_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &sender_addr.sin_addr, sender_ip, sizeof(sender_ip));
        
        printf("From %s:%d: %s\n", 
               sender_ip, ntohs(sender_addr.sin_port), buffer);
    }
    
    close(sock);
    return 0;
}
```

Compile and test:
```bash
gcc -o broadcast-sender broadcast-sender.c
gcc -o broadcast-receiver broadcast-receiver.c

# Terminal 1 (receiver):
./broadcast-receiver

# Terminal 2 (another receiver):
./broadcast-receiver

# Terminal 3 (sender):
./broadcast-sender
```

## Part 3: Multicast Communication

### 3.1 IP Multicast Basics

```c
// multicast-sender.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define MULTICAST_GROUP "239.0.0.1"
#define MULTICAST_PORT 9999

int main() {
    int sock;
    struct sockaddr_in multicast_addr;
    unsigned char ttl = 1;  // Hop limit
    int message_num = 0;
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Set TTL for multicast
    if (setsockopt(sock, IPPROTO_IP, IP_MULTICAST_TTL, &ttl, sizeof(ttl)) < 0) {
        perror("setsockopt IP_MULTICAST_TTL");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    memset(&multicast_addr, 0, sizeof(multicast_addr));
    multicast_addr.sin_family = AF_INET;
    multicast_addr.sin_port = htons(MULTICAST_PORT);
    inet_pton(AF_INET, MULTICAST_GROUP, &multicast_addr.sin_addr);
    
    printf("Multicasting to %s:%d (TTL=%d)\n", 
           MULTICAST_GROUP, MULTICAST_PORT, ttl);
    printf("Press Ctrl+C to stop\n\n");
    
    while (1) {
        char message[256];
        snprintf(message, sizeof(message),
                "Multicast message #%d", message_num++);
        
        ssize_t sent = sendto(sock, message, strlen(message), 0,
                             (struct sockaddr *)&multicast_addr,
                             sizeof(multicast_addr));
        
        if (sent < 0) {
            perror("sendto");
        } else {
            printf("Sent: %s\n", message);
        }
        
        sleep(2);
    }
    
    close(sock);
    return 0;
}
```

```c
// multicast-receiver.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define MULTICAST_GROUP "239.0.0.1"
#define MULTICAST_PORT 9999
#define BUFFER_SIZE 1024

int main(int argc, char *argv[]) {
    int sock;
    struct sockaddr_in local_addr;
    struct ip_mreq mreq;
    char buffer[BUFFER_SIZE];
    int reuse = 1;
    
    const char *interface_ip = argc > 1 ? argv[1] : NULL;
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // Allow multiple receivers
    setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    
    // Bind to multicast port
    memset(&local_addr, 0, sizeof(local_addr));
    local_addr.sin_family = AF_INET;
    local_addr.sin_addr.s_addr = INADDR_ANY;
    local_addr.sin_port = htons(MULTICAST_PORT);
    
    if (bind(sock, (struct sockaddr *)&local_addr, sizeof(local_addr)) < 0) {
        perror("bind");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    // Join multicast group
    inet_pton(AF_INET, MULTICAST_GROUP, &mreq.imr_multiaddr);
    
    if (interface_ip) {
        inet_pton(AF_INET, interface_ip, &mreq.imr_interface);
    } else {
        mreq.imr_interface.s_addr = INADDR_ANY;
    }
    
    if (setsockopt(sock, IPPROTO_IP, IP_ADD_MEMBERSHIP, 
                   &mreq, sizeof(mreq)) < 0) {
        perror("setsockopt IP_ADD_MEMBERSHIP");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    printf("Joined multicast group %s on port %d\n", 
           MULTICAST_GROUP, MULTICAST_PORT);
    if (interface_ip) {
        printf("Using interface: %s\n", interface_ip);
    }
    printf("Press Ctrl+C to stop\n\n");
    
    while (1) {
        struct sockaddr_in sender_addr;
        socklen_t sender_len = sizeof(sender_addr);
        
        ssize_t bytes = recvfrom(sock, buffer, BUFFER_SIZE - 1, 0,
                                (struct sockaddr *)&sender_addr, &sender_len);
        
        if (bytes < 0) {
            perror("recvfrom");
            continue;
        }
        
        buffer[bytes] = '\0';
        
        char sender_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &sender_addr.sin_addr, sender_ip, sizeof(sender_ip));
        
        printf("From %s: %s\n", sender_ip, buffer);
    }
    
    // Leave multicast group
    setsockopt(sock, IPPROTO_IP, IP_DROP_MEMBERSHIP, &mreq, sizeof(mreq));
    close(sock);
    
    return 0;
}
```

Compile and test:
```bash
gcc -o multicast-sender multicast-sender.c
gcc -o multicast-receiver multicast-receiver.c

# Terminal 1 (receiver):
./multicast-receiver

# Terminal 2 (another receiver):
./multicast-receiver

# Terminal 3 (sender):
./multicast-sender
```

### 3.2 Multicast Discovery Service

```c
// service-discovery.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <time.h>

#define MULTICAST_GROUP "239.0.0.1"
#define DISCOVERY_PORT 9998
#define BUFFER_SIZE 512

typedef enum {
    MSG_QUERY = 1,
    MSG_RESPONSE = 2,
    MSG_ANNOUNCE = 3
} message_type_t;

typedef struct {
    uint8_t type;
    char service_name[64];
    char hostname[64];
    uint16_t port;
    time_t timestamp;
} __attribute__((packed)) discovery_msg_t;

void send_announcement(int sock, struct sockaddr_in *multicast_addr,
                      const char *service, const char *hostname, uint16_t port) {
    discovery_msg_t msg;
    
    msg.type = MSG_ANNOUNCE;
    strncpy(msg.service_name, service, sizeof(msg.service_name) - 1);
    strncpy(msg.hostname, hostname, sizeof(msg.hostname) - 1);
    msg.port = htons(port);
    msg.timestamp = htonl(time(NULL));
    
    sendto(sock, &msg, sizeof(msg), 0,
           (struct sockaddr *)multicast_addr, sizeof(*multicast_addr));
    
    printf("Announced: %s on %s:%d\n", service, hostname, port);
}

void send_query(int sock, struct sockaddr_in *multicast_addr, const char *service) {
    discovery_msg_t msg;
    
    msg.type = MSG_QUERY;
    strncpy(msg.service_name, service, sizeof(msg.service_name) - 1);
    msg.port = 0;
    msg.timestamp = htonl(time(NULL));
    
    sendto(sock, &msg, sizeof(msg), 0,
           (struct sockaddr *)multicast_addr, sizeof(*multicast_addr));
    
    printf("Querying for service: %s\n", service);
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <service|query <name>|announce <name> <host> <port>>\n",
                argv[0]);
        exit(EXIT_FAILURE);
    }
    
    int sock;
    struct sockaddr_in local_addr, multicast_addr;
    struct ip_mreq mreq;
    int reuse = 1;
    
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    
    // Bind
    memset(&local_addr, 0, sizeof(local_addr));
    local_addr.sin_family = AF_INET;
    local_addr.sin_addr.s_addr = INADDR_ANY;
    local_addr.sin_port = htons(DISCOVERY_PORT);
    bind(sock, (struct sockaddr *)&local_addr, sizeof(local_addr));
    
    // Join multicast group
    inet_pton(AF_INET, MULTICAST_GROUP, &mreq.imr_multiaddr);
    mreq.imr_interface.s_addr = INADDR_ANY;
    setsockopt(sock, IPPROTO_IP, IP_ADD_MEMBERSHIP, &mreq, sizeof(mreq));
    
    // Set up multicast address
    memset(&multicast_addr, 0, sizeof(multicast_addr));
    multicast_addr.sin_family = AF_INET;
    multicast_addr.sin_port = htons(DISCOVERY_PORT);
    inet_pton(AF_INET, MULTICAST_GROUP, &multicast_addr.sin_addr);
    
    if (strcmp(argv[1], "service") == 0) {
        // Service mode: listen and respond
        printf("Service discovery daemon running\n");
        
        while (1) {
            discovery_msg_t msg;
            struct sockaddr_in sender_addr;
            socklen_t sender_len = sizeof(sender_addr);
            
            ssize_t bytes = recvfrom(sock, &msg, sizeof(msg), 0,
                                    (struct sockaddr *)&sender_addr, &sender_len);
            
            if (bytes != sizeof(msg)) continue;
            
            char sender_ip[INET_ADDRSTRLEN];
            inet_ntop(AF_INET, &sender_addr.sin_addr, sender_ip, sizeof(sender_ip));
            
            switch (msg.type) {
                case MSG_QUERY:
                    printf("Query from %s for: %s\n", sender_ip, msg.service_name);
                    break;
                    
                case MSG_ANNOUNCE:
                    msg.port = ntohs(msg.port);
                    printf("Service announced: %s on %s:%d\n",
                           msg.service_name, msg.hostname, msg.port);
                    break;
                    
                default:
                    break;
            }
        }
    } else if (strcmp(argv[1], "query") == 0 && argc >= 3) {
        send_query(sock, &multicast_addr, argv[2]);
        sleep(2);  // Wait for responses
    } else if (strcmp(argv[1], "announce") == 0 && argc >= 5) {
        send_announcement(sock, &multicast_addr, argv[2], argv[3], atoi(argv[4]));
        sleep(1);
    }
    
    close(sock);
    return 0;
}
```

Compile and test:
```bash
gcc -o service-discovery service-discovery.c

# Terminal 1 (daemon):
./service-discovery service

# Terminal 2 (announce):
./service-discovery announce "web-server" "localhost" 8080

# Terminal 3 (query):
./service-discovery query "web-server"
```

## Part 4: Reliable UDP

### 4.1 Simple ARQ (Automatic Repeat Request)

```c
// reliable-udp.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024
#define TIMEOUT_MS 1000
#define MAX_RETRIES 3

typedef struct {
    uint32_t seq_num;
    uint32_t ack_num;
    uint16_t flags;
    uint16_t data_len;
    char data[];
} __attribute__((packed)) rudp_packet_t;

#define FLAG_ACK 0x01
#define FLAG_DATA 0x02

ssize_t rudp_send(int sock, struct sockaddr_in *dest, uint32_t seq,
                 const char *data, size_t data_len) {
    char buffer[BUFFER_SIZE];
    rudp_packet_t *pkt = (rudp_packet_t *)buffer;
    
    pkt->seq_num = htonl(seq);
    pkt->ack_num = 0;
    pkt->flags = htons(FLAG_DATA);
    pkt->data_len = htons(data_len);
    memcpy(pkt->data, data, data_len);
    
    int retries = 0;
    struct timeval timeout;
    timeout.tv_sec = 0;
    timeout.tv_usec = TIMEOUT_MS * 1000;
    
    while (retries < MAX_RETRIES) {
        // Send packet
        sendto(sock, pkt, sizeof(rudp_packet_t) + data_len, 0,
               (struct sockaddr *)dest, sizeof(*dest));
        
        printf("Sent packet seq=%u (retry %d)\n", seq, retries);
        
        // Wait for ACK
        fd_set read_fds;
        FD_ZERO(&read_fds);
        FD_SET(sock, &read_fds);
        
        struct timeval tv = timeout;
        int ready = select(sock + 1, &read_fds, NULL, NULL, &tv);
        
        if (ready > 0) {
            char ack_buffer[BUFFER_SIZE];
            ssize_t ack_bytes = recvfrom(sock, ack_buffer, BUFFER_SIZE, 0,
                                        NULL, NULL);
            
            if (ack_bytes >= sizeof(rudp_packet_t)) {
                rudp_packet_t *ack = (rudp_packet_t *)ack_buffer;
                uint32_t ack_num = ntohl(ack->ack_num);
                uint16_t flags = ntohs(ack->flags);
                
                if ((flags & FLAG_ACK) && ack_num == seq) {
                    printf("Received ACK for seq=%u\n", seq);
                    return data_len;
                }
            }
        }
        
        retries++;
        printf("Timeout, retrying...\n");
    }
    
    printf("Failed to send packet seq=%u after %d retries\n", seq, MAX_RETRIES);
    return -1;
}

void rudp_send_ack(int sock, struct sockaddr_in *dest, uint32_t ack_num) {
    char buffer[sizeof(rudp_packet_t)];
    rudp_packet_t *pkt = (rudp_packet_t *)buffer;
    
    pkt->seq_num = 0;
    pkt->ack_num = htonl(ack_num);
    pkt->flags = htons(FLAG_ACK);
    pkt->data_len = 0;
    
    sendto(sock, pkt, sizeof(rudp_packet_t), 0,
           (struct sockaddr *)dest, sizeof(*dest));
    
    printf("Sent ACK for seq=%u\n", ack_num);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <server|client>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    int sock = socket(AF_INET, SOCK_DGRAM, 0);
    
    if (strcmp(argv[1], "server") == 0) {
        struct sockaddr_in server_addr, client_addr;
        socklen_t client_len;
        
        memset(&server_addr, 0, sizeof(server_addr));
        server_addr.sin_family = AF_INET;
        server_addr.sin_addr.s_addr = INADDR_ANY;
        server_addr.sin_port = htons(PORT);
        
        bind(sock, (struct sockaddr *)&server_addr, sizeof(server_addr));
        
        printf("Reliable UDP server listening\n");
        
        uint32_t expected_seq = 0;
        
        while (1) {
            char buffer[BUFFER_SIZE];
            client_len = sizeof(client_addr);
            
            ssize_t bytes = recvfrom(sock, buffer, BUFFER_SIZE, 0,
                                    (struct sockaddr *)&client_addr, &client_len);
            
            if (bytes < sizeof(rudp_packet_t)) continue;
            
            rudp_packet_t *pkt = (rudp_packet_t *)buffer;
            uint32_t seq = ntohl(pkt->seq_num);
            uint16_t flags = ntohs(pkt->flags);
            uint16_t data_len = ntohs(pkt->data_len);
            
            if (flags & FLAG_DATA) {
                printf("Received packet seq=%u\n", seq);
                
                if (seq == expected_seq) {
                    pkt->data[data_len] = '\0';
                    printf("Data: %s\n", pkt->data);
                    expected_seq++;
                }
                
                rudp_send_ack(sock, &client_addr, seq);
            }
        }
    } else {
        struct sockaddr_in server_addr;
        
        memset(&server_addr, 0, sizeof(server_addr));
        server_addr.sin_family = AF_INET;
        server_addr.sin_port = htons(PORT);
        inet_pton(AF_INET, "127.0.0.1", &server_addr.sin_addr);
        
        printf("Reliable UDP client\n");
        
        const char *messages[] = {
            "First message",
            "Second message",
            "Third message",
            NULL
        };
        
        for (int i = 0; messages[i] != NULL; i++) {
            if (rudp_send(sock, &server_addr, i, messages[i], 
                         strlen(messages[i])) < 0) {
                fprintf(stderr, "Failed to send message %d\n", i);
            }
            sleep(1);
        }
    }
    
    close(sock);
    return 0;
}
```

Compile and test:
```bash
gcc -o reliable-udp reliable-udp.c

# Terminal 1:
./reliable-udp server

# Terminal 2:
./reliable-udp client
```

## Challenge Exercises

### Challenge 1: UDP Chat Room

Build a multicast-based chat room:

**Task:**
1. Users join via multicast group
2. Messages broadcast to all members
3. Show user join/leave notifications
4. Private messaging support
5. Nickname management

<details>
<summary>Hint</summary>

Use multicast for group messages and unicast for private messages. Track active users with periodic heartbeat messages.
</details>

### Challenge 2: File Transfer with TFTP-like Protocol

Implement simplified TFTP (Trivial File Transfer Protocol):

**Task:**
1. Read and write file requests
2. Block-based transfer (512 bytes)
3. Sequence numbers
4. ACK for each block
5. Timeout and retransmission

<details>
<summary>Hint</summary>

TFTP packet format:
```
Opcode (2 bytes) | Block# (2 bytes) | Data (0-512 bytes)
```

Opcodes: RRQ=1, WRQ=2, DATA=3, ACK=4, ERROR=5
</details>

### Challenge 3: Network Time Synchronization

Create a simple NTP-like time sync:

**Task:**
1. Server broadcasts time periodically
2. Clients receive and adjust
3. Calculate round-trip time
4. Time offset estimation
5. Clock drift handling

<details>
<summary>Hint</summary>

Use timestamps:
- T1: Client send time
- T2: Server receive time
- T3: Server send time
- T4: Client receive time

Offset = ((T2 - T1) + (T3 - T4)) / 2
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Implement UDP request-response patterns
- [ ] Use UDP broadcast for one-to-many communication
- [ ] Join and leave multicast groups
- [ ] Send and receive multicast packets
- [ ] Configure multicast TTL and interface
- [ ] Implement service discovery with multicast
- [ ] Add reliability to UDP with ACKs and retransmission
- [ ] Handle packet loss and timeouts
- [ ] Build applications with connectionless protocols
- [ ] Understand UDP vs TCP tradeoffs

## Quick Reference

```c
// Broadcast
int broadcast = 1;
setsockopt(sock, SOL_SOCKET, SO_BROADCAST, &broadcast, sizeof(broadcast));
// Send to 255.255.255.255 or subnet broadcast

// Multicast - Sender
unsigned char ttl = 1;
setsockopt(sock, IPPROTO_IP, IP_MULTICAST_TTL, &ttl, sizeof(ttl));

// Multicast - Receiver
struct ip_mreq mreq;
mreq.imr_multiaddr.s_addr = inet_addr("239.0.0.1");
mreq.imr_interface.s_addr = INADDR_ANY;
setsockopt(sock, IPPROTO_IP, IP_ADD_MEMBERSHIP, &mreq, sizeof(mreq));
// Leave: IP_DROP_MEMBERSHIP

// Set receive timeout
struct timeval timeout;
timeout.tv_sec = 2;
timeout.tv_usec = 0;
setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));

// Multicast addresses: 224.0.0.0 - 239.255.255.255
// Local network: 239.0.0.0/8
```

## Cleanup

```bash
rm -f udp-req-resp-server udp-req-resp-client
rm -f broadcast-sender broadcast-receiver
rm -f multicast-sender multicast-receiver
rm -f service-discovery reliable-udp
```

## Additional Resources

- `man 7 udp` - UDP protocol
- `man 7 ip` - IP protocol and multicast
- RFC 1112 - Host Extensions for IP Multicasting
- RFC 768 - User Datagram Protocol
- "Unix Network Programming" - UDP Sockets chapter

---

**Next Lab:** [Lab 04: Raw Sockets and Packet Manipulation](lab04-raw-sockets.md)
