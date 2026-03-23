# Lab 01: Virtual Memory and Memory Layout

**Estimated Time**: 60 minutes  
**Difficulty**: Intermediate  
**Prerequisites**: Module 01 (Linux Basics), Module 05 (Process Management), Basic C programming

---

## Objective

Understand Linux virtual memory architecture by exploring process memory layout, memory segments, and the /proc filesystem. Learn how programs organize their memory into different regions (text, data, BSS, heap, stack) and how to inspect memory usage.

**By the end of this lab, you will be able to:**
- Understand virtual vs physical memory concepts
- Identify different memory segments (text, data, BSS, heap, stack)
- Inspect process memory layout using /proc/PID/maps
- Analyze memory usage metrics (VmSize, VmRSS, VmData, etc.)
- Observe how memory addresses vary between segments
- Understand the role of virtual memory in process isolation
- Monitor memory consumption of running processes

---

## Part 1: Understanding Memory Segments

### Step 1.1: Memory Layout Overview

```bash
cat << 'EOF' > ~/memory-layout-diagram.txt
Process Virtual Memory Layout (64-bit Linux):

High Address (0x7fff...)
┌─────────────────────┐
│  Stack              │ ← Grows downward, local variables, function calls
│  (grows down ↓)     │
├─────────────────────┤
│  ↓                  │
│  (unused)           │
│  ↑                  │
├─────────────────────┤
│  Heap               │ ← Grows upward, malloc/free, dynamic allocation
│  (grows up ↑)       │
├─────────────────────┤
│  BSS                │ ← Uninitialized global/static variables
├─────────────────────┤
│  Data               │ ← Initialized global/static variables
├─────────────────────┤
│  Text (Code)        │ ← Read-only executable code
└─────────────────────┘
Low Address (0x0000...)

Memory Segment Characteristics:

Segment   Writable   Executable   Grows    Contents
-------   --------   ----------   -----    --------
Text      No         Yes          Fixed    Program code, constants
Data      Yes        No           Fixed    Initialized globals/statics  
BSS       Yes        No           Fixed    Uninitialized globals/statics
Heap      Yes        No           Upward   malloc() allocations
Stack     Yes        No           Downward Local variables, call frames
EOF

cat ~/memory-layout-diagram.txt
```

### Step 1.2: Virtual vs Physical Memory

```bash
cat << 'EOF' > ~/memory-concepts.txt
Virtual Memory Concepts:

Virtual Memory:
- Each process has its own virtual address space (64-bit: 0 to 2^64)
- Addresses used by programs are virtual addresses
- Provides isolation between processes
- Allows larger memory than physical RAM

Physical Memory:
- Actual RAM installed in the system
- Shared by all processes
- Memory Management Unit (MMU) translates virtual → physical
- Transparent to user programs

Pages:
- Memory divided into fixed-size blocks (typically 4KB)
- Virtual pages map to physical pages (or swap)
- Page Table: Virtual → Physical address mapping
- Maintained by kernel, used by MMU hardware

Benefits:
✓ Process isolation (security)
✓ Memory overcommit (efficiency)
✓ Shared libraries (one physical copy, many virtual)
✓ Swap to disk (more "memory" than RAM)
✓ Simple programming model (continuous address space)
EOF

cat ~/memory-concepts.txt
```

---

## Part 2: Exploring Memory Layout with C

### Step 2.1: Create Memory Layout Demo

```bash
mkdir -p ~/memory-labs
cd ~/memory-labs

cat > memory_layout.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

// Global variables
int global_initialized = 100;      // Data segment
int global_uninitialized;          // BSS segment

void print_addresses() {
    // Stack variables
    int stack_var = 42;
    static int static_initialized = 200;  // Data segment
    static int static_uninitialized;      // BSS segment
    
    // Heap allocation
    int *heap_var = malloc(sizeof(int));
    *heap_var = 300;
    
    printf("Memory Layout for PID %d:\n\n", getpid());
    
    printf("Program Code (Text segment):\n");
    printf("  Function address:         %p\n\n", (void*)&print_addresses);
    
    printf("Data Segment (initialized global/static):\n");
    printf("  global_initialized:       %p (value: %d)\n", 
           (void*)&global_initialized, global_initialized);
    printf("  static_initialized:       %p (value: %d)\n\n", 
           (void*)&static_initialized, static_initialized);
    
    printf("BSS Segment (uninitialized global/static):\n");
    printf("  global_uninitialized:     %p\n", (void*)&global_uninitialized);
    printf("  static_uninitialized:     %p\n\n", (void*)&static_uninitialized);
    
    printf("Heap (dynamic allocation):\n");
    printf("  heap_var:                 %p (value: %d)\n\n", 
           (void*)heap_var, *heap_var);
    
    printf("Stack (local variables):\n");
    printf("  stack_var:                %p (value: %d)\n", 
           (void*)&stack_var, stack_var);
    printf("  Local variable (argc):    %p\n\n", (void*)&stack_var);
    
    free(heap_var);
}

int main() {
    print_addresses();
    
    printf("Keep process running to inspect /proc...\n");
    printf("In another terminal, run: cat /proc/%d/maps\n", getpid());
    printf("Press Enter to exit...");
    getchar();
    
    return 0;
}
EOF
```

### Step 2.2: Compile and Run

```bash
# Compile the program
gcc -o memory_layout memory_layout.c

# Run it
./memory_layout

# Expected output shows addresses in different ranges:
# - Text: Low addresses (0x55... or 0x56...)
# - Data/BSS: Next higher
# - Heap: Even higher
# - Stack: Highest addresses (0x7fff...)
```

**Question**: Which memory segment has the highest addresses?

### Step 2.3: Inspect Memory Maps

Keep the program running and in another terminal:

```bash
# Find the PID (shown in program output)
# Or find it:
pgrep memory_layout

# View memory map
cat /proc/$(pgrep memory_layout)/maps

# Expected format:
# address_range    permissions  offset  device  inode  pathname
# Example line:
# 55d0e7a00000-55d0e7a01000 r--p 00000000 08:01 1234  /path/to/memory_layout
```

**Permissions**:
- `r` = readable
- `w` = writable
- `x` = executable
- `p` = private (copy-on-write)
- `s` = shared

**Question**: Which regions are executable (have 'x' permission)?

---

## Part 3: Monitoring Process Memory

### Step 3.1: View Memory Status

```bash
# Start a test process
sleep 500 &
SLEEP_PID=$!

# View detailed memory information
cat /proc/$SLEEP_PID/status | grep -i vm

# Key metrics:
# VmPeak  = Peak virtual memory size
# VmSize  = Current virtual memory size  
# VmRSS   = Resident Set Size (physical RAM used)
# VmData  = Data segment size
# VmStk   = Stack size
# VmExe   = Executable code size
# VmLib   = Shared library code size

kill $SLEEP_PID
```

### Step 3.2: Create Memory Monitor Script

```bash
cat > ~/memory-monitor.sh << 'EOF'
#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <PID>"
    exit 1
fi

PID=$1

# Check if process exists
if ! kill -0 $PID 2>/dev/null; then
    echo "Process $PID does not exist"
    exit 1
fi

# Get process name
PNAME=$(ps -p $PID -o comm=)

echo "Monitoring memory for PID $PID ($PNAME)"
echo "Press Ctrl+C to stop"
echo ""

# Header
printf "%-20s %10s %10s %10s %10s\n" "Time" "VmSize" "VmRSS" "VmData" "VmStk"
printf "%s\n" "────────────────────────────────────────────────────────────"

while kill -0 $PID 2>/dev/null; do
    # Extract memory values (in kB)
    VMSIZE=$(grep VmSize /proc/$PID/status 2>/dev/null | awk '{print $2}')
    VMRSS=$(grep VmRSS /proc/$PID/status 2>/dev/null | awk '{print $2}')
    VMDATA=$(grep VmData /proc/$PID/status 2>/dev/null | awk '{print $2}')
    VMSTK=$(grep VmStk /proc/$PID/status 2>/dev/null | awk '{print $2}')
    
    # Convert to MB for readability
    VMSIZE_MB=$(echo "scale=2; $VMSIZE / 1024" | bc)
    VMRSS_MB=$(echo "scale=2; $VMRSS / 1024" | bc)
    VMDATA_MB=$(echo "scale=2; $VMDATA / 1024" | bc)
    VMSTK_MB=$(echo "scale=2; $VMSTK / 1024" | bc)
    
    printf "%-20s %8s MB %8s MB %8s MB %8s MB\n" \
        "$(date '+%H:%M:%S')" \
        "$VMSIZE_MB" "$VMRSS_MB" "$VMDATA_MB" "$VMSTK_MB"
    
    sleep 2
done

echo "Process terminated"
EOF

chmod +x ~/memory-monitor.sh
```

**Test it:**
```bash
# Start a process
sleep 60 &
PID=$!

# Monitor it
~/memory-monitor.sh $PID

# (Ctrl+C to stop)
```

### Step 3.3: System-Wide Memory Information

```bash
# View overall system memory
cat /proc/meminfo | head -20

# Key fields:
# MemTotal     = Total physical RAM
# MemFree      = Unused RAM
# MemAvailable = Memory available for new processes
# Buffers      = Temporary buffer cache
# Cached       = Page cache
# SwapTotal    = Total swap space
# SwapFree     = Unused swap

# Calculate memory usage percentage
free -m | awk 'NR==2{printf "Memory Usage: %.2f%%\n", $3*100/$2}'

# Detailed free memory view
free -h

# Watch memory in real-time
watch -n 1 free -h
# (Ctrl+C to stop)
```

---

## Part 4: Understanding Different Memory Types

### Step 4.1: Virtual vs Resident Memory

```bash
cat > mem_test.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>

int main() {
    printf("PID: %d\n", getpid());
    printf("Check memory with: cat /proc/%d/status | grep Vm\n\n", getpid());
    
    printf("Initial state\n");
    printf("Press Enter to allocate 100MB...");
    getchar();
    
    // Allocate 100MB (virtual memory increases)
    size_t size = 100 * 1024 * 1024;  // 100MB
    char *mem = malloc(size);
    
    if (!mem) {
        printf("Allocation failed!\n");
        return 1;
    }
    
    printf("Allocated 100MB (virtual memory increased)\n");
    printf("Check VmSize vs VmRSS now\n");
    printf("Press Enter to actually use the memory...");
    getchar();
    
    // Touch the memory (resident memory increases)
    printf("Writing to memory...\n");
    memset(mem, 0, size);
    
    printf("Memory written (resident memory increased)\n");
    printf("Check VmRSS now - should be much higher\n");
    printf("Press Enter to exit...");
    getchar();
    
    free(mem);
    return 0;
}
EOF

gcc -o mem_test mem_test.c

# Run and follow instructions
./mem_test

# In another terminal, monitor the process
```

**Key Concept**: 
- **VmSize (Virtual)**: Memory allocated (may not be in RAM)
- **VmRSS (Resident)**: Memory actually in physical RAM
- Memory is allocated lazily - only moved to RAM when accessed

---

## Part 5: Memory Address Spaces

### Step 5.1: ASLR (Address Space Layout Randomization)

```bash
# Check if ASLR is enabled
cat /proc/sys/kernel/randomize_va_space
# 0 = disabled
# 1 = randomize stack, heap, libraries
# 2 = randomize everything (including data/BSS)

# Run the same program multiple times
for i in {1..3}; do
    echo "Run $i:"
    ./memory_layout | grep "Stack (local"
done

# Notice stack addresses are different each time (security feature)
```

### Step 5.2: Shared Libraries in Memory

```bash
# View shared libraries loaded by a process
cat /proc/$$/maps | grep "\.so"

# List shared library dependencies
ldd /bin/bash

# See how libc is shared
ps aux | head -2
ps aux | awk '{print $2}' | head -10 | while read pid; do
    grep libc /proc/$pid/maps 2>/dev/null | head -1
done

# Same library, different virtual addresses, same physical pages
```

---

## Part 6: Stack vs Heap Demonstration

### Step 6.1: Stack Growth Demo

```bash
cat > stack_growth.c << 'EOF'
#include <stdio.h>

void recursive_function(int depth) {
    // Local variable on stack
    int stack_var;
    
    printf("Depth %2d: Stack address = %p\n", depth, (void*)&stack_var);
    
    if (depth < 10) {
        recursive_function(depth + 1);  // Recurse deeper
    }
}

int main() {
    printf("Demonstrating stack growth (grows downward):\n\n");
    recursive_function(0);
    return 0;
}
EOF

gcc -o stack_growth stack_growth.c
./stack_growth

# Notice addresses DECREASE as we go deeper
# Stack grows from high addresses to low addresses
```

### Step 6.2: Heap Growth Demo

```bash
cat > heap_growth.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>

int main() {
    printf("Demonstrating heap growth (grows upward):\n\n");
    
    void *allocations[10];
    
    for (int i = 0; i < 10; i++) {
        allocations[i] = malloc(1024);  // 1KB each
        printf("Allocation %d: Heap address = %p\n", i, allocations[i]);
    }
    
    printf("\nNotice addresses INCREASE\n");
    printf("Heap grows from low addresses to high addresses\n");
    
    // Free memory
    for (int i = 0; i < 10; i++) {
        free(allocations[i]);
    }
    
    return 0;
}
EOF

gcc -o heap_growth heap_growth.c
./heap_growth

# Notice addresses INCREASE with each allocation
```

---

## Challenge Exercises

### Challenge 1: Memory Usage Tracker

Create a script that tracks memory usage of a command over time and reports statistics.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# mem-tracker.sh - Track memory usage of a command

if [ $# -lt 1 ]; then
    echo "Usage: $0 <command> [args...]"
    exit 1
fi

LOGFILE="/tmp/mem-track-$$.log"

# Start command in background
"$@" &
PID=$!

echo "Tracking PID $PID"
echo "Time,VmSize,VmRSS,VmData" > "$LOGFILE"

# Track while running
while kill -0 $PID 2>/dev/null; do
    VMSIZE=$(grep VmSize /proc/$PID/status 2>/dev/null | awk '{print $2}')
    VMRSS=$(grep VmRSS /proc/$PID/status 2>/dev/null | awk '{print $2}')
    VMDATA=$(grep VmData /proc/$PID/status 2>/dev/null | awk '{print $2}')
    
    echo "$(date +%s),$VMSIZE,$VMRSS,$VMDATA" >> "$LOGFILE"
    sleep 1
done

# Calculate statistics
echo "Memory usage statistics:"
awk -F, 'NR>1 {
    size+=$2; rss+=$3; data+=$4; count++
    if($2>max_size) max_size=$2
    if($3>max_rss) max_rss=$3
} END {
    printf "Average VmSize: %.2f MB\n", (size/count)/1024
    printf "Average VmRSS:  %.2f MB\n", (rss/count)/1024
    printf "Peak VmSize:    %.2f MB\n", max_size/1024
    printf "Peak VmRSS:     %.2f MB\n", max_rss/1024
}' "$LOGFILE"

rm "$LOGFILE"
```

</details>

### Challenge 2: Memory Map Analyzer

Parse and analyze /proc/PID/maps to show memory usage by segment type.

<details>
<summary>Click to view solution</summary>

```bash
#!/bin/bash
# map-analyzer.sh - Analyze process memory map

if [ $# -lt 1 ]; then
    echo "Usage: $0 <PID>"
    exit 1
fi

PID=$1
MAPFILE="/proc/$PID/maps"

if [ ! -f "$MAPFILE" ]; then
    echo "Process $PID not found"
    exit 1
fi

echo "Memory Map Analysis for PID $PID"
echo "=================================="

# Parse memory map
awk '{
    # Calculate size
    split($1, addr, "-")
    start = strtonum("0x" addr[1])
    end = strtonum("0x" addr[2])
    size = (end - start) / 1024  # KB
    
    # Categorize
    perms = $2
    path = $6
    
    if (perms ~ /^r-xp/ && path ~ /\//) {
        code += size
    } else if (perms ~ /^rw-p/ && path == "") {
        heap += size
    } else if (perms ~ /^rw-p/ && path ~ /\[stack\]/) {
        stack += size
    } else if (path ~ /\.so/) {
        libs += size
    } else {
        other += size
    }
    
    total += size
}
END {
    printf "Code segments:    %10.2f MB\n", code/1024
    printf "Heap:             %10.2f MB\n", heap/1024
    printf "Stack:            %10.2f MB\n", stack/1024
    printf "Shared libraries: %10.2f MB\n", libs/1024
    printf "Other:            %10.2f MB\n", other/1024
    printf "────────────────────────────────\n"
    printf "Total:            %10.2f MB\n", total/1024
}' "$MAPFILE"
```

</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Explain the difference between virtual and physical memory
- [ ] Identify the five main memory segments (text, data, BSS, heap, stack)
- [ ] Use /proc/PID/maps to view process memory layout
- [ ] Interpret VmSize vs VmRSS metrics
- [ ] Understand which segments are writable/executable
- [ ] Explain why stack grows downward and heap grows upward
- [ ] Use /proc/meminfo to view system memory
- [ ] Monitor process memory usage over time
- [ ] Understand memory allocation vs actual usage (virtual vs resident)

---

## Quick Reference

### Memory Monitoring Commands

```bash
# Process memory
cat /proc/PID/status | grep Vm      # Detailed metrics
cat /proc/PID/maps                   # Memory map
ps -o pid,vsz,rss,comm -p PID       # Basic info

# System memory
free -h                              # Human-readable
cat /proc/meminfo                    # Detailed info
vmstat 1                             # Updates every second
top                                  # Interactive monitor
htop                                 # Enhanced monitor

# Memory fields
# VSZ (Virtual Size) = Total virtual memory
# RSS (Resident Set Size) = Physical RAM used
# VmSize = Virtual memory size
# VmRSS = Resident set size
# VmData = Data segment
# VmStk = Stack size
```

---

## Clean Up

```bash
# Remove test programs
cd ~/memory-labs
rm -f memory_layout memory_layout.c
rm -f mem_test mem_test.c
rm -f stack_growth stack_growth.c
rm -f heap_growth heap_growth.c

# Remove scripts
rm -f ~/memory-monitor.sh
rm -f ~/memory-layout-diagram.txt
rm -f ~/memory-concepts.txt

# Clean up directory
cd ~
rm -rf ~/memory-labs
```

---

## Additional Resources

- **proc man page**: `man 5 proc`
- **Virtual memory**: `man 7 mmap`
- **Memory management**: https://www.kernel.org/doc/html/latest/admin-guide/mm/
- **Understanding the Linux Virtual Memory Manager**: https://www.kernel.org/doc/gorman/

---

**Next Lab**: [Lab 02 - Memory Leaks and Debugging](lab02-memory-leaks.md)

**Previous Module**: [Module 05 - Process Management](../05-process-management/lab05-priorities.md)
