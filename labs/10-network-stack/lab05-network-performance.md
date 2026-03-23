# Lab 05: Network Performance and Optimization

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn to measure, analyze, and optimize network application performance. You'll explore profiling tools, implement performance benchmarks, optimize TCP/UDP applications, and debug network issues using advanced techniques.

## Prerequisites
- Completion of Labs 01-04
- Understanding of TCP/UDP programming
- Knowledge of socket options
- GCC compiler and system utilities
- Root/sudo access for some exercises

## Part 1: Network Performance Measurement

### 1.1 Basic Throughput Testing

```c
// throughput-test.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <arpa/inet.h>
#include <pthread.h>

#define BUFFER_SIZE 65536
#define TEST_DURATION 10  // seconds

struct stats {
    uint64_t bytes_sent;
    uint64_t bytes_received;
    double duration;
};

void *receiver_thread(void *arg) {
    int client_sock = *(int *)arg;
    char buffer[BUFFER_SIZE];
    uint64_t total_bytes = 0;
    
    while (1) {
        ssize_t bytes = recv(client_sock, buffer, sizeof(buffer), 0);
        if (bytes <= 0) break;
        total_bytes += bytes;
    }
    
    uint64_t *result = malloc(sizeof(uint64_t));
    *result = total_bytes;
    return result;
}

void run_server(int port) {
    int server_sock, client_sock;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    
    server_sock = socket(AF_INET, SOCK_STREAM, 0);
    if (server_sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    int reuse = 1;
    setsockopt(server_sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(port);
    
    if (bind(server_sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("bind");
        exit(EXIT_FAILURE);
    }
    
    listen(server_sock, 5);
    printf("Throughput server listening on port %d\n", port);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_sock = accept(server_sock, (struct sockaddr *)&client_addr, &client_len);
        
        if (client_sock < 0) {
            perror("accept");
            continue;
        }
        
        char client_ip[INET_ADDRSTRLEN];
        inet_ntop(AF_INET, &client_addr.sin_addr, client_ip, sizeof(client_ip));
        printf("Client connected: %s\n", client_ip);
        
        pthread_t thread;
        int *sock_ptr = malloc(sizeof(int));
        *sock_ptr = client_sock;
        pthread_create(&thread, NULL, receiver_thread, sock_ptr);
        
        uint64_t *bytes_received;
        pthread_join(thread, (void **)&bytes_received);
        
        printf("Received: %lu bytes\n", *bytes_received);
        free(bytes_received);
        free(sock_ptr);
        
        close(client_sock);
    }
    
    close(server_sock);
}

struct stats run_client(const char *host, int port, int duration) {
    int sock;
    struct sockaddr_in server_addr;
    char buffer[BUFFER_SIZE];
    struct timeval start, end;
    struct stats result = {0};
    
    memset(buffer, 'A', sizeof(buffer));
    
    sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        perror("socket");
        return result;
    }
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(port);
    inet_pton(AF_INET, host, &server_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("connect");
        close(sock);
        return result;
    }
    
    printf("Connected to %s:%d\n", host, port);
    printf("Sending data for %d seconds...\n", duration);
    
    gettimeofday(&start, NULL);
    
    while (1) {
        struct timeval now;
        gettimeofday(&now, NULL);
        
        double elapsed = (now.tv_sec - start.tv_sec) +
                        (now.tv_usec - start.tv_usec) / 1000000.0;
        
        if (elapsed >= duration) break;
        
        ssize_t sent = send(sock, buffer, sizeof(buffer), 0);
        if (sent < 0) {
            perror("send");
            break;
        }
        
        result.bytes_sent += sent;
    }
    
    gettimeofday(&end, NULL);
    close(sock);
    
    result.duration = (end.tv_sec - start.tv_sec) +
                     (end.tv_usec - start.tv_usec) / 1000000.0;
    
    return result;
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage:\n");
        fprintf(stderr, "  Server: %s -s [port]\n", argv[0]);
        fprintf(stderr, "  Client: %s -c <host> <port> [duration]\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    if (strcmp(argv[1], "-s") == 0) {
        int port = argc > 2 ? atoi(argv[2]) : 5001;
        run_server(port);
    } else if (strcmp(argv[1], "-c") == 0) {
        if (argc < 4) {
            fprintf(stderr, "Client requires host and port\n");
            exit(EXIT_FAILURE);
        }
        
        const char *host = argv[2];
        int port = atoi(argv[3]);
        int duration = argc > 4 ? atoi(argv[4]) : TEST_DURATION;
        
        struct stats s = run_client(host, port, duration);
        
        printf("\n=== Results ===\n");
        printf("Duration: %.2f seconds\n", s.duration);
        printf("Bytes sent: %lu\n", s.bytes_sent);
        printf("Throughput: %.2f MB/s\n", s.bytes_sent / s.duration / 1024 / 1024);
        printf("Throughput: %.2f Mbps\n", s.bytes_sent * 8 / s.duration / 1000000);
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o throughput-test throughput-test.c -lpthread

# Terminal 1 (server)
./throughput-test -s 5001

# Terminal 2 (client)
./throughput-test -c 127.0.0.1 5001 10
```

**Question:** What factors affect network throughput between client and server?

### 1.2 Latency Measurement

```c
// latency-test.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <arpa/inet.h>

#define NUM_SAMPLES 100
#define PAYLOAD_SIZE 64

struct latency_stats {
    double min;
    double max;
    double avg;
    double stddev;
    int samples;
};

double get_time_ms() {
    struct timeval tv;
    gettimeofday(&tv, NULL);
    return tv.tv_sec * 1000.0 + tv.tv_usec / 1000.0;
}

void calculate_stats(double *samples, int count, struct latency_stats *stats) {
    double sum = 0;
    double min = samples[0];
    double max = samples[0];
    
    for (int i = 0; i < count; i++) {
        sum += samples[i];
        if (samples[i] < min) min = samples[i];
        if (samples[i] > max) max = samples[i];
    }
    
    double avg = sum / count;
    
    double var_sum = 0;
    for (int i = 0; i < count; i++) {
        double diff = samples[i] - avg;
        var_sum += diff * diff;
    }
    
    stats->min = min;
    stats->max = max;
    stats->avg = avg;
    stats->stddev = sqrt(var_sum / count);
    stats->samples = count;
}

void run_echo_server(int port) {
    int server_sock, client_sock;
    struct sockaddr_in server_addr, client_addr;
    socklen_t client_len;
    char buffer[1024];
    
    server_sock = socket(AF_INET, SOCK_STREAM, 0);
    
    int reuse = 1;
    setsockopt(server_sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(port);
    
    bind(server_sock, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_sock, 5);
    
    printf("Latency echo server listening on port %d\n", port);
    
    while (1) {
        client_len = sizeof(client_addr);
        client_sock = accept(server_sock, (struct sockaddr *)&client_addr, &client_len);
        
        while (1) {
            ssize_t bytes = recv(client_sock, buffer, sizeof(buffer), 0);
            if (bytes <= 0) break;
            
            send(client_sock, buffer, bytes, 0);
        }
        
        close(client_sock);
    }
    
    close(server_sock);
}

struct latency_stats test_latency(const char *host, int port, int samples) {
    int sock;
    struct sockaddr_in server_addr;
    char send_buf[PAYLOAD_SIZE];
    char recv_buf[PAYLOAD_SIZE];
    double *rtts;
    struct latency_stats stats = {0};
    
    rtts = malloc(samples * sizeof(double));
    memset(send_buf, 'A', sizeof(send_buf));
    
    sock = socket(AF_INET, SOCK_STREAM, 0);
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(port);
    inet_pton(AF_INET, host, &server_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("connect");
        free(rtts);
        return stats;
    }
    
    printf("Testing latency to %s:%d (%d samples)...\n", host, port, samples);
    
    for (int i = 0; i < samples; i++) {
        double start = get_time_ms();
        
        send(sock, send_buf, sizeof(send_buf), 0);
        recv(sock, recv_buf, sizeof(recv_buf), 0);
        
        double end = get_time_ms();
        rtts[i] = end - start;
        
        if ((i + 1) % 10 == 0) {
            printf(".");
            fflush(stdout);
        }
        
        usleep(10000);  // 10ms between tests
    }
    
    printf("\n");
    
    calculate_stats(rtts, samples, &stats);
    free(rtts);
    close(sock);
    
    return stats;
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage:\n");
        fprintf(stderr, "  Server: %s -s [port]\n", argv[0]);
        fprintf(stderr, "  Client: %s -c <host> <port> [samples]\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    if (strcmp(argv[1], "-s") == 0) {
        int port = argc > 2 ? atoi(argv[2]) : 5002;
        run_echo_server(port);
    } else if (strcmp(argv[1], "-c") == 0) {
        if (argc < 4) {
            fprintf(stderr, "Client requires host and port\n");
            exit(EXIT_FAILURE);
        }
        
        const char *host = argv[2];
        int port = atoi(argv[3]);
        int samples = argc > 4 ? atoi(argv[4]) : NUM_SAMPLES;
        
        struct latency_stats stats = test_latency(host, port, samples);
        
        printf("\n=== Latency Statistics ===\n");
        printf("Samples: %d\n", stats.samples);
        printf("Min RTT: %.3f ms\n", stats.min);
        printf("Max RTT: %.3f ms\n", stats.max);
        printf("Avg RTT: %.3f ms\n", stats.avg);
        printf("Std Dev: %.3f ms\n", stats.stddev);
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o latency-test latency-test.c -lm

# Terminal 1 (server)
./latency-test -s 5002

# Terminal 2 (client)
./latency-test -c 127.0.0.1 5002 100
```

## Part 2: Buffer and Socket Optimization

### 2.1 Optimal Buffer Sizing

```c
// buffer-optimization.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <arpa/inet.h>

#define TEST_DATA_SIZE (10 * 1024 * 1024)  // 10 MB

double test_buffer_size(const char *host, int port, int buffer_size) {
    int sock;
    struct sockaddr_in server_addr;
    char *buffer;
    struct timeval start, end;
    uint64_t total_sent = 0;
    
    buffer = malloc(buffer_size);
    memset(buffer, 'A', buffer_size);
    
    sock = socket(AF_INET, SOCK_STREAM, 0);
    
    // Set socket buffer sizes
    setsockopt(sock, SOL_SOCKET, SO_SNDBUF, &buffer_size, sizeof(buffer_size));
    setsockopt(sock, SOL_SOCKET, SO_RCVBUF, &buffer_size, sizeof(buffer_size));
    
    // Disable Nagle's algorithm for consistent results
    int flag = 1;
    setsockopt(sock, IPPROTO_TCP, TCP_NODELAY, &flag, sizeof(flag));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(port);
    inet_pton(AF_INET, host, &server_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0) {
        perror("connect");
        free(buffer);
        return -1;
    }
    
    gettimeofday(&start, NULL);
    
    while (total_sent < TEST_DATA_SIZE) {
        ssize_t sent = send(sock, buffer, buffer_size, 0);
        if (sent < 0) break;
        total_sent += sent;
    }
    
    gettimeofday(&end, NULL);
    
    double duration = (end.tv_sec - start.tv_sec) +
                     (end.tv_usec - start.tv_usec) / 1000000.0;
    
    close(sock);
    free(buffer);
    
    return duration;
}

void run_sink_server(int port) {
    int server_sock, client_sock;
    struct sockaddr_in server_addr;
    char buffer[65536];
    
    server_sock = socket(AF_INET, SOCK_STREAM, 0);
    
    int reuse = 1;
    setsockopt(server_sock, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(port);
    
    bind(server_sock, (struct sockaddr *)&server_addr, sizeof(server_addr));
    listen(server_sock, 5);
    
    printf("Sink server listening on port %d\n", port);
    
    while (1) {
        client_sock = accept(server_sock, NULL, NULL);
        
        uint64_t total = 0;
        while (1) {
            ssize_t bytes = recv(client_sock, buffer, sizeof(buffer), 0);
            if (bytes <= 0) break;
            total += bytes;
        }
        
        printf("Received %lu bytes\n", total);
        close(client_sock);
    }
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage:\n");
        fprintf(stderr, "  Server: %s -s [port]\n", argv[0]);
        fprintf(stderr, "  Client: %s -c <host> <port>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    if (strcmp(argv[1], "-s") == 0) {
        int port = argc > 2 ? atoi(argv[2]) : 5003;
        run_sink_server(port);
    } else if (strcmp(argv[1], "-c") == 0) {
        if (argc < 4) {
            fprintf(stderr, "Client requires host and port\n");
            exit(EXIT_FAILURE);
        }
        
        const char *host = argv[2];
        int port = atoi(argv[3]);
        
        printf("Testing different buffer sizes...\n\n");
        
        int buffer_sizes[] = {1024, 4096, 8192, 16384, 32768, 65536};
        int num_sizes = sizeof(buffer_sizes) / sizeof(buffer_sizes[0]);
        
        for (int i = 0; i < num_sizes; i++) {
            int size = buffer_sizes[i];
            double duration = test_buffer_size(host, port, size);
            
            if (duration > 0) {
                double throughput = TEST_DATA_SIZE / duration / 1024 / 1024;
                printf("Buffer: %6d bytes  Duration: %.3f s  Throughput: %.2f MB/s\n",
                       size, duration, throughput);
            }
            
            sleep(1);  // Allow server to reset
        }
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o buffer-optimization buffer-optimization.c

# Terminal 1
./buffer-optimization -s 5003

# Terminal 2
./buffer-optimization -c 127.0.0.1 5003
```

### 2.2 TCP Tuning and Optimization

```c
// tcp-tuning.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <arpa/inet.h>

void print_tcp_info(int sock) {
    struct tcp_info info;
    socklen_t info_len = sizeof(info);
    
    if (getsockopt(sock, IPPROTO_TCP, TCP_INFO, &info, &info_len) == 0) {
        printf("\n=== TCP Info ===\n");
        printf("State: %u\n", info.tcpi_state);
        printf("RTT: %u us, Variance: %u us\n", info.tcpi_rtt, info.tcpi_rttvar);
        printf("Send MSS: %u\n", info.tcpi_snd_mss);
        printf("Receive MSS: %u\n", info.tcpi_rcv_mss);
        printf("Unacked packets: %u\n", info.tcpi_unacked);
        printf("Retransmits: %u\n", info.tcpi_retransmits);
        printf("Send cwnd: %u\n", info.tcpi_snd_cwnd);
        printf("Receive window: %u\n", info.tcpi_rcv_space);
    }
}

void optimize_tcp_socket(int sock) {
    // Disable Nagle's algorithm
    int flag = 1;
    setsockopt(sock, IPPROTO_TCP, TCP_NODELAY, &flag, sizeof(flag));
    printf("TCP_NODELAY enabled\n");
    
    // Enable TCP quickack
    flag = 1;
    setsockopt(sock, IPPROTO_TCP, TCP_QUICKACK, &flag, sizeof(flag));
    printf("TCP_QUICKACK enabled\n");
    
    // Set large socket buffers
    int buffer_size = 256 * 1024;  // 256 KB
    setsockopt(sock, SOL_SOCKET, SO_SNDBUF, &buffer_size, sizeof(buffer_size));
    setsockopt(sock, SOL_SOCKET, SO_RCVBUF, &buffer_size, sizeof(buffer_size));
    
    // Verify actual buffer sizes
    int actual_size;
    socklen_t len = sizeof(actual_size);
    
    getsockopt(sock, SOL_SOCKET, SO_SNDBUF, &actual_size, &len);
    printf("Send buffer: %d bytes\n", actual_size);
    
    getsockopt(sock, SOL_SOCKET, SO_RCVBUF, &actual_size, &len);
    printf("Receive buffer: %d bytes\n", actual_size);
    
    // Enable TCP cork (Linux)
    #ifdef TCP_CORK
    flag = 1;
    setsockopt(sock, IPPROTO_TCP, TCP_CORK, &flag, sizeof(flag));
    printf("TCP_CORK enabled\n");
    #endif
}

int main() {
    int sock;
    struct sockaddr_in server_addr;
    
    sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        perror("socket");
        exit(EXIT_FAILURE);
    }
    
    printf("=== Default Settings ===\n");
    
    int value;
    socklen_t len = sizeof(value);
    
    getsockopt(sock, IPPROTO_TCP, TCP_NODELAY, &value, &len);
    printf("TCP_NODELAY: %d\n", value);
    
    getsockopt(sock, SOL_SOCKET, SO_SNDBUF, &value, &len);
    printf("SO_SNDBUF: %d\n", value);
    
    getsockopt(sock, SOL_SOCKET, SO_RCVBUF, &value, &len);
    printf("SO_RCVBUF: %d\n", value);
    
    printf("\n=== Optimizing Socket ===\n");
    optimize_tcp_socket(sock);
    
    // Connect to test server
    memset(&server_addr, 0, sizeof(server_addr));
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(80);
    inet_pton(AF_INET, "8.8.8.8", &server_addr.sin_addr);
    
    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) == 0) {
        print_tcp_info(sock);
    }
    
    close(sock);
    return 0;
}
```

Compile and run:
```bash
gcc -o tcp-tuning tcp-tuning.c
./tcp-tuning
```

## Part 3: Network Profiling and Debugging

### 3.1 Connection Profiling

```c
// connection-profile.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <netdb.h>

struct connection_profile {
    double dns_lookup_time;
    double connection_time;
    double first_byte_time;
    double total_time;
};

double get_time_ms() {
    struct timeval tv;
    gettimeofday(&tv, NULL);
    return tv.tv_sec * 1000.0 + tv.tv_usec / 1000.0;
}

struct connection_profile profile_connection(const char *hostname, int port) {
    struct connection_profile prof = {0};
    struct addrinfo hints, *result;
    int sock;
    double start, dns_done, connect_done, first_byte;
    
    // DNS lookup
    start = get_time_ms();
    
    memset(&hints, 0, sizeof(hints));
    hints.ai_family = AF_INET;
    hints.ai_socktype = SOCK_STREAM;
    
    char port_str[16];
    snprintf(port_str, sizeof(port_str), "%d", port);
    
    if (getaddrinfo(hostname, port_str, &hints, &result) != 0) {
        fprintf(stderr, "DNS lookup failed\n");
        return prof;
    }
    
    dns_done = get_time_ms();
    prof.dns_lookup_time = dns_done - start;
    
    // Create socket
    sock = socket(result->ai_family, result->ai_socktype, result->ai_protocol);
    if (sock < 0) {
        freeaddrinfo(result);
        return prof;
    }
    
    // Connect
    if (connect(sock, result->ai_addr, result->ai_addrlen) < 0) {
        close(sock);
        freeaddrinfo(result);
        return prof;
    }
    
    connect_done = get_time_ms();
    prof.connection_time = connect_done - dns_done;
    
    // Send HTTP request
    char request[256];
    snprintf(request, sizeof(request),
             "GET / HTTP/1.0\r\nHost: %s\r\n\r\n", hostname);
    
    send(sock, request, strlen(request), 0);
    
    // Receive first byte
    char buffer[1];
    recv(sock, buffer, 1, 0);
    
    first_byte = get_time_ms();
    prof.first_byte_time = first_byte - connect_done;
    prof.total_time = first_byte - start;
    
    close(sock);
    freeaddrinfo(result);
    
    return prof;
}

int main(int argc, char *argv[]) {
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <hostname> <port>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    const char *hostname = argv[1];
    int port = atoi(argv[2]);
    
    printf("Profiling connection to %s:%d\n\n", hostname, port);
    
    struct connection_profile prof = profile_connection(hostname, port);
    
    printf("=== Connection Profile ===\n");
    printf("DNS Lookup:  %6.2f ms\n", prof.dns_lookup_time);
    printf("Connect:     %6.2f ms\n", prof.connection_time);
    printf("First Byte:  %6.2f ms\n", prof.first_byte_time);
    printf("Total:       %6.2f ms\n", prof.total_time);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o connection-profile connection-profile.c
./connection-profile www.google.com 80
./connection-profile github.com 443
```

### 3.2 Network Traffic Analysis

```bash
#!/bin/bash
# network-analysis.sh

echo "=== Network Performance Analysis ==="
echo

# Interface statistics
echo "1. Interface Statistics:"
ip -s link show

echo
echo "2. TCP Statistics:"
ss -s

echo
echo "3. Active Connections:"
ss -tan

echo
echo "4. Socket Memory:"
cat /proc/net/sockstat

echo
echo "5. TCP Tuning Parameters:"
echo "  tcp_window_scaling: $(cat /proc/sys/net/ipv4/tcp_window_scaling)"
echo "  tcp_timestamps: $(cat /proc/sys/net/ipv4/tcp_timestamps)"
echo "  tcp_sack: $(cat /proc/sys/net/ipv4/tcp_sack)"
echo "  tcp_fack: $(cat /proc/sys/net/ipv4/tcp_fack 2>/dev/null || echo 'N/A')"
echo "  tcp_rmem: $(cat /proc/sys/net/ipv4/tcp_rmem)"
echo "  tcp_wmem: $(cat /proc/sys/net/ipv4/tcp_wmem)"

echo
echo "6. Network Buffer Sizes:"
echo "  rmem_default: $(cat /proc/sys/net/core/rmem_default)"
echo "  rmem_max: $(cat /proc/sys/net/core/rmem_max)"
echo "  wmem_default: $(cat /proc/sys/net/core/wmem_default)"
echo "  wmem_max: $(cat /proc/sys/net/core/wmem_max)"

# Save to file
cat > /tmp/network-analysis.txt
```

Run:
```bash
chmod +x network-analysis.sh
./network-analysis.sh
```

## Challenge Exercises

### Challenge 1: Performance Dashboard

Build a real-time network performance monitoring dashboard:

**Task:**
1. Monitor multiple metrics simultaneously (throughput, latency, packet loss)
2. Display statistics in real-time
3. Track historical data (last 60 seconds)
4. Calculate percentiles (50th, 95th, 99th)
5. Detect performance anomalies

<details>
<summary>Hint</summary>

Use circular buffers for historical data. Update display every second using ANSI escape codes for terminal control. Calculate running statistics efficiently.
</details>

### Challenge 2: Load Testing Tool

Create a sophisticated load testing tool for network services:

**Task:**
1. Support concurrent connections (multi-threaded)
2. Configurable request rate
3. Measure response times
4. Generate load patterns (constant, ramp-up, spike)
5. Detailed statistics report (min/max/avg/percentiles)

<details>
<summary>Hint</summary>

Use thread pool for concurrent connections. Implement rate limiting with token bucket algorithm. Store timing data and calculate percentiles post-test.
</details>

### Challenge 3: Packet Loss Simulator

Build a tool to simulate and measure packet loss:

**Task:**
1. UDP-based communication
2. Sequence number tracking
3. Configurable packet loss rate
4. Detect and report lost packets
5. Calculate loss percentage and patterns

<details>
<summary>Hint</summary>

Sender includes sequence numbers in packets. Receiver tracks gaps in sequence. Use random number generator for simulated loss.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Measure network throughput accurately
- [ ] Calculate latency statistics (min/max/avg/stddev)
- [ ] Optimize buffer sizes for performance
- [ ] Configure TCP socket options
- [ ] Use TCP_INFO for connection monitoring
- [ ] Profile connection establishment
- [ ] Analyze network statistics
- [ ] Understand TCP tuning parameters
- [ ] Identify performance bottlenecks
- [ ] Interpret system network configuration

## Quick Reference

```bash
# System Network Tuning
sudo sysctl -w net.ipv4.tcp_window_scaling=1
sudo sysctl -w net.core.rmem_max=16777216
sudo sysctl -w net.core.wmem_max=16777216

# Socket Options
TCP_NODELAY         # Disable Nagle's algorithm
TCP_CORK            # Delay sending until full packets
TCP_QUICKACK        # Send ACKs immediately
SO_SNDBUF/SO_RCVBUF # Socket buffer sizes
SO_KEEPALIVE        # Enable keepalive

# Monitoring Commands
ss -tan              # TCP connections
ss -s                # Socket statistics
ip -s link           # Interface statistics
netstat -s           # Protocol statistics
cat /proc/net/tcp    # TCP connection table

# Performance Testing
iperf3 -s            # Throughput server
iperf3 -c <host>     # Throughput client
ping -c 100          # Latency test
traceroute           # Route analysis
```

## Cleanup

```bash
rm -f throughput-test latency-test
rm -f buffer-optimization tcp-tuning
rm -f connection-profile
rm -f network-analysis.sh
```

## Additional Resources

- `man 7 tcp` - TCP protocol
- `man 7 socket` - Socket API
- `man ss` - Socket statistics
- `man sysctl` - Kernel parameters
- TCP/IP Performance Tuning guides
- Linux kernel networking documentation

---

**Next Module:** [Module 11: Kernel Internals](../../11-kernel-internals/)
