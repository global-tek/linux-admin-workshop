# Lab 03: Inter-Process Communication (IPC)

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn various methods of inter-process communication (IPC) including pipes, FIFOs (named pipes), signals, and message queues. You'll understand when to use each mechanism and how to implement them in C.

## Prerequisites
- Completion of Labs 01-02
- Understanding of processes and file descriptors
- Familiarity with fork() and exec()
- GCC compiler installed

## Part 1: Pipes

### 1.1 Anonymous Pipes

Pipes provide one-way communication between related processes.

```c
// pipe-basic.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <sys/wait.h>

int main() {
    int pipefd[2];  // pipefd[0] = read end, pipefd[1] = write end
    pid_t pid;
    char buffer[100];
    
    // Create pipe
    if (pipe(pipefd) == -1) {
        perror("pipe");
        exit(EXIT_FAILURE);
    }
    
    pid = fork();
    
    if (pid == -1) {
        perror("fork");
        exit(EXIT_FAILURE);
    }
    
    if (pid == 0) {
        // Child process - writer
        close(pipefd[0]);  // Close unused read end
        
        const char *msg = "Hello from child process!";
        write(pipefd[1], msg, strlen(msg) + 1);
        
        printf("Child: Sent message\n");
        close(pipefd[1]);
        exit(EXIT_SUCCESS);
    } else {
        // Parent process - reader
        close(pipefd[1]);  // Close unused write end
        
        ssize_t n = read(pipefd[0], buffer, sizeof(buffer));
        
        if (n > 0) {
            printf("Parent: Received '%s'\n", buffer);
        }
        
        close(pipefd[0]);
        wait(NULL);  // Wait for child to finish
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o pipe-basic pipe-basic.c
./pipe-basic
```

**Question:** Why must we close unused pipe ends?

### 1.2 Two-Way Communication with Two Pipes

```c
// pipe-bidirectional.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <sys/wait.h>

int main() {
    int pipe1[2];  // Parent to child
    int pipe2[2];  // Child to parent
    pid_t pid;
    char buffer[100];
    
    if (pipe(pipe1) == -1 || pipe(pipe2) == -1) {
        perror("pipe");
        exit(EXIT_FAILURE);
    }
    
    pid = fork();
    
    if (pid == 0) {
        // Child process
        close(pipe1[1]);  // Close write end of pipe1
        close(pipe2[0]);  // Close read end of pipe2
        
        // Read from parent
        read(pipe1[0], buffer, sizeof(buffer));
        printf("Child received: %s\n", buffer);
        
        // Send response to parent
        const char *response = "Message received!";
        write(pipe2[1], response, strlen(response) + 1);
        
        close(pipe1[0]);
        close(pipe2[1]);
        exit(EXIT_SUCCESS);
    } else {
        // Parent process
        close(pipe1[0]);  // Close read end of pipe1
        close(pipe2[1]);  // Close write end of pipe2
        
        // Send to child
        const char *msg = "Hello from parent";
        write(pipe1[1], msg, strlen(msg) + 1);
        
        // Read response from child
        read(pipe2[0], buffer, sizeof(buffer));
        printf("Parent received: %s\n", buffer);
        
        close(pipe1[1]);
        close(pipe2[0]);
        wait(NULL);
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o pipe-bidirectional pipe-bidirectional.c
./pipe-bidirectional
```

### 1.3 Redirecting I/O with dup2()

```c
// pipe-redirect.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>

int main() {
    int pipefd[2];
    pid_t pid;
    
    if (pipe(pipefd) == -1) {
        perror("pipe");
        exit(EXIT_FAILURE);
    }
    
    pid = fork();
    
    if (pid == 0) {
        // Child: execute 'ls -l' with stdout redirected to pipe
        close(pipefd[0]);  // Close read end
        
        // Redirect stdout to pipe write end
        dup2(pipefd[1], STDOUT_FILENO);
        close(pipefd[1]);
        
        execlp("ls", "ls", "-l", NULL);
        perror("execlp");
        exit(EXIT_FAILURE);
    } else {
        // Parent: read from pipe
        close(pipefd[1]);  // Close write end
        
        char buffer[4096];
        ssize_t n;
        
        printf("Output from child process:\n");
        printf("==========================\n");
        
        while ((n = read(pipefd[0], buffer, sizeof(buffer) - 1)) > 0) {
            buffer[n] = '\0';
            printf("%s", buffer);
        }
        
        close(pipefd[0]);
        wait(NULL);
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o pipe-redirect pipe-redirect.c
./pipe-redirect
```

## Part 2: Named Pipes (FIFOs)

### 2.1 Creating and Using FIFOs

FIFOs allow unrelated processes to communicate.

```c
// fifo-writer.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include <string.h>

#define FIFO_PATH "/tmp/my_fifo"

int main() {
    int fd;
    
    // Create FIFO if it doesn't exist
    mkfifo(FIFO_PATH, 0666);
    
    printf("Writer: Opening FIFO...\n");
    
    // Open FIFO for writing (blocks until reader opens)
    fd = open(FIFO_PATH, O_WRONLY);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    printf("Writer: FIFO opened\n");
    
    // Send messages
    for (int i = 1; i <= 5; i++) {
        char msg[100];
        snprintf(msg, sizeof(msg), "Message %d", i);
        
        write(fd, msg, strlen(msg) + 1);
        printf("Writer: Sent '%s'\n", msg);
        sleep(1);
    }
    
    close(fd);
    printf("Writer: Done\n");
    
    return 0;
}
```

```c
// fifo-reader.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#define FIFO_PATH "/tmp/my_fifo"

int main() {
    int fd;
    char buffer[100];
    ssize_t n;
    
    printf("Reader: Opening FIFO...\n");
    
    // Open FIFO for reading (blocks until writer opens)
    fd = open(FIFO_PATH, O_RDONLY);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    printf("Reader: FIFO opened\n");
    
    // Read messages
    while ((n = read(fd, buffer, sizeof(buffer))) > 0) {
        printf("Reader: Received '%s'\n", buffer);
    }
    
    close(fd);
    printf("Reader: Done\n");
    
    // Clean up
    unlink(FIFO_PATH);
    
    return 0;
}
```

Compile and test:
```bash
gcc -o fifo-writer fifo-writer.c
gcc -o fifo-reader fifo-reader.c

# In one terminal:
./fifo-reader

# In another terminal:
./fifo-writer
```

### 2.2 Non-Blocking FIFO

```c
// fifo-nonblock.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include <errno.h>

#define FIFO_PATH "/tmp/nonblock_fifo"

int main() {
    int fd;
    char buffer[100];
    
    mkfifo(FIFO_PATH, 0666);
    
    // Open FIFO non-blocking
    fd = open(FIFO_PATH, O_RDONLY | O_NONBLOCK);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    printf("FIFO opened in non-blocking mode\n");
    printf("Attempting to read (will not block)...\n");
    
    for (int i = 0; i < 10; i++) {
        ssize_t n = read(fd, buffer, sizeof(buffer));
        
        if (n > 0) {
            buffer[n] = '\0';
            printf("Read: %s\n", buffer);
        } else if (n == 0) {
            printf("No writer yet\n");
        } else if (errno == EAGAIN) {
            printf("Would block (no data available)\n");
        } else {
            perror("read");
            break;
        }
        
        sleep(1);
    }
    
    close(fd);
    unlink(FIFO_PATH);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o fifo-nonblock fifo-nonblock.c
./fifo-nonblock
```

## Part 3: Signals

### 3.1 Sending and Handling Signals

```c
// signal-handler.c
#include <stdio.h>
#include <stdlib.h>
#include <signal.h>
#include <unistd.h>

volatile sig_atomic_t signal_count = 0;

void signal_handler(int signum) {
    signal_count++;
    printf("\nReceived signal %d (count: %d)\n", signum, signal_count);
    
    if (signal_count >= 3) {
        printf("Received 3 signals, exiting...\n");
        exit(0);
    }
}

int main() {
    // Register signal handler
    signal(SIGINT, signal_handler);
    signal(SIGTERM, signal_handler);
    
    printf("PID: %d\n", getpid());
    printf("Press Ctrl+C or send SIGTERM...\n");
    printf("(Will exit after 3 signals)\n");
    
    // Infinite loop
    while (1) {
        printf("Running... (signal count: %d)\n", signal_count);
        sleep(2);
    }
    
    return 0;
}
```

Compile and test:
```bash
gcc -o signal-handler signal-handler.c
./signal-handler
# Press Ctrl+C three times, or in another terminal: kill -TERM <pid>
```

### 3.2 Signal Sets and sigaction()

```c
// sigaction-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
#include <string.h>

void handler(int sig, siginfo_t *info, void *context) {
    printf("\nReceived signal %d\n", sig);
    printf("  Sent by PID: %d\n", info->si_pid);
    printf("  User ID: %d\n", info->si_uid);
}

int main() {
    struct sigaction sa;
    sigset_t mask;
    
    // Set up sigaction
    memset(&sa, 0, sizeof(sa));
    sa.sa_sigaction = handler;
    sa.sa_flags = SA_SIGINFO;  // Use sa_sigaction instead of sa_handler
    
    // Block SIGUSR2 during handler execution
    sigemptyset(&sa.sa_mask);
    sigaddset(&sa.sa_mask, SIGUSR2);
    
    // Register handler for SIGUSR1
    if (sigaction(SIGUSR1, &sa, NULL) == -1) {
        perror("sigaction");
        exit(EXIT_FAILURE);
    }
    
    printf("PID: %d\n", getpid());
    printf("Send SIGUSR1 with: kill -USR1 %d\n", getpid());
    
    // Block SIGUSR1 temporarily
    sigemptyset(&mask);
    sigaddset(&mask, SIGUSR1);
    
    printf("\nBlocking SIGUSR1 for 5 seconds...\n");
    sigprocmask(SIG_BLOCK, &mask, NULL);
    
    sleep(5);
    
    printf("Unblocking SIGUSR1...\n");
    sigprocmask(SIG_UNBLOCK, &mask, NULL);
    
    printf("Running normally...\n");
    
    while (1) {
        sleep(1);
    }
    
    return 0;
}
```

Compile and test:
```bash
gcc -o sigaction-demo sigaction-demo.c
./sigaction-demo
# In another terminal: kill -USR1 <pid>
```

### 3.3 Sending Signals Between Processes

```c
// signal-send.c
#include <stdio.h>
#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
#include <sys/wait.h>

void child_handler(int sig) {
    printf("Child: Received signal %d from parent\n", sig);
}

void parent_handler(int sig) {
    printf("Parent: Received signal %d from child\n", sig);
}

int main() {
    pid_t pid;
    
    pid = fork();
    
    if (pid == 0) {
        // Child process
        signal(SIGUSR1, child_handler);
        
        printf("Child PID: %d\n", getpid());
        
        // Wait for signal from parent
        pause();
        
        // Send signal to parent
        printf("Child: Sending SIGUSR2 to parent\n");
        kill(getppid(), SIGUSR2);
        
        exit(EXIT_SUCCESS);
    } else {
        // Parent process
        signal(SIGUSR2, parent_handler);
        
        printf("Parent PID: %d\n", getpid());
        sleep(1);
        
        // Send signal to child
        printf("Parent: Sending SIGUSR1 to child (PID %d)\n", pid);
        kill(pid, SIGUSR1);
        
        // Wait for signal from child
        pause();
        
        printf("Parent: Waiting for child to exit\n");
        wait(NULL);
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o signal-send signal-send.c
./signal-send
```

## Part 4: Message Queues (POSIX)

### 4.1 Creating and Using Message Queues

```c
// mq-send.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <mqueue.h>
#include <fcntl.h>
#include <sys/stat.h>

#define QUEUE_NAME "/test_queue"
#define MAX_MSG_SIZE 256

int main() {
    mqd_t mq;
    struct mq_attr attr;
    char buffer[MAX_MSG_SIZE];
    
    // Set queue attributes
    attr.mq_flags = 0;
    attr.mq_maxmsg = 10;
    attr.mq_msgsize = MAX_MSG_SIZE;
    attr.mq_curmsgs = 0;
    
    // Create/open message queue
    mq = mq_open(QUEUE_NAME, O_CREAT | O_WRONLY, 0644, &attr);
    if (mq == (mqd_t)-1) {
        perror("mq_open");
        exit(EXIT_FAILURE);
    }
    
    printf("Sending messages to queue...\n");
    
    // Send some messages with different priorities
    for (int i = 1; i <= 5; i++) {
        snprintf(buffer, sizeof(buffer), "Message %d", i);
        
        if (mq_send(mq, buffer, strlen(buffer) + 1, i) == -1) {
            perror("mq_send");
            exit(EXIT_FAILURE);
        }
        
        printf("Sent: %s (priority: %d)\n", buffer, i);
    }
    
    mq_close(mq);
    
    return 0;
}
```

```c
// mq-receive.c
#include <stdio.h>
#include <stdlib.h>
#include <mqueue.h>
#include <fcntl.h>

#define QUEUE_NAME "/test_queue"
#define MAX_MSG_SIZE 256

int main() {
    mqd_t mq;
    struct mq_attr attr;
    char buffer[MAX_MSG_SIZE];
    unsigned int priority;
    ssize_t bytes_read;
    
    // Open message queue
    mq = mq_open(QUEUE_NAME, O_RDONLY);
    if (mq == (mqd_t)-1) {
        perror("mq_open");
        exit(EXIT_FAILURE);
    }
    
    // Get queue attributes
    if (mq_getattr(mq, &attr) == -1) {
        perror("mq_getattr");
        exit(EXIT_FAILURE);
    }
    
    printf("Queue info:\n");
    printf("  Max messages: %ld\n", attr.mq_maxmsg);
    printf("  Max message size: %ld\n", attr.mq_msgsize);
    printf("  Current messages: %ld\n", attr.mq_curmsgs);
    printf("\nReceiving messages:\n");
    
    // Receive all messages (highest priority first)
    while (attr.mq_curmsgs > 0) {
        bytes_read = mq_receive(mq, buffer, attr.mq_msgsize, &priority);
        
        if (bytes_read == -1) {
            perror("mq_receive");
            exit(EXIT_FAILURE);
        }
        
        printf("Received: %s (priority: %u)\n", buffer, priority);
        
        mq_getattr(mq, &attr);
    }
    
    mq_close(mq);
    
    // Clean up
    mq_unlink(QUEUE_NAME);
    
    return 0;
}
```

Compile and test:
```bash
gcc -o mq-send mq-send.c -lrt
gcc -o mq-receive mq-receive.c -lrt

./mq-send
./mq-receive
```

### 4.2 Non-Blocking Message Queue

```c
// mq-nonblock.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <mqueue.h>
#include <fcntl.h>
#include <errno.h>
#include <time.h>

#define QUEUE_NAME "/nonblock_queue"
#define MAX_MSG_SIZE 256

int main() {
    mqd_t mq;
    struct mq_attr attr;
    char buffer[MAX_MSG_SIZE];
    unsigned int priority;
    
    attr.mq_flags = O_NONBLOCK;  // Non-blocking mode
    attr.mq_maxmsg = 10;
    attr.mq_msgsize = MAX_MSG_SIZE;
    attr.mq_curmsgs = 0;
    
    mq = mq_open(QUEUE_NAME, O_CREAT | O_RDWR, 0644, &attr);
    if (mq == (mqd_t)-1) {
        perror("mq_open");
        exit(EXIT_FAILURE);
    }
    
    // Try to receive from empty queue (won't block)
    printf("Attempting non-blocking receive from empty queue...\n");
    
    if (mq_receive(mq, buffer, MAX_MSG_SIZE, &priority) == -1) {
        if (errno == EAGAIN) {
            printf("Queue is empty (EAGAIN)\n");
        } else {
            perror("mq_receive");
        }
    }
    
    // Send a message
    strcpy(buffer, "Test message");
    mq_send(mq, buffer, strlen(buffer) + 1, 1);
    printf("Sent message\n");
    
    // Now receive should succeed
    if (mq_receive(mq, buffer, MAX_MSG_SIZE, &priority) != -1) {
        printf("Received: %s\n", buffer);
    }
    
    // Try timed receive with timeout
    struct timespec timeout;
    clock_gettime(CLOCK_REALTIME, &timeout);
    timeout.tv_sec += 2;  // 2 second timeout
    
    printf("Attempting timed receive with 2s timeout...\n");
    
    if (mq_timedreceive(mq, buffer, MAX_MSG_SIZE, &priority, &timeout) == -1) {
        if (errno == ETIMEDOUT) {
            printf("Timed out\n");
        } else {
            perror("mq_timedreceive");
        }
    }
    
    mq_close(mq);
    mq_unlink(QUEUE_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o mq-nonblock mq-nonblock.c -lrt
./mq-nonblock
```

## Challenge Exercises

### Challenge 1: Producer-Consumer with Pipes

Implement producer-consumer pattern using pipes:

**Task:**
1. Producer generates numbers
2. Consumer processes numbers
3. Use pipe for communication
4. Handle proper synchronization
5. Graceful shutdown

<details>
<summary>Solution</summary>

```c
// producer-consumer.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>

#define NUM_ITEMS 10

int main() {
    int pipefd[2];
    pid_t pid;
    
    if (pipe(pipefd) == -1) {
        perror("pipe");
        exit(EXIT_FAILURE);
    }
    
    pid = fork();
    
    if (pid == 0) {
        // Consumer process
        close(pipefd[1]);
        
        int item;
        int sum = 0;
        int count = 0;
        
        printf("Consumer: Ready to receive\n");
        
        while (read(pipefd[0], &item, sizeof(item)) > 0) {
            printf("Consumer: Received %d\n", item);
            sum += item;
            count++;
            
            // Simulate processing time
            usleep(100000);
        }
        
        printf("Consumer: Total items: %d, Sum: %d\n", count, sum);
        
        close(pipefd[0]);
        exit(EXIT_SUCCESS);
    } else {
        // Producer process
        close(pipefd[0]);
        
        printf("Producer: Generating %d items\n", NUM_ITEMS);
        
        for (int i = 1; i <= NUM_ITEMS; i++) {
            printf("Producer: Sending %d\n", i);
            write(pipefd[1], &i, sizeof(i));
            
            // Simulate production time
            usleep(50000);
        }
        
        printf("Producer: Done\n");
        close(pipefd[1]);  // Signal EOF to consumer
        
        wait(NULL);
        printf("Producer: Consumer finished\n");
    }
    
    return 0;
}
```

Test:
```bash
gcc -o producer-consumer producer-consumer.c
./producer-consumer
```
</details>

### Challenge 2: Chat Program with FIFOs

Create a bidirectional chat using two FIFOs:

**Task:**
1. Create two FIFOs for bidirectional communication
2. One process sends, the other receives
3. Allow typing messages interactively
4. Handle Ctrl+C gracefully
5. Clean up FIFOs on exit

<details>
<summary>Solution</summary>

```c
// chat.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include <signal.h>
#include <pthread.h>

#define FIFO_SEND "/tmp/chat_send"
#define FIFO_RECV "/tmp/chat_recv"
#define BUFFER_SIZE 256

volatile int running = 1;

void cleanup(int sig) {
    running = 0;
    printf("\nExiting...\n");
}

void *receiver_thread(void *arg) {
    int fd = *(int *)arg;
    char buffer[BUFFER_SIZE];
    ssize_t n;
    
    while (running) {
        n = read(fd, buffer, sizeof(buffer) - 1);
        if (n > 0) {
            buffer[n] = '\0';
            printf("\r\033[K");  // Clear line
            printf("Them: %s\n", buffer);
            printf("You: ");
            fflush(stdout);
        }
    }
    
    return NULL;
}

int main(int argc, char *argv[]) {
    int send_fd, recv_fd;
    char buffer[BUFFER_SIZE];
    pthread_t thread;
    
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <1|2>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    signal(SIGINT, cleanup);
    
    // Create FIFOs
    mkfifo(FIFO_SEND, 0666);
    mkfifo(FIFO_RECV, 0666);
    
    // User 1: writes to SEND, reads from RECV
    // User 2: writes to RECV, reads from SEND
    if (argv[1][0] == '1') {
        printf("User 1 ready\n");
        send_fd = open(FIFO_SEND, O_WRONLY);
        recv_fd = open(FIFO_RECV, O_RDONLY);
    } else {
        printf("User 2 ready\n");
        send_fd = open(FIFO_RECV, O_WRONLY);
        recv_fd = open(FIFO_SEND, O_RDONLY);
    }
    
    // Start receiver thread
    pthread_create(&thread, NULL, receiver_thread, &recv_fd);
    
    printf("Chat started (Ctrl+C to exit)\n");
    printf("You: ");
    fflush(stdout);
    
    // Sender loop
    while (running && fgets(buffer, sizeof(buffer), stdin) != NULL) {
        buffer[strcspn(buffer, "\n")] = '\0';
        
        if (strlen(buffer) > 0) {
            write(send_fd, buffer, strlen(buffer) + 1);
        }
        
        if (running) {
            printf("You: ");
            fflush(stdout);
        }
    }
    
    pthread_join(thread, NULL);
    
    close(send_fd);
    close(recv_fd);
    
    if (argv[1][0] == '1') {
        unlink(FIFO_SEND);
        unlink(FIFO_RECV);
    }
    
    return 0;
}
```

Test (requires two terminals):
```bash
gcc -o chat chat.c -pthread

# Terminal 1:
./chat 1

# Terminal 2:
./chat 2
```
</details>

### Challenge 3: Signal-Based Process Monitor

Monitor child processes using signals:

**Task:**
1. Parent spawns multiple child processes
2. Children send periodic status via SIGUSR1
3. Parent collects statistics
4. Handle SIGCHLD for process termination
5. Display summary on exit

<details>
<summary>Solution</summary>

```c
// process-monitor.c
#include <stdio.h>
#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
#include <sys/wait.h>
#include <time.h>

#define NUM_CHILDREN 3

volatile int signal_count = 0;
volatile int children_done = 0;

void sigusr1_handler(int sig, siginfo_t *info, void *context) {
    signal_count++;
    printf("Parent: Received status from PID %d (total: %d)\n", 
           info->si_pid, signal_count);
}

void sigchld_handler(int sig) {
    pid_t pid;
    int status;
    
    while ((pid = waitpid(-1, &status, WNOHANG)) > 0) {
        children_done++;
        printf("Parent: Child %d exited with status %d\n", 
               pid, WEXITSTATUS(status));
    }
}

int main() {
    struct sigaction sa_usr1, sa_chld;
    pid_t pids[NUM_CHILDREN];
    
    // Set up SIGUSR1 handler
    sa_usr1.sa_sigaction = sigusr1_handler;
    sa_usr1.sa_flags = SA_SIGINFO;
    sigemptyset(&sa_usr1.sa_mask);
    sigaction(SIGUSR1, &sa_usr1, NULL);
    
    // Set up SIGCHLD handler
    sa_chld.sa_handler = sigchld_handler;
    sa_chld.sa_flags = SA_RESTART;
    sigemptyset(&sa_chld.sa_mask);
    sigaction(SIGCHLD, &sa_chld, NULL);
    
    printf("Parent PID: %d\n", getpid());
    printf("Starting %d child processes...\n", NUM_CHILDREN);
    
    // Fork children
    for (int i = 0; i < NUM_CHILDREN; i++) {
        pids[i] = fork();
        
        if (pids[i] == 0) {
            // Child process
            srand(time(NULL) ^ getpid());
            int lifetime = 5 + rand() % 5;  // 5-10 seconds
            
            printf("Child %d: PID %d, will run for %d seconds\n", 
                   i, getpid(), lifetime);
            
            // Send periodic status
            for (int j = 0; j < lifetime; j++) {
                sleep(1);
                kill(getppid(), SIGUSR1);
            }
            
            printf("Child %d: Exiting\n", i);
            exit(i);
        }
    }
    
    // Parent waits for all children
    printf("Parent: Monitoring children...\n");
    
    while (children_done < NUM_CHILDREN) {
        sleep(1);
    }
    
    printf("\n=== Summary ===\n");
    printf("Total status signals received: %d\n", signal_count);
    printf("All children completed\n");
    
    return 0;
}
```

Test:
```bash
gcc -o process-monitor process-monitor.c
./process-monitor
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create and use anonymous pipes for IPC
- [ ] Implement bidirectional communication with pipes
- [ ] Redirect I/O using dup2() with pipes
- [ ] Create and use named pipes (FIFOs)
- [ ] Handle signals with signal() and sigaction()
- [ ] Send signals between processes
- [ ] Block and unblock signals
- [ ] Create and use POSIX message queues
- [ ] Implement producer-consumer patterns
- [ ] Handle non-blocking I/O with IPC mechanisms
- [ ] Clean up IPC resources properly

## Quick Reference

```c
// Pipes
int pipe(int pipefd[2]);
int dup2(int oldfd, int newfd);

// FIFOs
int mkfifo(const char *pathname, mode_t mode);

// Signals
int signal(int signum, sighandler_t handler);
int sigaction(int signum, const struct sigaction *act, ...);
int kill(pid_t pid, int sig);
int sigemptyset(sigset_t *set);
int sigaddset(sigset_t *set, int signum);
int sigprocmask(int how, const sigset_t *set, ...);
int pause(void);

// Message Queues (link with -lrt)
mqd_t mq_open(const char *name, int oflag, ...);
int mq_send(mqd_t mqdes, const char *msg_ptr, size_t msg_len, unsigned msg_prio);
ssize_t mq_receive(mqd_t mqdes, char *msg_ptr, size_t msg_len, unsigned *msg_prio);
int mq_close(mqd_t mqdes);
int mq_unlink(const char *name);
```

## Cleanup

```bash
rm -f pipe-basic pipe-bidirectional pipe-redirect
rm -f fifo-writer fifo-reader fifo-nonblock
rm -f signal-handler sigaction-demo signal-send
rm -f mq-send mq-receive mq-nonblock
rm -f producer-consumer chat process-monitor
rm -f /tmp/my_fifo /tmp/nonblock_fifo /tmp/chat_send /tmp/chat_recv
```

## Additional Resources

- `man 7 pipe` - Overview of pipes
- `man 7 fifo` - Overview of FIFOs
- `man 7 signal` - Overview of signals
- `man 7 mq_overview` - POSIX message queues
- "Advanced Programming in the UNIX Environment" - Chapter on IPC
- Understanding signal safety and async-signal-safe functions

---

**Next Lab:** [Lab 04: Shared Memory and Synchronization](lab04-shared-memory.md)
