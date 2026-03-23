# Lab 05: Kernel Debugging and Analysis

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn kernel debugging techniques, analyze kernel crashes and panics, use debugging tools like kdump and crash, trace kernel execution, and understand kernel logging mechanisms.

## Prerequisites
- Completion of Labs 01-04
- Understanding of kernel modules
- Root/sudo access
- Debugging tools installed

## Part 1: Kernel Logging and Messages

### 1.1 Understanding dmesg

```bash
# View kernel ring buffer
dmesg | head -50

# View with timestamps
dmesg -T | tail -20

# Watch in real-time
dmesg -w &
DMESG_PID=$!

# Generate a kernel message
sudo modprobe dummy
sleep 1
sudo modprobe -r dummy

# Stop watching
kill $DMESG_PID

# Filter by facility
dmesg --facility=kern | tail -20
dmesg --facility=user | tail -20

# Filter by level
dmesg --level=err | tail -10
dmesg --level=warn | tail -10
dmesg --level=info | tail -10

# Clear ring buffer (requires root)
sudo dmesg -C

# Check buffer size
cat /proc/sys/kernel/printk
# Format: console_loglevel default_message_loglevel minimum_console_loglevel default_console_loglevel
```

**Question:** What do the four numbers in /proc/sys/kernel/printk represent?

### 1.2 Kernel Log Levels

```c
// log-levels.c - Demonstrate kernel log levels
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("Kernel log level demonstration");

static int __init loglevel_init(void) {
    printk(KERN_EMERG   "LogLevel: EMERG   - System is unusable\n");
    printk(KERN_ALERT   "LogLevel: ALERT   - Action must be taken immediately\n");
    printk(KERN_CRIT    "LogLevel: CRIT    - Critical conditions\n");
    printk(KERN_ERR     "LogLevel: ERR     - Error conditions\n");
    printk(KERN_WARNING "LogLevel: WARNING - Warning conditions\n");
    printk(KERN_NOTICE  "LogLevel: NOTICE  - Normal but significant\n");
    printk(KERN_INFO    "LogLevel: INFO    - Informational\n");
    printk(KERN_DEBUG   "LogLevel: DEBUG   - Debug-level messages\n");
    
    return 0;
}

static void __exit loglevel_exit(void) {
    printk(KERN_INFO "LogLevel: Module unloaded\n");
}

module_init(loglevel_init);
module_exit(loglevel_exit);
```

```makefile
# Makefile
obj-m += log-levels.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

Build and test:
```bash
mkdir -p ~/kernel-debug/loglevel
cd ~/kernel-debug/loglevel

# Create files and build
make

# Load module
sudo insmod log-levels.ko

# View messages
dmesg | tail -10

# Different log level views
dmesg --level=emerg
dmesg --level=alert
dmesg --level=err
dmesg --level=info

# Unload
sudo rmmod log-levels
make clean
```

### 1.3 Persistent Kernel Logs

```bash
# Check systemd journal for kernel messages
journalctl -k | tail -50

# Follow kernel messages
journalctl -k -f &
JOURNAL_PID=$!

# Generate activity
sudo modprobe dummy
sleep 1
sudo modprobe -r dummy

kill $JOURNAL_PID

# Kernel messages from specific boot
journalctl -k -b 0    # Current boot
journalctl -k -b -1   # Previous boot

# Save kernel log
journalctl -k > kernel-log-$(date +%Y%m%d).txt

# Traditional syslog (if available)
sudo tail /var/log/kern.log || echo "Not using syslog"
sudo tail /var/log/messages || echo "Not using syslog"
```

## Part 2: Dynamic Debugging

### 2.1 Using Dynamic Debug

```bash
# Check if dynamic debug is enabled
ls /sys/kernel/debug/dynamic_debug/control 2>/dev/null || \
    echo "Dynamic debug not available (requires CONFIG_DYNAMIC_DEBUG)"

# Mount debugfs if needed
sudo mount -t debugfs none /sys/kernel/debug 2>/dev/null

# View current dynamic debug settings
sudo cat /sys/kernel/debug/dynamic_debug/control | head -20

# Enable debug for specific module
echo 'module dummy +p' | sudo tee /sys/kernel/debug/dynamic_debug/control

# Enable debug for specific file
echo 'file dummy.c +p' | sudo tee /sys/kernel/debug/dynamic_debug/control

# Enable debug for specific function
echo 'func dummy_setup +p' | sudo tee /sys/kernel/debug/dynamic_debug/control

# Disable debug
echo 'module dummy -p' | sudo tee /sys/kernel/debug/dynamic_debug/control

# Show messages with function names
echo 'module dummy +pf' | sudo tee /sys/kernel/debug/dynamic_debug/control

# Show messages with line numbers
echo 'module dummy +pl' | sudo tee /sys/kernel/debug/dynamic_debug/control
```

### 2.2 Kernel Tracing with ftrace

```bash
# Check available tracers
cat /sys/kernel/debug/tracing/available_tracers

# Current tracer
cat /sys/kernel/debug/tracing/current_tracer

# Enable function tracer
echo function | sudo tee /sys/kernel/debug/tracing/current_tracer

# Set filter to specific function
echo 'schedule' | sudo tee /sys/kernel/debug/tracing/set_ftrace_filter

# Enable tracing
echo 1 | sudo tee /sys/kernel/debug/tracing/tracing_on

# Generate activity
sleep 1

# Disable tracing
echo 0 | sudo tee /sys/kernel/debug/tracing/tracing_on

# View trace
sudo head -50 /sys/kernel/debug/tracing/trace

# Clear trace
echo > /sys/kernel/debug/tracing/trace

# Reset tracer
echo nop | sudo tee /sys/kernel/debug/tracing/current_tracer
```

### 2.3 Function Graph Tracer

```bash
# Enable function graph tracer
echo function_graph | sudo tee /sys/kernel/debug/tracing/current_tracer

# Filter specific function
echo 'do_sys_open' | sudo tee /sys/kernel/debug/tracing/set_graph_function 2>/dev/null || \
echo 'sys_open' | sudo tee /sys/kernel/debug/tracing/set_graph_function

# Enable and generate activity
echo 1 | sudo tee /sys/kernel/debug/tracing/tracing_on
ls /tmp > /dev/null
echo 0 | sudo tee /sys/kernel/debug/tracing/tracing_on

# View graph trace
sudo head -100 /sys/kernel/debug/tracing/trace

# Cleanup
echo > /sys/kernel/debug/tracing/set_graph_function
echo nop | sudo tee /sys/kernel/debug/tracing/current_tracer
```

## Part 3: Debugging Kernel Modules

### 3.1 Module with Debugging

```c
// debug-module.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/debugfs.h>
#include <linux/slab.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("Module with debugging support");

static struct dentry *debug_dir;
static struct dentry *debug_file;
static int debug_value = 42;

static ssize_t debug_read(struct file *file, char __user *buf,
                          size_t count, loff_t *ppos) {
    char kbuf[64];
    int len;
    
    len = snprintf(kbuf, sizeof(kbuf), "debug_value = %d\n", debug_value);
    
    return simple_read_from_buffer(buf, count, ppos, kbuf, len);
}

static ssize_t debug_write(struct file *file, const char __user *buf,
                           size_t count, loff_t *ppos) {
    char kbuf[64];
    int ret;
    
    if (count >= sizeof(kbuf))
        return -EINVAL;
    
    if (copy_from_user(kbuf, buf, count))
        return -EFAULT;
    
    kbuf[count] = '\0';
    
    ret = kstrtoint(kbuf, 10, &debug_value);
    if (ret)
        return ret;
    
    pr_info("DebugModule: debug_value set to %d\n", debug_value);
    
    return count;
}

static const struct file_operations debug_fops = {
    .owner = THIS_MODULE,
    .read = debug_read,
    .write = debug_write,
};

static int __init debug_init(void) {
    pr_info("DebugModule: Initializing\n");
    
    // Create debugfs directory
    debug_dir = debugfs_create_dir("debug_module", NULL);
    if (!debug_dir) {
        pr_err("DebugModule: Failed to create debug directory\n");
        return -ENOMEM;
    }
    
    // Create debugfs file
    debug_file = debugfs_create_file("value", 0644, debug_dir,
                                     NULL, &debug_fops);
    if (!debug_file) {
        pr_err("DebugModule: Failed to create debug file\n");
        debugfs_remove(debug_dir);
        return -ENOMEM;
    }
    
    pr_info("DebugModule: Created /sys/kernel/debug/debug_module/value\n");
    
    return 0;
}

static void __exit debug_exit(void) {
    pr_info("DebugModule: Cleaning up\n");
    
    debugfs_remove(debug_file);
    debugfs_remove(debug_dir);
    
    pr_info("DebugModule: Unloaded\n");
}

module_init(debug_init);
module_exit(debug_exit);
```

```makefile
# Makefile
obj-m += debug-module.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

Build and test:
```bash
mkdir -p ~/kernel-debug/debugfs
cd ~/kernel-debug/debugfs

make

# Load module
sudo insmod debug-module.ko
dmesg | tail -5

# Access debug interface
sudo cat /sys/kernel/debug/debug_module/value

# Write new value
echo 100 | sudo tee /sys/kernel/debug/debug_module/value
sudo cat /sys/kernel/debug/debug_module/value
dmesg | tail -3

# Unload
sudo rmmod debug-module
make clean
```

### 3.2 Module with Bug (for debugging practice)

```c
// buggy-module.c - Intentional bugs for debugging practice
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/slab.h>

MODULE_LICENSE("GPL");

static int bug_type = 0;
module_param(bug_type, int, 0644);
MODULE_PARM_DESC(bug_type, "Type of bug to trigger (0=none, 1=null deref, 2=memory leak)");

static char *leaked_memory = NULL;

static int __init buggy_init(void) {
    pr_info("BuggyModule: Loaded with bug_type=%d\n", bug_type);
    
    switch (bug_type) {
        case 1:
            // Null pointer dereference
            pr_info("BuggyModule: Triggering null pointer dereference...\n");
            // WARNING: This will crash the kernel!
            // *(int *)0 = 42;
            pr_info("BuggyModule: (Bug disabled for safety)\n");
            break;
            
        case 2:
            // Memory leak
            pr_info("BuggyModule: Allocating memory (will leak)...\n");
            leaked_memory = kmalloc(1024, GFP_KERNEL);
            if (leaked_memory) {
                pr_info("BuggyModule: Allocated 1024 bytes at %p\n", leaked_memory);
                // Intentionally not freeing on exit
            }
            break;
            
        default:
            pr_info("BuggyModule: No bug triggered\n");
            break;
    }
    
    return 0;
}

static void __exit buggy_exit(void) {
    pr_info("BuggyModule: Unloading\n");
    
    if (bug_type == 2 && leaked_memory) {
        pr_info("BuggyModule: Memory leak! Allocated memory not freed\n");
        // Should call kfree(leaked_memory), but simulating a leak
        // kfree(leaked_memory);
    }
}

module_init(buggy_init);
module_exit(buggy_exit);
```

```makefile
# Makefile
obj-m += buggy-module.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

Test (carefully):
```bash
mkdir -p ~/kernel-debug/buggy
cd ~/kernel-debug/buggy

make

# Test without bugs
sudo insmod buggy-module.ko bug_type=0
dmesg | tail -3
sudo rmmod buggy-module

# Test memory leak (safe)
sudo insmod buggy-module.ko bug_type=2
dmesg | tail -5
sudo rmmod buggy-module
dmesg | tail -3

make clean
```

## Part 4: Kernel Panic and Crash Dump Analysis

### 4.1 Configuring kdump

```bash
# Install kdump tools
sudo apt install -y kdump-tools crash kexec-tools

# Check kdump status
sudo kdump-config show

# Configure kdump
sudo nano /etc/default/kdump-tools

# Key settings:
# USE_KDUMP=1
# KDUMP_COREDIR="/var/crash"

# Set crashkernel parameter (requires reboot)
sudo nano /etc/default/grub
# Add to GRUB_CMDLINE_LINUX: crashkernel=384M-:128M

# Update GRUB
sudo update-grub

# Reboot (if changing crashkernel)
# sudo reboot

# After reboot, verify
cat /proc/cmdline | grep crashkernel
cat /sys/kernel/kexec_crash_loaded
```

### 4.2 Analyzing Kernel Messages

```bash
# Create kernel message analyzer script
cat > analyze-dmesg.sh << 'EOF'
#!/bin/bash

echo "=== Kernel Message Analysis ==="

# Errors
ERRORS=$(dmesg --level=err | wc -l)
echo "Errors: $ERRORS"
if [ $ERRORS -gt 0 ]; then
    echo "Recent errors:"
    dmesg --level=err | tail -5
    echo
fi

# Warnings
WARNINGS=$(dmesg --level=warn | wc -l)
echo "Warnings: $WARNINGS"
if [ $WARNINGS -gt 0 ]; then
    echo "Recent warnings:"
    dmesg --level=warn | tail -5
    echo
fi

# Hardware errors
echo "Hardware issues:"
dmesg | grep -i "error\|fail" | grep -v "failed to" | tail -10

# OOM (Out of Memory)
echo -e "\nOOM events:"
dmesg | grep -i "out of memory" | wc -l

# Segmentation faults
echo -e "\nSegmentation faults:"
dmesg | grep -i "segfault" | tail -5

# Module issues
echo -e "\nModule loading issues:"
dmesg | grep -i "module.*fail" | tail -5

EOF

chmod +x analyze-dmesg.sh
./analyze-dmesg.sh
```

### 4.3 Kernel Oops Analysis

```bash
# Create oops decoder script
cat > decode-oops.sh << 'EOF'
#!/bin/bash

# This script helps decode kernel oops messages

if [ -z "$1" ]; then
    echo "Usage: $0 <oops-file>"
    echo "Looks for kernel oops/panic in dmesg or file"
    exit 1
fi

OOPS_FILE="$1"

echo "=== Kernel Oops Analysis ==="

# Extract key information
echo "Call Trace:"
grep -A 20 "Call Trace:" "$OOPS new" 2>/dev/null

echo -e "\nRegisters:"
grep -E "RIP:|RSP:|CS:|EFLAGS:" "$OOPS_FILE" 2>/dev/null

echo -e "\nCode:"
grep "Code:" "$OOPS_FILE" 2>/dev/null

# If using addr2line (need kernel debug symbols)
echo -e "\n=== Decode Instructions ==="
echo "To decode addresses, use:"
echo "addr2line -e /path/to/vmlinux <address>"
echo "or use scripts/decode_stacktrace.sh from kernel source"

EOF

chmod +x decode-oops.sh

# Example usage (with sample file)
echo "Sample oops decoder created. Use with actual oops output."
```

## Part 5: SystemTap and eBPF

### 5.1 Basic SystemTap (if available)

```bash
# Install SystemTap
sudo apt install -y systemtap systemtap-runtime 2>/dev/null || \
    echo "SystemTap not available in repository"

# Simple SystemTap script
cat > hello.stp << 'EOF'
probe begin {
    printf("Hello from SystemTap!\n")
    exit()
}
EOF

# Run (may require kernel debug symbols)
# sudo stap hello.stp

echo "SystemTap example created (may need additional setup)"
```

### 5.2 BPF Tracing

```bash
# Install bpftrace (modern alternative)
sudo apt install -y bpftrace 2>/dev/null || \
    echo "bpftrace not available, try manual install"

# Check bpftrace
which bpftrace || echo "bpftrace not installed"

# Simple bpftrace example
cat > trace-open.bt << 'EOF'
#!/usr/bin/env bpftrace

tracepoint:syscalls:sys_enter_openat {
    printf("Process %d opening: %s\n", pid, str(args->filename));
}
EOF

chmod +x trace-open.bt

# Run (requires bpftrace)
# sudo ./trace-open.bt

echo "BPFtrace example created"
```

## Challenge Exercises

### Challenge 1: Kernel Log Analyzer

Build a comprehensive kernel log analysis tool:

**Task:**
1. Parse dmesg output
2. Categorize messages by severity
3. Identify common errors
4. Generate statistics
5. Create HTML report

<details>
<summary>Hint</summary>

Parse dmesg with awk/grep, count error types, use log levels, generate HTML with bash or Python, include graphs.
</details>

### Challenge 2: Module Memory Leak Detector

Create a tool to detect memory leaks in kernel modules:

**Task:**
1. Track module loading/unloading
2. Monitor kernel memory usage
3. Detect increasing memory after module operations
4. Report potential leaks
5. Log findings

<details>
<summary>Hint</summary>

Read /proc/meminfo before/after module operations, compare values, use kernel memory stats from slabtop, log differences.
</details>

### Challenge 3: Crash Dump Automated Analysis

Build automated crash dump analyzer:

**Task:**
1. Detect new crash dumps
2. Extract basic information
3. Identify likely cause
4. Generate summary report
5. Email notifications (optional)

<details>
<summary>Hint</summary>

Monitor /var/crash directory, use crash utility to extract backtrace and registers, pattern match against known issues, format report.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] View and filter kernel messages with dmesg
- [ ] Understand kernel log levels
- [ ] Use journalctl for kernel logs
- [ ] Enable dynamic debugging
- [ ] Use ftrace for function tracing
- [ ] Create debugfs interfaces in modules
- [ ] Analyze kernel messages for errors
- [ ] Configure kdump (basic)
- [ ] Understand kernel oops messages
- [ ] Use basic kernel tracing tools

## Quick Reference

```bash
# Kernel messages
dmesg                        # View kernel ring buffer
dmesg -T                     # With timestamps
dmesg -w                     # Follow
dmesg --level=err            # Filter by level
journalctl -k                # Kernel messages from journal

# Dynamic debugging
/sys/kernel/debug/dynamic_debug/control
echo 'module <name> +p' > control  # Enable

# Ftrace
/sys/kernel/debug/tracing/
echo function > current_tracer
echo 1 > tracing_on
cat trace

# Debugfs
debugfs_create_dir()         # Create directory
debugfs_create_file()        # Create file
debugfs_remove()             # Remove entry

# Log levels (highest to lowest)
KERN_EMERG, KERN_ALERT, KERN_CRIT, KERN_ERR,
KERN_WARNING, KERN_NOTICE, KERN_INFO, KERN_DEBUG
```

## Cleanup

```bash
cd ~
rm -rf ~/kernel-debug
rm -f analyze-dmesg.sh decode-oops.sh
rm -f hello.stp trace-open.bt
```

## Additional Resources

- `man dmesg` - Kernel ring buffer
- `man journalctl` - Journal messages
- Linux kernel documentation: Documentation/dynamic-debug-howto.txt
- Linux kernel documentation: Documentation/trace/ftrace.txt
- "BPF Performance Tools" by Brendan Gregg

---

**Next Module:** [Module 12: Advanced Networking](../../12-advanced-networking/)

**Congratulations!** You have completed Module 11: Kernel Internals
