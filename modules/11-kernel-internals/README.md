# Module 11: Kernel Internals & System Programming

## Overview

Dive deep into the Linux kernel architecture, understanding how the operating system works at the lowest level. This module covers kernel structures, system calls, kernel modules, memory management internals, real-time processing, and kernel debugging.

**Time to Complete**: 10-12 hours  
**Difficulty**: Advanced  
**Prerequisites**: Module 05 (Process Management), Module 06 (Memory Architecture), Module 09 (System Programming)

---

## Learning Objectives

By the end of this module, you will be able to:

- Understand Linux kernel architecture and subsystems
- Trace and analyze system calls
- Write and load kernel modules
- Understand virtual file systems (procfs, sysfs)
- Analyze kernel internals through /proc and /sys
- Configure and compile custom kernels
- Debug kernel-level issues
- Understand interrupt handling and context switching
- Work with kernel parameters and tuning
- Implement basic kernel modules

---

## Table of Contents

1. [Kernel Architecture](#1-kernel-architecture)
2. [System Calls](#2-system-calls)
3. [Kernel Modules](#3-kernel-modules)
4. [Virtual Filesystems](#4-virtual-filesystems)
5. [Kernel Memory Management](#5-kernel-memory-management)
6. [Process Scheduler](#6-process-scheduler)
7. [Interrupts and Exceptions](#7-interrupts-and-exceptions)
8. [Kernel Compilation](#8-kernel-compilation)
9. [Kernel Debugging](#9-kernel-debugging)
10. [Performance Tuning](#10-performance-tuning)

---

## 1. Kernel Architecture

### Kernel Components

```
┌──────────────────────────────────────────────┐
│         User Space Applications              │
└──────────────────┬───────────────────────────┘
                   │ System Calls
┌──────────────────┴───────────────────────────┐
│            Linux Kernel                      │
│  ┌──────────────────────────────────────┐   │
│  │  Process Management                  │   │
│  │  - Scheduler                         │   │
│  │  - Context Switching                 │   │
│  └──────────────────────────────────────┘   │
│  ┌──────────────────────────────────────┐   │
│  │  Memory Management                   │   │
│  │  - Virtual Memory                    │   │
│  │  - Page Tables                       │   │
│  └──────────────────────────────────────┘   │
│  ┌──────────────────────────────────────┐   │
│  │  File Systems                        │   │
│  │  - VFS Layer                         │   │
│  │  - Cache Management                  │   │
│  └──────────────────────────────────────┘   │
│  ┌──────────────────────────────────────┐   │
│  │  Device Drivers                      │   │
│  │  - Character / Block / Network       │   │
│  └──────────────────────────────────────┘   │
│  ┌──────────────────────────────────────┐   │
│  │  Network Stack                       │   │
│  │  - TCP/IP Implementation             │   │
│  └──────────────────────────────────────┘   │
│  ┌──────────────────────────────────────┐   │
│  │  IPC (Inter-Process Communication)   │   │
│  │  - Signals, Pipes, Sockets           │   │
│  └──────────────────────────────────────┘   │
└──────────────────┬───────────────────────────┘
                   │ Hardware Interface
┌──────────────────┴───────────────────────────┐
│              Hardware                        │
│  CPU | Memory | Disk | Network | Devices    │
└──────────────────────────────────────────────┘
```

### Kernel Space vs User Space

```bash
# View kernel version
uname -r
# Example output: 5.15.0-97-generic

# Kernel information
uname -a

# Check if running in kernel space
cat /proc/1/status | grep Uid
# PID 1 (init) runs in user space despite being privileged
```

### Kernel Source Tree

```
/usr/src/linux/
├── arch/          # Architecture-specific code
│   ├── x86/
│   ├── arm64/
│   └── ...
├── kernel/        # Core kernel code
│   ├── sched.c    # Scheduler
│   ├── fork.c     # Process creation
│   └── signal.c   # Signal handling
├── mm/            # Memory management
├── fs/            # Filesystems
├── net/           # Networking
├── drivers/       # Device drivers
├── include/       # Header files
└── Documentation/ # Kernel documentation
```

---

## 2. System Calls

### System Call Overview

System calls are the interface between user space and kernel space.

```c
// User space: write() function
write(fd, buffer, size);

// Triggers system call
// ↓
// Kernel space: sys_write()
```

### Tracing System Calls with strace

```bash
# Trace a command
strace ls

# Trace specific system calls
strace -e open,read,write cat /etc/hosts

# Count system calls
strace -c ls

# Trace a running process
strace -p <PID>

# Trace with timestamps
strace -t ls

# Save output
strace -o trace.log ls

# Example: trace file operations
strace -e trace=file ls /home
```

### Common System Calls

**File Operations:**
```bash
open()      # Open file
read()      # Read from file
write()     # Write to file
close()     # Close file
lseek()     # Move file pointer
stat()      # Get file status
chmod()     # Change file permissions
chown()     # Change file owner
```

**Process Management:**
```bash
fork()      # Create child process
execve()    # Execute program
exit()      # Terminate process
wait()      # Wait for child process
kill()      # Send signal to process
getpid()    # Get process ID
getppid()   # Get parent process ID
```

**Memory:**
```bash
brk()       # Change data segment size
mmap()      # Map files/devices into memory
munmap()    # Unmap memory
mprotect()  # Set memory protection
```

### System Call Example in C

```c
#include <unistd.h>
#include <fcntl.h>
#include <stdio.h>

int main() {
    int fd;
    char buffer[100];
    ssize_t bytes_read;
    
    // open() system call
    fd = open("/etc/hostname", O_RDONLY);
    if (fd < 0) {
        perror("open");
        return 1;
    }
    
    // read() system call
    bytes_read = read(fd, buffer, sizeof(buffer) - 1);
    if (bytes_read < 0) {
        perror("read");
        close(fd);
        return 1;
    }
    
    buffer[bytes_read] = '\0';
    
    // write() system call
    write(STDOUT_FILENO, buffer, bytes_read);
    
    // close() system call
    close(fd);
    
    return 0;
}
```

Compile and trace:
```bash
gcc -o syscall_demo syscall_demo.c
strace ./syscall_demo
```

---

## 3. Kernel Modules

### Introduction to Kernel Modules

Kernel modules are pieces of code that can be loaded/unloaded into the kernel at runtime.

```bash
# List loaded modules
lsmod

# Show module information
modinfo <module_name>

# Load module
sudo modprobe <module_name>
# or
sudo insmod <module.ko>

# Unload module
sudo modprobe -r <module_name>
# or
sudo rmmod <module_name>

# Show module dependencies
modprobe --show-depends <module_name>
```

### Simple Kernel Module (Hello World)

```c
// hello.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("A simple Hello World module");
MODULE_VERSION("1.0");

static int __init hello_init(void) {
    printk(KERN_INFO "Hello, Kernel!\n");
    return 0;    // 0 = success
}

static void __exit hello_exit(void) {
    printk(KERN_INFO "Goodbye, Kernel!\n");
}

module_init(hello_init);
module_exit(hello_exit);
```

### Makefile for Kernel Module

```makefile
obj-m += hello.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

### Building and Loading

```bash
# Install kernel headers
sudo apt install linux-headers-$(uname -r)

# Build module
make

# Load module
sudo insmod hello.ko

# Check kernel log
dmesg | tail

# List loaded modules
lsmod | grep hello

# Get module info
modinfo hello.ko

# Unload module
sudo rmmod hello

# Check kernel log again
dmesg | tail
```

### Character Device Driver

```c
// chardev.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/fs.h>
#include <linux/uaccess.h>

#define DEVICE_NAME "mychardev"
#define BUFFER_SIZE 1024

MODULE_LICENSE("GPL");

static int major;
static char device_buffer[BUFFER_SIZE];
static int buffer_size = 0;

// Device open
static int device_open(struct inode *inode, struct file *file) {
    printk(KERN_INFO "Device opened\n");
    return 0;
}

// Device read
static ssize_t device_read(struct file *file, char __user *user_buffer,
                          size_t size, loff_t *offset) {
    size_t bytes_to_read = min(size, (size_t)(buffer_size - *offset));
    
    if (bytes_to_read == 0)
        return 0;
    
    if (copy_to_user(user_buffer, device_buffer + *offset, bytes_to_read))
        return -EFAULT;
    
    *offset += bytes_to_read;
    return bytes_to_read;
}

// Device write
static ssize_t device_write(struct file *file, const char __user *user_buffer,
                           size_t size, loff_t *offset) {
    size_t bytes_to_write = min(size, (size_t)(BUFFER_SIZE - 1));
    
    if (copy_from_user(device_buffer, user_buffer, bytes_to_write))
        return -EFAULT;
    
    buffer_size = bytes_to_write;
    device_buffer[buffer_size] = '\0';
    
    return bytes_to_write;
}

// Device release
static int device_release(struct inode *inode, struct file *file) {
    printk(KERN_INFO "Device closed\n");
    return 0;
}

static struct file_operations fops = {
    .open = device_open,
    .read = device_read,
    .write = device_write,
    .release = device_release,
};

static int __init chardev_init(void) {
    major = register_chrdev(0, DEVICE_NAME, &fops);
    
    if (major < 0) {
        printk(KERN_ALERT "Failed to register device\n");
        return major;
    }
    
    printk(KERN_INFO "Device registered with major number %d\n", major);
    printk(KERN_INFO "Create device: mknod /dev/%s c %d 0\n", DEVICE_NAME, major);
    
    return 0;
}

static void __exit chardev_exit(void) {
    unregister_chrdev(major, DEVICE_NAME);
    printk(KERN_INFO "Device unregistered\n");
}

module_init(chardev_init);
module_exit(chardev_exit);
```

Test the driver:
```bash
# Build and load
make
sudo insmod chardev.ko

# Get major number
dmesg | tail

# Create device file (use major number from dmesg)
sudo mknod /dev/mychardev c <MAJOR> 0
sudo chmod 666 /dev/mychardev

# Test
echo "Hello from userspace" > /dev/mychardev
cat /dev/mychardev

# Cleanup
sudo rmmod chardev
sudo rm /dev/mychardev
```

---

## 4. Virtual Filesystems

### /proc Filesystem

The proc filesystem provides interface to kernel data structures.

```bash
# Process information
ls /proc/            # Each number is a PID
ls /proc/self/      # Current process
ls /proc/$$/        # Current shell

# CPU information
cat /proc/cpuinfo

# Memory information
cat /proc/meminfo

# System uptime
cat /proc/uptime

# Load average
cat /proc/loadavg

# Filesystems
cat /proc/filesystems

# Mounted filesystems
cat /proc/mounts

# Kernel command line
cat /proc/cmdline

# Interrupts
cat /proc/interrupts

# I/O statistics
cat /proc/diskstats

# Network statistics
cat /proc/net/dev
```

### Process-Specific /proc Entries

```bash
PID=$$  # Current shell PID

# Command line
cat /proc/$PID/cmdline | tr '\0' ' '

# Environment
cat /proc/$PID/environ | tr '\0' '\n'

# File descriptors
ls -l /proc/$PID/fd

# Memory maps
cat /proc/$PID/maps

# Status
cat /proc/$PID/status

# Limits
cat /proc/$PID/limits

# Current working directory
ls -l /proc/$PID/cwd

# Executable
ls -l /proc/$PID/exe
```

### /sys Filesystem

```bash
# System devices
ls /sys/devices/

# Block devices
ls /sys/block/

# CPU information
ls /sys/devices/system/cpu/

# CPU frequency
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq

# Network devices
ls /sys/class/net/

# MAC address
cat /sys/class/net/eth0/address

# Power management
ls /sys/power/

# Kernel modules
ls /sys/module/
```

### /sys Example: LED Control

```bash
# List LED devices
ls /sys/class/leds/

# Control LED (if available, e.g., on embedded systems)
# echo 1 > /sys/class/leds/led0/brightness
# echo 0 > /sys/class/leds/led0/brightness
```

---

## 5. Kernel Memory Management

### Memory Zones

```bash
# View memory zones
cat /proc/zoneinfo

# View buddy allocator info
cat /proc/buddyinfo

# View page info
cat /proc/pagetypeinfo

# Slab allocator (kernel caches)
cat /proc/slabinfo
```

### Virtual Memory

```bash
# VM statistics
cat /proc/vmstat

# View all memory
cat /proc/meminfo

# Key values
grep -E 'MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree' /proc/meminfo
```

### Page Fault Statistics

```bash
# System-wide page faults
vmstat 1

# Per-process page faults
ps -o min_flt,maj_flt,cmd

# Minor faults: pages found in memory
# Major faults: pages loaded from disk
```

### Kernel Memory Allocation

```c
// Example kernel module memory allocation
#include <linux/slab.h>

// kmalloc (physical contiguous)
ptr = kmalloc(size, GFP_KERNEL);
kfree(ptr);

// vmalloc (virtual contiguous)
ptr = vmalloc(size);
vfree(ptr);

// Page allocation
page = alloc_page(GFP_KERNEL);
__free_page(page);
```

---

## 6. Process Scheduler

### Scheduler Classes

```bash
# View scheduling policies
chrt -m

# Policies:
# SCHED_NORMAL (CFS - Completely Fair Scheduler)
# SCHED_FIFO (Real-time FIFO)
# SCHED_RR (Real-time Round Robin)
# SCHED_BATCH (Batch processing)
# SCHED_IDLE (Very low priority)
```

### CFS (Completely Fair Scheduler)

```bash
# View CFS statistics per CPU
cat /proc/sched_debug

# Per-process scheduling info
cat /proc/$PID/sched

# Scheduler statistics
cat /proc/schedstat
```

### Real-Time Scheduling

```bash
# Set real-time priority
sudo chrt -f 50 command    # FIFO, priority 50
sudo chrt -r 50 command    # Round Robin, priority 50

# View current policy
chrt -p $$

# Change existing process
sudo chrt -f -p 50 <PID>
```

### CPU Affinity

```bash
# View CPU affinity
taskset -p <PID>

# Set CPU affinity (run on CPU 0 and 1)
taskset -c 0,1 command

# Set affinity for existing process
taskset -pc 0,1 <PID>
```

### Context Switches

```bash
# View context switches
vmstat 1

# Per-process context switches
grep -E 'voluntary_ctxt_switches|nonvoluntary_ctxt_switches' /proc/$$/status
```

---

## 7. Interrupts and Exceptions

### Interrupt Handling

```bash
# View interrupts
cat /proc/interrupts

# Real-time interrupt monitoring
watch -n 1 'cat /proc/interrupts'

# Softirqs
cat /proc/softirqs
```

### IRQ Affinity

```bash
# View IRQ affinity (which CPUs handle which IRQs)
cat /proc/irq/*/smp_affinity_list

# Set IRQ affinity
echo "0-1" | sudo tee /proc/irq/<IRQ_NUM>/smp_affinity_list
```

### Kernel Messages

```bash
# View kernel ring buffer
dmesg

# Follow kernel messages
dmesg -w

# Clear ring buffer
sudo dmesg -C

# Filter by priority
dmesg -l err     # Errors only
dmesg -l warn    # Warnings and above
```

---

## 8. Kernel Compilation

### Getting Kernel Source

```bash
# Method 1: Distribution kernel source
apt-cache search linux-source
sudo apt install linux-source-$(uname -r | cut -d- -f1)
cd /usr/src
sudo tar xjf linux-source-*.tar.bz2

# Method 2: Download from kernel.org
wget https://cdn.kernel.org/pub/linux/kernel/v5.x/linux-5.15.100.tar.xz
tar xf linux-5.15.100.tar.xz
cd linux-5.15.100
```

### Kernel Configuration

```bash
# Start with current config
cp /boot/config-$(uname -r) .config

# Menu configuration
make menuconfig

# Graphical configuration
make xconfig       # Requires Qt
make gconfig       # Requires GTK

# Use defaults for new options
make olddefconfig

# Show all options
make allnoconfig  # All NO
make allyesconfig # All YES (don't use this!)
```

### Building the Kernel

```bash
# Install build dependencies
sudo apt install build-essential libncurses-dev bison flex libssl-dev libelf-dev

# Configure
make menuconfig

# Build (use all CPU cores)
make -j$(nproc)

# Build modules
make modules

# Install modules
sudo make modules_install

# Install kernel
sudo make install

# Update bootloader
sudo update-grub   # Debian/Ubuntu
sudo grub2-mkconfig -o /boot/grub2/grub.cfg  # RHEL/CentOS

# Reboot
sudo reboot
```

### Custom Kernel Features

**Example: Enable feature:**
```
General setup
  → Kernel compression mode (XZ) --->

Processor type and features
  → Timer frequency (1000 HZ) --->

File systems
  → <M> Btrfs filesystem support
```

---

## 9. Kernel Debugging

### printk - Kernel Logging

```c
// In kernel code
printk(KERN_INFO "Information message\n");
printk(KERN_DEBUG "Debug message\n");
printk(KERN_WARNING "Warning message\n");
printk(KERN_ERR "Error message\n");
printk(KERN_CRIT "Critical error\n");

// Log levels
KERN_EMERG   (0)  // System unusable
KERN_ALERT   (1)  // Action must be taken
KERN_CRIT    (2)  // Critical conditions
KERN_ERR     (3)  // Error conditions
KERN_WARNING (4)  // Warning conditions
KERN_NOTICE  (5)  // Normal but significant
KERN_INFO    (6)  // Informational
KERN_DEBUG   (7)  // Debug messages
```

View messages:
```bash
dmesg
dmesg -l err
journalctl -k    # Kernel messages via systemd
```

### kdb/kgdb - Kernel Debugger

```bash
# Enable in kernel config:
# CONFIG_KGDB=y
# CONFIG_KGDB_SERIAL_CONSOLE=y

# Boot with kgdb
# Add to kernel command line:
# kgdboc=ttyS0,115200 kgdbwait
```

### ftrace - Function Tracer

```bash
# Mount debugfs (usually auto-mounted)
sudo mount -t debugfs none /sys/kernel/debug

cd /sys/kernel/debug/tracing

# Available tracers
cat available_tracers

# Enable function tracer
echo function > current_tracer

# Start tracing
echo 1 > tracing_on

# Run your workload
sleep 1

# Stop tracing
echo 0 > tracing_on

# View trace
cat trace | less

# Trace specific function
echo function_name > set_ftrace_filter
```

### perf - Performance Analysis

```bash
# List events
perf list

# CPU profiling
perf record -a -g sleep 10
perf report

# Monitor specific event
perf stat -e cache-misses,cache-references ./program

# Record syscalls
perf trace ./program

# Top-like view
perf top
```

---

## 10. Performance Tuning

### Kernel Parameters (sysctl)

```bash
# View all parameters
sysctl -a

# View specific parameter
sysctl vm.swappiness

# Set temporarily
sudo sysctl vm.swappiness=10

# Set permanently (/etc/sysctl.conf)
echo "vm.swappiness = 10" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

### Important Kernel Parameters

```bash
# Network tuning
net.core.rmem_max = 134217728
net.core.wmem_max = 134217728
net.ipv4.tcp_rmem = 4096 87380 134217728
net.ipv4.tcp_wmem = 4096 65536 134217728

# File system
fs.file-max = 2097152
fs.inotify.max_user_watches = 524288

# Memory
vm.swappiness = 10
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5

# Process limits
kernel.pid_max = 4194304
kernel.threads-max = 4194304
```

### Boot Parameters

```bash
# Edit GRUB config
sudo nano /etc/default/grub

# Example parameters
GRUB_CMDLINE_LINUX="quiet splash intel_pstate=disable"

# Update GRUB
sudo update-grub
sudo reboot
```

### Performance Monitoring

```bash
# System performance
perf stat -a sleep 5

# CPU performance counters
perf stat -e cycles,instructions,cache-references,cache-misses ./program

# Kernel profiling
perf record -e cycles -a -g -- sleep 10
perf report

# Lock contention
perf lock record ./program
perf lock report
```

---

## Hands-On Labs

### Lab 1: System Call Tracing

Trace and analyze system calls for common commands:

```bash
# Create trace directory
mkdir -p ~/kernel-labs/syscalls && cd ~/kernel-labs/syscalls

# Trace ls command
strace -c ls /etc > /dev/null

# Trace with detail
strace -e trace=open,openat,close ls /home 2>&1 | head -20

# Trace file operations
strace -e trace=file cp /etc/hosts /tmp/hosts.bak 2>&1 | grep -E 'open|stat'

# Count syscalls
strace -c find /usr -name "*.conf" 2>/dev/null

# Compare different tools
strace -c ls
strace -c find .
strace -c grep -r "test" .

# Advanced: trace a running process
# Terminal 1:
sleep 1000

# Terminal 2 (get PID from ps aux | grep sleep):
sudo strace -p <PID>
```

---

### Lab 2: Hello World Kernel Module

Create, build, and load a basic kernel module:

```bash
# Setup
mkdir -p ~/kernel-labs/hello-module && cd ~/kernel-labs/hello-module

# Create module
cat > hello.c << 'EOF'
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Workshop Student");
MODULE_DESCRIPTION("Hello World Module");
MODULE_VERSION("1.0");

static int __init hello_init(void) {
    printk(KERN_INFO "Hello Module: Loaded successfully\n");
    printk(KERN_INFO "Hello Module: Current process is '%s' (pid %i)\n",
           current->comm, current->pid);
    return 0;
}

static void __exit hello_exit(void) {
    printk(KERN_INFO "Hello Module: Goodbye!\n");
}

module_init(hello_init);
module_exit(hello_exit);
EOF

# Create Makefile
cat > Makefile << 'EOF'
obj-m += hello.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
EOF

# Install kernel headers
sudo apt install linux-headers-$(uname -r) -y

# Build
make

# Load module
sudo insmod hello.ko

# Verify loaded
lsmod | grep hello

# View kernel log
dmesg | tail -5

# Module info
modinfo hello.ko

# Unload
sudo rmmod hello

# View unload message
dmesg | tail -5

# Cleanup
make clean
```

---

### Lab 3: Exploring /proc and /sys

```bash
mkdir -p ~/kernel-labs/proc-sys && cd ~/kernel-labs/proc-sys

# Create exploration script
cat > explore_kernel.sh << 'EOF'
#!/bin/bash

echo "=== System Information from /proc ==="
echo

echo "CPU Information:"
grep "model name" /proc/cpuinfo | head -1
echo "CPU Cores: $(nproc)"
echo

echo "Memory:"
grep -E 'MemTotal|MemAvailable|SwapTotal' /proc/meminfo
echo

echo "Uptime:"
uptime -p
echo

echo "Load Average:"
cat /proc/loadavg
echo

echo "=== Current Process Info ==="
PID=$$
echo "PID: $PID"
echo "Command: $(cat /proc/$PID/cmdline | tr '\0' ' ')"
echo "Status: $(grep State /proc/$PID/status)"
echo "FDs: $(ls /proc/$PID/fd | wc -l) open file descriptors"
echo

echo "=== /sys exploration ==="
echo "Block Devices:"
ls /sys/block/
echo

if [ -d /sys/class/net/eth0 ]; then
    echo "eth0 MAC address:"
    cat /sys/class/net/eth0/address
fi
echo

echo "CPU Governors:"
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_governors 2>/dev/null || echo "N/A"

echo "Current CPU Frequency policy:"
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo "N/A"
EOF

chmod +x explore_kernel.sh
./explore_kernel.sh
```

---

### Lab 4: Kernel Parameter Tuning

```bash
# View current settings
mkdir -p ~/kernel-labs/tuning && cd ~/kernel-labs/tuning

# Create tuning script
cat > view_params.sh << 'EOF'
#!/bin/bash

echo "=== Important Kernel Parameters ==="
echo

echo "Memory Management:"
sysctl vm.swappiness
sysctl vm.dirty_ratio
sysctl vm.dirty_background_ratio
echo

echo "Network:"
sysctl net.ipv4.tcp_fin_timeout
sysctl net.core.somaxconn
echo

echo "File System:"
sysctl fs.file-max
sysctl fs.inotify.max_user_watches
echo

echo "Process:"
sysctl kernel.pid_max
sysctl kernel.threads-max
echo

echo "=== Testing Parameter Change ==="
echo "Current swappiness: $(sysctl -n vm.swappiness)"
sudo sysctl vm.swappiness=10
echo "New swappiness: $(sysctl -n vm.swappiness)"

# Restore default
sudo sysctl vm.swappiness=60
echo "Restored to: $(sysctl -n vm.swappiness)"
EOF

chmod +x view_params.sh
./view_params.sh
```

---

### Lab 5: Performance Monitoring

```bash
mkdir -p ~/kernel-labs/perf && cd ~/kernel-labs/perf

# Create test program
cat > cpu_bound.c << 'EOF'
#include <stdio.h>

int main() {
    long long sum = 0;
    for (long long i = 0; i < 1000000000LL; i++) {
        sum += i;
    }
    printf("Sum: %lld\n", sum);
    return 0;
}
EOF

gcc -O2 -o cpu_bound cpu_bound.c

# Profile with perf
sudo perf stat ./cpu_bound

# Detailed profiling
sudo perf record -g ./cpu_bound
sudo perf report

# System-wide monitoring (5 seconds)
sudo perf stat -a sleep 5

# Monitor cache misses
sudo perf stat -e cache-misses,cache-references ./cpu_bound
```

---

## Knowledge Check

1. What is the difference between kernel space and user space?
2. Name five common system calls and their purposes.
3. How do you list loaded kernel modules?
4. What is the purpose of /proc filesystem?
5. What does printk() do in kernel code?
6. How do you temporarily change a kernel parameter?
7. What is the difference between kmalloc() and vmalloc()?
8. What are the main scheduler classes in Linux?
9. How do you trace system calls of a running process?
10. What is ftrace used for?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. Kernel space: privileged mode with hardware access. User space: unprivileged mode for applications with limited access.

2. open() - open files, read() - read data, write() - write data, fork() - create process, execve() - execute program

3. `lsmod` or `cat /proc/modules`

4. Provides interface to kernel data structures and process information

5. Kernel-level logging function similar to printf() in user space

6. `sudo sysctl parameter=value` (example: `sudo sysctl vm.swappiness=10`)

7. kmalloc() allocates physically contiguous memory, vmalloc() allocates virtually contiguous memory (may be physically fragmented)

8. SCHED_NORMAL (CFS), SCHED_FIFO, SCHED_RR, SCHED_BATCH, SCHED_IDLE

9. `sudo strace -p <PID>`

10. Function tracer for debugging and analyzing kernel function calls

</details>

---

## Advanced Challenges

1. **Custom Kernel Module**: Write a kernel module that creates a procfs entry displaying custom information.

2. **System Call Analysis**: Use strace to analyze the complete startup sequence of a complex application.

3. **Kernel Compilation**: Download, configure, and compile a vanilla kernel with custom options.

4. **Performance Tuning**: Benchmark system performance before and after kernel parameter tuning for a specific workload.

5. **Real-Time System**: Configure a real-time kernel and test latency characteristics.

---

## Additional Resources

- [Linux Kernel Documentation](https://www.kernel.org/doc/html/latest/)
- [Linux Device Drivers Book](https://lwn.net/Kernel/LDD3/)
- [Kernel Newbies](https://kernelnewbies.org/)
- The Linux Programming Interface (Michael Kerrisk)
- Understanding the Linux Kernel (Daniel P. Bovet)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Understand kernel architecture and components
- [ ] Trace and analyze system calls using strace
- [ ] Write, compile, and load basic kernel modules
- [ ] Navigate and use /proc and /sys filesystems
- [ ] Understand kernel memory management
- [ ] Work with process scheduling and priorities
- [ ] Monitor interrupts and system performance
- [ ] Configure and tune kernel parameters
- [ ] Debug kernel-level issues
- [ ] Use performance analysis tools (perf, ftrace)

---

**Next Module**: [Module 12 - Advanced Networking & Performance](../12-advanced-networking/README.md)

---

*Last Updated: March 11, 2026*
