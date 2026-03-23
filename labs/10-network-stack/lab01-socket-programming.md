# Lab 01: Socket Programming Basics

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn the fundamentals of network socket programming in C on Linux. You'll understand socket types, address structures, and create basic client-server applications using TCP and UDP protocols.

## Prerequisites
- Understanding of C programming
- Knowledge of network basics (IP, ports)
- Completion of Module 09 (System Programming) recommended
- GCC compiler installed

## Part 1: Socket Fundamentals

### 1.1 Understanding Socket Address Structures

```c
// address-demo.c
#include <stdio.h>
#include <string.h>
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>

int main() {
    struct sockaddr_in addr;
    
    // Initialize structure
    memset(&addr, 0, sizeof(addr));
    
    // Set address family
    addr.sin_family = AF_INET;
    
    // Set port (network byte order)
    addr.sin_port = htons(8080);
    
    // Set IP address
    addr.sin_addr.s_addr = inet_addr("127.0.0.1");
    
    printf("Address Structure:\n");
    printf("  Family: %d (AF_INET)\n", addr.sin_family);
    printf("  Port: %d (host) -> %d (network)\n", 8080, ntohs(addr.sin_port));
    printf("  IP: %s\n", inet_ntoa(addr.sin_addr));
    
    // Using inet_pton (preferred modern function)
    struct in_addr addr2;
    inet_pton(AF_INET, "192.168.1.100", &addr2);
    
    char ip_str[INET_ADDRSTRLEN];
    inet_ntop(AF_INET, &addr2, ip_str, sizeof(ip_str));
    printf("  Converted: %s\n", ip_str);
    
    // IPv6 example
    struct sockaddr_in6 addr6;
    memset(&addr6, 0, sizeof(addr6));
    addr6.sin6_family = AF_INET6;
    addr6.sin6_port = htons(8080);
    
    inet_pton(AF_INET6, "::1", &addr6.sin6_addr);
    
    char ipv6_str[INET6_ADDRSTRLEN];
    inet_ntop(AF_INET6, &addr6.sin6_addr, ipv6_str, sizeof(ipv6_str));
    printf("\nIPv6 Address: %s\n", ipv6_str);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o address-demo address-demo.c
./address-demo
```

**Question:** Why do we need htons() and ntohs() functions?

### 1.2 Creating and Closing Sockets

```c
// socket-basic.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

int main() {
    int sock_tcp, sock_udp;
    
    // Create TCP socket (SOCK_STREAM)
    sock_tcp = socket(AF_INET, SOCK_STREAM, 0);
    if (sock_tcp < 0) {
        perror("TCP socket creation failed");
        exit(EXIT_FAILURE);
    }
    printf("TCP socket created: fd=%d\n", sock_tcp);
    
    // Create UDP socket (SOCK_DGRAM)
    sock_udp = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock_udp < 0) {
        perror("UDP socket creation failed");
        close(sock_tcp);
        exit(EXIT_FAILURE);
    }
    printf("UDP socket created: fd=%d\n", sock_udp);
    
    // Get socket type
    int type;
    socklen_t type_len = sizeof(type);
    
    getsockopt(sock_tcp, SOL_SOCKET, SO_TYPE, &type, &type_len);
    printf("TCP socket type: %d (SOCK_STREAM=%d)\n", type, SOCK_STREAM);
    
    getsockopt(sock_udp, SOL_SOCKET, SO_TYPE, &type, &type_len);
    printf("UDP socket type: %d (SOCK_DGRAM=%d)\n", type, SOCK_DGRAM);
    
    // Close sockets
    close(sock_tcp);
    close(sock_udp);
    printf("Sockets closed\n");
    
    return 0;
}
```

Compile and run:
```bash
gcc -o socket-basic socket-basic.c
./socket-basic
```

### 1.3 Socket Options

```c
// socket-options.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>

int main() {
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    // SO_REUSEADDR - Allow reuse of local addresses
    int reuse = 1;
    if (setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse)) < 0) {
        perror("setsockopt SO_REUSEADDR");
    } else {
        printf("SO_REUSEADDR enabled\n");
    }
    
    // SO_KEEPALIVE - Enable TCP keepalive
    int keepalive = 1;
    if (setsockopt(sock, SOL_SOCKET, SO_KEEPALIVE, &keepalive, sizeof(keepalive)) < 0) {
        perror("setsockopt SO_KEEPALIVE");
    } else {
        printf("SO_KEEPALIVE enabled\n");
    }
    
    // SO_RCVBUF - Set receive buffer size
    int rcvbuf = 64 * 1024;  // 64KB
    if (setsockopt(sock, SOL_SOCKET, SO_RCVBUF, &rcvbuf, sizeof(rcvbuf)) < 0) {
        perror("setsockopt SO_RCVBUF");
    } else {
        printf("SO_RCVBUF set to %d bytes\n", rcvbuf);
    }
    
    // Get current buffer sizes
    int sndbuf;
    socklen_t len = sizeof(sndbuf);
    
    getsockopt(sock, SOL_SOCKET, SO_SNDBUF, &sndbuf, &len);
    printf("Send buffer size: %d bytes\n", sndbuf);
    
    getsockopt(sock, SOL_SOCKET, SO_RCVBUF, &rcvbuf, &len);
    printf("Receive buffer size: %d bytes\n", rcvbuf);
    
    // SO_LINGER - Control socket close behavior
    struct linger lin;
    lin.l_onoff = 1;    // Enable linger
    lin.l_linger = 10;  // 10 seconds
    
    if (setsockopt(sock, SOL_SOCKET, SO_LINGER, &lin, sizeof(lin)) < 0) {
        perror("setsockopt SO_LINGER");
    } else {
        printf("SO_LINGER enabled: %d seconds\n", lin.l_linger);
    }
    
    close(sock);
    return 0;
}
```

Compile and run:
```bash
gcc -o socket-options socket-options.c
./socket-options
```

## Part 2: Basic TCP Server

### 2.1 Simple Echo Server

```c
// tcp-echo-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[BUFFER_SIZE];
    ssize_t bytes_received;
    
    // Create socket
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    if (server_fd < 0) {
        perror("socket creation failed");
        exit(EXIT_FAILURE);
    }
    
    // Set SO_REUSEADDR
    int opt = 1;
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    // Bind socket to address
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;  // Listen on all interfaces
    server_addr.sin_port = htons(PORT);
    
    if (bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("bind failed");
        close(server_fd);
        exit(EXIT_FAILURE);
    }
    
    // Listen for connections
    if (listen(server_fd, 5) < 0) {
        perror("listen failed");
        close(server_fd);
        exit(EXIT_FAILURE);
    }
    
    printf("TCP Echo Server listening on port %d\n", PORT);
    
    // Accept and handle one client
    client_len = sizeof(client_addr);
    client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
    
    if (client_fd < 0) {
        perror("accept failed");
        close(server_fd);
        exit(EXIT_FAILURE);
    }
    
    char client_ip[INET_ADDRSTRLEN];
    inet_ntop(AF_INET, &client_addr.sin_addr, client_ip, sizeof(client_ip));
    printf("Client connected from %s:%d\n", client_ip, ntohs(client_addr.sin_port));
    
    // Echo loop
    while ((bytes_received = recv(client_fd, buffer, BUFFER_SIZE - 1, 0)) > 0) {
        buffer[bytes_received] = '\0';
        printf("Received: %s", buffer);
        
        // Echo back to client
        send(client_fd, buffer, bytes_received, 0);
    }
    
    if (bytes_received < 0) {
        perror("recv failed");
    }
    
    printf("Client disconnected\n");
    
    close(client_fd);
    close(server_fd);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o tcp-echo-server tcp-echo-server.c
./tcp-echo-server
```

### 2.2 Simple TCP Client

```c
// tcp-echo-client.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define SERVER_IP "127.0.0.1"
#define SERVER_PORT 8080
#define BUFFER_SIZE 1024

int main() {
    int sock;
    struct sockaddr_in server_addr;
    char buffer[BUFFER_SIZE];
    ssize_t bytes_sent, bytes_received;
    
    // Create socket
    sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        perror("socket creation failed");
        exit(EXIT_FAILURE);
    }
    
    // Set up server address
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(SERVER_PORT);
    
    if (inet_pton(AF_INET, SERVER_IP, &server_addr.sin_addr) <= 0) {
        perror("invalid address");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    // Connect to server
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("connection failed");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    printf("Connected to server %s:%d\n", SERVER_IP, SERVER_PORT);
    printf("Type messages (Ctrl+D to exit):\n");
    
    // Send and receive loop
    while (fgets(buffer, BUFFER_SIZE, stdin) != NULL) {
        bytes_sent = send(sock, buffer, strlen(buffer), 0);
        if (bytes_sent < 0) {
            perror("send failed");
            break;
        }
        
        bytes_received = recv(sock, buffer, BUFFER_SIZE - 1, 0);
        if (bytes_received < 0) {
            perror("recv failed");
            break;
        } else if (bytes_received == 0) {
            printf("Server closed connection\n");
            break;
        }
        
        buffer[bytes_received] = '\0';
        printf("Echo: %s", buffer);
    }
    
    close(sock);
    printf("Disconnected\n");
    
    return 0;
}
```

Compile and test:
```bash
gcc -o tcp-echo-client tcp-echo-client.c

# Terminal 1:
./tcp-echo-server

# Terminal 2:
./tcp-echo-client
```

## Part 3: Basic UDP Communication

### 3.1 UDP Echo Server

```c
// udp-echo-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024

int main() {
    int sock;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[BUFFER_SIZE];
    ssize_t bytes_received;
    
    // Create UDP socket
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket creation failed");
        exit(EXIT_FAILURE);
    }
    
    // Bind to address
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    if (bind(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("bind failed");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    printf("UDP Echo Server listening on port %d\n", PORT);
    
    // Receive and echo loop
    while (1) {
        client_len = sizeof(client_addr);
        bytes_received = recvfrom(sock, buffer, BUFFER_SIZE - 1, 0,
                                  (struct sockaddr *)&client_addr, &client_len);
        
        if (bytes_received < 0) {
            perror("recvfrom failed");
            continue;
        }
        
        buffer[bytes_received] = '\0';
        
        char client_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &client_addr.sin_addr, client_ip, sizeof(client_ip));
        printf("Received from %s:%d: %s", 
               client_ip, ntohs(client_addr.sin_port), buffer);
        
        // Echo back
        sendto(sock, buffer, bytes_received, 0,
               (struct sockaddr *)&client_addr, client_len);
    }
    
    close(sock);
    return 0;
}
```

Compile:
```bash
gcc -o udp-echo-server udp-echo-server.c
```

### 3.2 UDP Echo Client

```c
// udp-echo-client.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define SERVER_IP "127.0.0.1"
#define SERVER_PORT 8080
#define BUFFER_SIZE 1024

int main() {
    int sock;
    struct sockaddr_in server_addr;
    socklen_t server_len;
    char buffer[BUFFER_SIZE];
    ssize_t bytes_sent, bytes_received;
    
    // Create UDP socket
    sock = socket(AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) {
        perror("socket creation failed");
        exit(EXIT_FAILURE);
    }
    
    // Set up server address
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(SERVER_PORT);
    inet_pton(AF_INET, SERVER_IP, &server_addr.sin_addr);
    
    printf("UDP Echo Client (server: %s:%d)\n", SERVER_IP, SERVER_PORT);
    printf("Type messages (Ctrl+D to exit):\n");
    
    server_len = sizeof(server_addr);
    
    // Send and receive loop
    while (fgets(buffer, BUFFER_SIZE, stdin) != NULL) {
        bytes_sent = sendto(sock, buffer, strlen(buffer), 0,
                           (struct sockaddr *)&server_addr, server_len);
        if (bytes_sent < 0) {
            perror("sendto failed");
            break;
        }
        
        bytes_received = recvfrom(sock, buffer, BUFFER_SIZE - 1, 0,
                                 NULL, NULL);
        if (bytes_received < 0) {
            perror("recvfrom failed");
            break;
        }
        
        buffer[bytes_received] = '\0';
        printf("Echo: %s", buffer);
    }
    
    close(sock);
    printf("Disconnected\n");
    
    return 0;
}
```

Compile and test:
```bash
gcc -o udp-echo-client udp-echo-client.c

# Terminal 1:
./udp-echo-server

# Terminal 2:
./udp-echo-client
```

## Part 4: Non-Blocking Sockets

### 4.1 Non-Blocking Server with select()

```c
// nonblocking-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024

int set_nonblocking(int sock) {
    int flags = fcntl(sock, F_GETFL, 0);
    if (flags == -1) return -1;
    return fcntl(sock, F_SETFL, flags | O_NONBLOCK);
}

int main() {
    int server_fd, client_fd, max_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[BUFFER_SIZE];
    fd_set read_fds, master_fds;
    int opt = 1;
    
    // Create socket
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    // Bind
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 10);
    
    // Set non-blocking
    set_nonblocking(server_fd);
    
    printf("Non-blocking server listening on port %d\n", PORT);
    
    // Initialize fd sets
    FD_ZERO(&master_fds);
    FD_SET(server_fd, &master_fds);
    max_fd = server_fd;
    
    while (1) {
        read_fds = master_fds;
        
        // Wait for activity
        if (select(max_fd + 1, &read_fds, NULL, NULL, NULL) < 0) {
            perror("select failed");
            break;
        }
        
        // Check all file descriptors
        for (int fd = 0; fd <= max_fd; fd++) {
            if (!FD_ISSET(fd, &read_fds)) continue;
            
            if (fd == server_fd) {
                // New connection
                client_len = sizeof(client_addr);
                client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
                
                if (client_fd >= 0) {
                    char client_ip[INET_ADDRSTRLEN];
                    inet_ntop(AF_INET, &client_addr.sin_addr, client_ip, sizeof(client_ip));
                    printf("New client: %s:%d (fd=%d)\n", 
                           client_ip, ntohs(client_addr.sin_port), client_fd);
                    
                    set_nonblocking(client_fd);
                    FD_SET(client_fd, &master_fds);
                    if (client_fd > max_fd) max_fd = client_fd;
                }
            } else {
                // Data from client
                ssize_t bytes = recv(fd, buffer, BUFFER_SIZE - 1, 0);
                
                if (bytes <= 0) {
                    if (bytes == 0) {
                        printf("Client fd=%d disconnected\n", fd);
                    } else {
                        perror("recv failed");
                    }
                    close(fd);
                    FD_CLR(fd, &master_fds);
                } else {
                    buffer[bytes] = '\0';
                    printf("fd=%d: %s", fd, buffer);
                    send(fd, buffer, bytes, 0);  // Echo
                }
            }
        }
    }
    
    close(server_fd);
    return 0;
}
```

Compile and test:
```bash
gcc -o nonblocking-server nonblocking-server.c
./nonblocking-server
# Connect with: telnet localhost 8080
```

## Part 5: Getting Network Information

### 5.1 Host and Service Information

```c
// getaddrinfo-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/socket.h>
#include <netdb.h>
#include <arpa/inet.h>

int main(int argc, char *argv[]) {
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <host> <service>\n", argv[0]);
        fprintf(stderr, "Example: %s www.google.com http\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    struct addrinfo hints, *result, *rp;
    
    memset(&hints, 0, sizeof(hints));
    hints.ai_family = AF_UNSPEC;      // IPv4 or IPv6
    hints.ai_socktype = SOCK_STREAM;  // TCP
    
    int status = getaddrinfo(argv[1], argv[2], &hints, &result);
    if (status != 0) {
        fprintf(stderr, "getaddrinfo: %s\n", gai_strerror(status));
        exit(EXIT_FAILURE);
    }
    
    printf("Results for %s:%s\n\n", argv[1], argv[2]);
    
    for (rp = result; rp != NULL; rp = rp->ai_next) {
        char host[NI_MAXHOST];
        char service[NI_MAXSERV];
        
        getnameinfo(rp->ai_addr, rp->ai_addrlen,
                   host, sizeof(host),
                   service, sizeof(service),
                   NI_NUMERICHOST | NI_NUMERICSERV);
        
        printf("Address: %s\n", host);
        printf("Port: %s\n", service);
        printf("Family: %s\n", 
               rp->ai_family == AF_INET ? "IPv4" : "IPv6");
        printf("Socket type: %s\n",
               rp->ai_socktype == SOCK_STREAM ? "TCP" : "UDP");
        printf("\n");
    }
    
    freeaddrinfo(result);
    return 0;
}
```

Compile and test:
```bash
gcc -o getaddrinfo-demo getaddrinfo-demo.c
./getaddrinfo-demo www.google.com http
./getaddrinfo-demo localhost 8080
```

## Challenge Exercises

### Challenge 1: Multi-Client Echo Server

Create a TCP echo server that handles multiple clients concurrently:

**Task:**
1. Accept multiple simultaneous clients
2. Echo messages from each client
3. Broadcast messages to all clients
4. Handle client disconnections gracefully
5. Display client count

<details>
<summary>Solution</summary>

```c
// multi-client-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define MAX_CLIENTS 10
#define BUFFER_SIZE 1024

int client_sockets[MAX_CLIENTS];
int client_count = 0;

void broadcast(const char *message, int sender_fd) {
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (client_sockets[i] > 0 && client_sockets[i] != sender_fd) {
            send(client_sockets[i], message, strlen(message), 0);
        }
    }
}

int main() {
    int server_fd, new_socket, max_sd, sd, activity;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    fd_set read_fds;
    char buffer[BUFFER_SIZE];
    int opt = 1;
    
    // Initialize client sockets
    for (int i = 0; i < MAX_CLIENTS; i++) {
        client_sockets[i] = 0;
    }
    
    // Create server socket
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 5);
    
    printf("Multi-client echo server listening on port %d\n", PORT);
    
    while (1) {
        FD_ZERO(&read_fds);
        FD_SET(server_fd, &read_fds);
        max_sd = server_fd;
        
        // Add child sockets to set
        for (int i = 0; i < MAX_CLIENTS; i++) {
            sd = client_sockets[i];
            if (sd > 0) FD_SET(sd, &read_fds);
            if (sd > max_sd) max_sd = sd;
        }
        
        activity = select(max_sd + 1, &read_fds, NULL, NULL, NULL);
        
        if (activity < 0) {
            perror("select error");
            continue;
        }
        
        // New connection
        if (FD_ISSET(server_fd, &read_fds)) {
            client_len = sizeof(client_addr);
            new_socket = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
            
            if (new_socket >= 0) {
                char client_ip[INET_ADDRSTRLEN];
                inet_ntop(AF_INET, &client_addr.sin_addr, client_ip, sizeof(client_ip));
                printf("New connection from %s:%d (fd=%d)\n",
                       client_ip, ntohs(client_addr.sin_port), new_socket);
                
                // Find empty slot
                int added = 0;
                for (int i = 0; i < MAX_CLIENTS; i++) {
                    if (client_sockets[i] == 0) {
                        client_sockets[i] = new_socket;
                        client_count++;
                        printf("Client count: %d\n", client_count);
                        
                        snprintf(buffer, BUFFER_SIZE, "Welcome! %d clients connected\n", client_count);
                        send(new_socket, buffer, strlen(buffer), 0);
                        added = 1;
                        break;
                    }
                }
                
                if (!added) {
                    const char *msg = "Server full\n";
                    send(new_socket, msg, strlen(msg), 0);
                    close(new_socket);
                }
            }
        }
        
        // Check client sockets
        for (int i = 0; i < MAX_CLIENTS; i++) {
            sd = client_sockets[i];
            if (sd == 0 || !FD_ISSET(sd, &read_fds)) continue;
            
            ssize_t bytes = recv(sd, buffer, BUFFER_SIZE - 1, 0);
            
            if (bytes <= 0) {
                if (bytes == 0) {
                    printf("Client fd=%d disconnected\n", sd);
                }
                close(sd);
                client_sockets[i] = 0;
                client_count--;
                printf("Client count: %d\n", client_count);
            } else {
                buffer[bytes] = '\0';
                printf("fd=%d: %s", sd, buffer);
                
                // Echo to sender
                send(sd, buffer, bytes, 0);
                
                // Broadcast to others
                char broadcast_msg[BUFFER_SIZE + 20];
                snprintf(broadcast_msg, sizeof(broadcast_msg), 
                        "[Broadcast] %s", buffer);
                broadcast(broadcast_msg, sd);
            }
        }
    }
    
    close(server_fd);
    return 0;
}
```

Test:
```bash
gcc -o multi-client-server multi-client-server.c
./multi-client-server
# Connect multiple clients with: telnet localhost 8080
```
</details>

### Challenge 2: File Transfer Protocol

Implement a simple file transfer system using sockets:

**Task:**
1. Client sends filename to server
2. Server sends file contents
3. Handle large files (chunking)
4. Progress indicator
5. Error handling

<details>
<summary>Solution</summary>

```c
// file-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 4096

void send_file(int client_fd, const char *filename) {
    FILE *file = fopen(filename, "rb");
    if (!file) {
        const char *error = "ERROR: File not found\n";
        send(client_fd, error, strlen(error), 0);
        return;
    }
    
    // Get file size
    fseek(file, 0, SEEK_END);
    long file_size = ftell(file);
    fseek(file, 0, SEEK_SET);
    
    // Send file size
    char size_buf[32];
    snprintf(size_buf, sizeof(size_buf), "SIZE:%ld\n", file_size);
    send(client_fd, size_buf, strlen(size_buf), 0);
    
    // Send file data
    char buffer[BUFFER_SIZE];
    size_t bytes_read;
    size_t total_sent = 0;
    
    while ((bytes_read = fread(buffer, 1, BUFFER_SIZE, file)) > 0) {
        ssize_t sent = send(client_fd, buffer, bytes_read, 0);
        if (sent < 0) {
            perror("send failed");
            break;
        }
        total_sent += sent;
        printf("Sent %zu/%ld bytes\r", total_sent, file_size);
        fflush(stdout);
    }
    
    printf("\nFile transfer complete\n");
    fclose(file);
}

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[256];
    int opt = 1;
    
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 5);
    
    printf("File transfer server listening on port %d\n", PORT);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_fd < 0) continue;
        
        printf("Client connected\n");
        
        // Receive filename
        ssize_t bytes = recv(client_fd, buffer, sizeof(buffer) - 1, 0);
        if (bytes > 0) {
            buffer[bytes] = '\0';
            // Remove newline
            buffer[strcspn(buffer, "\r\n")] = 0;
            
            printf("Requested file: %s\n", buffer);
            send_file(client_fd, buffer);
        }
        
        close(client_fd);
    }
    
    close(server_fd);
    return 0;
}
```

```c
// file-client.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define SERVER_IP "127.0.0.1"
#define SERVER_PORT 8080
#define BUFFER_SIZE 4096

int main(int argc, char *argv[]) {
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <remote_file> <local_file>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    int sock;
    struct sockaddr_in server_addr;
    char buffer[BUFFER_SIZE];
    
    sock = socket(AF_INET, SOCK_STREAM, 0);
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(SERVER_PORT);
    inet_pton(AF_INET, SERVER_IP, &server_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("connection failed");
        exit(EXIT_FAILURE);
    }
    
    printf("Connected to server\n");
    
    // Send filename
    snprintf(buffer, BUFFER_SIZE, "%s\n", argv[1]);
    send(sock, buffer, strlen(buffer), 0);
    
    // Receive file size
    ssize_t bytes = recv(sock, buffer, BUFFER_SIZE - 1, 0);
    if (bytes <= 0) {
        fprintf(stderr, "Failed to receive file info\n");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    buffer[bytes] = '\0';
    
    if (strncmp(buffer, "ERROR:", 6) == 0) {
        printf("%s", buffer);
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    long file_size = 0;
    sscanf(buffer, "SIZE:%ld", &file_size);
    printf("Receiving file: %ld bytes\n", file_size);
    
    // Receive file
    FILE *file = fopen(argv[2], "wb");
    if (!file) {
        perror("fopen");
        close(sock);
        exit(EXIT_FAILURE);
    }
    
    size_t total_received = 0;
    while (total_received < file_size) {
        bytes = recv(sock, buffer, BUFFER_SIZE, 0);
        if (bytes <= 0) break;
        
        fwrite(buffer, 1, bytes, file);
        total_received += bytes;
        
        printf("Received %zu/%ld bytes (%d%%)\r",
               total_received, file_size,
               (int)((total_received * 100) / file_size));
        fflush(stdout);
    }
    
    printf("\nFile transfer complete\n");
    
    fclose(file);
    close(sock);
    
    return 0;
}
```

Test:
```bash
gcc -o file-server file-server.c
gcc -o file-client file-client.c

# Create test file
echo "This is test file content" > testfile.txt

# Terminal 1:
./file-server

# Terminal 2:
./file-client testfile.txt downloaded.txt
cat downloaded.txt
```
</details>

### Challenge 3: Simple Chat Application

Build a multi-user chat application:

**Task:**
1. Users can set nicknames
2. Private messaging
3. Public broadcast
4. User list command
5. Clean disconnection

<details>
<summary>Hint</summary>

Track each client with a structure containing:
- Socket file descriptor
- Nickname
- Status (connected/disconnected)

Implement commands:
- `/nick <name>` - Set nickname
- `/msg <user> <text>` - Private message
- `/list` - Show users
- `/quit` - Disconnect

Use select() to handle multiple clients simultaneously.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Understand socket address structures (sockaddr_in)
- [ ] Create TCP and UDP sockets
- [ ] Set socket options (SO_REUSEADDR, buffers, etc.)
- [ ] Build a simple TCP echo server
- [ ] Build a simple TCP client
- [ ] Build a UDP echo server/client
- [ ] Use non-blocking I/O with select()
- [ ] Handle multiple clients concurrently
- [ ] Use getaddrinfo() for name resolution
- [ ] Transfer data reliably over sockets

## Quick Reference

```c
// Socket creation
int socket(int domain, int type, int protocol);
  domain: AF_INET, AF_INET6
  type: SOCK_STREAM, SOCK_DGRAM
  protocol: 0 (auto)

// TCP Server
bind(sock, addr, addr_len);
listen(sock, backlog);
client = accept(sock, client_addr, addr_len);
recv(sock, buffer, size, flags);
send(sock, buffer, size, flags);

// TCP Client
connect(sock, server_addr, addr_len);

// UDP
sendto(sock, buffer, size, flags, dest_addr, addr_len);
recvfrom(sock, buffer, size, flags, src_addr, addr_len);

// Options
setsockopt(sock, SOL_SOCKET, option, &value, sizeof(value));
getsockopt(sock, SOL_SOCKET, option, &value, &len);

// Address conversion
inet_pton(AF_INET, "192.168.1.1", &addr.sin_addr);
inet_ntop(AF_INET, &addr.sin_addr, str, sizeof(str));

// Multiplexing
select(max_fd + 1, &read_fds, &write_fds, &except_fds, timeout);
```

## Cleanup

```bash
rm -f address-demo socket-basic socket-options
rm -f tcp-echo-server tcp-echo-client
rm -f udp-echo-server udp-echo-client
rm -f nonblocking-server getaddrinfo-demo
rm -f multi-client-server file-server file-client
rm -f testfile.txt downloaded.txt
```

## Additional Resources

- `man 7 socket` - Socket overview
- `man 7 ip` - IPv4 protocol
- `man 7 tcp` - TCP protocol
- `man 7 udp` - UDP protocol
- "Beej's Guide to Network Programming"
- "Unix Network Programming" by W. Richard Stevens

---

**Next Lab:** [Lab 02: TCP Client-Server Programming](lab02-tcp-programming.md)
