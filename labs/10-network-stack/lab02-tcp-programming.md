# Lab 02: TCP Client-Server Programming

**Estimated Time:** 80 minutes

## Objective
In this lab, you will build advanced TCP client-server applications using different concurrency models (forking, threading), implement custom protocols, handle connection states, and learn about TCP flow control and performance optimization.

## Prerequisites
- Completion of Lab 01 (Socket Programming Basics)
- Understanding of processes and threads
- Familiarity with TCP protocol concepts
- GCC compiler with pthread support

## Part 1: Concurrent Servers

### 1.1 Fork-Based Concurrent Server

```c
// fork-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <signal.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024

volatile int child_count = 0;

void sigchld_handler(int sig) {
    while (waitpid(-1, NULL, WNOHANG) > 0) {
        child_count--;
    }
}

void handle_client(int client_fd, struct sockaddr_in *client_addr) {
    char buffer[BUFFER_SIZE];
    char client_ip[INET_ADDRSTRLEN];
    
    inet_ntop(AF_INET, &client_addr->sin_addr, client_ip, sizeof(client_ip));
    printf("[PID %d] Handling client %s:%d\n",
           getpid(), client_ip, ntohs(client_addr->sin_port));
    
    const char *welcome = "Welcome to Fork Server!\nType 'quit' to exit.\n";
    send(client_fd, welcome, strlen(welcome), 0);
    
    while (1) {
        ssize_t bytes = recv(client_fd, buffer, BUFFER_SIZE - 1, 0);
        
        if (bytes <= 0) {
            printf("[PID %d] Client disconnected\n", getpid());
            break;
        }
        
        buffer[bytes] = '\0';
        
        if (strncmp(buffer, "quit", 4) == 0) {
            const char *goodbye = "Goodbye!\n";
            send(client_fd, goodbye, strlen(goodbye), 0);
            break;
        }
        
        // Echo with process ID
        char response[BUFFER_SIZE + 50];
        snprintf(response, sizeof(response), "[Server PID %d] %s", getpid(), buffer);
        send(client_fd, response, strlen(response), 0);
    }
    
    close(client_fd);
}

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    int opt = 1;
    
    // Set up SIGCHLD handler
    signal(SIGCHLD, sigchld_handler);
    
    // Create socket
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    if (server_fd < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    // Bind
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    if (bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("bind");
        close(server_fd);
        exit(EXIT_FAILURE);
    }
    
    // Listen
    if (listen(server_fd, 10) < 0) {
        perror("listen");
        close(server_fd);
        exit(EXIT_FAILURE);
    }
    
    printf("Fork-based server listening on port %d (PID %d)\n", PORT, getpid());
    
    while (1) {
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_fd < 0) {
            perror("accept");
            continue;
        }
        
        pid_t pid = fork();
        
        if (pid < 0) {
            perror("fork");
            close(client_fd);
            continue;
        }
        
        if (pid == 0) {
            // Child process
            close(server_fd);  // Child doesn't need listener
            handle_client(client_fd, &client_addr);
            exit(EXIT_SUCCESS);
        } else {
            // Parent process
            close(client_fd);  // Parent doesn't need client socket
            child_count++;
            printf("Active children: %d\n", child_count);
        }
    }
    
    close(server_fd);
    return 0;
}
```

Compile and test:
```bash
gcc -o fork-server fork-server.c
./fork-server
# Test with: telnet localhost 8080
```

**Question:** What are the advantages and disadvantages of forking for each client?

### 1.2 Thread-Based Concurrent Server

```c
// thread-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define PORT 8080
#define BUFFER_SIZE 1024
#define MAX_CLIENTS 100

typedef struct {
    int socket;
    struct sockaddr_in address;
    int thread_id;
} client_info_t;

pthread_mutex_t client_mutex = PTHREAD_MUTEX_INITIALIZER;
int client_count = 0;

void *handle_client_thread(void *arg) {
    client_info_t *client = (client_info_t *)arg;
    char buffer[BUFFER_SIZE];
    char client_ip[INET_ADDRSTRLEN];
    
    pthread_detach(pthread_self());  // Auto cleanup
    
    inet_ntop(AF_INET, &client->address.sin_addr, client_ip, sizeof(client_ip));
    printf("[Thread %d] Handling client %s:%d\n",
           client->thread_id, client_ip, ntohs(client->address.sin_port));
    
    const char *welcome = "Welcome to Thread Server!\nType 'quit' to exit.\n";
    send(client->socket, welcome, strlen(welcome), 0);
    
    while (1) {
        ssize_t bytes = recv(client->socket, buffer, BUFFER_SIZE - 1, 0);
        
        if (bytes <= 0) {
            printf("[Thread %d] Client disconnected\n", client->thread_id);
            break;
        }
        
        buffer[bytes] = '\0';
        
        if (strncmp(buffer, "quit", 4) == 0) {
            const char *goodbye = "Goodbye!\n";
            send(client->socket, goodbye, strlen(goodbye), 0);
            break;
        }
        
        // Echo with thread ID
        char response[BUFFER_SIZE + 50];
        snprintf(response, sizeof(response), "[Thread %d] %s", client->thread_id, buffer);
        send(client->socket, response, strlen(response), 0);
    }
    
    close(client->socket);
    
    pthread_mutex_lock(&client_mutex);
    client_count--;
    printf("Active clients: %d\n", client_count);
    pthread_mutex_unlock(&client_mutex);
    
    free(client);
    return NULL;
}

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    pthread_t thread_id;
    int opt = 1;
    int next_thread_id = 1;
    
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 10);
    
    printf("Thread-based server listening on port %d\n", PORT);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_fd < 0) {
            perror("accept");
            continue;
        }
        
        pthread_mutex_lock(&client_mutex);
        if (client_count >= MAX_CLIENTS) {
            pthread_mutex_unlock(&client_mutex);
            const char *msg = "Server full\n";
            send(client_fd, msg, strlen(msg), 0);
            close(client_fd);
            continue;
        }
        
        client_info_t *client = malloc(sizeof(client_info_t));
        client->socket = client_fd;
        client->address = client_addr;
        client->thread_id = next_thread_id++;
        
        client_count++;
        pthread_mutex_unlock(&client_mutex);
        
        if (pthread_create(&thread_id, NULL, handle_client_thread, client) != 0) {
            perror("pthread_create");
            close(client_fd);
            free(client);
            
            pthread_mutex_lock(&client_mutex);
            client_count--;
            pthread_mutex_unlock(&client_mutex);
        }
    }
    
    close(server_fd);
    return 0;
}
```

Compile and test:
```bash
gcc -o thread-server thread-server.c -pthread
./thread-server
```

## Part 2: Protocol Design

### 2.1 Simple Line-Based Protocol

```c
// protocol-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <time.h>

#define PORT 8080
#define BUFFER_SIZE 1024

typedef enum {
    CMD_ECHO,
    CMD_TIME,
    CMD_UPPER,
    CMD_REVERSE,
    CMD_QUIT,
    CMD_UNKNOWN
} command_t;

command_t parse_command(const char *cmd) {
    if (strncmp(cmd, "ECHO ", 5) == 0) return CMD_ECHO;
    if (strcmp(cmd, "TIME") == 0) return CMD_TIME;
    if (strncmp(cmd, "UPPER ", 6) == 0) return CMD_UPPER;
    if (strncmp(cmd, "REVERSE ", 8) == 0) return CMD_REVERSE;
    if (strcmp(cmd, "QUIT") == 0) return CMD_QUIT;
    return CMD_UNKNOWN;
}

void reverse_string(char *str) {
    int len = strlen(str);
    for (int i = 0; i < len / 2; i++) {
        char temp = str[i];
        str[i] = str[len - 1 - i];
        str[len - 1 - i] = temp;
    }
}

void handle_client(int client_fd) {
    char buffer[BUFFER_SIZE];
    char response[BUFFER_SIZE];
    
    const char *welcome = "OK Welcome to Protocol Server\n"
                         "Commands: ECHO <text>, TIME, UPPER <text>, REVERSE <text>, QUIT\n";
    send(client_fd, welcome, strlen(welcome), 0);
    
    while (1) {
        ssize_t bytes = recv(client_fd, buffer, BUFFER_SIZE - 1, 0);
        
        if (bytes <= 0) break;
        
        buffer[bytes] = '\0';
        buffer[strcspn(buffer, "\r\n")] = 0;  // Remove newline
        
        printf("Received: %s\n", buffer);
        
        command_t cmd = parse_command(buffer);
        
        switch (cmd) {
            case CMD_ECHO: {
                snprintf(response, BUFFER_SIZE, "OK %s\n", buffer + 5);
                break;
            }
            
            case CMD_TIME: {
                time_t now = time(NULL);
                struct tm *tm_info = localtime(&now);
                snprintf(response, BUFFER_SIZE, "OK %s", asctime(tm_info));
                break;
            }
            
            case CMD_UPPER: {
                char *text = buffer + 6;
                for (int i = 0; text[i]; i++) {
                    text[i] = toupper(text[i]);
                }
                snprintf(response, BUFFER_SIZE, "OK %s\n", text);
                break;
            }
            
            case CMD_REVERSE: {
                char *text = buffer + 8;
                reverse_string(text);
                snprintf(response, BUFFER_SIZE, "OK %s\n", text);
                break;
            }
            
            case CMD_QUIT: {
                strcpy(response, "OK Goodbye\n");
                send(client_fd, response, strlen(response), 0);
                return;
            }
            
            default: {
                strcpy(response, "ERROR Unknown command\n");
                break;
            }
        }
        
        send(client_fd, response, strlen(response), 0);
    }
}

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    int opt = 1;
    
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 5);
    
    printf("Protocol server listening on port %d\n", PORT);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_fd < 0) continue;
        
        printf("Client connected\n");
        handle_client(client_fd);
        close(client_fd);
        printf("Client disconnected\n");
    }
    
    close(server_fd);
    return 0;
}
```

```c
// protocol-client.c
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
    char send_buffer[BUFFER_SIZE];
    char recv_buffer[BUFFER_SIZE];
    
    sock = socket(AF_INET, SOCK_STREAM, 0);
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(SERVER_PORT);
    inet_pton(AF_INET, SERVER_IP, &server_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("connection failed");
        exit(EXIT_FAILURE);
    }
    
    // Receive welcome message
    recv(sock, recv_buffer, BUFFER_SIZE - 1, 0);
    printf("%s\n", recv_buffer);
    
    printf("Enter commands (or 'QUIT' to exit):\n");
    
    while (fgets(send_buffer, BUFFER_SIZE, stdin) != NULL) {
        send(sock, send_buffer, strlen(send_buffer), 0);
        
        ssize_t bytes = recv(sock, recv_buffer, BUFFER_SIZE - 1, 0);
        if (bytes <= 0) break;
        
        recv_buffer[bytes] = '\0';
        printf("Server: %s", recv_buffer);
        
        if (strncmp(recv_buffer, "OK Goodbye", 10) == 0) {
            break;
        }
    }
    
    close(sock);
    return 0;
}
```

Compile and test:
```bash
gcc -o protocol-server protocol-server.c
gcc -o protocol-client protocol-client.c

# Terminal 1:
./protocol-server

# Terminal 2:
./protocol-client
# Try: ECHO Hello
#      TIME
#      UPPER hello world
#      REVERSE stressed
#      QUIT
```

### 2.2 Binary Protocol with Length Prefix

```c
// binary-protocol.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <stdint.h>

#define PORT 8080

// Message format: [4-byte length][1-byte type][payload]
typedef enum {
    MSG_TEXT = 1,
    MSG_BINARY = 2,
    MSG_ACK = 3
} message_type_t;

typedef struct {
    uint32_t length;  // Network byte order
    uint8_t type;
    char payload[];
} __attribute__((packed)) message_t;

ssize_t send_message(int sock, uint8_t type, const void *payload, size_t payload_len) {
    size_t total_len = sizeof(uint32_t) + sizeof(uint8_t) + payload_len;
    char *buffer = malloc(total_len);
    
    uint32_t net_len = htonl(payload_len);
    memcpy(buffer, &net_len, sizeof(uint32_t));
    memcpy(buffer + sizeof(uint32_t), &type, sizeof(uint8_t));
    memcpy(buffer + sizeof(uint32_t) + sizeof(uint8_t), payload, payload_len);
    
    ssize_t sent = send(sock, buffer, total_len, 0);
    free(buffer);
    
    return sent;
}

ssize_t recv_message(int sock, message_t **msg) {
    uint32_t length;
    
    // Receive length
    if (recv(sock, &length, sizeof(uint32_t), MSG_WAITALL) != sizeof(uint32_t)) {
        return -1;
    }
    
    length = ntohl(length);
    
    // Allocate message
    *msg = malloc(sizeof(uint32_t) + sizeof(uint8_t) + length);
    (*msg)->length = length;
    
    // Receive type
    if (recv(sock, &(*msg)->type, sizeof(uint8_t), MSG_WAITALL) != sizeof(uint8_t)) {
        free(*msg);
        return -1;
    }
    
    // Receive payload
    if (length > 0) {
        if (recv(sock, (*msg)->payload, length, MSG_WAITALL) != length) {
            free(*msg);
            return -1;
        }
    }
    
    return sizeof(uint32_t) + sizeof(uint8_t) + length;
}

void handle_client(int client_fd) {
    message_t *msg;
    
    printf("Client connected\n");
    
    while (recv_message(client_fd, &msg) > 0) {
        printf("Received message: type=%d, length=%u\n", msg->type, msg->length);
        
        if (msg->type == MSG_TEXT) {
            printf("Text: %.*s\n", msg->length, msg->payload);
            
            // Send ACK
            const char *ack = "OK";
            send_message(client_fd, MSG_ACK, ack, strlen(ack));
        }
        
        free(msg);
    }
    
    printf("Client disconnected\n");
}

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    int opt = 1;
    
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 5);
    
    printf("Binary protocol server listening on port %d\n", PORT);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_fd < 0) continue;
        
        handle_client(client_fd);
        close(client_fd);
    }
    
    close(server_fd);
    return 0;
}
```

Test client (Python for simplicity):
```python
#!/usr/bin/env python3
import socket
import struct

def send_message(sock, msg_type, payload):
    length = len(payload)
    header = struct.pack('!IB', length, msg_type)
    sock.sendall(header + payload.encode())

def recv_message(sock):
    header = sock.recv(5)
    if len(header) < 5:
        return None, None
    
    length, msg_type = struct.unpack('!IB', header)
    payload = sock.recv(length).decode()
    return msg_type, payload

sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
sock.connect(('127.0.0.1', 8080))

send_message(sock, 1, "Hello, Server!")
msg_type, payload = recv_message(sock)
print(f"Received: type={msg_type}, payload={payload}")

sock.close()
```

## Part 3: Connection Management

### 3.1 Connection Timeout

```c
// timeout-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>

#define PORT 8080
#define TIMEOUT_SECONDS 10
#define BUFFER_SIZE 1024

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[BUFFER_SIZE];
    struct timeval timeout;
    int opt = 1;
    
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 5);
    
    printf("Timeout server (timeout: %d seconds)\n", TIMEOUT_SECONDS);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_fd < 0) continue;
        
        // Set receive timeout
        timeout.tv_sec = TIMEOUT_SECONDS;
        timeout.tv_usec = 0;
        setsockopt(client_fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
        
        printf("Client connected (will timeout in %d seconds)\n", TIMEOUT_SECONDS);
        
        const char *msg = "Connected! You have 10 seconds to send data.\n";
        send(client_fd, msg, strlen(msg), 0);
        
        ssize_t bytes = recv(client_fd, buffer, BUFFER_SIZE - 1, 0);
        
        if (bytes < 0) {
            printf("Client timed out\n");
            const char *timeout_msg = "Connection timed out\n";
            send(client_fd, timeout_msg, strlen(timeout_msg), 0);
        } else if (bytes > 0) {
            buffer[bytes] = '\0';
            printf("Received: %s", buffer);
            send(client_fd, buffer, bytes, 0);
        }
        
        close(client_fd);
    }
    
    close(server_fd);
    return 0;
}
```

Compile and test:
```bash
gcc -o timeout-server timeout-server.c
./timeout-server
# Connect and wait: telnet localhost 8080
```

### 3.2 Keep-Alive and Connection Health

```c
// keepalive-server.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/tcp.h>

#define PORT 8080

int main() {
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    int opt = 1;
    
    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(PORT);
    
    bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_fd, 5);
    
    printf("Keep-alive server listening\n");
    
    client_len = sizeof(client_addr);
    client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
    
    // Enable TCP keep-alive
    int keepalive = 1;
    setsockopt(client_fd, SOL_SOCKET, SO_KEEPALIVE, &keepalive, sizeof(keepalive));
    
    // Configure keep-alive parameters (Linux-specific)
    int keepidle = 60;   // Start probes after 60 seconds
    int keepintvl = 10;  // Send probe every 10 seconds
    int keepcnt = 3;     // Drop connection after 3 failed probes
    
    setsockopt(client_fd, IPPROTO_TCP, TCP_KEEPIDLE, &keepidle, sizeof(keepidle));
    setsockopt(client_fd, IPPROTO_TCP, TCP_KEEPINTVL, &keepintvl, sizeof(keepintvl));
    setsockopt(client_fd, IPPROTO_TCP, TCP_KEEPCNT, &keepcnt, sizeof(keepcnt));
    
    printf("Client connected with keep-alive enabled\n");
    printf("  Keep-alive idle: %d seconds\n", keepidle);
    printf("  Keep-alive interval: %d seconds\n", keepintvl);
    printf("  Keep-alive probe count: %d\n", keepcnt);
    
    // Keep connection open
    char buffer[1024];
    while (recv(client_fd, buffer, sizeof(buffer), 0) > 0) {
        // Process data
    }
    
    printf("Connection closed\n");
    close(client_fd);
    close(server_fd);
    
    return 0;
}
```

Compile:
```bash
gcc -o keepalive-server keepalive-server.c
./keepalive-server
```

## Part 4: TCP Flow Control

### 4.1 Send/Receive Buffer Tuning

```c
// buffer-tuning.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <time.h>

#define PORT 8080
#define DATA_SIZE (10 * 1024 * 1024)  // 10 MB

void print_buffer_sizes(int sock) {
    int sndbuf, rcvbuf;
    socklen_t len = sizeof(int);
    
    getsockopt(sock, SOL_SOCKET, SO_SNDBUF, &sndbuf, &len);
    getsockopt(sock, SOL_SOCKET, SO_RCVBUF, &rcvbuf, &len);
    
    printf("Send buffer: %d bytes\n", sndbuf);
    printf("Receive buffer: %d bytes\n", rcvbuf);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <server|client>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    if (strcmp(argv[1], "server") == 0) {
        int server_fd, client_fd;
        struct sockaddr_in server_addr, client_addr;
        socklen_t client_len;
        char *data = malloc(DATA_SIZE);
        int opt = 1;
        
        server_fd = socket(AF_INET, SOCK_STREAM, 0);
        setsockopt(server_fd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
        
        // Increase buffer sizes
        int bufsize = 256 * 1024;  // 256 KB
        setsockopt(server_fd, SOL_SOCKET, SO_SNDBUF, &bufsize, sizeof(bufsize));
        setsockopt(server_fd, SOL_SOCKET, SO_RCVBUF, &bufsize, sizeof(bufsize));
        
        memset(&server_addr, 0, sizeof(server_addr));
        server_addr.sin_family = AF_INET;
        server_addr.sin_addr.s_addr = INADDR_ANY;
        server_addr.sin_port = htons(PORT);
        
        bind(server_fd, (struct sockaddr *)&server_addr, sizeof(server_addr));
        listen(server_fd, 1);
        
        printf("Server buffer sizes:\n");
        print_buffer_sizes(server_fd);
        
        client_len = sizeof(client_addr);
        client_fd = accept(server_fd, (struct sockaddr *)&client_addr, &client_len);
        
        printf("\nSending %d MB...\n", DATA_SIZE / (1024 * 1024));
        
        clock_t start = clock();
        
        size_t total_sent = 0;
        while (total_sent < DATA_SIZE) {
            ssize_t sent = send(client_fd, data + total_sent, 
                              DATA_SIZE - total_sent, 0);
            if (sent < 0) break;
            total_sent += sent;
        }
        
        clock_t end = clock();
        double time_spent = (double)(end - start) / CLOCKS_PER_SEC;
        double throughput = (DATA_SIZE / (1024.0 * 1024.0)) / time_spent;
        
        printf("Sent %zu bytes in %.2f seconds\n", total_sent, time_spent);
        printf("Throughput: %.2f MB/s\n", throughput);
        
        close(client_fd);
        close(server_fd);
        free(data);
    } else {
        int sock;
        struct sockaddr_in server_addr;
        char buffer[65536];
        
        sock = socket(AF_INET, SOCK_STREAM, 0);
        
        // Increase buffer sizes
        int bufsize = 256 * 1024;
        setsockopt(sock, SOL_SOCKET, SO_SNDBUF, &bufsize, sizeof(bufsize));
        setsockopt(sock, SOL_SOCKET, SO_RCVBUF, &bufsize, sizeof(bufsize));
        
        memset(&server_addr, 0, sizeof(server_addr));
        server_addr.sin_family = AF_INET;
        server_addr.sin_port = htons(PORT);
        server_addr.sin_addr.s_addr = inet_addr("127.0.0.1");
        
        connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr));
        
        printf("Client buffer sizes:\n");
        print_buffer_sizes(sock);
        
        printf("\nReceiving data...\n");
        
        clock_t start = clock();
        
        size_t total_received = 0;
        ssize_t bytes;
        while ((bytes = recv(sock, buffer, sizeof(buffer), 0)) > 0) {
            total_received += bytes;
        }
        
        clock_t end = clock();
        double time_spent = (double)(end - start) / CLOCKS_PER_SEC;
        double throughput = (total_received / (1024.0 * 1024.0)) / time_spent;
        
        printf("Received %zu bytes in %.2f seconds\n", total_received, time_spent);
        printf("Throughput: %.2f MB/s\n", throughput);
        
        close(sock);
    }
    
    return 0;
}
```

Compile and test:
```bash
gcc -o buffer-tuning buffer-tuning.c

# Terminal 1:
./buffer-tuning server

# Terminal 2:
./buffer-tuning client
```

## Challenge Exercises

### Challenge 1: HTTP-Like Server

Implement a simple HTTP-like server:

**Task:**
1. Parse HTTP-style requests
2. Serve static files
3. Return proper headers
4. Handle 404 errors
5. Support concurrent clients

<details>
<summary>Hint</summary>

Request format:
```
GET /file.txt HTTP/1.0
Host: localhost

```

Response format:
```
HTTP/1.0 200 OK
Content-Length: 123
Content-Type: text/plain

[file contents]
```

Use threading or forking for concurrency.
</details>

### Challenge 2: Connection Pool

Create a client with connection pooling:

**Task:**
1. Maintain pool of persistent connections
2. Reuse connections
3. Handle connection failures
4. Automatic reconnection
5. Pool size limits

<details>
<summary>Hint</summary>

Structure:
```c
typedef struct {
    int *sockets;
    int pool_size;
    int current_index;
    pthread_mutex_t lock;
} connection_pool_t;
```

Functions:
- `init_pool(size)`
- `get_connection()`
- `release_connection(socket)`
- `close_pool()`
</details>

### Challenge 3: Reliable Message Queue

Build a reliable message queue over TCP:

**Task:**
1. Messages persist until acknowledged
2. Sequence numbers
3. Retransmission on timeout
4. In-order delivery
5. Flow control

<details>
<summary>Hint</summary>

Message structure:
```c
struct message {
    uint32_t seq_num;
    uint32_t ack_num;
    uint16_t flags;
    uint16_t payload_len;
    char payload[];
};
```

Track sent but unacknowledged messages and implement timeout-based retransmission.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create concurrent TCP servers (fork and thread)
- [ ] Design and implement custom protocols
- [ ] Parse line-based and binary protocols
- [ ] Handle connection timeouts
- [ ] Configure TCP keep-alive
- [ ] Tune send/receive buffers
- [ ] Measure network throughput
- [ ] Handle multiple simultaneous clients
- [ ] Implement graceful connection shutdown
- [ ] Debug TCP connection issues

## Quick Reference

```c
// Concurrency
fork()                           // Process per client
pthread_create(&tid, NULL, fn, arg)  // Thread per client

// Socket Options
SO_REUSEADDR    // Reuse address
SO_KEEPALIVE    // Enable TCP keep-alive
SO_RCVTIMEO     // Receive timeout
SO_SNDTIMEO     // Send timeout
SO_RCVBUF       // Receive buffer size
SO_SNDBUF       // Send buffer size

// TCP Options (IPPROTO_TCP)
TCP_NODELAY     // Disable Nagle's algorithm
TCP_KEEPIDLE    // Keep-alive idle time
TCP_KEEPINTVL   // Keep-alive interval
TCP_KEEPCNT     // Keep-alive probe count

// Signal Handling
signal(SIGCHLD, handler)  // Handle child termination
```

## Cleanup

```bash
rm -f fork-server thread-server
rm -f protocol-server protocol-client
rm -f binary-protocol timeout-server keepalive-server
rm -f buffer-tuning
```

## Additional Resources

- `man 7 tcp` - TCP protocol
- `man 2 setsockopt` - Socket options
- `man 2 fork` - Process creation
- `man 3 pthread_create` - Thread creation
- "TCP/IP Illustrated" by Stevens
- "Unix Network Programming" Volume 1

---

**Next Lab:** [Lab 03: UDP and Multicast Programming](lab03-udp-multicast.md)
