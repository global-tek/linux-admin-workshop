# Lab 04: Shared Memory and Synchronization

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn how to use shared memory for inter-process communication and various synchronization mechanisms including semaphores, mutexes, and condition variables to coordinate access to shared resources.

## Prerequisites
- Completion of Labs 01-03
- Understanding of processes and memory
- Familiarity with race conditions and critical sections
- GCC compiler installed

## Part 1: POSIX Shared Memory

### 1.1 Creating and Using Shared Memory

```c
// shm-writer.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#define SHM_NAME "/my_shm"
#define SHM_SIZE 4096

struct shared_data {
    int counter;
    char message[256];
};

int main() {
    int shm_fd;
    struct shared_data *data;
    
    // Create shared memory object
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    if (shm_fd == -1) {
        perror("shm_open");
        exit(EXIT_FAILURE);
    }
    
    // Set size
    if (ftruncate(shm_fd, SHM_SIZE) == -1) {
        perror("ftruncate");
        exit(EXIT_FAILURE);
    }
    
    // Map shared memory
    data = mmap(NULL, SHM_SIZE, PROT_READ | PROT_WRITE, 
                MAP_SHARED, shm_fd, 0);
    if (data == MAP_FAILED) {
        perror("mmap");
        exit(EXIT_FAILURE);
    }
    
    // Write data
    data->counter = 42;
    strcpy(data->message, "Hello from writer!");
    
    printf("Writer: Wrote counter=%d, message='%s'\n", 
           data->counter, data->message);
    
    printf("Writer: Press Enter to continue...\n");
    getchar();
    
    // Update data
    data->counter = 100;
    strcpy(data->message, "Updated message");
    
    printf("Writer: Updated counter=%d, message='%s'\n", 
           data->counter, data->message);
    
    printf("Writer: Press Enter to exit...\n");
    getchar();
    
    // Cleanup
    munmap(data, SHM_SIZE);
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

```c
// shm-reader.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

#define SHM_NAME "/my_shm"
#define SHM_SIZE 4096

struct shared_data {
    int counter;
    char message[256];
};

int main() {
    int shm_fd;
    struct shared_data *data;
    
    // Open existing shared memory
    shm_fd = shm_open(SHM_NAME, O_RDONLY, 0666);
    if (shm_fd == -1) {
        perror("shm_open");
        exit(EXIT_FAILURE);
    }
    
    // Map shared memory
    data = mmap(NULL, SHM_SIZE, PROT_READ, MAP_SHARED, shm_fd, 0);
    if (data == MAP_FAILED) {
        perror("mmap");
        exit(EXIT_FAILURE);
    }
    
    // Read data multiple times to see updates
    for (int i = 0; i < 5; i++) {
        printf("Reader: counter=%d, message='%s'\n", 
               data->counter, data->message);
        sleep(2);
    }
    
    // Cleanup
    munmap(data, SHM_SIZE);
    close(shm_fd);
    
    return 0;
}
```

Compile and test:
```bash
gcc -o shm-writer shm-writer.c -lrt
gcc -o shm-reader shm-reader.c -lrt

# Terminal 1:
./shm-writer

# Terminal 2:
./shm-reader
```

**Question:** What happens if the reader runs before the writer?

### 1.2 Race Conditions Without Synchronization

```c
// race-condition.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

#define SHM_NAME "/race_shm"
#define NUM_INCREMENTS 100000

int main() {
    int shm_fd;
    int *counter;
    pid_t pid;
    
    // Create shared memory
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(int));
    counter = mmap(NULL, sizeof(int), PROT_READ | PROT_WRITE,
                   MAP_SHARED, shm_fd, 0);
    
    *counter = 0;
    
    printf("Initial counter: %d\n", *counter);
    printf("Each process will increment %d times\n", NUM_INCREMENTS);
    
    pid = fork();
    
    if (pid == 0) {
        // Child process
        for (int i = 0; i < NUM_INCREMENTS; i++) {
            (*counter)++;  // RACE CONDITION!
        }
        exit(EXIT_SUCCESS);
    } else {
        // Parent process
        for (int i = 0; i < NUM_INCREMENTS; i++) {
            (*counter)++;  // RACE CONDITION!
        }
        
        wait(NULL);
        
        printf("Final counter: %d\n", *counter);
        printf("Expected: %d\n", NUM_INCREMENTS * 2);
        
        if (*counter != NUM_INCREMENTS * 2) {
            printf("RACE CONDITION DETECTED!\n");
            printf("Lost updates: %d\n", (NUM_INCREMENTS * 2) - *counter);
        }
    }
    
    // Cleanup
    munmap(counter, sizeof(int));
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o race-condition race-condition.c -lrt
./race-condition
```

## Part 2: Semaphores

### 2.1 POSIX Named Semaphores

```c
// sem-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <semaphore.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
#include <sys/wait.h>

#define SEM_NAME "/my_semaphore"

int main() {
    sem_t *sem;
    pid_t pid;
    
    // Create semaphore (initial value = 1, acts as mutex)
    sem = sem_open(SEM_NAME, O_CREAT, 0644, 1);
    if (sem == SEM_FAILED) {
        perror("sem_open");
        exit(EXIT_FAILURE);
    }
    
    pid = fork();
    
    if (pid == 0) {
        // Child process
        for (int i = 0; i < 5; i++) {
            printf("Child: Waiting for semaphore...\n");
            sem_wait(sem);  // Decrement (lock)
            
            printf("Child: In critical section (%d)\n", i);
            sleep(1);
            
            printf("Child: Leaving critical section\n");
            sem_post(sem);  // Increment (unlock)
            
            sleep(1);
        }
        
        sem_close(sem);
        exit(EXIT_SUCCESS);
    } else {
        // Parent process
        for (int i = 0; i < 5; i++) {
            printf("Parent: Waiting for semaphore...\n");
            sem_wait(sem);  // Decrement (lock)
            
            printf("Parent: In critical section (%d)\n", i);
            sleep(1);
            
            printf("Parent: Leaving critical section\n");
            sem_post(sem);  // Increment (unlock)
            
            sleep(1);
        }
        
        wait(NULL);
        
        sem_close(sem);
        sem_unlink(SEM_NAME);
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o sem-demo sem-demo.c -pthread
./sem-demo
```

### 2.2 Fixing the Race Condition with Semaphores

```c
// no-race-semaphore.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
#include <semaphore.h>

#define SHM_NAME "/norace_shm"
#define SEM_NAME "/norace_sem"
#define NUM_INCREMENTS 100000

int main() {
    int shm_fd;
    int *counter;
    sem_t *sem;
    pid_t pid;
    
    // Create shared memory
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(int));
    counter = mmap(NULL, sizeof(int), PROT_READ | PROT_WRITE,
                   MAP_SHARED, shm_fd, 0);
    *counter = 0;
    
    // Create semaphore (binary semaphore, initial value = 1)
    sem = sem_open(SEM_NAME, O_CREAT, 0644, 1);
    
    printf("Initial counter: %d\n", *counter);
    printf("Each process will increment %d times\n", NUM_INCREMENTS);
    
    pid = fork();
    
    if (pid == 0) {
        // Child process
        for (int i = 0; i < NUM_INCREMENTS; i++) {
            sem_wait(sem);
            (*counter)++;  // Protected by semaphore
            sem_post(sem);
        }
        
        sem_close(sem);
        exit(EXIT_SUCCESS);
    } else {
        // Parent process
        for (int i = 0; i < NUM_INCREMENTS; i++) {
            sem_wait(sem);
            (*counter)++;  // Protected by semaphore
            sem_post(sem);
        }
        
        wait(NULL);
        
        printf("Final counter: %d\n", *counter);
        printf("Expected: %d\n", NUM_INCREMENTS * 2);
        
        if (*counter == NUM_INCREMENTS * 2) {
            printf("SUCCESS! No race condition\n");
        }
        
        // Cleanup
        sem_close(sem);
        sem_unlink(SEM_NAME);
    }
    
    munmap(counter, sizeof(int));
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o no-race-semaphore no-race-semaphore.c -lrt -pthread
./no-race-semaphore
```

### 2.3 Producer-Consumer with Bounded Buffer

```c
// bounded-buffer.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <semaphore.h>
#include <unistd.h>

#define SHM_NAME "/bounded_buffer"
#define BUFFER_SIZE 5

struct shared_buffer {
    int buffer[BUFFER_SIZE];
    int in;   // Write position
    int out;  // Read position
};

int main() {
    int shm_fd;
    struct shared_buffer *buf;
    sem_t *empty, *full, *mutex;
    pid_t pid;
    
    // Create shared memory
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(struct shared_buffer));
    buf = mmap(NULL, sizeof(struct shared_buffer), 
               PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
    
    buf->in = 0;
    buf->out = 0;
    
    // Create semaphores
    empty = sem_open("/empty", O_CREAT, 0644, BUFFER_SIZE);  // Empty slots
    full = sem_open("/full", O_CREAT, 0644, 0);              // Full slots
    mutex = sem_open("/mutex", O_CREAT, 0644, 1);            // Mutual exclusion
    
    pid = fork();
    
    if (pid == 0) {
        // Consumer
        for (int i = 0; i < 10; i++) {
            sem_wait(full);   // Wait for full slot
            sem_wait(mutex);  // Enter critical section
            
            // Remove item from buffer
            int item = buf->buffer[buf->out];
            buf->out = (buf->out + 1) % BUFFER_SIZE;
            
            sem_post(mutex);  // Leave critical section
            sem_post(empty);  // Signal empty slot
            
            printf("Consumer: Consumed %d\n", item);
            sleep(1);
        }
        
        sem_close(empty);
        sem_close(full);
        sem_close(mutex);
        exit(EXIT_SUCCESS);
    } else {
        // Producer
        for (int i = 0; i < 10; i++) {
            sem_wait(empty);  // Wait for empty slot
            sem_wait(mutex);  // Enter critical section
            
            // Add item to buffer
            buf->buffer[buf->in] = i;
            printf("Producer: Produced %d\n", i);
            buf->in = (buf->in + 1) % BUFFER_SIZE;
            
            sem_post(mutex);  // Leave critical section
            sem_post(full);   // Signal full slot
            
            usleep(500000);
        }
        
        wait(NULL);
        
        // Cleanup
        sem_close(empty);
        sem_close(full);
        sem_close(mutex);
        sem_unlink("/empty");
        sem_unlink("/full");
        sem_unlink("/mutex");
    }
    
    munmap(buf, sizeof(struct shared_buffer));
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o bounded-buffer bounded-buffer.c -lrt -pthread
./bounded-buffer
```

## Part 3: Mutexes and Condition Variables

### 3.1 Pthread Mutex in Shared Memory

```c
// pthread-mutex-shm.c
#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
#include <string.h>

#define SHM_NAME "/pthread_mutex_shm"

struct shared_data {
    pthread_mutex_t mutex;
    int counter;
};

int main() {
    int shm_fd;
    struct shared_data *data;
    pthread_mutexattr_t attr;
    pid_t pid;
    
    // Create shared memory
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(struct shared_data));
    data = mmap(NULL, sizeof(struct shared_data),
                PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
    
    // Initialize mutex with shared attribute
    pthread_mutexattr_init(&attr);
    pthread_mutexattr_setpshared(&attr, PTHREAD_PROCESS_SHARED);
    pthread_mutex_init(&data->mutex, &attr);
    pthread_mutexattr_destroy(&attr);
    
    data->counter = 0;
    
    pid = fork();
    
    if (pid == 0) {
        // Child process
        for (int i = 0; i < 50000; i++) {
            pthread_mutex_lock(&data->mutex);
            data->counter++;
            pthread_mutex_unlock(&data->mutex);
        }
        exit(EXIT_SUCCESS);
    } else {
        // Parent process
        for (int i = 0; i < 50000; i++) {
            pthread_mutex_lock(&data->mutex);
            data->counter++;
            pthread_mutex_unlock(&data->mutex);
        }
        
        wait(NULL);
        
        printf("Final counter: %d (expected: 100000)\n", data->counter);
        
        pthread_mutex_destroy(&data->mutex);
    }
    
    munmap(data, sizeof(struct shared_data));
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o pthread-mutex-shm pthread-mutex-shm.c -lrt -pthread
./pthread-mutex-shm
```

### 3.2 Condition Variables

```c
// condition-variable.c
#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

#define SHM_NAME "/cond_var_shm"

struct shared_data {
    pthread_mutex_t mutex;
    pthread_cond_t cond;
    int ready;
    int data;
};

int main() {
    int shm_fd;
    struct shared_data *shared;
    pthread_mutexattr_t mutex_attr;
    pthread_condattr_t cond_attr;
    pid_t pid;
    
    // Create shared memory
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(struct shared_data));
    shared = mmap(NULL, sizeof(struct shared_data),
                  PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
    
    // Initialize mutex
    pthread_mutexattr_init(&mutex_attr);
    pthread_mutexattr_setpshared(&mutex_attr, PTHREAD_PROCESS_SHARED);
    pthread_mutex_init(&shared->mutex, &mutex_attr);
    
    // Initialize condition variable
    pthread_condattr_init(&cond_attr);
    pthread_condattr_setpshared(&cond_attr, PTHREAD_PROCESS_SHARED);
    pthread_cond_init(&shared->cond, &cond_attr);
    
    shared->ready = 0;
    shared->data = 0;
    
    pthread_mutexattr_destroy(&mutex_attr);
    pthread_condattr_destroy(&cond_attr);
    
    pid = fork();
    
    if (pid == 0) {
        // Child: Consumer
        pthread_mutex_lock(&shared->mutex);
        
        printf("Consumer: Waiting for data...\n");
        
        while (!shared->ready) {
            pthread_cond_wait(&shared->cond, &shared->mutex);
        }
        
        printf("Consumer: Received data: %d\n", shared->data);
        
        pthread_mutex_unlock(&shared->mutex);
        exit(EXIT_SUCCESS);
    } else {
        // Parent: Producer
        sleep(2);  // Simulate some work
        
        pthread_mutex_lock(&shared->mutex);
        
        shared->data = 42;
        shared->ready = 1;
        
        printf("Producer: Data ready, signaling...\n");
        pthread_cond_signal(&shared->cond);
        
        pthread_mutex_unlock(&shared->mutex);
        
        wait(NULL);
        
        // Cleanup
        pthread_mutex_destroy(&shared->mutex);
        pthread_cond_destroy(&shared->cond);
    }
    
    munmap(shared, sizeof(struct shared_data));
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o condition-variable condition-variable.c -lrt -pthread
./condition-variable
```

### 3.3 Reader-Writer Lock

```c
// rwlock-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

#define SHM_NAME "/rwlock_shm"
#define NUM_READERS 3

struct shared_data {
    pthread_rwlock_t rwlock;
    int value;
};

void do_read(struct shared_data *data, int reader_id) {
    pthread_rwlock_rdlock(&data->rwlock);
    
    printf("Reader %d: Reading value %d\n", reader_id, data->value);
    sleep(1);  // Simulate reading
    
    pthread_rwlock_unlock(&data->rwlock);
}

void do_write(struct shared_data *data, int value) {
    pthread_rwlock_wrlock(&data->rwlock);
    
    printf("Writer: Writing value %d\n", value);
    data->value = value;
    sleep(2);  // Simulate writing
    
    pthread_rwlock_unlock(&data->rwlock);
}

int main() {
    int shm_fd;
    struct shared_data *data;
    pthread_rwlockattr_t attr;
    
    // Create shared memory
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(struct shared_data));
    data = mmap(NULL, sizeof(struct shared_data),
                PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
    
    // Initialize rwlock
    pthread_rwlockattr_init(&attr);
    pthread_rwlockattr_setpshared(&attr, PTHREAD_PROCESS_SHARED);
    pthread_rwlock_init(&data->rwlock, &attr);
    pthread_rwlockattr_destroy(&attr);
    
    data->value = 0;
    
    // Fork readers
    for (int i = 0; i < NUM_READERS; i++) {
        if (fork() == 0) {
            for (int j = 0; j < 3; j++) {
                do_read(data, i);
                sleep(1);
            }
            exit(EXIT_SUCCESS);
        }
    }
    
    // Parent is writer
    for (int i = 1; i <= 3; i++) {
        do_write(data, i * 10);
        sleep(1);
    }
    
    // Wait for all children
    for (int i = 0; i < NUM_READERS; i++) {
        wait(NULL);
    }
    
    printf("All processes completed\n");
    
    pthread_rwlock_destroy(&data->rwlock);
    munmap(data, sizeof(struct shared_data));
    close(shm_fd);
    shm_unlink(SHM_NAME);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o rwlock-demo rwlock-demo.c -lrt -pthread
./rwlock-demo
```

## Part 4: Memory Mapping Files

### 4.1 Mapping Regular Files

```c
// mmap-file.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <string.h>

int main() {
    int fd;
    char *mapped;
    struct stat sb;
    
    // Create and write to file
    fd = open("test.txt", O_RDWR | O_CREAT, 0644);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    const char *text = "Hello, memory-mapped file!\n";
    write(fd, text, strlen(text));
    
    // Get file size
    fstat(fd, &sb);
    printf("File size: %ld bytes\n", sb.st_size);
    
    // Map file into memory
    mapped = mmap(NULL, sb.st_size, PROT_READ | PROT_WRITE,
                  MAP_SHARED, fd, 0);
    if (mapped == MAP_FAILED) {
        perror("mmap");
        exit(EXIT_FAILURE);
    }
    
    printf("Original content: %s", mapped);
    
    // Modify through memory mapping
    mapped[0] = 'h';  // Change 'H' to 'h'
    
    // Sync changes to disk
    msync(mapped, sb.st_size, MS_SYNC);
    
    printf("Modified content: %s", mapped);
    
    // Unmap and close
    munmap(mapped, sb.st_size);
    close(fd);
    
    // Verify changes persisted
    fd = open("test.txt", O_RDONLY);
    char buffer[100];
    read(fd, buffer, sizeof(buffer));
    printf("File content after reopening: %s", buffer);
    close(fd);
    
    unlink("test.txt");
    
    return 0;
}
```

Compile and run:
```bash
gcc -o mmap-file mmap-file.c
./mmap-file
```

**Question:** What's the advantage of memory-mapped files over read()/write()?

## Challenge Exercises

### Challenge 1: Shared Memory Counter Service

Implement a counter service using shared memory:

**Task:**
1. Service process maintains counter in shared memory
2. Multiple client processes can increment/decrement
3. Use semaphores for synchronization
4. Clients can query current value
5. Graceful shutdown on SIGTERM

<details>
<summary>Solution</summary>

```c
// counter-service.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <semaphore.h>
#include <signal.h>
#include <unistd.h>
#include <string.h>

#define SHM_NAME "/counter_service"
#define SEM_NAME "/counter_sem"

struct counter_data {
    int value;
    int clients;
};

volatile int running = 1;

void handle_signal(int sig) {
    running = 0;
}

int main(int argc, char *argv[]) {
    int shm_fd;
    struct counter_data *data;
    sem_t *sem;
    
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <server|inc|dec|get>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    if (strcmp(argv[1], "server") == 0) {
        // Server mode
        signal(SIGTERM, handle_signal);
        signal(SIGINT, handle_signal);
        
        shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
        ftruncate(shm_fd, sizeof(struct counter_data));
        data = mmap(NULL, sizeof(struct counter_data),
                    PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
        
        sem = sem_open(SEM_NAME, O_CREAT, 0644, 1);
        
        data->value = 0;
        data->clients = 0;
        
        printf("Counter service started (PID: %d)\n", getpid());
        printf("Counter value: %d\n", data->value);
        
        while (running) {
            sleep(1);
        }
        
        printf("\nShutting down...\n");
        printf("Final counter value: %d\n", data->value);
        printf("Total client connections: %d\n", data->clients);
        
        sem_close(sem);
        sem_unlink(SEM_NAME);
        munmap(data, sizeof(struct counter_data));
        close(shm_fd);
        shm_unlink(SHM_NAME);
    } else {
        // Client mode
        shm_fd = shm_open(SHM_NAME, O_RDWR, 0666);
        if (shm_fd == -1) {
            fprintf(stderr, "Server not running\n");
            exit(EXIT_FAILURE);
        }
        
        data = mmap(NULL, sizeof(struct counter_data),
                    PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
        sem = sem_open(SEM_NAME, 0);
        
        sem_wait(sem);
        data->clients++;
        
        if (strcmp(argv[1], "inc") == 0) {
            data->value++;
            printf("Incremented to %d\n", data->value);
        } else if (strcmp(argv[1], "dec") == 0) {
            data->value--;
            printf("Decremented to %d\n", data->value);
        } else if (strcmp(argv[1], "get") == 0) {
            printf("Current value: %d\n", data->value);
        }
        
        sem_post(sem);
        
        sem_close(sem);
        munmap(data, sizeof(struct counter_data));
        close(shm_fd);
    }
    
    return 0;
}
```

Test:
```bash
gcc -o counter-service counter-service.c -lrt -pthread

# Terminal 1 (server):
./counter-service server

# Terminal 2 (clients):
./counter-service inc
./counter-service inc
./counter-service get
./counter-service dec
./counter-service get
```
</details>

### Challenge 2: Multi-Process Logger

Create a thread-safe logger for multiple processes:

**Task:**
1. Shared memory circular buffer for log entries
2. Producer-consumer pattern
3. Log levels (DEBUG, INFO, WARN, ERROR)
4. Timestamp each entry
5. Logger process writes to file

<details>
<summary>Solution</summary>

```c
// mp-logger.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <semaphore.h>
#include <unistd.h>
#include <time.h>

#define SHM_NAME "/mp_logger"
#define BUFFER_SIZE 10
#define MSG_SIZE 256

enum LogLevel { DEBUG, INFO, WARN, ERROR };

struct log_entry {
    enum LogLevel level;
    time_t timestamp;
    pid_t pid;
    char message[MSG_SIZE];
};

struct log_buffer {
    struct log_entry entries[BUFFER_SIZE];
    int in, out;
};

const char *level_str[] = {"DEBUG", "INFO", "WARN", "ERROR"};

void log_message(struct log_buffer *buf, sem_t *empty, sem_t *full, 
                 sem_t *mutex, enum LogLevel level, const char *msg) {
    sem_wait(empty);
    sem_wait(mutex);
    
    struct log_entry *entry = &buf->entries[buf->in];
    entry->level = level;
    entry->timestamp = time(NULL);
    entry->pid = getpid();
    strncpy(entry->message, msg, MSG_SIZE - 1);
    
    buf->in = (buf->in + 1) % BUFFER_SIZE;
    
    sem_post(mutex);
    sem_post(full);
}

int main(int argc, char *argv[]) {
    int shm_fd;
    struct log_buffer *buf;
    sem_t *empty, *full, *mutex;
    
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <logger|client>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    shm_fd = shm_open(SHM_NAME, O_CREAT | O_RDWR, 0666);
    ftruncate(shm_fd, sizeof(struct log_buffer));
    buf = mmap(NULL, sizeof(struct log_buffer),
               PROT_READ | PROT_WRITE, MAP_SHARED, shm_fd, 0);
    
    empty = sem_open("/log_empty", O_CREAT, 0644, BUFFER_SIZE);
    full = sem_open("/log_full", O_CREAT, 0644, 0);
    mutex = sem_open("/log_mutex", O_CREAT, 0644, 1);
    
    if (strcmp(argv[1], "logger") == 0) {
        buf->in = 0;
        buf->out = 0;
        
        printf("Logger started, writing to logger.txt\n");
        FILE *logfile = fopen("logger.txt", "w");
        
        int count = 0;
        while (count < 20) {  // Process 20 messages then exit
            sem_wait(full);
            sem_wait(mutex);
            
            struct log_entry *entry = &buf->entries[buf->out];
            char timestr[64];
            strftime(timestr, sizeof(timestr), "%Y-%m-%d %H:%M:%S",
                    localtime(&entry->timestamp));
            
            fprintf(logfile, "[%s] %s [PID:%d] %s\n",
                   timestr, level_str[entry->level],
                   entry->pid, entry->message);
            fflush(logfile);
            
            printf("Logged: [%s] %s\n", level_str[entry->level], 
                   entry->message);
            
            buf->out = (buf->out + 1) % BUFFER_SIZE;
            count++;
            
            sem_post(mutex);
            sem_post(empty);
        }
        
        fclose(logfile);
        
        sem_close(empty);
        sem_close(full);
        sem_close(mutex);
        sem_unlink("/log_empty");
        sem_unlink("/log_full");
        sem_unlink("/log_mutex");
        shm_unlink(SHM_NAME);
    } else {
        // Client
        log_message(buf, empty, full, mutex, INFO, "Client started");
        sleep(1);
        log_message(buf, empty, full, mutex, DEBUG, "Processing data...");
        sleep(1);
        log_message(buf, empty, full, mutex, WARN, "Warning condition");
        sleep(1);
        log_message(buf, empty, full, mutex, INFO, "Client finished");
        
        sem_close(empty);
        sem_close(full);
        sem_close(mutex);
    }
    
    munmap(buf, sizeof(struct log_buffer));
    close(shm_fd);
    
    return 0;
}
```

Test:
```bash
gcc -o mp-logger mp-logger.c -lrt -pthread

# Terminal 1:
./mp-logger logger

# Terminal 2-6 (run multiple clients):
./mp-logger client
```
</details>

### Challenge 3: Dining Philosophers

Implement the classic dining philosophers problem:

**Task:**
1. 5 philosophers and 5 chopsticks
2. Each philosopher needs 2 chopsticks to eat
3. Prevent deadlock
4. Use semaphores
5. Track eating statistics

<details>
<summary>Solution</summary>

```c
// philosophers.c
#include <stdio.h>
#include <stdlib.h>
#include <semaphore.h>
#include <pthread.h>
#include <unistd.h>
#include <sys/wait.h>
#include <fcntl.h>

#define NUM_PHILOSOPHERS 5
#define EATING_CYCLES 5

sem_t *chopsticks[NUM_PHILOSOPHERS];
sem_t *output_sem;

void think(int id) {
    printf("Philosopher %d is thinking\n", id);
    usleep(rand() % 1000000);
}

void eat(int id) {
    printf("Philosopher %d is eating\n", id);
    usleep(rand() % 1000000);
}

void philosopher(int id) {
    int left = id;
    int right = (id + 1) % NUM_PHILOSOPHERS;
    
    for (int i = 0; i < EATING_CYCLES; i++) {
        think(id);
        
        // Prevent deadlock: odd philosophers pick up right first
        if (id % 2 == 0) {
            sem_wait(chopsticks[left]);
            printf("Philosopher %d picked up left chopstick %d\n", id, left);
            sem_wait(chopsticks[right]);
            printf("Philosopher %d picked up right chopstick %d\n", id, right);
        } else {
            sem_wait(chopsticks[right]);
            printf("Philosopher %d picked up right chopstick %d\n", id, right);
            sem_wait(chopsticks[left]);
            printf("Philosopher %d picked up left chopstick %d\n", id, left);
        }
        
        eat(id);
        
        sem_post(chopsticks[left]);
        sem_post(chopsticks[right]);
        printf("Philosopher %d put down both chopsticks\n", id);
    }
    
    printf("Philosopher %d finished\n", id);
}

int main() {
    pid_t pids[NUM_PHILOSOPHERS];
    char sem_names[NUM_PHILOSOPHERS][20];
    
    // Create chopstick semaphores
    for (int i = 0; i < NUM_PHILOSOPHERS; i++) {
        snprintf(sem_names[i], sizeof(sem_names[i]), "/chopstick%d", i);
        chopsticks[i] = sem_open(sem_names[i], O_CREAT, 0644, 1);
    }
    
    output_sem = sem_open("/output", O_CREAT, 0644, 1);
    
    printf("Starting dining philosophers problem...\n");
    printf("%d philosophers, %d eating cycles each\n\n",
           NUM_PHILOSOPHERS, EATING_CYCLES);
    
    // Fork philosophers
    for (int i = 0; i < NUM_PHILOSOPHERS; i++) {
        pids[i] = fork();
        if (pids[i] == 0) {
            srand(getpid());
            philosopher(i);
            
            // Cleanup
            for (int j = 0; j < NUM_PHILOSOPHERS; j++) {
                sem_close(chopsticks[j]);
            }
            sem_close(output_sem);
            
            exit(EXIT_SUCCESS);
        }
    }
    
    // Wait for all philosophers
    for (int i = 0; i < NUM_PHILOSOPHERS; i++) {
        wait(NULL);
    }
    
    printf("\nAll philosophers finished!\n");
    
    // Cleanup semaphores
    for (int i = 0; i < NUM_PHILOSOPHERS; i++) {
        sem_close(chopsticks[i]);
        sem_unlink(sem_names[i]);
    }
    sem_close(output_sem);
    sem_unlink("/output");
    
    return 0;
}
```

Test:
```bash
gcc -o philosophers philosophers.c -pthread
./philosophers
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create and use POSIX shared memory
- [ ] Identify and understand race conditions
- [ ] Use semaphores for mutual exclusion
- [ ] Implement producer-consumer with semaphores
- [ ] Use pthread mutexes in shared memory
- [ ] Work with condition variables
- [ ] Implement reader-writer locks
- [ ] Memory-map regular files
- [ ] Synchronize multiple processes safely
- [ ] Clean up shared resources properly
- [ ] Prevent deadlocks in concurrent systems

## Quick Reference

```c
// Shared Memory
int shm_open(const char *name, int oflag, mode_t mode);
int ftruncate(int fd, off_t length);
void *mmap(void *addr, size_t length, int prot, int flags, int fd, off_t offset);
int munmap(void *addr, size_t length);
int shm_unlink(const char *name);
int msync(void *addr, size_t length, int flags);

// Semaphores (link with -pthread)
sem_t *sem_open(const char *name, int oflag, ...);
int sem_wait(sem_t *sem);
int sem_post(sem_t *sem);
int sem_close(sem_t *sem);
int sem_unlink(const char *name);

// Pthread Synchronization (link with -pthread)
int pthread_mutex_init(pthread_mutex_t *mutex, const pthread_mutexattr_t *attr);
int pthread_mutex_lock(pthread_mutex_t *mutex);
int pthread_mutex_unlock(pthread_mutex_t *mutex);
int pthread_cond_init(pthread_cond_t *cond, const pthread_condattr_t *attr);
int pthread_cond_wait(pthread_cond_t *cond, pthread_mutex_t *mutex);
int pthread_cond_signal(pthread_cond_t *cond);
int pthread_rwlock_init(pthread_rwlock_t *rwlock, const pthread_rwlockattr_t *attr);
```

## Cleanup

```bash
rm -f shm-writer shm-reader race-condition no-race-semaphore
rm -f sem-demo bounded-buffer pthread-mutex-shm condition-variable
rm -f rwlock-demo mmap-file
rm -f counter-service mp-logger philosophers
rm -f logger.txt test.txt
```

## Additional Resources

- `man shm_overview` - POSIX shared memory overview
- `man sem_overview` - POSIX semaphores overview
- `man pthreads` - POSIX threads programming
- "The Little Book of Semaphores" by Allen Downey
- "Operating System Concepts" - Process Synchronization chapter

---

**Next Lab:** [Lab 05: Debugging and Profiling](lab05-debugging.md)
