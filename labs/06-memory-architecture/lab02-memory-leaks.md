# Lab 02: Memory Leaks and Debugging

**Estimated Time**: 55 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Lab 01 (Virtual Memory), Basic C programming

---

## Objective

Learn to identify, debug, and fix memory leaks using valgrind and other debugging tools. Understand common memory errors, their causes, and how to prevent them in C programs.

**By the end of this lab, you will be able to:**
- Detect memory leaks using valgrind
- Identify different types of memory errors (leaks, invalid access, use-after-free)
- Read and interpret valgrind output
- Fix common memory management bugs
- Use memory debugging tools effectively
- Write memory-safe code
- Understand heap allocation patterns

---

## Part 1: Understanding Memory Leaks

### Step 1.1: What is a Memory Leak?

```bash
cat << 'EOF' > ~/memory-leak-concepts.txt
Memory Leak Concepts:

Definition:
A memory leak occurs when allocated memory is never freed,
causing the program to consume more and more memory over time.

Types of Memory Issues:
1. Memory Leak          - Allocated memory not freed
2. Use After Free       - Accessing freed memory
3. Double Free          - Freeing same memory twice
4. Invalid Read/Write   - Accessing unallocated memory
5. Buffer Overflow      - Writing beyond allocated buffer

Why Leaks Matter:
- Wastes system memory
- Can cause OOM (Out Of Memory) kills
- Degrades performance over time
- In long-running programs (servers), fatal

Detection:
- valgrind (dynamic analysis)
- AddressSanitizer (-fsanitize=address)
- Manual code review
- Memory usage monitoring
EOF

cat ~/memory-leak-concepts.txt
```

### Step 1.2: Install Valgrind

```bash
# Install valgrind
sudo apt update
sudo apt install -y valgrind

# Verify installation
valgrind --version

# Check if it works
valgrind ls > /dev/null
```

---

## Part 2: Simple Memory Leak

### Step 2.1: Create a Leaking Program

```bash
mkdir -p ~/leak-labs
cd ~/leak-labs

cat > simple_leak.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

int main() {
    // Allocate memory
    int *numbers = malloc(100 * sizeof(int));
    
    if (numbers == NULL) {
        fprintf(stderr, "Allocation failed\n");
        return 1;
    }
    
    // Use the memory
    for (int i = 0; i < 100; i++) {
        numbers[i] = i * 2;
    }
    
    printf("Sum of first 10: %d\n", numbers[0] + numbers[9]);
    
    // Oops! Forgot to free()
    // free(numbers);  // Missing!
    
    return 0;
}
EOF
```

### Step 2.2: Compile and Test

```bash
# Compile with debug symbols (-g)
gcc -g -o simple_leak simple_leak.c

# Run normally (works, but leaks)
./simple_leak

# Run with valgrind
valgrind --leak-check=full ./simple_leak
```

**Valgrind Output Analysis:**
```
==12345== HEAP SUMMARY:
==12345==     in use at exit: 400 bytes in 1 blocks
==12345==   total heap usage: 1 allocs, 0 frees, 400 bytes allocated
==12345==
==12345== 400 bytes in 1 blocks are definitely lost
```

**Key Information:**
- **1 allocs, 0 frees**: Memory allocated but never freed
- **400 bytes**: 100 ints × 4 bytes each
- **definitely lost**: Leak confirmed

### Step 2.3: Fix the Leak

```bash
cat > simple_leak_fixed.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

int main() {
    int *numbers = malloc(100 * sizeof(int));
    
    if (numbers == NULL) {
        fprintf(stderr, "Allocation failed\n");
        return 1;
    }
    
    for (int i = 0; i < 100; i++) {
        numbers[i] = i * 2;
    }
    
    printf("Sum of first 10: %d\n", numbers[0] + numbers[9]);
    
    // Fixed: Free the memory
    free(numbers);
    
    return 0;
}
EOF

gcc -g -o simple_leak_fixed simple_leak_fixed.c
valgrind --leak-check=full ./simple_leak_fixed

# Should show: "All heap blocks were freed -- no leaks are possible"
```

---

## Part 3: Common Memory Errors

### Step 3.1: Use After Free

```bash
cat > use_after_free.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

int main() {
    int *ptr = malloc(sizeof(int));
    *ptr = 42;
    printf("Value before free: %d\n", *ptr);
    
    free(ptr);
    
    // BUG: Using freed memory!
    printf("Value after free: %d\n", *ptr);  // Undefined behavior
    *ptr = 100;  // Even worse!
    
    return 0;
}
EOF

gcc -g -o use_after_free use_after_free.c
valgrind --leak-check=full ./use_after_free

# Valgrind will report "Invalid read" and "Invalid write"
```

**Correct pattern:**
```c
free(ptr);
ptr = NULL;  // Prevent accidental use
```

### Step 3.2: Double Free

```bash
cat > double_free.c << 'EOF'
#include <stdlib.h>

int main() {
    int *ptr = malloc(sizeof(int));
    *ptr = 42;
    
    free(ptr);   // First free - OK
    free(ptr);   // Second free - BUG!
    
    return 0;
}
EOF

gcc -g -o double_free double_free.c
valgrind ./double_free

# Valgrind reports "Invalid free()"
```

### Step 3.3: Buffer Overflow

```bash
cat > buffer_overflow.c << 'EOF'
#include <stdlib.h>
#include <string.h>

int main() {
    char *buffer = malloc(10);
    
    // BUG: Writing beyond allocated space
    strcpy(buffer, "This is a very long string!");  // Overflow!
    
    free(buffer);
    return 0;
}
EOF

gcc -g -o buffer_overflow buffer_overflow.c
valgrind ./buffer_overflow

# Shows "Invalid write of size 1"
```

### Step 3.4: Uninitialized Memory

```bash
cat > uninitialized.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

int main() {
    int *ptr = malloc(sizeof(int));
    
    // BUG: Using uninitialized memory
    printf("Uninitialized value: %d\n", *ptr);
    
    // FIX: Initialize before use
    *ptr = 0;
    printf("Initialized value: %d\n", *ptr);
    
    free(ptr);
    return 0;
}
EOF

gcc -g -o uninitialized uninitialized.c
valgrind ./uninitialized

# Shows "Conditional jump or move depends on uninitialised value(s)"
```

---

## Part 4: Real-World Leak Scenarios

### Step 4.1: Leak in Loop

```bash
cat > loop_leak.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

void process_data(int size) {
    // BUG: Allocating inside loop without freeing
    int *data = malloc(size * sizeof(int));
    
    for (int i = 0; i < size; i++) {
        data[i] = i;
    }
    
    // Missing free(data);
}

int main() {
    for (int i = 0; i < 100; i++) {
        process_data(1000);  // Leaks 4KB each iteration!
    }
    
    printf("Leaked approximately 400KB\n");
    return 0;
}
EOF

gcc -g -o loop_leak loop_leak.c
valgrind --leak-check=full ./loop_leak

# Shows 100 separate leaked blocks
```

**Fixed version:**
```bash
cat > loop_leak_fixed.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

void process_data(int size) {
    int *data = malloc(size * sizeof(int));
    
    if (data == NULL) return;
    
    for (int i = 0; i < size; i++) {
        data[i] = i;
    }
    
    free(data);  // Fixed!
}

int main() {
    for (int i = 0; i < 100; i++) {
        process_data(1000);
    }
    
    printf("No leaks!\n");
    return 0;
}
EOF

gcc -g -o loop_leak_fixed loop_leak_fixed.c
valgrind --leak-check=full ./loop_leak_fixed
```

### Step 4.2: Lost Reference

```bash
cat > lost_reference.c << 'EOF'
#include <stdlib.h>

int main() {
    int *ptr1 = malloc(100 * sizeof(int));
    int *ptr2 = malloc(200 * sizeof(int));
    
    // BUG: Overwriting ptr1 without freeing first
    ptr1 = ptr2;  // Lost the reference to first allocation!
    
    free(ptr2);  // Only frees one allocation
    // The first allocation is now leaked
    
    return 0;
}
EOF

gcc -g -o lost_reference lost_reference.c
valgrind --leak-check=full ./lost_reference
```

### Step 4.3: Conditional Leak

```bash
cat > conditional_leak.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

int process(int value) {
    char *buffer = malloc(1024);
    
    if (value < 0) {
        // BUG: Early return without freeing
        return -1;
    }
    
    if (value > 100) {
        printf("Large value\n");
        // BUG: Another early return
        return -1;
    }
    
    // Only reaches here if 0 <= value <= 100
    free(buffer);
    return 0;
}

int main() {
    process(-5);   // Leaks
    process(150);  // Leaks
    process(50);   // No leak
    
    return 0;
}
EOF

gcc -g -o conditional_leak conditional_leak.c
valgrind --leak-check=full ./conditional_leak
```

**Fixed with goto (C pattern):**
```c
int process(int value) {
    char *buffer = malloc(1024);
    int result = 0;
    
    if (value < 0) {
        result = -1;
        goto cleanup;
    }
    
    if (value > 100) {
        printf("Large value\n");
        result = -1;
        goto cleanup;
    }
    
cleanup:
    free(buffer);
    return result;
}
```

---

## Part 5: Advanced Valgrind Usage

### Step 5.1: Valgrind Options

```bash
cat << 'EOF' > ~/valgrind-options.txt
Useful Valgrind Options:

Basic:
  --leak-check=full          Detailed leak information
  --show-leak-kinds=all      Show all leak types
  --track-origins=yes        Track uninitialized values
  --verbose                  More information

Leak Types:
  definitely lost            Real leak, no pointers remain
  indirectly lost            Leaked block referenced by other leaked block
  possibly lost              Pointer to middle of block
  still reachable            Pointer exists but not freed

Output Control:
  --log-file=filename        Write output to file
  --xml=yes                  XML output (for tools)
  --quiet                    Less output
  
Performance:
  --expensive-definedness-checks=yes  More thorough (slower)
EOF

cat ~/valgrind-options.txt
```

### Step 5.2: Generate Leak Report

```bash
# Run with detailed options
valgrind \
    --leak-check=full \
    --show-leak-kinds=all \
    --track-origins=yes \
    --log-file=leak-report.txt \
    ./loop_leak

# Review report
cat leak-report.txt | less

# Extract summary
grep "LEAK SUMMARY" -A 5 leak-report.txt
```

### Step 5.3: Suppression Files

Some libraries have "false positives". Create suppression file:

```bash
cat > my-suppressions.supp << 'EOF'
{
   ignore_libc_leak
   Memcheck:Leak
   ...
   obj:/lib/x86_64-linux-gnu/libc-*.so
}
EOF

# Use suppression file
# valgrind --suppressions=my-suppressions.supp ./program
```

---

## Part 6: Memory Profiling

### Step 6.1: Massif - Heap Profiler

```bash
cat > heap_usage.c << 'EOF'
#include <stdlib.h>
#include <stdio.h>

int main() {
    printf("Demonstrating heap growth\n");
    
    size_t sizes[] = {1024, 2048, 4096, 8192};
    void *ptrs[10];
    
    for (int i = 0; i < 4; i++) {
        printf("Allocating %zu bytes\n", sizes[i]);
        ptrs[i] = malloc(sizes[i]);
        sleep(2);  // Pause for profiling
    }
    
    printf("Freeing memory\n");
    for (int i = 0; i < 4; i++) {
        free(ptrs[i]);
    }
    
    return 0;
}
EOF

gcc -g -o heap_usage heap_usage.c

# Run with massif
valgrind --tool=massif --massif-out-file=massif.out ./heap_usage

# View results
ms_print massif.out | less

# Shows heap usage over time
```

---

## Challenge Exercises

### Challenge 1: Find and Fix All Leaks

Create a buggy program with multiple leak types and fix them all.

<details>
<summary>Click to view buggy code</summary>

```c
#include <stdlib.h>
#include <string.h>

typedef struct {
    char *name;
    int *data;
} Record;

Record* create_record(const char *name, int size) {
    Record *r = malloc(sizeof(Record));
    r->name = malloc(strlen(name) + 1);
    strcpy(r->name, name);
    r->data = malloc(size * sizeof(int));
    return r;
}

void free_record(Record *r) {
    // BUG: Missing frees!
    free(r);
}

int main() {
    Record *r1 = create_record("test1", 100);
    Record *r2 = create_record("test2", 200);
    
    free_record(r1);
    free_record(r2);
    
    return 0;
}
```

**Task**: Find all memory leaks and fix them.

</details>

<details>
<summary>Click to view solution</summary>

```c
void free_record(Record *r) {
    if (r) {
        free(r->name);   // Free name
        free(r->data);   // Free data array
        free(r);         // Free struct
    }
}
```

</details>

### Challenge 2: Memory Leak Detector Script

Create shell script that runs a program with valgrind and reports if leaks exist.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# leak-check.sh - Automated leak detection

PROGRAM=$1
LOGFILE="/tmp/valgrind-$$.log"

if [ $# -lt 1 ]; then
    echo "Usage: $0 <program> [args...]"
    exit 1
fi

echo "Checking $PROGRAM for memory leaks..."

valgrind --leak-check=full --log-file="$LOGFILE" "$@" &>/dev/null

# Parse results
DEFINITELY_LOST=$(grep "definitely lost:" "$LOGFILE" | awk '{print $4}')
INDIRECTLY_LOST=$(grep "indirectly lost:" "$LOGFILE" | awk '{print $4}')

echo "Leak Analysis:"
echo "  Definitely lost: $DEFINITELY_LOST bytes"
echo "  Indirectly lost: $INDIRECTLY_LOST bytes"

if [ "$DEFINITELY_LOST" = "0" ] && [ "$INDIRECTLY_LOST" = "0" ]; then
    echo "✓ No leaks detected"
    rm "$LOGFILE"
    exit 0
else
    echo "✗ Memory leaks found!"
    echo "See full report: $LOGFILE"
    exit 1
fi
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Install and run valgrind
- [ ] Interpret valgrind leak reports
- [ ] Distinguish between "definitely lost" and "still reachable"
- [ ] Identify and fix simple memory leaks
- [ ] Detect use-after-free errors
- [ ] Detect double-free errors
- [ ] Fix buffer overflows
- [ ] Use `--leak-check=full` option
- [ ] Understand common leak patterns (loops, early returns)
- [ ] Write memory-safe cleanup code

---

## Quick Reference

### Valgrind Commands

```bash
# Basic leak check
valgrind --leak-check=full ./program

# Detailed leak info
valgrind --leak-check=full --show-leak-kinds=all ./program

# Track uninitialized values
valgrind --track-origins=yes ./program

# Save to file
valgrind --leak-check=full --log-file=report.txt ./program

# Heap profiling
valgrind --tool=massif ./program
ms_print massif.out.PID

# Memory error checking only (faster)
valgrind --leak-check=no ./program
```

### Leak Prevention Checklist

```
✓ Every malloc() has corresponding free()
✓ Set pointers to NULL after free()
✓ Check all code paths (including errors) free memory
✓ Use valgrind in development
✓ Free in reverse order of allocation (for dependencies)
✓ Don't free() stack variables
✓ Don't free() the same pointer twice
```

---

## Clean Up

```bash
cd ~/leak-labs
rm -f *.c *.out
rm -f simple_leak simple_leak_fixed
rm -f use_after_free double_free buffer_overflow
rm -f uninitialized loop_leak loop_leak_fixed
rm -f lost_reference conditional_leak heap_usage
rm -f leak-report.txt massif.out* my-suppressions.supp

cd ~
rm -f ~/valgrind-options.txt
rm -f ~/memory-leak-concepts.txt
rm -rf ~/leak-labs
```

---

**Next Lab**: [Lab 03 - Stack Overflow and Limits](lab03-stack-limits.md)

**Previous Lab**: [Lab 01 - Virtual Memory](lab01-virtual-memory.md)
