# Lab 05: Debugging and Profiling

**Estimated Time:** 85 minutes

## Objective
In this lab, you will master essential debugging and profiling tools for C programs on Linux, including GDB, Valgrind, strace, ltrace, and performance profiling with perf and gprof. You'll learn to find bugs, memory leaks, and performance bottlenecks.

## Prerequisites
- Completion of Labs 01-04
- C programming experience
- Understanding of memory management
- GCC compiler installed

## Part 1: GDB - The GNU Debugger

### 1.1 Basic GDB Usage

Create a buggy program:

```c
// buggy.c
#include <stdio.h>
#include <stdlib.h>

int factorial(int n) {
    if (n == 0) {
        return 1;
    }
    return n * factorial(n - 1);  // No bounds checking!
}

int divide(int a, int b) {
    return a / b;  // No division by zero check!
}

int main() {
    int result;
    
    // Bug 1: Division by zero
    result = divide(10, 0);
    printf("10 / 0 = %d\n", result);
    
    // Bug 2: Stack overflow
    result = factorial(1000000);
    printf("Factorial: %d\n", result);
    
    // Bug 3: Null pointer dereference
    int *ptr = NULL;
    *ptr = 42;
    
    return 0;
}
```

Compile with debug symbols:
```bash
gcc -g -o buggy buggy.c
```

**Question:** What does the `-g` flag do?

Start GDB:
```bash
gdb ./buggy
```

Basic GDB commands:
```
(gdb) run                    # Run the program
(gdb) break main             # Set breakpoint at main
(gdb) break buggy.c:12       # Set breakpoint at line 12
(gdb) info breakpoints       # List all breakpoints
(gdb) delete 1               # Delete breakpoint 1
(gdb) step                   # Step into function
(gdb) next                   # Step over function
(gdb) continue               # Continue execution
(gdb) print result           # Print variable value
(gdb) print &result          # Print variable address
(gdb) backtrace              # Show call stack
(gdb) frame 2                # Switch to frame 2
(gdb) info locals            # Show local variables
(gdb) quit                   # Exit GDB
```

### 1.2 Advanced GDB Features

```c
// array-bug.c
#include <stdio.h>
#include <string.h>

struct person {
    char name[50];
    int age;
    float salary;
};

void process_array(int *arr, int size) {
    for (int i = 0; i <= size; i++) {  // Bug: should be i < size
        arr[i] = i * 10;
    }
}

int main() {
    int numbers[5];
    struct person p;
    
    strcpy(p.name, "John Doe");
    p.age = 30;
    p.salary = 50000.0;
    
    process_array(numbers, 5);
    
    for (int i = 0; i < 5; i++) {
        printf("numbers[%d] = %d\n", i, numbers[i]);
    }
    
    printf("\nPerson: %s, Age: %d, Salary: %.2f\n", 
           p.name, p.age, p.salary);
    
    return 0;
}
```

Compile and debug:
```bash
gcc -g -o array-bug array-bug.c
gdb ./array-bug
```

Advanced GDB commands:
```
(gdb) break process_array
(gdb) run
(gdb) print arr[0]@5          # Print array of 5 elements
(gdb) watch i                  # Set watchpoint on variable
(gdb) watch arr[2]             # Watch specific array element
(gdb) display i                # Auto-display variable
(gdb) undisplay 1              # Remove auto-display
(gdb) set var i = 2            # Change variable value
(gdb) call process_array(numbers, 3)  # Call function
(gdb) x/5dw numbers            # Examine memory (5 decimal words)
(gdb) x/s p.name               # Examine as string
(gdb) ptype p                  # Print type information
```

### 1.3 Core Dumps

Enable core dumps:
```bash
ulimit -c unlimited
```

Create a program that crashes:
```c
// crash.c
#include <stdio.h>
#include <string.h>

int main() {
    char *str = NULL;
    strcpy(str, "This will crash");  // Segmentation fault
    return 0;
}
```

Compile and run:
```bash
gcc -g -o crash crash.c
./crash
```

Analyze core dump:
```bash
gdb ./crash core
(gdb) backtrace
(gdb) info registers
(gdb) list
```

## Part 2: Valgrind - Memory Debugger

### 2.1 Memory Leaks

```c
// memleak.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

char *create_message(const char *name) {
    char *msg = malloc(100);
    sprintf(msg, "Hello, %s!", name);
    return msg;
    // Memory leak: caller doesn't know to free
}

void leak_demo() {
    for (int i = 0; i < 10; i++) {
        char *buffer = malloc(1024);
        sprintf(buffer, "Iteration %d", i);
        // Forgot to free!
    }
}

int main() {
    // Leak 1: Lost pointer
    create_message("Alice");
    
    // Leak 2: Loop leaks
    leak_demo();
    
    // Leak 3: Conditional leak
    char *temp = malloc(50);
    if (1) {
        // Early return without free
        printf("Leaking memory\n");
        return 0;
    }
    free(temp);
    
    return 0;
}
```

Compile and run with Valgrind:
```bash
gcc -g -o memleak memleak.c
valgrind --leak-check=full --show-leak-kinds=all ./memleak
```

**Question:** What are "definitely lost" vs "possibly lost" leaks?

### 2.2 Invalid Memory Access

```c
// invalid-access.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main() {
    // Bug 1: Use after free
    char *str1 = malloc(10);
    strcpy(str1, "Hello");
    free(str1);
    printf("%s\n", str1);  // Invalid read
    
    // Bug 2: Double free
    char *str2 = malloc(10);
    free(str2);
    free(str2);  // Double free
    
    // Bug 3: Buffer overflow
    char *str3 = malloc(5);
    strcpy(str3, "This is too long");  // Buffer overflow
    free(str3);
    
    // Bug 4: Uninitialized memory
    int *arr = malloc(10 * sizeof(int));
    printf("arr[0] = %d\n", arr[0]);  // Uninitialized value
    free(arr);
    
    // Bug 5: Invalid free
    int stack_var = 42;
    free(&stack_var);  // Freeing stack memory
    
    return 0;
}
```

Run with Valgrind:
```bash
gcc -g -o invalid-access invalid-access.c
valgrind --leak-check=full ./invalid-access
```

### 2.3 Fixed Version

```c
// fixed-memory.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

char *create_message(const char *name) {
    char *msg = malloc(100);
    if (!msg) return NULL;
    
    snprintf(msg, 100, "Hello, %s!", name);
    return msg;
}

void no_leak_demo() {
    for (int i = 0; i < 10; i++) {
        char *buffer = malloc(1024);
        if (!buffer) continue;
        
        snprintf(buffer, 1024, "Iteration %d", i);
        free(buffer);  // Properly freed
    }
}

int main() {
    // Properly free returned memory
    char *msg = create_message("Alice");
    if (msg) {
        printf("%s\n", msg);
        free(msg);
    }
    
    // No leaks in loop
    no_leak_demo();
    
    // Proper cleanup before return
    char *temp = malloc(50);
    if (temp) {
        printf("No leak\n");
        free(temp);
    }
    
    return 0;
}
```

Verify:
```bash
gcc -g -o fixed-memory fixed-memory.c
valgrind --leak-check=full ./fixed-memory
```

## Part 3: System Call Tracing

### 3.1 strace - System Call Tracer

```c
// syscall-demo.c
#include <stdio.h>
#include <fcntl.h>
#include <unistd.h>

int main() {
    int fd;
    char buffer[100];
    
    // Open file
    fd = open("test.txt", O_RDWR | O_CREAT, 0644);
    
    // Write
    write(fd, "Hello, strace!\n", 15);
    
    // Seek to beginning
    lseek(fd, 0, SEEK_SET);
    
    // Read
    read(fd, buffer, sizeof(buffer));
    
    // Close
    close(fd);
    
    // Print
    printf("Read: %s", buffer);
    
    return 0;
}
```

Compile and trace:
```bash
gcc -o syscall-demo syscall-demo.c

# Trace all system calls
strace ./syscall-demo

# Trace only file operations
strace -e trace=open,close,read,write ./syscall-demo

# Count system calls
strace -c ./syscall-demo

# Trace with timestamps
strace -t ./syscall-demo

# Trace with time spent in each syscall
strace -T ./syscall-demo

# Follow forks
strace -f ./syscall-demo

# Save to file
strace -o trace.log ./syscall-demo
```

### 3.2 ltrace - Library Call Tracer

```c
// library-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

int main() {
    // String operations
    char *str = strdup("Hello");
    size_t len = strlen(str);
    printf("Length: %zu\n", len);
    
    // Memory operations
    char *buffer = malloc(100);
    memset(buffer, 0, 100);
    strcpy(buffer, str);
    
    // Math operations
    double result = sqrt(16.0);
    printf("sqrt(16) = %.2f\n", result);
    
    // Cleanup
    free(str);
    free(buffer);
    
    return 0;
}
```

Trace library calls:
```bash
gcc -o library-demo library-demo.c -lm

# Trace all library calls
ltrace ./library-demo

# Trace specific functions
ltrace -e malloc,free ./library-demo

# Count calls
ltrace -c ./library-demo

# Combine strace and ltrace
ltrace -S ./library-demo  # Also shows syscalls
```

## Part 4: Performance Profiling

### 4.1 gprof - GNU Profiler

```c
// profile-demo.c
#include <stdio.h>
#include <stdlib.h>

void slow_function() {
    volatile long sum = 0;
    for (long i = 0; i < 10000000; i++) {
        sum += i;
    }
}

void medium_function() {
    volatile long sum = 0;
    for (long i = 0; i < 5000000; i++) {
        sum += i;
    }
}

void fast_function() {
    volatile long sum = 0;
    for (long i = 0; i < 1000000; i++) {
        sum += i;
    }
}

void outer_function() {
    for (int i = 0; i < 5; i++) {
        slow_function();
        medium_function();
        fast_function();
    }
}

int main() {
    printf("Starting profiling demo...\n");
    outer_function();
    printf("Done!\n");
    return 0;
}
```

Compile with profiling and run:
```bash
gcc -pg -o profile-demo profile-demo.c
./profile-demo
gprof profile-demo gmon.out > analysis.txt
cat analysis.txt
```

### 4.2 perf - Performance Counters

Install perf (if not installed):
```bash
# Ubuntu/Debian
sudo apt-get install linux-tools-common linux-tools-generic

# Or for your specific kernel
sudo apt-get install linux-tools-$(uname -r)
```

```c
// perf-demo.c
#include <stdio.h>
#include <stdlib.h>

#define SIZE 10000000

void cache_friendly() {
    int *arr = malloc(SIZE * sizeof(int));
    
    // Sequential access (cache-friendly)
    for (int i = 0; i < SIZE; i++) {
        arr[i] = i;
    }
    
    free(arr);
}

void cache_unfriendly() {
    int *arr = malloc(SIZE * sizeof(int));
    
    // Random access (cache-unfriendly)
    for (int i = 0; i < SIZE; i++) {
        int idx = rand() % SIZE;
        arr[idx] = i;
    }
    
    free(arr);
}

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <friendly|unfriendly>\n", argv[0]);
        return 1;
    }
    
    if (argv[1][0] == 'f') {
        cache_friendly();
    } else {
        cache_unfriendly();
    }
    
    return 0;
}
```

Compile and profile:
```bash
gcc -O2 -o perf-demo perf-demo.c

# Record performance data
sudo perf record -g ./perf-demo friendly
sudo perf record -g ./perf-demo unfriendly

# View report
sudo perf report

# Stat comparison
sudo perf stat ./perf-demo friendly
sudo perf stat ./perf-demo unfriendly

# Cache misses
sudo perf stat -e cache-misses,cache-references ./perf-demo friendly
sudo perf stat -e cache-misses,cache-references ./perf-demo unfriendly
```

### 4.3 time - Simple Timing

```c
// timing-demo.c
#include <stdio.h>
#include <time.h>
#include <unistd.h>

void cpu_intensive() {
    volatile long sum = 0;
    for (long i = 0; i < 100000000; i++) {
        sum += i;
    }
}

void io_intensive() {
    for (int i = 0; i < 100; i++) {
        usleep(10000);  // 10ms sleep
    }
}

int main() {
    clock_t start, end;
    double cpu_time;
    
    // Time CPU-intensive work
    start = clock();
    cpu_intensive();
    end = clock();
    cpu_time = ((double)(end - start)) / CLOCKS_PER_SEC;
    printf("CPU-intensive: %.3f seconds\n", cpu_time);
    
    // Time I/O-intensive work
    start = clock();
    io_intensive();
    end = clock();
    cpu_time = ((double)(end - start)) / CLOCKS_PER_SEC;
    printf("I/O-intensive: %.3f CPU seconds\n", cpu_time);
    
    return 0;
}
```

Compare timing methods:
```bash
gcc -o timing-demo timing-demo.c

# time command (shows real, user, sys time)
time ./timing-demo

# System time vs user time
/usr/bin/time -v ./timing-demo
```

## Part 5: Advanced Debugging

### 5.1 Address Sanitizer (ASan)

```c
// asan-demo.c
#include <stdio.h>
#include <stdlib.h>

int main() {
    // Heap buffer overflow
    int *arr = malloc(10 * sizeof(int));
    
    for (int i = 0; i <= 10; i++) {  // Bug: i <= 10
        arr[i] = i;
    }
    
    free(arr);
    
    return 0;
}
```

Compile with ASan:
```bash
gcc -fsanitize=address -g -o asan-demo asan-demo.c
./asan-demo
```

### 5.2 Undefined Behavior Sanitizer (UBSan)

```c
// ubsan-demo.c
#include <stdio.h>
#include <limits.h>

int main() {
    // Signed integer overflow
    int max = INT_MAX;
    int overflow = max + 1;
    printf("INT_MAX + 1 = %d\n", overflow);
    
    // Division by zero
    int x = 10;
    int y = 0;
    int result = x / y;
    printf("10 / 0 = %d\n", result);
    
    // Null pointer dereference
    int *ptr = NULL;
    int value = *ptr;
    printf("*NULL = %d\n", value);
    
    return 0;
}
```

Compile with UBSan:
```bash
gcc -fsanitize=undefined -g -o ubsan-demo ubsan-demo.c
./ubsan-demo
```

### 5.3 Thread Sanitizer (TSan)

```c
// tsan-demo.c
#include <pthread.h>
#include <stdio.h>

int global_counter = 0;

void *increment(void *arg) {
    for (int i = 0; i < 100000; i++) {
        global_counter++;  // Race condition!
    }
    return NULL;
}

int main() {
    pthread_t t1, t2;
    
    pthread_create(&t1, NULL, increment, NULL);
    pthread_create(&t2, NULL, increment, NULL);
    
    pthread_join(t1, NULL);
    pthread_join(t2, NULL);
    
    printf("Counter: %d\n", global_counter);
    
    return 0;
}
```

Compile with TSan:
```bash
gcc -fsanitize=thread -g -o tsan-demo tsan-demo.c -pthread
./tsan-demo
```

## Challenge Exercises

### Challenge 1: Debug Complex Program

Find and fix all bugs in this program:

**Task:**
1. Identify memory leaks
2. Fix buffer overflows
3. Handle edge cases
4. Use GDB and Valgrind
5. Document each bug found

<details>
<summary>Buggy Program</summary>

```c
// complex-bugs.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct node {
    int data;
    struct node *next;
} Node;

Node *create_node(int data) {
    Node *n = malloc(sizeof(Node));
    n->data = data;
    n->next = NULL;
    return n;
}

void add_node(Node **head, int data) {
    Node *new_node = create_node(data);
    if (*head == NULL) {
        *head = new_node;
        return;
    }
    
    Node *current = *head;
    while (current->next != NULL) {
        current = current->next;
    }
    current->next = new_node;
}

void print_list(Node *head) {
    Node *current = head;
    while (current != NULL) {
        printf("%d -> ", current->data);
        current = current->next;
    }
    printf("NULL\n");
}

void delete_list(Node *head) {
    Node *current = head;
    while (current != NULL) {
        Node *temp = current;
        current = current->next;
        free(temp);
    }
}

char *process_string(const char *input) {
    char *result = malloc(strlen(input));
    strcpy(result, input);
    return result;
}

int main() {
    Node *list = NULL;
    
    for (int i = 0; i < 5; i++) {
        add_node(&list, i * 10);
    }
    
    print_list(list);
    
    char *str = process_string("Hello, World!");
    printf("%s\n", str);
    
    delete_list(list);
    
    return 0;
}
```
</details>

<details>
<summary>Solution</summary>

```c
// complex-bugs-fixed.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct node {
    int data;
    struct node *next;
} Node;

Node *create_node(int data) {
    Node *n = malloc(sizeof(Node));
    if (!n) {  // FIX 1: Check malloc return
        return NULL;
    }
    n->data = data;
    n->next = NULL;
    return n;
}

void add_node(Node **head, int data) {
    Node *new_node = create_node(data);
    if (!new_node) return;  // FIX 2: Check create_node return
    
    if (*head == NULL) {
        *head = new_node;
        return;
    }
    
    Node *current = *head;
    while (current->next != NULL) {
        current = current->next;
    }
    current->next = new_node;
}

void print_list(Node *head) {
    Node *current = head;
    while (current != NULL) {
        printf("%d -> ", current->data);
        current = current->next;
    }
    printf("NULL\n");
}

void delete_list(Node *head) {
    Node *current = head;
    while (current != NULL) {
        Node *temp = current;
        current = current->next;
        free(temp);
    }
}

char *process_string(const char *input) {
    // FIX 3: Allocate strlen + 1 for null terminator
    char *result = malloc(strlen(input) + 1);
    if (!result) return NULL;  // FIX 4: Check malloc
    
    strcpy(result, input);
    return result;
}

int main() {
    Node *list = NULL;
    
    for (int i = 0; i < 5; i++) {
        add_node(&list, i * 10);
    }
    
    print_list(list);
    
    char *str = process_string("Hello, World!");
    if (str) {  // FIX 5: Check return value
        printf("%s\n", str);
        free(str);  // FIX 6: Free allocated memory
    }
    
    delete_list(list);
    
    return 0;
}
```

Bugs found:
1. No malloc failure checks in create_node
2. No NULL check for create_node return
3. Buffer allocation too small (missing +1 for null terminator)
4. No malloc failure check in process_string
5. No NULL check before using string
6. Memory leak - str never freed

Test:
```bash
gcc -g -o complex-bugs-fixed complex-bugs-fixed.c
valgrind --leak-check=full ./complex-bugs-fixed
```
</details>

### Challenge 2: Profile and Optimize

Optimize a slow program using profiling tools:

**Task:**
1. Profile with gprof
2. Identify bottlenecks
3. Optimize hot paths
4. Measure improvement
5. Document changes

<details>
<summary>Solution</summary>

```c
// slow-program.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Slow: O(n²) string concatenation
char *slow_concat(char **strings, int count) {
    char *result = malloc(1);
    result[0] = '\0';
    
    for (int i = 0; i < count; i++) {
        size_t old_len = strlen(result);
        size_t new_len = old_len + strlen(strings[i]) + 1;
        result = realloc(result, new_len);
        strcat(result, strings[i]);
    }
    
    return result;
}

// Fast: Pre-calculate size
char *fast_concat(char **strings, int count) {
    size_t total_len = 0;
    
    // Calculate total length
    for (int i = 0; i < count; i++) {
        total_len += strlen(strings[i]);
    }
    
    char *result = malloc(total_len + 1);
    result[0] = '\0';
    
    // Single pass concatenation
    for (int i = 0; i < count; i++) {
        strcat(result, strings[i]);
    }
    
    return result;
}

int main(int argc, char *argv[]) {
    char *strings[1000];
    
    for (int i = 0; i < 1000; i++) {
        strings[i] = "This is a test string. ";
    }
    
    if (argc > 1 && strcmp(argv[1], "fast") == 0) {
        char *result = fast_concat(strings, 1000);
        printf("Length: %zu\n", strlen(result));
        free(result);
    } else {
        char *result = slow_concat(strings, 1000);
        printf("Length: %zu\n", strlen(result));
        free(result);
    }
    
    return 0;
}
```

Test:
```bash
gcc -pg -o slow-program slow-program.c

# Profile slow version
./slow-program
gprof slow-program gmon.out > slow-profile.txt

# Profile fast version
./slow-program fast
gprof slow-program gmon.out > fast-profile.txt

# Time comparison
time ./slow-program
time ./slow-program fast
```
</details>

### Challenge 3: Debug Multi-threaded Program

Find and fix race conditions and deadlocks:

**Task:**
1. Identify all race conditions
2. Find potential deadlocks
3. Fix with proper synchronization
4. Verify with ThreadSanitizer
5. Document thread safety

<details>
<summary>Solution</summary>

```c
// thread-bugs-fixed.c
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

typedef struct {
    int balance;
    pthread_mutex_t mutex;
} Account;

Account *create_account(int initial) {
    Account *acc = malloc(sizeof(Account));
    acc->balance = initial;
    pthread_mutex_init(&acc->mutex, NULL);
    return acc;
}

void transfer(Account *from, Account *to, int amount) {
    // Always lock in same order to prevent deadlock
    Account *first = (from < to) ? from : to;
    Account *second = (from < to) ? to : from;
    
    pthread_mutex_lock(&first->mutex);
    pthread_mutex_lock(&second->mutex);
    
    if (from->balance >= amount) {
        from->balance -= amount;
        to->balance += amount;
        printf("Transfer %d: %d -> %d\n", amount, 
               from->balance, to->balance);
    }
    
    pthread_mutex_unlock(&second->mutex);
    pthread_mutex_unlock(&first->mutex);
}

typedef struct {
    Account *acc1;
    Account *acc2;
} ThreadArgs;

void *transfer_thread(void *arg) {
    ThreadArgs *args = (ThreadArgs *)arg;
    
    for (int i = 0; i < 1000; i++) {
        transfer(args->acc1, args->acc2, 10);
    }
    
    return NULL;
}

int main() {
    Account *acc1 = create_account(10000);
    Account *acc2 = create_account(10000);
    
    ThreadArgs args1 = {acc1, acc2};
    ThreadArgs args2 = {acc2, acc1};
    
    pthread_t t1, t2;
    
    pthread_create(&t1, NULL, transfer_thread, &args1);
    pthread_create(&t2, NULL, transfer_thread, &args2);
    
    pthread_join(t1, NULL);
    pthread_join(t2, NULL);
    
    printf("\nFinal balances:\n");
    printf("Account 1: %d\n", acc1->balance);
    printf("Account 2: %d\n", acc2->balance);
    printf("Total: %d\n", acc1->balance + acc2->balance);
    
    pthread_mutex_destroy(&acc1->mutex);
    pthread_mutex_destroy(&acc2->mutex);
    free(acc1);
    free(acc2);
    
    return 0;
}
```

Test:
```bash
gcc -fsanitize=thread -g -o thread-bugs-fixed thread-bugs-fixed.c -pthread
./thread-bugs-fixed
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Use GDB to set breakpoints and inspect variables
- [ ] Analyze core dumps with GDB
- [ ] Find memory leaks with Valgrind
- [ ] Detect invalid memory access
- [ ] Trace system calls with strace
- [ ] Trace library calls with ltrace
- [ ] Profile code with gprof
- [ ] Use perf for performance analysis
- [ ] Detect bugs with sanitizers (ASan, UBSan, TSan)
- [ ] Debug multi-threaded programs
- [ ] Optimize code based on profiling data

## Quick Reference

```bash
# GDB
gdb ./program
gdb ./program core

# Valgrind
valgrind --leak-check=full ./program
valgrind --tool=cachegrind ./program
valgrind --tool=callgrind ./program

# strace/ltrace
strace ./program
strace -e trace=open,close ./program
ltrace ./program

# Profiling
gcc -pg -o program program.c
gprof program gmon.out

# perf
sudo perf record -g ./program
sudo perf report
sudo perf stat ./program

# Sanitizers
gcc -fsanitize=address -g program.c
gcc -fsanitize=undefined -g program.c
gcc -fsanitize=thread -g program.c -pthread

# Timing
time ./program
/usr/bin/time -v ./program
```

## Cleanup

```bash
rm -f buggy array-bug crash core memleak invalid-access fixed-memory
rm -f syscall-demo library-demo profile-demo perf-demo timing-demo
rm -f asan-demo ubsan-demo tsan-demo complex-bugs complex-bugs-fixed
rm -f slow-program thread-bugs-fixed
rm -f gmon.out perf.data perf.data.old trace.log analysis.txt
rm -f test.txt logger.txt *.o
```

## Additional Resources

- `man gdb` - GDB manual
- `man valgrind` - Valgrind manual
- `man strace` - System call tracer
- `man perf` - Performance analysis tools
- "Debugging with GDB" - Official GDB documentation
- "Valgrind User Manual"
- Brendan Gregg's perf examples

---

**Congratulations!** You've completed Module 09: System Programming. You now have the skills to write, debug, and optimize C programs on Linux.

**Next Module:** [Module 10: Network Stack](../../10-network-stack/lab01-socket-programming.md)
