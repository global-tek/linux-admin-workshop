# Module 06: Memory Management & System Architecture

**Duration**: 1 week | **Difficulty**: Intermediate | **Track**: Intermediate

## 📋 Module Overview

Deep dive into Linux memory architecture, understanding how the kernel manages memory, the difference between stack and heap, virtual memory, and how programs interact with system memory. This module bridges user-space understanding with kernel-level concepts.

## 🎯 Learning Objectives

By completing this module, you will:

- Understand Linux memory architecture and management
- Differentiate between stack and heap memory
- Grasp virtual memory concepts and paging
- Understand system calls and their cost
- Learn about memory fragmentation and optimization
- Explore the /proc filesystem for memory inspection
- Analyze memory usage and troubleshoot memory issues
- Understand value types vs reference types

## 📚 Topics Covered

### 1. System Architecture Overview

#### Three-Tier Architecture
```
┌─────────────────────────────────┐
│   User/Programme Space          │  ← User applications
├─────────────────────────────────┤
│   OS Interface (System Calls)   │  ← Controlled entry points
├─────────────────────────────────┤
│   Kernel Space                  │  ← CPU/Hardware access
└─────────────────────────────────┘
```

**Key Principles:**
- **User Space**: Where applications run (unprivileged)
- **Kernel Space**: Where the kernel operates (privileged)
- **System Calls**: Controlled entry points into kernel space
- **CPU Access**: Only kernel can directly access hardware

#### Why System Calls Are Expensive

System calls require:
1. **Context switching** from user mode to kernel mode
2. **Memory allocation** for kernel operations
3. **Processor state changes** (user → kernel mode)
4. **Protected kernel memory access**

```c
// Example: Each write() is a system call
for (int i = 0; i < 1000; i++) {
    write(fd, &data, sizeof(data));  // 1000 expensive system calls!
}

// Better: Buffer and make fewer calls
char buffer[1000 * sizeof(data)];
// ... fill buffer ...
write(fd, buffer, sizeof(buffer));  // 1 system call
```

### 2. Program Memory Layout

Every running program has a memory structure:

```
┏━━━━━━━━━━━━━━━━━━━━┓  ← High Memory Addresses
┃ Stack              ┃  (grows downward ↓)
┃ (Local variables)  ┃  - Function call frames
┃                    ┃  - Local variables
┣━━━━━━━━━━━━━━━━━━━━┫  - Return addresses
┃        ↓           ┃
┃                    ┃  
┃      [FREE]        ┃
┃                    ┃
┃        ↑           ┃
┣━━━━━━━━━━━━━━━━━━━━┫
┃ Heap               ┃  (grows upward ↑)
┃ (Dynamic memory)   ┃  - malloc/new allocations
┃                    ┃  - Dynamic data structures
┣━━━━━━━━━━━━━━━━━━━━┫
┃ Uninitialized Data ┃  (BSS - Block Started by Symbol)
┃ (BSS Segment)      ┃  - Uninitialized global variables
┣━━━━━━━━━━━━━━━━━━━━┫
┃ Initialized Data   ┃  - Initialized global/static variables
┃ (Data Segment)     ┃  - String literals
┣━━━━━━━━━━━━━━━━━━━━┫
┃ Text/Code          ┃  - Executable instructions
┃ (Read-only)        ┃  - Program code
┗━━━━━━━━━━━━━━━━━━━━┛  ← Low Memory Addresses
```

### 3. Stack vs Heap Memory

#### Stack Memory

**Characteristics:**
- **Fixed size** (typically 8MB on Linux, check with `ulimit -s`)
- **Fast allocation** (just move the stack pointer)
- **Automatic cleanup** (FIFO - First In, First Out)
- **Local scope** (function-level lifetime)
- **No fragmentation** (contiguous allocation)
- **Predictable** (compiler knows size at compile time)

```c
void function() {
    int x = 10;          // On stack
    char buffer[100];    // On stack
    double pi = 3.14;    // On stack
}   // All automatically freed when function returns
```

**Stack Frame:**
```
┌──────────────────────┐
│ Function parameters  │
├──────────────────────┤
│ Return address       │
├──────────────────────┤
│ Local variables      │
├──────────────────────┤
│ Saved registers      │
└──────────────────────┘
```

#### Heap Memory

**Characteristics:**
- **Dynamic size** (grows as needed)
- **Slower allocation** (search for free blocks)
- **Manual management** (must explicitly free)
- **Global lifetime** (until explicitly freed)
- **Subject to fragmentation**
- **Unpredictable** (size determined at runtime)

```c
void function() {
    // Allocate on heap
    int *ptr = malloc(sizeof(int) * 100);
    
    // Use the memory
    ptr[0] = 42;
    
    // MUST free when done
    free(ptr);  // Memory leak if forgotten!
}
```

**Why Heap is Needed:**
- Data size unknown at compile time
- Data must outlive function scope
- Large data structures
- Data shared across functions

### 4. Memory Fragmentation

#### The Problem

Fragmentation occurs when available memory is non-contiguous:

```
Memory Layout Over Time:

Initial:
[        FREE SPACE        ]

After allocations:
[Thread][FREE][Thread][FREE][Thread][        FREE        ]
         ↑           ↑
    These gaps can't accommodate a large allocation
    even though total free space might be sufficient!
```

**Types of Fragmentation:**

1. **External Fragmentation**
   - Free memory scattered in small blocks
   - Total free memory sufficient, but not contiguous
   - Common in heap management

2. **Internal Fragmentation**
   - Allocated block larger than needed
   - Waste within allocated blocks
   - Due to alignment requirements or allocation granularity

**Why Stack Doesn't Fragment:**
- Stack uses LIFO (Last In, First Out)
- Always allocates/deallocates from the top
- All freed memory is immediately contiguous

```c
// Stack - No fragmentation
void func1() { int a; }
void func2() { int b; }
void func3() { int c; }
//When functions return in order, no gaps created

// Heap - Can fragment
int *p1 = malloc(100);
int *p2 = malloc(100);
int *p3 = malloc(100);
free(p2);  // Creates a gap
// Gap between p1 and p3 might be too small for future allocations
```

### 5. Memory Allocation Functions

#### In C:
- **malloc()**: Allocate memory
- **free()**: Release memory
- **calloc()**: Allocate and zero-initialize
- **realloc()**: Resize allocation

```c
// malloc - allocates uninitialized memory
int *arr = malloc(10 * sizeof(int));
if (arr == NULL) {
    // Allocation failed!
    perror("malloc");
    exit(1);
}

// Use the memory
for (int i = 0; i < 10; i++) {
    arr[i] = i;
}

// Free when done
free(arr);
arr = NULL;  // Good practice: prevent use-after-free
```

Common Issues:
- **Memory leaks**: Not freeing allocated memory
- **Dangling pointers**: Using freed memory
- **Double free**: Freeing the same memory twice
- **Buffer overflow**: Writing beyond allocated bounds

### 6. Value Types vs Reference Types

#### Value Types (Stored Directly)

Stored on  **stack** (or inline in structures):
- `int`, `float`, `double`, `char`
- `short`, `long`, `bool`
- `enum`, `struct` (without pointers)

```c
int x = 10;    // Value stored directly
int y = x;     // Copy of value
y = 20;        // x is still 10 (independent)
```

#### Reference Types (Stored as Pointers)

Store **address** (on stack) → actual **data** (on heap):
- Pointers: `int*`, `char*`, etc.
- Arrays (decay to pointers)
- Dynamic allocations

```c
// Reference type example
int *ptr = malloc(sizeof(int));  
// ptr (address) on stack → actual int on heap

*ptr = 42;     // Write to heap

int *ptr2 = ptr;  // Copy address (both point to same data)
*ptr2 = 99;       // Changes the shared data
// *ptr is now also 99!

free(ptr);     // Free heap memory
```

**Memory Diagram:**
```
Stack:              Heap:
┌──────────┐      ┌──────────┐
│ ptr      │ ──→  │  42      │
│ 0x600000 │      │          │
└──────────┘      └──────────┘
     Address value   Actual data
```

### 7. Virtual Memory & Paging

#### Why Virtual Memory?

1. **Isolation**: Each process has its own address space
2. **Protection**: Processes can't access each other's memory
3. **Abstraction**: Process thinks it has continuous memory
4. **Overcommitment**: More memory than physical RAM

#### Page System

Linux organizes memory in **pages** (typically 4KB):

```bash
# Check page size
getconf PAGESIZE
# Usually: 4096 bytes (4KB)
```

**Virtual to Physical Address Translation:**
```
Virtual Address → Page Table → Physical Address
    (Process)                    (RAM)
```

**Page Fault:**
Occurs when:
- Accessing virtual memory not in physical RAM
- Accessing heap memory before allocation
- Memory-mapped file not yet loaded

```c
// This can cause page faults:
char *huge = malloc(1GB);  // Allocated but not yet in RAM
huge[0] = 'x';            // Page fault - load into RAM
huge[500MB] = 'y';        // Another page fault - different page
```

### 8. The /proc Filesystem

`/proc` is a **virtual filesystem** exposing kernel and process information:

```bash
# System-wide memory info
cat /proc/meminfo
# Shows: Total, Free, Available, Buffers, Cached, etc.

# CPU information
cat /proc/cpuinfo

# Kernel version
cat /proc/version

# Kernel command line parameters
cat /proc/cmdline

# Process-specific info (replace <pid> with process ID)
cat /proc/<pid>/status     # Process status
cat /proc/<pid>/maps       # Memory mappings
cat /proc/<pid>/cmdline    # Command line used to start process
cat /proc/<pid>/environ    # Environment variables
```

#### Practical Examples:

```bash
# Find memory usage of current shell
cat /proc/$$/status | grep VmSize

# See memory map of a process
cat /proc/self/maps

# Watch memory in real-time
watch -n 1 'cat /proc/meminfo | head -n 20'

# Find largest processes by memory
ps aux --sort=-%mem | head -n 10

# Total RAM
grep MemTotal /proc/meminfo
```

### 9. Garbage Collection vs Manual Memory Management

#### Garbagecollected Languages (Java, Python, JavaScript)
- **Automatic**: Runtime tracks and frees unused memory
- **Convenience**: No explicit free() needed
- **Cost**: Performance overhead, unpredictable pauses

#### Manual Management (C, C++)
- **Explicit**: Programmer controls allocation/deallocation
- **Performance**: No GC overhead
- **Responsibility**: Programmer must prevent leaks

### 10. Multi-Threading and Memory

**Multi-thread = Multi-stack**

Each thread gets its own stack, but shares the heap:

```
Process Memory:
┌─────────────────┐
│ Thread 1 Stack  │  ← Separate stack
├─────────────────┤
│ Thread 2 Stack  │  ← Separate stack
├─────────────────┤
│ Thread 3 Stack  │  ← Separate stack
├─────────────────┤
│   Shared Heap   │  ← All threads share
├─────────────────┤
│   Data/BSS/Text │  ← Shared
└─────────────────┘
```

**Threading Implications:**
- Stack variables: Thread-local (safe)
- Heap data: Shared (need synchronization)
- Race conditions possible on heap data

## 🔧 Hands-On Labs

### Lab 1: Observe Memory Layout

```c
// save as memory_layout.c
#include <stdio.h>
#include <stdlib.h>

int global_var = 100;        // Initialized data
int uninit_var;              // BSS

void function() {
    int local = 50;          // Stack
    static int static_var = 200;  // Data segment
    
    printf("Stack address (local): %p\n", (void*)&local);
    printf("Data address (static): %p\n", (void*)&static_var);
    printf("Data address (global): %p\n", (void*)&global_var);
    printf("BSS address (uninit):  %p\n", (void*)&uninit_var);
    
    int *heap = malloc(sizeof(int));
    printf("Heap address:          %p\n", (void*)heap);
    free(heap);
}

int main() {
    function();
    return 0;
}
```

Compile and run:
```bash
gcc -o memory_layout memory_layout.c
./memory_layout
```

### Lab 2: Demonstrate Stack Growth

```c
// stack_growth.c
#include <stdio.h>

void recursive(int depth) {
    int local;
    printf("Depth %d: Stack address = %p\n", depth, (void*)&local);
    if (depth < 5) {
        recursive(depth + 1);
    }
}

int main() {
    recursive(0);
    return 0;
}
```

Notice addresses decrease (stack grows downward).

### Lab 3: Memory Leak Detection

```bash
# Install valgrind (memory debugging tool)
sudo apt install valgrind

# Create a program with a memory leak
cat > leak.c << 'EOF'
#include <stdlib.h>

int main() {
    int *leak = malloc(100 * sizeof(int));
    // Oops! Forgot to free()
    return 0;
}
EOF

gcc -g -o leak leak.c
valgrind --leak-check=full ./leak
```

### Lab 4: Monitor Process Memory

```bash
# Start a long-running process
sleep 1000 &
PID=$!

# Watch its memory usage
watch -n 1 "cat /proc/$PID/status | grep -E 'VmSize|VmRSS|VmData|VmStk'"

# View memory map
cat /proc/$PID/maps

# Kill the process when done
kill $PID
```

### Lab 5: Stack Overflow

```c
// stack_overflow.c
#include <stdio.h>

void infinite() {
    char large_array[1000000];  // 1MB per call
    printf("Still going...\n");
    infinite();  // Infinite recursion
}

int main() {
    infinite();
    return 0;
}
```

```bash
# Check stack limit
ulimit -s  # In KB

# Compile and run (will crash!)
gcc -o overflow stack_overflow.c
./overflow  # Segmentation fault
```

## ✅ Knowledge Check

1. What's the difference between stack and heap memory?
2. Why is stack allocation faster than heap allocation?
3. What causes memory fragmentation?
4. What are the three main types of memory regions in a process?
5. Why are system calls expensive?
6. What is a page fault?
7. What information can you find in `/proc/meminfo`?
8. What's the difference between `VmSize` and `VmRSS`?
9. Why can't stack memory fragment?
10. What happens when you access freed memory?

## 🚀 Advanced Challenges

1. **Memory Profiler**: Write a script that monitors memory usage of a process over time and creates a graph
2. **Custom Allocator**: Implement a simple memory pool allocator in C
3. **OOM Killer**: Research and document Linux's Out-Of-Memory killer mechanism
4. **Huge Pages**: Configure and test huge pages on your system
5. **Memory Pressure**: Create a program that intentionally causes memory pressure and observe system behavior

## 📖 Additional Resources

- [Understanding the Linux Virtual Memory Manager](https://www.kernel.org/doc/gorman/html/understand/)
- [Memory Management in Linux](https://www.kernel.org/doc/html/latest/admin-guide/mm/index.html)
- [valgrind Documentation](https://valgrind.org/docs/manual/manual.html)

## 📋 Module Checklist

- [ ] Understand user space vs kernel space
- [ ] Grasp system call overhead
- [ ] Differentiate stack and heap
- [ ] Understand memory fragmentation
- [ ] Know value vs reference types
- [ ] Explore /proc filesystem
- [ ] Use valgrind for memory debugging
- [ ] Complete all labs
- [ ] Pass knowledge check

---

**Next Module**: [07: Networking Fundamentals](../07-networking-fundamentals/README.md)

**Previous Module**: [05: Process Management](../05-process-management/README.md)
