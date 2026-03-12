# Module 13: Device Drivers & Kernel Modules

## Overview

Device drivers are the bridge between hardware and the kernel. This module explores Linux kernel modules, device driver architecture, and how to write simple drivers. Understanding drivers is crucial for system-level development and troubleshooting hardware issues.

**Time to Complete**: 8-10 hours  
**Difficulty**: Expert  
**Prerequisites**: Modules 09 (System Programming), 11 (Kernel Internals)

---

## Learning Objectives

By the end of this module, you will be able to:

- Understand the Linux device driver model
- Load, unload, and manage kernel modules
- Differentiate between character and block devices
- Write simple kernel modules
- Create basic character device drivers
- Work with device files in `/dev/`
- Use sysfs and udev for device management
- Debug kernel modules
- Understand major and minor numbers
- Explore device driver development tools

---

## Table of Contents

1. [Introduction to Device Drivers](#1-introduction-to-device-drivers)
2. [Kernel Modules](#2-kernel-modules)
3. [Device Types](#3-device-types)
4. [Writing Your First Kernel Module](#4-writing-your-first-kernel-module)
5. [Character Device Drivers](#5-character-device-drivers)
6. [Device Numbers](#6-device-numbers)
7. [The sysfs Filesystem](#7-the-sysfs-filesystem)
8. [udev Device Management](#8-udev-device-management)
9. [Debugging Kernel Modules](#9-debugging-kernel-modules)
10. [Advanced Topics](#10-advanced-topics)

---

## 1. Introduction to Device Drivers

### What is a Device Driver?

A **device driver** is a kernel module that enables the operating system to communicate with hardware devices.

**The Driver's Role:**
```
Application
    ↓ (System Call)
Kernel
    ↓ (Driver Interface)
Device Driver
    ↓ (Hardware Communication)
Hardware Device
```

### Types of Drivers

**Built-in Drivers:**
- Compiled directly into the kernel
- Always loaded at boot
- Cannot be unloaded

**Loadable Kernel Modules (LKM):**
- Can be loaded/unloaded dynamically
- Not part of kernel binary
- Flexible for development and updates

### Driver Categories

1. **Character Devices**: Serial data streams (keyboard, mouse, serial ports)
2. **Block Devices**: Random access in blocks (hard drives, SSDs)
3. **Network Devices**: Network interfaces (Ethernet, WiFi)

---

## 2. Kernel Modules

### What Are Kernel Modules?

Kernel modules are pieces of code that can be loaded into the kernel on demand without rebooting.

**Advantages:**
- Dynamic loading/unloading
- Smaller core kernel size
- Easier driver development
- No reboot required for updates

### Module Management Commands

**List loaded modules:**
```bash
lsmod

# Output shows:
# Module                  Size  Used by
# nvidia              14987272  37
# usbcore               270336  4 ...
```

**Load a module:**
```bash
# Manual loading
sudo modprobe module_name

# Or using insmod (requires full path)
sudo insmod /path/to/module.ko
```

**Unload a module:**
```bash
sudo modprobe -r module_name

# Or using rmmod
sudo rmmod module_name
```

**Module information:**
```bash
# Show module details
modinfo module_name

# Example: modinfo e1000
modinfo e1000

# Show module parameters
modinfo -p module_name
```

**Module dependencies:**
```bash
# Show dependencies
modprobe --show-depends module_name

# Dependency information stored in:
cat /lib/modules/$(uname -r)/modules.dep
```

### Module Parameters

Modules can accept parameters:

```bash
# Load with parameters
sudo modprobe module_name param1=value1 param2=value2

# Example: Set debug level
sudo modprobe my_driver debug=1

# Make permanent in /etc/modprobe.d/
echo "options my_driver debug=1" | sudo tee /etc/modprobe.d/my_driver.conf
```

### Module Configuration

**Auto-load at boot:**
```bash
# Add to /etc/modules
echo "module_name" | sudo tee -a /etc/modules

# Or create modprobe config
echo "install module_name /sbin/modprobe --ignore-install module_name" \
    | sudo tee /etc/modprobe.d/module_name.conf
```

**Blacklist modules:**
```bash
# Prevent module from loading
echo "blacklist module_name" | sudo tee /etc/modprobe.d/blacklist.conf
```

---

## 3. Device Types

### Character Devices

**Characteristics:**
- Stream-oriented
- Sequential access
- Examples: `/dev/tty`, `/dev/random`, `/dev/null`

**Operations:**
- `open()`, `close()`
- `read()`, `write()`
- `ioctl()` (input/output control)
- `lseek()` (limited support)

### Block Devices

**Characteristics:**
- Block-oriented (typically 512 bytes or 4KB)
- Random access
- Buffered I/O
- Examples: `/dev/sda`, `/dev/nvme0n1`

**Operations:**
- `open()`, `close()`
- `read()`, `write()`
- `ioctl()`
- Block I/O scheduling

### Network Devices

**Characteristics:**
- Packet-oriented
- Asynchronous communication
- Examples: `eth0`, `wlan0`, `lo`

**Interface:**
- Not accessed via filesystem
- Managed through socket API
- Configured with tools like `ip` or `ifconfig`

### View Devices

```bash
# List character and block devices
ls -l /dev/ | grep "^c"    # Character devices
ls -l /dev/ | grep "^b"    # Block devices

# Show major:minor numbers
ls -l /dev/sda /dev/tty0
# brw-rw---- 1 root disk 8, 0 Mar 11 10:00 /dev/sda
#                         ↑  ↑
#                      Major Minor
```

---

## 4. Writing Your First Kernel Module

### Hello World Module

**hello.c:**
```c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("A simple Hello World module");
MODULE_VERSION("1.0");

static int __init hello_init(void) {
    printk(KERN_INFO "Hello, World!\n");
    return 0;
}

static void __exit hello_exit(void) {
    printk(KERN_INFO "Goodbye, World!\n");
}

module_init(hello_init);
module_exit(hello_exit);
```

### Makefile

**Makefile:**
```makefile
obj-m += hello.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean

install:
	sudo insmod hello.ko

uninstall:
	sudo rmmod hello
```

### Build and Test

```bash
# Build the module
make

# List generated files
ls
# hello.c  hello.ko  hello.mod  hello.mod.c  hello.mod.o  hello.o

# Load the module
sudo insmod hello.ko

# Check kernel messages
sudo dmesg | tail

# List loaded modules
lsmod | grep hello

# Unload the module
sudo rmmod hello

# Check messages again
sudo dmesg | tail
```

### Module Anatomy

**Key Components:**

1. **Headers:**
   ```c
   #include <linux/module.h>    // Core module support
   #include <linux/kernel.h>    // Kernel functions like printk
   #include <linux/init.h>      // Init/exit macros
   ```

2. **Module Information:**
   ```c
   MODULE_LICENSE("GPL");       // Required! GPL, GPL v2, etc.
   MODULE_AUTHOR("Name");
   MODULE_DESCRIPTION("...");
   MODULE_VERSION("1.0");
   ```

3. **Init Function:**
   ```c
   static int __init module_init_function(void) {
       // Setup code
       return 0;  // 0 = success, negative = error
   }
   module_init(module_init_function);
   ```

4. **Exit Function:**
   ```c
   static void __exit module_exit_function(void) {
       // Cleanup code
   }
   module_exit(module_exit_function);
   ```

### printk vs printf

**In kernel space, use `printk()` instead of `printf()`:**

```c
// Log levels
printk(KERN_EMERG   "Emergency!\n");   // System unusable
printk(KERN_ALERT   "Alert!\n");       // Action required
printk(KERN_CRIT    "Critical!\n");    // Critical condition
printk(KERN_ERR     "Error!\n");       // Error condition
printk(KERN_WARNING "Warning!\n");     // Warning
printk(KERN_NOTICE  "Notice\n");       // Normal but significant
printk(KERN_INFO    "Info\n");         // Informational
printk(KERN_DEBUG   "Debug\n");        // Debug messages

// View messages
sudo dmesg
sudo dmesg -w   // Watch mode
```

---

## 5. Character Device Drivers

### Basic Character Driver

**chardev.c:**
```c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/uaccess.h>

#define DEVICE_NAME "mychardev"
#define BUFFER_SIZE 1024

MODULE_LICENSE("GPL");

static int major_number;
static char device_buffer[BUFFER_SIZE];
static int buffer_pointer = 0;

// Device operations
static int device_open(struct inode *inode, struct file *file) {
    printk(KERN_INFO "mychardev: Device opened\n");
    return 0;
}

static int device_release(struct inode *inode, struct file *file) {
    printk(KERN_INFO "mychardev: Device closed\n");
    return 0;
}

static ssize_t device_read(struct file *file, char __user *user_buffer,
                          size_t length, loff_t *offset) {
    int bytes_to_read = min(length, (size_t)(buffer_pointer - *offset));
    
    if (bytes_to_read == 0)
        return 0;
    
    if (copy_to_user(user_buffer, device_buffer + *offset, bytes_to_read))
        return -EFAULT;
    
    *offset += bytes_to_read;
    printk(KERN_INFO "mychardev: Read %d bytes\n", bytes_to_read);
    return bytes_to_read;
}

static ssize_t device_write(struct file *file, const char __user *user_buffer,
                           size_t length, loff_t *offset) {
    int bytes_to_write = min(length, (size_t)(BUFFER_SIZE - buffer_pointer));
    
    if (bytes_to_write == 0)
        return -ENOSPC;
    
    if (copy_from_user(device_buffer + buffer_pointer, user_buffer, bytes_to_write))
        return -EFAULT;
    
    buffer_pointer += bytes_to_write;
    printk(KERN_INFO "mychardev: Wrote %d bytes\n", bytes_to_write);
    return bytes_to_write;
}

// File operations structure
static struct file_operations fops = {
    .owner = THIS_MODULE,
    .open = device_open,
    .release = device_release,
    .read = device_read,
    .write = device_write,
};

static int __init chardev_init(void) {
    major_number = register_chrdev(0, DEVICE_NAME, &fops);
    
    if (major_number < 0) {
        printk(KERN_ALERT "mychardev: Failed to register\n");
        return major_number;
    }
    
    printk(KERN_INFO "mychardev: Registered with major number %d\n", major_number);
    printk(KERN_INFO "Create device: mknod /dev/%s c %d 0\n", DEVICE_NAME, major_number);
    return 0;
}

static void __exit chardev_exit(void) {
    unregister_chrdev(major_number, DEVICE_NAME);
    printk(KERN_INFO "mychardev: Unregistered\n");
}

module_init(chardev_init);
module_exit(chardev_exit);
```

### Using the Character Device

```bash
# Build and load
make
sudo insmod chardev.ko

# Check the major number
dmesg | tail

# Create device node (assuming major = 240)
sudo mknod /dev/mychardev c 240 0
sudo chmod 666 /dev/mychardev

# Test writing
echo "Hello from userspace!" > /dev/mychardev

# Test reading
cat /dev/mychardev

# Check kernel messages
dmesg | tail

# Cleanup
sudo rm /dev/mychardev
sudo rmmod chardev
```

### File Operations

**Common file operations in drivers:**

```c
struct file_operations {
    struct module *owner;
    loff_t (*llseek) (struct file *, loff_t, int);
    ssize_t (*read) (struct file *, char __user *, size_t, loff_t *);
    ssize_t (*write) (struct file *, const char __user *, size_t, loff_t *);
    int (*open) (struct inode *, struct file *);
    int (*release) (struct inode *, struct file *);
    long (*unlocked_ioctl) (struct file *, unsigned int, unsigned long);
    int (*mmap) (struct file *, struct vm_area_struct *);
    // ... many more
};
```

---

## 6. Device Numbers

### Major and Minor Numbers

**Major Number**: Identifies the driver  
**Minor Number**: Identifies specific device instance

```bash
ls -l /dev/sda*
# brw-rw---- 1 root disk 8, 0 Mar 11 10:00 /dev/sda
# brw-rw---- 1 root disk 8, 1 Mar 11 10:00 /dev/sda1
# brw-rw---- 1 root disk 8, 2 Mar 11 10:00 /dev/sda2
#                         ↑  ↑
#                      Major Minor
#
# All use driver 8 (SCSI disk), different partitions
```

### dev_t Type

```c
#include <linux/kdev_t.h>

dev_t device_number;
int major, minor;

// Extract major/minor from dev_t
major = MAJOR(device_number);
minor = MINOR(device_number);

// Create dev_t from major/minor
device_number = MKDEV(major, minor);
```

### Allocating Device Numbers

**Static allocation:**
```c
int major = 240;  // Choose unused number
int result = register_chrdev(major, "mydev", &fops);
```

**Dynamic allocation (preferred):**
```c
dev_t dev;
int result = alloc_chrdev_region(&dev, 0, 1, "mydev");
if (result < 0) {
    printk(KERN_ALERT "Failed to allocate device number\n");
    return result;
}
int major = MAJOR(dev);
```

**Check allocated numbers:**
```bash
cat /proc/devices
```

---

## 7. The sysfs Filesystem

### What is sysfs?

**sysfs** exposes kernel and device information to userspace through `/sys/`.

```bash
ls /sys/
# block/  bus/  class/  dev/  devices/  firmware/  fs/  kernel/  module/  power/
```

### Exploring sysfs

```bash
# View module information
ls /sys/module/

# View device classes
ls /sys/class/

# View block devices
ls /sys/class/block/

# View network devices
ls /sys/class/net/

# Example: Check network interface
cat /sys/class/net/eth0/address      # MAC address
cat /sys/class/net/eth0/carrier      # Link status
cat /sys/class/net/eth0/speed        # Link speed
```

### Creating sysfs Entries

**Module with sysfs attribute:**
```c
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/kobject.h>
#include <linux/sysfs.h>

static int my_value = 0;

static ssize_t my_show(struct kobject *kobj, struct kobj_attribute *attr,
                      char *buf) {
    return sprintf(buf, "%d\n", my_value);
}

static ssize_t my_store(struct kobject *kobj, struct kobj_attribute *attr,
                       const char *buf, size_t count) {
    sscanf(buf, "%d", &my_value);
    return count;
}

static struct kobj_attribute my_attribute =
    __ATTR(my_value, 0660, my_show, my_store);

static struct kobject *my_kobj;

static int __init sysfs_init(void) {
    int ret;
    
    my_kobj = kobject_create_and_add("my_module", kernel_kobj);
    if (!my_kobj)
        return -ENOMEM;
    
    ret = sysfs_create_file(my_kobj, &my_attribute.attr);
    if (ret)
        kobject_put(my_kobj);
    
    return ret;
}

static void __exit sysfs_exit(void) {
    kobject_put(my_kobj);
}

module_init(sysfs_init);
module_exit(sysfs_exit);

MODULE_LICENSE("GPL");
```

**Usage:**
```bash
# After loading module
cat /sys/kernel/my_module/my_value
echo 42 > /sys/kernel/my_module/my_value
cat /sys/kernel/my_module/my_value
```

---

## 8. udev Device Management

### What is udev?

**udev** is the device manager for the Linux kernel that:
- Dynamically creates/removes device nodes in `/dev/`
- Handles device events (plug/unplug)
- Executes custom scripts on device events

### udev Rules

**Rules location:** `/etc/udev/rules.d/`

**Example rule (99-mydevice.rules):**
```bash
# Create symlink for specific USB device
KERNEL=="ttyUSB*", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6001", SYMLINK+="myserial"

# Set permissions for custom device
KERNEL=="mychardev", MODE="0666"

# Run script on device plug
ACTION=="add", KERNEL=="sd*", RUN+="/usr/local/bin/disk-plugged.sh"
```

### Rule Syntax

```bash
# Match keys (conditions)
KERNEL==         # Device name
SUBSYSTEM==      # Subsystem (block, net, etc.)
ATTR{key}==      # sysfs attribute
ATTRS{key}==     # Parent device attribute
ENV{key}==       # Environment variable

# Assignment keys (actions)
NAME=            # Device node name
MODE=            # Permissions
OWNER=, GROUP=   # Ownership
SYMLINK+=        # Create symlink
RUN+=            # Execute program
```

### Testing udev Rules

```bash
# Test a device
sudo udevadm test /sys/class/net/eth0

# Reload rules
sudo udevadm control --reload-rules

# Trigger events
sudo udevadm trigger

# Monitor events
sudo udevadm monitor
```

### Example: Auto-mount USB Drives

**99-usb-automount.rules:**
```bash
ACTION=="add", KERNEL=="sd[a-z][0-9]", SUBSYSTEM=="block", 
    RUN+="/usr/local/bin/usb-mount.sh %k"

ACTION=="remove", KERNEL=="sd[a-z][0-9]", SUBSYSTEM=="block",
    RUN+="/usr/local/bin/usb-unmount.sh %k"
```

---

## 9. Debugging Kernel Modules

### printk Debugging

```c
// Different log levels
printk(KERN_DEBUG "Debug: value = %d\n", value);
printk(KERN_INFO "Info: module loaded\n");
printk(KERN_ERR "Error: allocation failed\n");

// View messages
sudo dmesg -w    // Watch mode
sudo dmesg | tail -20
```

### /proc Debugging Interface

```c
#include <linux/proc_fs.h>
#include <linux/seq_file.h>

static int my_proc_show(struct seq_file *m, void *v) {
    seq_printf(m, "Debug info: value = %d\n", my_value);
    return 0;
}

static int my_proc_open(struct inode *inode, struct file *file) {
    return single_open(file, my_proc_show, NULL);
}

static const struct proc_ops my_proc_ops = {
    .proc_open = my_proc_open,
    .proc_read = seq_read,
    .proc_lseek = seq_lseek,
    .proc_release = single_release,
};

static int __init my_init(void) {
    proc_create("mymodule", 0, NULL, &my_proc_ops);
    return 0;
}
```

**Read debug info:**
```bash
cat /proc/mymodule
```

### Kernel Debuggers

**kgdb (Kernel GDB):**
```bash
# Enable in kernel config
CONFIG_KGDB=y
CONFIG_KGDB_SERIAL_CONSOLE=y

# Connect with GDB
gdb vmlinux
(gdb) target remote /dev/ttyS0
```

**SystemTap:**
```bash
# Monitor function calls
sudo stap -e 'probe kernel.function("sys_open") { printf("open\n"); }'
```

---

## 10. Advanced Topics

### Concurrency and Locking

**Spinlocks** (for short critical sections):
```c
#include <linux/spinlock.h>

spinlock_t my_lock;

static int __init my_init(void) {
    spin_lock_init(&my_lock);
    return 0;
}

void my_function(void) {
    spin_lock(&my_lock);
    // Critical section
    spin_unlock(&my_lock);
}
```

**Mutexes** (for longer critical sections):
```c
#include <linux/mutex.h>

struct mutex my_mutex;

static int __init my_init(void) {
    mutex_init(&my_mutex);
    return 0;
}

void my_function(void) {
    mutex_lock(&my_mutex);
    // Critical section
    mutex_unlock(&my_mutex);
}
```

### Memory Allocation

```c
#include <linux/slab.h>

// kmalloc - physically contiguous memory
void *ptr = kmalloc(size, GFP_KERNEL);
if (!ptr)
    return -ENOMEM;
// Use ptr
kfree(ptr);

// vmalloc - virtually contiguous
void *ptr = vmalloc(size);
// Use ptr
vfree(ptr);

// GFP flags
GFP_KERNEL   // Normal allocation (can sleep)
GFP_ATOMIC   // Atomic allocation (no sleep)
GFP_USER     // User space allocation
```

### Interrupt Handling

```c
#include <linux/interrupt.h>

irqreturn_t my_interrupt_handler(int irq, void *dev_id) {
    // Handle interrupt (must be fast!)
    printk(KERN_INFO "Interrupt handled!\n");
    return IRQ_HANDLED;
}

static int __init my_init(void) {
    int result = request_irq(irq_number, my_interrupt_handler,
                            IRQF_SHARED, "mydevice", dev_id);
    if (result) {
        printk(KERN_ERR "Failed to request IRQ\n");
        return result;
    }
    return 0;
}

static void __exit my_exit(void) {
    free_irq(irq_number, dev_id);
}
```

---

## Hands-On Labs

### Lab 1: Hello World Module

Create, build, load, and test a simple kernel module.

```bash
# 1. Create hello.c (see example above)
# 2. Create Makefile
# 3. Build
make

# 4. Load and test
sudo insmod hello.ko
lsmod | grep hello
dmesg | tail

# 5. Unload
sudo rmmod hello
dmesg | tail
```

### Lab 2: Character Device with ioctl

Create a character device that supports ioctl commands.

```c
#define MAGIC_NUMBER 'k'
#define IOCTL_SET_VALUE _IOW(MAGIC_NUMBER, 0, int)
#define IOCTL_GET_VALUE _IOR(MAGIC_NUMBER, 1, int)

static long device_ioctl(struct file *file, unsigned int cmd, unsigned long arg) {
    switch(cmd) {
        case IOCTL_SET_VALUE:
            if (copy_from_user(&my_value, (int *)arg, sizeof(int)))
                return -EFAULT;
            break;
        case IOCTL_GET_VALUE:
            if (copy_to_user((int *)arg, &my_value, sizeof(int)))
                return -EFAULT;
            break;
        default:
            return -EINVAL;
    }
    return 0;
}
```

### Lab 3: Proc Filesystem Entry

Create a module that exposes information via `/proc/`.

### Lab 4: sysfs Attributes

Create a module with readable/writable sysfs attributes.

### Lab 5: udev Rule

Write a udev rule that automatically sets permissions for your device.

---

## Knowledge Check

1. What's the difference between character and block devices?
2. What is a kernel module and why use them?
3. What does `MODULE_LICENSE("GPL")` do?
4. What's the difference between `insmod` and `modprobe`?
5. How do major and minor numbers work?
6. What is sysfs and where is it mounted?
7. What is the purpose of udev?
8. How do you debug kernel modules?
9. When should you use spinlocks vs mutexes?
10. What's the difference between `kmalloc` and `vmalloc`?

---

## Advanced Challenges

1. **Temperature Sensor Driver**: Create a character device that simulates a temperature sensor.

2. **Ring Buffer Module**: Implement a circular buffer accessible via character device.

3. **GPIO Driver**: Write a driver for controlling GPIO pins (if you have hardware).

4. **Custom Filesystem**: Create a simple virtual filesystem.

5. **Network Device Driver**: Implement a simple network device driver.

---

## Safety Warnings

⚠️ **Kernel module development is dangerous:**
- Bad code can crash the entire system
- No memory protection from kernel bugs
- Always test in virtual machines first
- Keep backups before testing
- Be extra careful with pointers
- Understand locking and race conditions

---

## Additional Resources

- **Linux Device Drivers, 3rd Edition** (LDD3) - Essential reading
- `Documentation/` in Linux kernel source
- `man insmod`, `man modprobe`, `man lsmod`
- [Linux Kernel Module Programming Guide](https://tldp.org/LDP/lkmpg/)
- [Kernel.org Documentation](https://www.kernel.org/doc/html/latest/)

---

## Module Checklist

- [ ] Understand device driver architecture
- [ ] Load and unload kernel modules
- [ ] Write simple kernel modules
- [ ] Create character device drivers
- [ ] Work with device numbers
- [ ] Use sysfs for kernel interaction
- [ ] Write udev rules
- [ ] Debug kernel modules safely
- [ ] Understand kernel locking mechanisms
- [ ] Recognize when NOT to write a driver

---

**Next Module**: [Module 14 - Security & Hardening](../14-security/README.md)

---

*Last Updated: March 11, 2026*
