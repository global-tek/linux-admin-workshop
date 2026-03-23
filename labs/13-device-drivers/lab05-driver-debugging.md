# Lab 05: Driver Debugging

## Objectives
- Master kernel debugging techniques
- Use printk and dynamic debugging
- Implement ftrace for driver tracing
- Configure kgdb for kernel debugging
- Detect memory and locking errors
- Analyze kernel crashes

## Prerequisites
- Completed Lab 01-04
- Root/sudo access
- Debugging symbols installed

## Estimated Time
85 minutes

## Part 1: Kernel Logging and printk

### 1.1 Understanding printk Levels

```bash
# Create debugging directory
mkdir -p ~/debug-lab
cd ~/debug-lab

# Create printk example
cat > printk_test.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/init.h>

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("printk Test Module");

static int __init printk_test_init(void) {
    /* Different log levels */
    printk(KERN_EMERG "EMERG: System is unusable\n");
    printk(KERN_ALERT "ALERT: Action must be taken immediately\n");
    printk(KERN_CRIT "CRIT: Critical conditions\n");
    printk(KERN_ERR "ERR: Error conditions\n");
    printk(KERN_WARNING "WARNING: Warning conditions\n");
    printk(KERN_NOTICE "NOTICE: Normal but significant\n");
    printk(KERN_INFO "INFO: Informational\n");
    printk(KERN_DEBUG "DEBUG: Debug-level messages\n");
    
    /* Modern pr_* macros */
    pr_emerg("Using pr_emerg macro\n");
    pr_alert("Using pr_alert macro\n");
    pr_crit("Using pr_crit macro\n");
    pr_err("Using pr_err macro\n");
    pr_warn("Using pr_warn macro\n");
    pr_notice("Using pr_notice macro\n");
    pr_info("Using pr_info macro\n");
    pr_debug("Using pr_debug macro (may not print)\n");
    
    /* Device-specific logging */
    pr_info("Module loaded successfully\n");
    
    return 0;
}

static void __exit printk_test_exit(void) {
    pr_info("Module unloaded\n");
}

module_init(printk_test_init);
module_exit(printk_test_exit);
EOF

# Create Makefile
cat > Makefile << 'EOF'
obj-m += printk_test.o
KDIR := /lib/modules/$(shell uname -r)/build
all:
	make -C $(KDIR) M=$(PWD) modules
clean:
	make -C $(KDIR) M=$(PWD) clean
EOF

echo "Created printk test module"
```

### 1.2 Testing printk Levels

```bash
cat > test-printk.sh << 'EOF'
#!/bin/bash

echo "=== Testing printk Levels ==="

# Build and load module
make clean && make
sudo insmod printk_test.ko

echo -e "\n=== Check dmesg output ==="
dmesg | tail -20

echo -e "\n=== Current log level ==="
cat /proc/sys/kernel/printk
echo "Format: console_loglevel default_message_loglevel minimum_console_loglevel default_console_loglevel"

echo -e "\n=== Set verbose console logging ==="
echo "8" | sudo tee /proc/sys/kernel/printk

sudo rmmod printk_test

# Reload to see more messages
sudo insmod printk_test.ko
dmesg | tail -10

sudo rmmod printk_test

EOF

chmod +x test-printk.sh
```

## Part 2: Dynamic Debugging

### 2.1 Using pr_debug and Dynamic Debug

```bash
cat > debug_module.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/cdev.h>

#define DEBUG

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Dynamic Debug Example");

static int major;
static struct class *debug_class;
static struct device *debug_device;

static int debug_open(struct inode *inode, struct file *file) {
    pr_debug("Device opened\n");
    pr_info("Open called (INFO level)\n");
    return 0;
}

static ssize_t debug_read(struct file *file, char __user *buf,
                           size_t count, loff_t *offset) {
    pr_debug("Read: count=%zu, offset=%lld\n", count, *offset);
    return 0;
}

static ssize_t debug_write(struct file *file, const char __user *buf,
                            size_t count, loff_t *offset) {
    pr_debug("Write: count=%zu, offset=%lld\n", count, *offset);
    return count;
}

static int debug_release(struct inode *inode, struct file *file) {
    pr_debug("Device released\n");
    return 0;
}

static struct file_operations fops = {
    .owner = THIS_MODULE,
    .open = debug_open,
    .read = debug_read,
    .write = debug_write,
    .release = debug_release,
};

static int __init debug_init(void) {
    pr_info("Debug module initializing\n");
    pr_debug("Debug: Starting registration\n");
    
    major = register_chrdev(0, "debugdev", &fops);
    if (major < 0) {
        pr_err("Failed to register device\n");
        return major;
    }
    
    pr_debug("Debug: Got major number %d\n", major);
    
    debug_class = class_create(THIS_MODULE, "debugdev");
    debug_device = device_create(debug_class, NULL, MKDEV(major, 0),
                                  NULL, "debugdev");
    
    pr_info("Debug module loaded with major %d\n", major);
    return 0;
}

static void __exit debug_exit(void) {
    pr_debug("Debug: Cleaning up\n");
    device_destroy(debug_class, MKDEV(major, 0));
    class_destroy(debug_class);
    unregister_chrdev(major, "debugdev");
    pr_info("Debug module unloaded\n");
}

module_init(debug_init);
module_exit(debug_exit);
EOF

# Update Makefile
cat > Makefile << 'EOF'
obj-m += printk_test.o debug_module.o
KDIR := /lib/modules/$(shell uname -r)/build

# Enable debug prints
ccflags-y := -DDEBUG

all:
	make -C $(KDIR) M=$(PWD) modules
clean:
	make -C $(KDIR) M=$(PWD) clean
EOF
```

### 2.2 Dynamic Debug Control

```bash
cat > test-dynamic-debug.sh << 'EOF'
#!/bin/bash

echo "=== Dynamic Debug Testing ==="

make clean && make
sudo insmod debug_module.ko

echo -e "\n=== Enable dynamic debug for this module ==="
sudo su -c 'echo "module debug_module +p" > /sys/kernel/debug/dynamic_debug/control'

echo -e "\n=== Test device operations ==="
echo "test" | sudo tee /dev/debugdev
sudo cat /dev/debugdev

echo -e "\n=== Check debug messages ==="
dmesg | tail -15

echo -e "\n=== Disable dynamic debug ==="
sudo su -c 'echo "module debug_module -p" > /sys/kernel/debug/dynamic_debug/control'

echo -e "\n=== Query current dynamic debug settings ==="
sudo cat /sys/kernel/debug/dynamic_debug/control | grep debug_module

sudo rmmod debug_module

EOF

chmod +x test-dynamic-debug.sh
```

## Part 3: ftrace - Function Tracer

### 3.1 Using ftrace

```bash
cat > ftrace-demo.sh << 'EOF'
#!/bin/bash

TRACE_DIR="/sys/kernel/debug/tracing"

if [ ! -d "$TRACE_DIR" ]; then
    sudo mount -t debugfs none /sys/kernel/debug
fi

echo "=== ftrace Demo ==="

# Available tracers
echo -e "\n1. Available tracers:"
cat $TRACE_DIR/available_tracers

# Set function tracer
echo "function" | sudo tee $TRACE_DIR/current_tracer

# Filter functions
echo "sys_read sys_write" | sudo tee $TRACE_DIR/set_ftrace_filter

# Enable tracing
echo 1 | sudo tee $TRACE_DIR/tracing_on

# Do some work
echo "Generating activity..."
ls -la > /dev/null
cat /proc/cpuinfo > /dev/null

# Disable tracing
echo 0 | sudo tee $TRACE_DIR/tracing_on

# View trace
echo -e "\n2. Trace output:"
head -50 $TRACE_DIR/trace

# Reset
echo > $TRACE_DIR/trace
echo > $TRACE_DIR/set_ftrace_filter
echo "nop" | sudo tee $TRACE_DIR/current_tracer

EOF

chmod +x ftrace-demo.sh
```

### 3.2 Function Graph Tracer

```bash
cat > ftrace-graph.sh << 'EOF'
#!/bin/bash

TRACE_DIR="/sys/kernel/debug/tracing"

echo "=== Function Graph Tracer ==="

# Set graph tracer
echo "function_graph" | sudo tee $TRACE_DIR/current_tracer

# Set depth
echo 3 | sudo tee $TRACE_DIR/max_graph_depth

# Filter specific function
echo "vfs_read" | sudo tee $TRACE_DIR/set_graph_function

# Enable
echo 1 | sudo tee $TRACE_DIR/tracing_on
sleep 1

# Generate activity
cat /dev/null

# Disable
echo 0 | sudo tee $TRACE_DIR/tracing_on

# View
head -100 $TRACE_DIR/trace

# Cleanup
echo > $TRACE_DIR/set_graph_function
echo "nop" | sudo tee $TRACE_DIR/current_tracer

EOF

chmod +x ftrace-graph.sh
```

## Part 4: Memory Debugging

### 4.1 KASAN - Kernel Address Sanitizer

```bash
cat > check-kasan.sh << 'EOF'
#!/bin/bash

echo "=== Checking KASAN Support ==="

if grep -q "CONFIG_KASAN=y" /boot/config-$(uname -r); then
    echo "KASAN is enabled"
else
    echo "KASAN is NOT enabled in this kernel"
    echo "To enable, rebuild kernel with CONFIG_KASAN=y"
fi

echo -e "\n=== KASAN can detect: ==="
cat << 'INFO'
- Out-of-bounds accesses
- Use-after-free
- Double-free
- Invalid-free
INFO

EOF

chmod +x check-kasan.sh
./check-kasan.sh
```

### 4.2 Memory Leak Detection

```bash
cat > memleak_test.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/slab.h>

MODULE_LICENSE("GPL");

static char *leaked_mem;
static char *freed_mem;

static int __init memleak_init(void) {
    pr_info("Memory leak test module loaded\n");
    
    /* Intentional memory leak */
    leaked_mem = kmalloc(1024, GFP_KERNEL);
    if (leaked_mem) {
        strcpy(leaked_mem, "This memory will leak");
        pr_info("Allocated 1024 bytes (will leak)\n");
    }
    
    /* Properly freed memory */
    freed_mem = kmalloc(512, GFP_KERNEL);
    if (freed_mem) {
        strcpy(freed_mem, "This will be freed");
        pr_info("Allocated 512 bytes (will free)\n");
        kfree(freed_mem);
    }
    
    return 0;
}

static void __exit memleak_exit(void) {
    /* Note: leaked_mem is NOT freed here */
    pr_info("Module unloaded (memory leaked!)\n");
}

module_init(memleak_init);
module_exit(memleak_exit);
EOF

# Add to Makefile
cat >> Makefile << 'EOF'

obj-m += memleak_test.o
EOF
```

## Part 5: Locking Debugging

### 5.1 lockdep - Lock Validator

```bash
cat > check-lockdep.sh << 'EOF'
#!/bin/bash

echo "=== Checking lockdep Support ==="

if grep -q "CONFIG_PROVE_LOCKING=y" /boot/config-$(uname -r); then
    echo "lockdep is enabled"
else
    echo "lockdep is NOT enabled"
fi

echo -e "\n=== lockdep can detect: ==="
cat << 'INFO'
- Deadlocks (ABBA pattern)
- Recursive locking
- Lock inversions
- Inconsistent lock states
INFO

EOF

chmod +x check-lockdep.sh
./check-lockdep.sh
```

### 5.2 Spinlock Debugging Example

```bash
cat > spinlock_debug.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/spinlock.h>

MODULE_LICENSE("GPL");

static DEFINE_SPINLOCK(lock1);
static DEFINE_SPINLOCK(lock2);

static void test_correct_locking(void) {
    spin_lock(&lock1);
    pr_info("Acquired lock1\n");
    /* Do work */
    spin_unlock(&lock1);
    pr_info("Released lock1\n");
}

/* Uncomment to test deadlock detection
static void test_potential_deadlock(void) {
    // Thread 1: lock1 -> lock2
    spin_lock(&lock1);
    spin_lock(&lock2);
    spin_unlock(&lock2);
    spin_unlock(&lock1);
    
    // Thread 2: lock2 -> lock1 (would cause ABBA deadlock)
    // spin_lock(&lock2);
    // spin_lock(&lock1);
    // spin_unlock(&lock1);
    // spin_unlock(&lock2);
}
*/

static int __init spinlock_debug_init(void) {
    pr_info("Spinlock debug module loaded\n");
    test_correct_locking();
    return 0;
}

static void __exit spinlock_debug_exit(void) {
    pr_info("Spinlock debug module unloaded\n");
}

module_init(spinlock_debug_init);
module_exit(spinlock_debug_exit);
EOF

cat >> Makefile << 'EOF'

obj-m += spinlock_debug.o
EOF
```

## Part 6: Crash Analysis

### 6.1 Setting Up kdump

```bash
cat > setup-kdump.sh << 'EOF'
#!/bin/bash

echo "=== kdump Setup ==="

# Install kdump tools
if command -v apt-get &> /dev/null; then
    echo "Installing kdump-tools..."
    sudo apt-get update
    sudo apt-get install -y linux-crashdump kdump-tools
elif command -v yum &> /dev/null; then
    sudo yum install -y kexec-tools
fi

echo -e "\n=== Check crashkernel parameter ==="
grep crashkernel /proc/cmdline

echo -e "\n=== kdump service status ==="
sudo systemctl status kdump.service || sudo systemctl status kdump

echo -e "\n=== To enable kdump, add to kernel parameters: ==="
echo "crashkernel=384M-:128M"

EOF

chmod +x setup-kdump.sh
```

### 6.2 Analyzing Crash Dumps

```bash
cat > analyze-crash.sh << 'EOF'
#!/bin/bash

echo "=== Crash Analysis with crash utility ==="

# Install crash if needed
if ! command -v crash &> /dev/null; then
    echo "Install crash: sudo apt-get install crash"
    exit 1
fi

VMLINUX="/usr/lib/debug/boot/vmlinux-$(uname -r)"
CRASH_DIR="/var/crash"

if [ -d "$CRASH_DIR" ]; then
    LATEST=$(ls -t $CRASH_DIR | head -1)
    if [ -n "$LATEST" ]; then
        echo "Latest crash: $CRASH_DIR/$LATEST"
        echo "Analyze with: crash $VMLINUX $CRASH_DIR/$LATEST/vmcore"
    fi
else
    echo "No crash dumps found"
fi

cat << 'COMMANDS'

Common crash commands:
  bt              - Backtrace
  log             - Display kernel log
  ps              - Process list
  files           - Open files
  vm              - Virtual memory info
  kmem            - Kernel memory
  mod             - Loaded modules
  dis             - Disassemble
  struct          - Display structure

COMMANDS

EOF

chmod +x analyze-crash.sh
```

## Challenge Exercises

### Challenge 1: Complete Debugging Module

Create module with all debugging features:

**Task:**
1. Multiple debug levels
2. Dynamic debug support
3. Statistics tracking
4. Debug sysfs entries

<details>
<summary>Solution</summary>

```c
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

static unsigned int debug_level = 0;
module_param(debug_level, uint, 0644);

#define dbg_print(level, fmt, ...) \
    do { \
        if (debug_level >= level) \
            pr_info(fmt, ##__VA_ARGS__); \
    } while (0)

static ssize_t debug_level_show(struct device *dev,
                                 struct device_attribute *attr, char *buf) {
    return sprintf(buf, "%u\n", debug_level);
}
DEVICE_ATTR_RO(debug_level);
```
</details>

### Challenge 2: ftrace Function Profiling

Profile driver functions:

**Task:**
1. Enable function profiling
2. Track call counts
3. Measure execution time
4. Generate report

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
TRACE="/sys/kernel/debug/tracing"

echo 1 > $TRACE/function_profile_enabled
# Run tests
cat $TRACE/trace_stat/function0
echo 0 > $TRACE/function_profile_enabled
```
</details>

### Challenge 3: Memory Debug Wrapper

Create memory allocation wrapper:

**Task:**
1. Track all allocations
2. Detect leaks on module unload
3. Log allocation patterns
4. Report statistics

<details>
<summary>Solution</summary>

```c
struct mem_tracker {
    void *ptr;
    size_t size;
    struct list_head list;
};

static LIST_HEAD(alloc_list);
static DEFINE_SPINLOCK(alloc_lock);

void *tracked_kmalloc(size_t size, gfp_t flags) {
    struct mem_tracker *track;
    void *ptr = kmalloc(size, flags);
    
    if (ptr) {
        track = kmalloc(sizeof(*track), GFP_ATOMIC);
        track->ptr = ptr;
        track->size = size;
        spin_lock(&alloc_lock);
        list_add(&track->list, &alloc_list);
        spin_unlock(&alloc_lock);
    }
    return ptr;
}
```
</details>

## Verification Checklist

- [ ] Use printk with appropriate levels
- [ ] Enable dynamic debugging
- [ ] Trace function calls with ftrace
- [ ] Detect memory errors
- [ ] Find locking issues
- [ ] Analyze kernel crashes

## Quick Reference

```bash
# Logging
dmesg
dmesg -w  # Watch mode
echo 8 > /proc/sys/kernel/printk

# Dynamic Debug
echo "module MODULE_NAME +p" > /sys/kernel/debug/dynamic_debug/control
cat /sys/kernel/debug/dynamic_debug/control

# ftrace
cd /sys/kernel/debug/tracing
echo function > current_tracer
echo 1 > tracing_on
cat trace

# Memory
echo 1 > /proc/sys/vm/drop_caches
cat /proc/slabinfo

# crash
crash /usr/lib/debug/boot/vmlinux-$(uname -r) /var/crash/vmcore
```

## Cleanup

```bash
cd ~/debug-lab
make clean
sudo rmmod printk_test debug_module memleak_test spinlock_debug 2>/dev/null

# Reset ftrace
TRACE="/sys/kernel/debug/tracing"
echo "nop" | sudo tee $TRACE/current_tracer
echo > $TRACE/trace
```

## Additional Resources

- Linux Kernel Debugging: https://www.kernel.org/doc/html/latest/dev-tools/
- ftrace Documentation: Documentation/trace/ftrace.txt
- crash Whitepaper: https://people.redhat.com/anderson/crash_whitepaper/
- lockdep Documentation: Documentation/locking/lockdep-design.txt

---

**Module Completed!** Continue to [Module 14: Security](../../14-security/README.md)
