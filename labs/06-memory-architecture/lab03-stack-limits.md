# Lab 03: Stack Overflow and Limits

**Estimated Time**: 45 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Lab 01 (Virtual Memory), Basic C programming

---

## Objective

Understand stack memory limits, stack overflow conditions, and how to control stack size. Learn to identify stack-related issues and configure stack limits for applications that need deeper recursion or larger local variables.

**By the end of this lab, you will be able to:**
- Understand the stack size limit and how it's enforced
- Detect stack overflow errors
- Use `ulimit` to view and modify stack limits
- Identify code patterns that cause stack overflow
- Monitor stack usage
- Configure appropriate stack sizes for different workloads
- Understand the difference between stack and heap for large allocations

---

## Part 1: Understanding Stack Limits

### Step 1.1: Check Current Stack Limit

```bash
# View current stack limit
ulimit -s
# Output in KB (typically 8192 = 8MB)

# View all limits
ulimit -a | grep stack

# Detailed resource limits
cat /proc/$$/limits | grep stack
```

**Question**: What is your default stack size in MB?

### Step 1.2: Stack Limit Concepts

```bash
cat << 'EOF' > ~/stack-concepts.txt
Stack Memory Limits:

What is Stack Size Limit?
- Maximum size the stack can grow to
- Protects against infinite recursion
- Prevents runaway programs from consuming all memory
- Configurable per-process

Default Limits:
- Linux: Usually 8MB (8192 KB)
- Can be changed with ulimit
- Hard limit requires root to change
- Soft limit can be increased up to hard limit

Stack vs Heap for Large Data:
- Stack: Limited size, automatic, fast
  Use for: Small local variables, function calls
  
- Heap: Limited by RAM/swap, manual, slower
  Use for: Large arrays, dynamic sizes, long-lived data

When Stack Overflows:
- Process receives SIGSEGV (Segmentation Fault)
- Program terminates
- Often seen with deep recursion or large local arrays
EOF

cat ~/stack-concepts.txt
```

---

## Part 2: Causing Stack Overflow

### Step 2.1: Infinite Recursion

```bash
mkdir -p ~/stack-labs
cd ~/stack-labs

cat > infinite_recursion.c << 'EOF'
#include <stdio.h>

int depth = 0;

void infinite_recursion() {
    int local_var;  // Takes space on stack
    depth++;
    
    if (depth % 1000 == 0) {
        printf("Recursion depth: %d, stack addr: %p\n", depth, (void*)&local_var);
    }
    
    infinite_recursion();  // Recurse forever
}

int main() {
    printf("Starting infinite recursion...\n");
    printf("Current stack limit: ");
    fflush(stdout);
    system("ulimit -s");
    
    infinite_recursion();
    
    return 0;
}
EOF

gcc -g -o infinite_recursion infinite_recursion.c

# Run and observe stack overflow
./infinite_recursion

# Shows increasing depth until:
# Segmentation fault (core dumped)
```

**What happened?**
- Each function call adds a stack frame
- Eventually exceeded 8MB limit
- Kernel sent SIGSEGV signal

### Step 2.2: Large Local Array

```bash
cat > large_array.c << 'EOF'
#include <stdio.h>

void allocate_large_array() {
    // Allocate 10MB array on stack
    char large_array[10 * 1024 * 1024];
    
    printf("Allocated 10MB on stack\n");
    large_array[0] = 'A';
    printf("First byte: %c\n", large_array[0]);
}

int main() {
    printf("Current stack limit: ");
    fflush(stdout);
    system("ulimit -s");
    
    printf("Attempting to allocate 10MB on stack...\n");
    allocate_large_array();
    
    return 0;
}
EOF

gcc -g -o large_array large_array.c

# This will likely crash (stack limit is 8MB)
./large_array

# Segmentation fault - tried to allocate more than stack limit
```

---

## Part 3: Adjusting Stack Limits

### Step 3.1: Increase Stack Limit

```bash
# Check current limit
ulimit -s

# Increase to 16MB (soft limit)
ulimit -s 16384

# Verify change
ulimit -s

# Now run the large array program
./large_array
# Should succeed now (10MB < 16MB limit)

# Reset to default
ulimit -s 8192
```

### Step 3.2: Unlimited Stack (Careful!)

```bash
# Set unlimited stack (use with caution)
ulimit -s unlimited

# Check limit
ulimit -s  # Shows "unlimited"

# Run infinite recursion again
# (Ctrl+C to stop - it won't crash from stack limit!)
timeout 5 ./infinite_recursion || echo "Timed out"

# Notice it goes much deeper before timeout

# IMPORTANT: Reset to reasonable limit
ulimit -s 8192
```

**Warning**: Unlimited stack can allow buggy programs to consume all memory!

### Step 3.3: Set Limits for Specific Command

```bash
# Run command with specific stack limit
bash -c "ulimit -s 4096; ./infinite_recursion"
# Crashes sooner (4MB limit)

# Compare to larger limit
bash -c "ulimit -s 32768; ./infinite_recursion"
# Goes deeper before crashing (32MB limit)
```

---

## Part 4: Monitoring Stack Usage

### Step 4.1: Track Stack Depth

```bash
cat > stack_depth.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>

void deep_recursion(int depth, void *first_addr) {
    int local;
    void *current_addr = (void*)&local;
    
    // Calculate stack usage
    long stack_used = labs((char*)first_addr - (char*)current_addr);
    
    printf("Depth: %5d, Stack used: %8ld bytes, Address: %p\n", 
           depth, stack_used, current_addr);
    
    if (depth < 100) {
        deep_recursion(depth + 1, first_addr);
    }
}

int main() {
    int first_local;
    printf("Starting stack depth test\n");
    printf("First stack address: %p\n\n", (void*)&first_local);
    
    deep_recursion(0, (void*)&first_local);
    
    return 0;
}
EOF

gcc -g -o stack_depth stack_depth.c
./stack_depth | tail -20
```

### Step 4.2: Estimate Stack Frame Size

```bash
cat > frame_size.c << 'EOF'
#include <stdio.h>

void level2() {
    int a, b, c;
    void *addr = &a;
    printf("Level 2 address: %p\n", addr);
}

void level1() {
    int x, y, z;
    void *addr = &x;
    printf("Level 1 address: %p\n", addr);
    level2();
}

int main() {
    int m, n, o;
    void *addr = &m;
    printf("Main address:    %p\n", addr);
    level1();
    
    return 0;
}
EOF

gcc -g -o frame_size frame_size.c
./frame_size

# Observe address differences to see stack frame sizes
```

---

## Part 5: Stack vs Heap for Large Data

### Step 5.1: Compare Allocation Methods

```bash
cat > stack_vs_heap.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define ARRAY_SIZE (5 * 1024 * 1024)  // 5MB

void stack_allocation() {
    // Will crash if stack < 5MB
    // char large[ARRAY_SIZE];  // Uncommenting will likely crash
    printf("Stack allocation: Would need to increase ulimit\n");
}

void heap_allocation() {
    // Works fine - heap is much larger
    char *large = malloc(ARRAY_SIZE);
    
    if (large == NULL) {
        printf("Malloc failed!\n");
        return;
    }
    
    printf("Heap allocation: Successfully allocated 5MB\n");
    memset(large, 0, ARRAY_SIZE);
    printf("Initialized 5MB to zeros\n");
    
    free(large);
}

int main() {
    printf("Comparing stack vs heap for large allocations\n\n");
    
    stack_allocation();
    heap_allocation();
    
    return 0;
}
EOF

gcc -g -o stack_vs_heap stack_vs_heap.c
./stack_vs_heap
```

**Best Practice**: Use heap (malloc) for large allocations!

### Step 5.2: Variable Length Arrays (VLA)

```bash
cat > vla_test.c << 'EOF'
#include <stdio.h>

void process_data(int size) {
    // Variable Length Array - allocated on stack!
    int array[size];
    
    printf("Allocated VLA of size %d (%zu bytes) on stack\n", 
           size, size * sizeof(int));
    
    array[0] = 100;
    array[size-1] = 200;
}

int main() {
    // Small size - OK
    process_data(100);
    
    // Medium size - OK
    process_data(10000);
    
    // Large size - may crash (400MB on stack!)
    // process_data(100000000);  // Don't uncomment!
    
    return 0;
}
EOF

gcc -g -o vla_test vla_test.c
./vla_test
```

**Warning**: Be careful with VLAs - they use stack, not heap!

---

## Part 6: Thread Stack Sizes

### Step 6.1: Thread Stack Limits

```bash
# Thread stacks are typically smaller than main stack
cat > thread_stack.c << 'EOF'
#include <stdio.h>
#include <pthread.h>
#include <sys/resource.h>

void* thread_function(void *arg) {
    struct rlimit limit;
    getrlimit(RLIMIT_STACK, &limit);
    
    printf("Thread stack limit: %ld KB\n", limit.rlim_cur / 1024);
    
    return NULL;
}

int main() {
    struct rlimit limit;
    getrlimit(RLIMIT_STACK, &limit);
    
    printf("Main stack limit: %ld KB\n", limit.rlim_cur / 1024);
    
    pthread_t thread;
    pthread_create(&thread, NULL, thread_function, NULL);
    pthread_join(thread, NULL);
    
    return 0;
}
EOF

# Compile with pthread
gcc -g -pthread -o thread_stack thread_stack.c
./thread_stack
```

---

## Part 7: Persistent Stack Limit Configuration

### Step 7.1: Set System-Wide Limits

```bash
# View current limits for processes
cat /etc/security/limits.conf | grep -v "^#" | grep stack

# To set permanent limit (requires root):
# Add to /etc/security/limits.conf:
# *    soft    stack    16384
# *    hard    stack    32768

# Or for specific user:
# username    soft    stack    16384

# Changes take effect on next login
```

### Step 7.2: Set in Shell Profile

```bash
# Add to ~/.bashrc or ~/.profile
echo "ulimit -s 16384" >> ~/.bashrc

# For current session
ulimit -s 16384
```

---

## Challenge Exercises

### Challenge 1: Find Maximum Recursion Depth

Create a program that finds the maximum safe recursion depth.

<details>
<summary>Click to view solution</summary>

```c
#include <stdio.h>
#include <setjmp.h>
#include <signal.h>

static jmp_buf jump_buffer;
static int max_depth = 0;

void segv_handler(int sig) {
    printf("\nStack overflow at depth: %d\n", max_depth);
    longjmp(jump_buffer, 1);
}

void test_recursion(int depth) {
    char buffer[1024];  // 1KB per frame
    max_depth = depth;
    
    if (depth % 100 == 0) {
        printf("Depth: %d\r", depth);
        fflush(stdout);
    }
    
    test_recursion(depth + 1);
}

int main() {
    signal(SIGSEGV, segv_handler);
    
    printf("Testing maximum recursion depth...\n");
    
    if (setjmp(jump_buffer) == 0) {
        test_recursion(0);
    }
    
    printf("Maximum depth with 1KB frames: %d\n", max_depth);
    printf("Approximate stack usage: %d KB\n", max_depth);
    
    return 0;
}
```

</details>

### Challenge 2: Stack Usage Monitor

Create a script that monitors stack size of a running process.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# monitor-stack.sh

if [ $# -lt 1 ]; then
    echo "Usage: $0 <PID>"
    exit 1
fi

PID=$1

echo "Monitoring stack for PID $PID"
echo "Time          VmStk"
echo "───────────────────────"

while kill -0 $PID 2>/dev/null; do
    VMSTK=$(grep VmStk /proc/$PID/status 2>/dev/null | awk '{print $2}')
    
    if [ -n "$VMSTK" ]; then
        printf "%s  %6s KB\n" "$(date '+%H:%M:%S')" "$VMSTK"
    fi
    
    sleep 1
done

echo "Process terminated"
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Check current stack limit using `ulimit -s`
- [ ] Understand that default stack is typically 8MB
- [ ] Increase stack limit using `ulimit -s <size>`
- [ ] Recognize stack overflow (SIGSEGV) errors
- [ ] Know when to use heap instead of stack
- [ ] Understand infinite recursion causes stack overflow
- [ ] Know that VLAs use stack memory
- [ ] Configure persistent stack limits
- [ ] Monitor stack usage via /proc
- [ ] Explain why unlimited stack can be dangerous

---

## Quick Reference

### Stack Limit Commands

```bash
# View limits
ulimit -s                    # Current stack limit (KB)
ulimit -a                    # All limits
cat /proc/PID/limits         # Limits for specific process

# Set limits (current shell)
ulimit -s 16384              # Set to 16MB
ulimit -s unlimited          # Remove limit (careful!)

# Reset
ulimit -s 8192               # Back to 8MB default

# Run with specific limit
bash -c "ulimit -s 4096; ./program"

# Permanent limits
# Edit /etc/security/limits.conf
# username  soft  stack  16384
```

### Stack vs Heap Decision

```
Use Stack When:
✓ Small data (< few KB)
✓ Fixed size known at compile time
✓ Need automatic cleanup (goes away when function returns)
✓ Need fast allocation

Use Heap When:
✓ Large data (MB+)
✓ Size determined at runtime
✓ Need data to outlive function
✓ Size exceeds stack limit
```

---

## Clean Up

```bash
cd ~/stack-labs
rm -f *.c
rm -f infinite_recursion large_array stack_depth
rm -f frame_size stack_vs_heap vla_test thread_stack

cd ~
rm -f ~/stack-concepts.txt
rm -rf ~/stack-labs
```

---

## Additional Resources

- **ulimit man page**: `man bash` (search for ulimit)
- **setrlimit**: `man setrlimit` - Programmatic limit setting
- **Stack memory**: https://www.kernel.org/doc/Documentation/vm/
- **Resource limits**: `man 5 limits.conf`

---

**Next Lab**: [Lab 04 - Memory Monitoring](lab04-memory-monitoring.md)

**Previous Lab**: [Lab 02 - Memory Leaks](lab02-memory-leaks.md)
