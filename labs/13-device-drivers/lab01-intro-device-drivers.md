# Lab 01: Introduction to Device Drivers

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn the fundamentals of Linux device drivers, understand device file types and major/minor numbers, work with kernel modules, explore the device driver subsystem, and create simple device drivers.

## Prerequisites
- Completion of Module 11 (Kernel Internals)
- Understanding of C programming
- Root/sudo access
- Kernel headers installed: `sudo apt install linux-headers-$(uname -r)`

## Part 1: Device Driver Fundamentals

### 1.1 Understanding Device Files

```bash
# Explore device files
cat > explore-devices.sh << 'EOF'
#!/bin/bash

echo "=== Linux Device Files ==="

# Show device directories
echo "1. Device directories:"
echo "/dev - Device files"
ls -l /dev | head -20

echo -e "\n/sys - Sysfs device information"
ls -l /sys/class | head -10

echo -e "\n/proc/devices - Registered devices"
cat /proc/devices | head -20

# Character devices
echo -e "\n2. Character Devices (c):"
ls -l /dev | grep "^c" | head -10

# Block devices
echo -e "\n3. Block Devices (b):"
ls -l /dev | grep "^b" | head -10

# Major and minor numbers
echo -e "\n4. Understanding Major/Minor Numbers:"
echo "Format: type major, minor"
ls -l /dev/tty0 /dev/sda /dev/null /dev/random

echo -e "\n5. Device file details:"
stat /dev/tty0

EOF

chmod +x explore-devices.sh
./explore-devices.sh
```

**Question:** What is the difference between character and block devices?

### 1.2 Major and Minor Numbers

```bash
# Create script to explain major/minor numbers
cat > major-minor.sh << 'EOF'
#!/bin/bash

echo "=== Major and Minor Numbers ==="

cat << 'EXPLANATION'

Major Number:
- Identifies the device driver
- Used by kernel to route operations to correct driver
- Range: 0-255 (historically), now dynamic allocation available

Minor Number:
- Identifies specific device instance
- Interpreted by the driver
- Range: 0-255 (8-bit) or larger with dev_t (20-bit)

Example: /dev/sda (8, 0)
- Major 8: SCSI disk driver
- Minor 0: First disk

Example: /dev/sda1 (8, 1)
- Major 8: Same SCSI disk driver
- Minor 1: First partition of first disk

EXPLANATION

# Show various devices with major/minor
echo "Common Device Major Numbers:"
echo "1 - Memory devices (null, zero, random)"
echo "4 - TTY devices"
echo "8 - SCSI disk devices"
echo "10 - Misc devices"
echo "189 - USB devices"

echo -e "\nExamples in /dev:"
for dev in null zero random tty0 sda sda1; do
    if [ -e /dev/$dev ]; then
        ls -l /dev/$dev | awk '{print $6, $7, $10}'
    fi
done

# Show registered character and block devices
echo -e "\nRegistered Character Devices:"
cat /proc/devices | sed -n '/Character devices:/,/Block devices:/p' | grep -v "Block devices:"

echo -e "\nRegistered Block Devices:"
cat /proc/devices | sed -n '/Block devices:/,$p'

EOF

chmod +x major-minor.sh
./major-minor.sh
```

### 1.3 Device Driver Architecture

```bash
# Create architecture overview
cat > driver-architecture.sh << 'EOF'
#!/bin/bash

cat << 'ARCHITECTURE'
=== Linux Device Driver Architecture ===

1. User Space
   ├─ Applications
   └─ System calls (open, read, write, ioctl, close)
        |
        v
2. Kernel Space - VFS (Virtual File System)
   ├─ File operations structure
   └─ Device file management
        |
        v
3. Device Driver Layer
   ├─ Character drivers
   ├─ Block drivers
   ├─ Network drivers
   └─ Driver-specific operations
        |
        v
4. Hardware Layer
   └─ Physical devices

Key Components:
---------------

file_operations structure:
- open()     - Initialize device
- release()  - Cleanup device
- read()     - Read from device
- write()    - Write to device
- ioctl()    - Device control
- llseek()   - Change file position
- poll()     - Check for events

Device Registration:
- register_chrdev() / alloc_chrdev_region()
- cdev_init() / cdev_add()
- class_create() / device_create()

Driver Lifecycle:
1. Module init (module_init)
2. Device registration
3. Create device file (/dev/xxx)
4. Handle user operations
5. Cleanup (module_exit)
6. Device unregistration

ARCHITECTURE

EOF

chmod +x driver-architecture.sh
./driver-architecture.sh
```

## Part 2: Simple Kernel Module for Device Driver

### 2.1 Hello Device Module

```bash
# Create simple device module
mkdir -p ~/driver-dev
cd ~/driver-dev

cat > hello_device.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/uaccess.h>

#define DEVICE_NAME "hello_device"
#define CLASS_NAME "hello"

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Linux Admin Workshop");
MODULE_DESCRIPTION("Simple Hello Device Driver");
MODULE_VERSION("1.0");

static int major_number;
static char message[256] = "Hello from kernel device!\n";
static int message_len;
static struct class *hello_class = NULL;
static struct device *hello_device = NULL;

// Function prototypes
static int device_open(struct inode *, struct file *);
static int device_release(struct inode *, struct file *);
static ssize_t device_read(struct file *, char __user *, size_t, loff_t *);
static ssize_t device_write(struct file *, const char __user *, size_t, loff_t *);

// File operations structure
static struct file_operations fops = {
    .open = device_open,
    .release = device_release,
    .read = device_read,
    .write = device_write,
};

// Module initialization
static int __init hello_init(void) {
    printk(KERN_INFO "HelloDevice: Initializing\n");
    
    // Register device
    major_number = register_chrdev(0, DEVICE_NAME, &fops);
    if (major_number < 0) {
        printk(KERN_ALERT "HelloDevice: Failed to register major number\n");
        return major_number;
    }
    printk(KERN_INFO "HelloDevice: Registered with major number %d\n", major_number);
    
    // Register device class
    hello_class = class_create(THIS_MODULE, CLASS_NAME);
    if (IS_ERR(hello_class)) {
        unregister_chrdev(major_number, DEVICE_NAME);
        printk(KERN_ALERT "HelloDevice: Failed to register device class\n");
        return PTR_ERR(hello_class);
    }
    printk(KERN_INFO "HelloDevice: Device class registered\n");
    
    // Register device driver
    hello_device = device_create(hello_class, NULL, MKDEV(major_number, 0), NULL, DEVICE_NAME);
    if (IS_ERR(hello_device)) {
        class_destroy(hello_class);
        unregister_chrdev(major_number, DEVICE_NAME);
        printk(KERN_ALERT "HelloDevice: Failed to create device\n");
        return PTR_ERR(hello_device);
    }
    printk(KERN_INFO "HelloDevice: Device class created correctly\n");
    
    message_len = strlen(message);
    return 0;
}

// Module cleanup
static void __exit hello_exit(void) {
    device_destroy(hello_class, MKDEV(major_number, 0));
    class_unregister(hello_class);
    class_destroy(hello_class);
    unregister_chrdev(major_number, DEVICE_NAME);
    printk(KERN_INFO "HelloDevice: Goodbye from the LKM!\n");
}

// Device open
static int device_open(struct inode *inodep, struct file *filep) {
    printk(KERN_INFO "HelloDevice: Device opened\n");
    return 0;
}

// Device close
static int device_release(struct inode *inodep, struct file *filep) {
    printk(KERN_INFO "HelloDevice: Device closed\n");
    return 0;
}

// Device read
static ssize_t device_read(struct file *filep, char __user *buffer, size_t len, loff_t *offset) {
    int error_count = 0;
    
    if (*offset >= message_len)
        return 0;
    
    if (*offset + len > message_len)
        len = message_len - *offset;
    
    error_count = copy_to_user(buffer, message + *offset, len);
    
    if (error_count == 0) {
        printk(KERN_INFO "HelloDevice: Sent %zu characters to user\n", len);
        *offset += len;
        return len;
    } else {
        printk(KERN_INFO "HelloDevice: Failed to send %d characters to user\n", error_count);
        return -EFAULT;
    }
}

// Device write
static ssize_t device_write(struct file *filep, const char __user *buffer, size_t len, loff_t *offset) {
    int error_count = 0;
    
    if (len >= sizeof(message))
        len = sizeof(message) - 1;
    
    error_count = copy_from_user(message, buffer, len);
    
    if (error_count == 0) {
        message[len] = '\0';
        message_len = strlen(message);
        printk(KERN_INFO "HelloDevice: Received %zu characters from user\n", len);
        return len;
    } else {
        printk(KERN_INFO "HelloDevice: Failed to receive %d characters from user\n", error_count);
        return -EFAULT;
    }
}

module_init(hello_init);
module_exit(hello_exit);
EOF

# Create Makefile
cat > Makefile << 'EOF'
obj-m += hello_device.o

KDIR := /lib/modules/$(shell uname -r)/build
PWD := $(shell pwd)

all:
	make -C $(KDIR) M=$(PWD) modules

clean:
	make -C $(KDIR) M=$(PWD) clean
EOF

echo "Created hello_device module"
echo "Build with: make"
echo "Install with: sudo insmod hello_device.ko"
```

### 2.2 Building and Testing the Device Driver

```bash
# Create build and test script
cat > test-hello-device.sh << 'EOF'
#!/bin/bash

echo "=== Building and Testing Hello Device Driver ==="

# Build
echo "1. Building module..."
make clean
make

if [ ! -f hello_device.ko ]; then
    echo "Build failed!"
    exit 1
fi

echo -e "\n2. Module info:"
modinfo hello_device.ko

# Load module
echo -e "\n3. Loading module..."
sudo insmod hello_device.ko

# Check if loaded
echo -e "\n4. Module loaded:"
lsmod | grep hello_device

# Check kernel messages
echo -e "\n5. Kernel messages:"
dmesg | tail -10

# Check device file
echo -e "\n6. Device file created:"
ls -l /dev/hello_device

# Test reading from device
echo -e "\n7. Reading from device:"
cat /dev/hello_device

# Test writing to device
echo -e "\n8. Writing to device:"
echo "Hello from user space!" | sudo tee /dev/hello_device

# Read new message
echo -e "\n9. Reading new message:"
cat /dev/hello_device

# Check sysfs entries
echo -e "\n10. Sysfs entries:"
ls -l /sys/class/hello/

# Unload module
echo -e "\n11. Unloading module..."
sudo rmmod hello_device

# Verify removal
echo -e "\n12. Device file removed:"
ls -l /dev/hello_device 2>&1 || echo "Device file correctly removed"

# Check final kernel messages
echo -e "\n13. Final kernel messages:"
dmesg | tail -5

EOF

chmod +x test-hello-device.sh
```

## Part 3: Character Device Driver Implementation

### 3.1 Advanced Character Device

```bash
# Create more advanced character device
cat > adv_chardev.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/cdev.h>
#include <linux/device.h>
#include <linux/uaccess.h>
#include <linux/mutex.h>

#define DEVICE_NAME "adv_char"
#define CLASS_NAME "advchar"
#define BUFFER_SIZE 1024

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Linux Admin Workshop");
MODULE_DESCRIPTION("Advanced Character Device Driver");
MODULE_VERSION("1.0");

static dev_t dev_num;
static struct cdev adv_cdev;
static struct class *adv_class = NULL;
static struct device *adv_device = NULL;

static char device_buffer[BUFFER_SIZE];
static int buffer_pointer = 0;
static DEFINE_MUTEX(device_mutex);

// Statistics
static unsigned long read_count = 0;
static unsigned long write_count = 0;
static unsigned long open_count = 0;

// Function prototypes
static int device_open(struct inode *, struct file *);
static int device_release(struct inode *, struct file *);
static ssize_t device_read(struct file *, char __user *, size_t, loff_t *);
static ssize_t device_write(struct file *, const char __user *, size_t, loff_t *);
static loff_t device_llseek(struct file *, loff_t, int);

static struct file_operations fops = {
    .owner = THIS_MODULE,
    .open = device_open,
    .release = device_release,
    .read = device_read,
    .write = device_write,
    .llseek = device_llseek,
};

static int __init adv_char_init(void) {
    int ret;
    
    printk(KERN_INFO "AdvChar: Initializing\n");
    
    // Allocate device numbers
    ret = alloc_chrdev_region(&dev_num, 0, 1, DEVICE_NAME);
    if (ret < 0) {
        printk(KERN_ALERT "AdvChar: Failed to allocate device number\n");
        return ret;
    }
    printk(KERN_INFO "AdvChar: Major = %d, Minor = %d\n", MAJOR(dev_num), MINOR(dev_num));
    
    // Initialize cdev structure
    cdev_init(&adv_cdev, &fops);
    adv_cdev.owner = THIS_MODULE;
    
    // Add cdev to kernel
    ret = cdev_add(&adv_cdev, dev_num, 1);
    if (ret < 0) {
        unregister_chrdev_region(dev_num, 1);
        printk(KERN_ALERT "AdvChar: Failed to add cdev\n");
        return ret;
    }
    
    // Create device class
    adv_class = class_create(THIS_MODULE, CLASS_NAME);
    if (IS_ERR(adv_class)) {
        cdev_del(&adv_cdev);
        unregister_chrdev_region(dev_num, 1);
        printk(KERN_ALERT "AdvChar: Failed to create class\n");
        return PTR_ERR(adv_class);
    }
    
    // Create device
    adv_device = device_create(adv_class, NULL, dev_num, NULL, DEVICE_NAME);
    if (IS_ERR(adv_device)) {
        class_destroy(adv_class);
        cdev_del(&adv_cdev);
        unregister_chrdev_region(dev_num, 1);
        printk(KERN_ALERT "AdvChar: Failed to create device\n");
        return PTR_ERR(adv_device);
    }
    
    printk(KERN_INFO "AdvChar: Device created successfully\n");
    return 0;
}

static void __exit adv_char_exit(void) {
    device_destroy(adv_class, dev_num);
    class_destroy(adv_class);
    cdev_del(&adv_cdev);
    unregister_chrdev_region(dev_num, 1);
    
    printk(KERN_INFO "AdvChar: Statistics - Opens: %lu, Reads: %lu, Writes: %lu\n",
           open_count, read_count, write_count);
    printk(KERN_INFO "AdvChar: Cleanup complete\n");
}

static int device_open(struct inode *inodep, struct file *filep) {
    if (!mutex_trylock(&device_mutex)) {
        printk(KERN_ALERT "AdvChar: Device busy\n");
        return -EBUSY;
    }
    
    open_count++;
    printk(KERN_INFO "AdvChar: Device opened (count: %lu)\n", open_count);
    return 0;
}

static int device_release(struct inode *inodep, struct file *filep) {
    mutex_unlock(&device_mutex);
    printk(KERN_INFO "AdvChar: Device closed\n");
    return 0;
}

static ssize_t device_read(struct file *filep, char __user *buffer, size_t len, loff_t *offset) {
    int bytes_to_read;
    int bytes_read = 0;
    
    if (*offset >= buffer_pointer)
        return 0;
    
    bytes_to_read = buffer_pointer - *offset;
    if (bytes_to_read > len)
        bytes_to_read = len;
    
    if (copy_to_user(buffer, device_buffer + *offset, bytes_to_read)) {
        return -EFAULT;
    }
    
    *offset += bytes_to_read;
    bytes_read = bytes_to_read;
    read_count++;
    
    printk(KERN_INFO "AdvChar: Read %d bytes (total reads: %lu)\n", bytes_read, read_count);
    return bytes_read;
}

static ssize_t device_write(struct file *filep, const char __user *buffer, size_t len, loff_t *offset) {
    int bytes_to_write;
    
    bytes_to_write = BUFFER_SIZE - *offset;
    if (bytes_to_write > len)
        bytes_to_write = len;
    
    if (bytes_to_write <= 0)
        return -ENOSPC;
    
    if (copy_from_user(device_buffer + *offset, buffer, bytes_to_write)) {
        return -EFAULT;
    }
    
    *offset += bytes_to_write;
    if (*offset > buffer_pointer)
        buffer_pointer = *offset;
    
    write_count++;
    
    printk(KERN_INFO "AdvChar: Wrote %d bytes (total writes: %lu, buffer: %d bytes)\n",
           bytes_to_write, write_count, buffer_pointer);
    return bytes_to_write;
}

static loff_t device_llseek(struct file *filep, loff_t offset, int whence) {
    loff_t new_pos;
    
    switch (whence) {
        case SEEK_SET:
            new_pos = offset;
            break;
        case SEEK_CUR:
            new_pos = filep->f_pos + offset;
            break;
        case SEEK_END:
            new_pos = buffer_pointer + offset;
            break;
        default:
            return -EINVAL;
    }
    
    if (new_pos < 0 || new_pos > BUFFER_SIZE)
        return -EINVAL;
    
    filep->f_pos = new_pos;
    return new_pos;
}

module_init(adv_char_init);
module_exit(adv_char_exit);
EOF

# Create Makefile for advanced driver
cat > Makefile.adv << 'EOF'
obj-m += adv_chardev.o

KDIR := /lib/modules/$(shell uname -r)/build
PWD := $(shell pwd)

all:
	make -C $(KDIR) M=$(PWD) modules

clean:
	make -C $(KDIR) M=$(PWD) clean
EOF

echo "Created advanced character device driver"
```

### 3.2 Testing Advanced Features

```bash
# Create comprehensive test script
cat > test-adv-chardev.sh << 'EOF'
#!/bin/bash

DEV=/dev/adv_char

echo "=== Testing Advanced Character Device ==="

# Build
echo "1. Building module..."
make -f Makefile.adv clean
make -f Makefile.adv

# Load
echo -e "\n2. Loading module..."
sudo insmod adv_chardev.ko

# Check device
echo -e "\n3. Device created:"
ls -l $DEV

# Test basic write
echo -e "\n4. Writing data..."
echo "First line of data" | sudo tee $DEV
echo "Second line of data" | sudo tee -a $DEV
echo "Third line of data" | sudo tee -a $DEV

# Test basic read
echo -e "\n5. Reading data:"
sudo cat $DEV

# Test C program for advanced features
cat > test_device.c << 'CEOF'
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>

int main() {
    int fd;
    char write_buf[100];
    char read_buf[100];
    off_t pos;
    
    // Open device
    fd = open("/dev/adv_char", O_RDWR);
    if (fd < 0) {
        perror("Failed to open device");
        return 1;
    }
    
    // Write data
    sprintf(write_buf, "Test data at position 0\n");
    write(fd, write_buf, strlen(write_buf));
    
    // Seek to beginning
    lseek(fd, 0, SEEK_SET);
    
    // Read data
    int bytes = read(fd, read_buf, sizeof(read_buf));
    read_buf[bytes] = '\0';
    printf("Read %d bytes: %s", bytes, read_buf);
    
    // Seek to position 10
    pos = lseek(fd, 10, SEEK_SET);
    printf("Seeked to position: %ld\n", pos);
    
    // Write at new position
    sprintf(write_buf, "INSERTED");
    write(fd, write_buf, strlen(write_buf));
    
    // Read all
    lseek(fd, 0, SEEK_SET);
    bytes = read(fd, read_buf, sizeof(read_buf));
    read_buf[bytes] = '\0';
    printf("After insertion: %s", read_buf);
    
    close(fd);
    return 0;
}
CEOF

# Compile test program
gcc -o test_device test_device.c

# Run test
echo -e "\n6. Running advanced tests:"
sudo ./test_device

# Check kernel messages
echo -e "\n7. Kernel messages:"
dmesg | tail -15

# Cleanup
echo -e "\n8. Unloading module..."
sudo rmmod adv_chardev

echo -e "\n9. Final kernel statistics:"
dmesg | tail -5

EOF

chmod +x test-adv-chardev.sh
```

## Part 4: Device File Creation and udev

### 4.1 Manual Device File Creation

```bash
# Demonstrate manual device file creation
cat > manual-device-files.sh << 'EOF'
#!/bin/bash

echo "=== Manual Device File Creation ==="

# Create directory for custom devices
sudo mkdir -p /dev/custom

echo "1. Creating character device file manually..."
# mknod: make block or character special files
# mknod NAME TYPE MAJOR MINOR

# Create a character device (major 250, minor 0)
sudo mknod /dev/custom/mychar c 250 0
sudo chmod 666 /dev/custom/mychar

echo "Created: /dev/custom/mychar"
ls -l /dev/custom/mychar

echo -e "\n2. Creating block device file manually..."
sudo mknod /dev/custom/myblock b 251 0
sudo chmod 666 /dev/custom/myblock

echo "Created: /dev/custom/myblock"
ls -l /dev/custom/myblock

echo -e "\n3. Device file details:"
stat /dev/custom/mychar
stat /dev/custom/myblock

echo -e "\n4. Registered devices:"
echo "Character devices:"
cat /proc/devices | grep 250 || echo "Major 250 not registered"

echo -e "\nBlock devices:"
cat /proc/devices | grep 251 || echo "Major 251 not registered"

# Note: These device files won't work without a corresponding driver

echo -e "\n5. Cleanup..."
sudo rm -rf /dev/custom

EOF

chmod +x manual-device-files.sh
./manual-device-files.sh
```

### 4.2 udev Rules for Device Management

```bash
# Create udev rules example
cat > udev-rules-demo.sh << 'EOF'
#!/bin/bash

echo "=== udev Rules Demonstration ==="

echo "1. Current udev rules locations:"
echo "/lib/udev/rules.d/ - System rules"
echo "/etc/udev/rules.d/ - Custom rules (higher priority)"

echo -e "\n2. Sample udev rule for custom device:"
cat << 'RULE'
# /etc/udev/rules.d/99-custom-device.rules

# Rule for hello_device
KERNEL=="hello_device", MODE="0666", GROUP="users"

# Rule for advanced character device
KERNEL=="adv_char", MODE="0666", GROUP="users", SYMLINK+="my_custom_device"

# Rule based on device attributes
SUBSYSTEM=="usb", ATTR{idVendor}=="1234", ATTR{idProduct}=="5678", MODE="0666"

# Run script on device add
KERNEL=="hello_device", ACTION=="add", RUN+="/usr/local/bin/device-notify.sh"

RULE

echo -e "\n3. udev rule syntax:"
cat << 'SYNTAX'
Key Matching:
- KERNEL      - Match kernel device name
- SUBSYSTEM   - Match subsystem
- ATTR{key}   - Match device attribute
- ACTION      - Match action (add, remove, change)

Assignments:
- MODE        - Set permissions
- GROUP       - Set group ownership
- OWNER       - Set owner
- SYMLINK     - Create symbolic link
- RUN         - Execute program

SYNTAX

echo -e "\n4. Testing udev rules:"
echo "udevadm info /dev/sda          # Show device info"
echo "udevadm test /sys/class/...    # Test rules"
echo "udevadm control --reload       # Reload rules"
echo "udevadm trigger                # Trigger events"

echo -e "\n5. Monitoring udev events:"
echo "udevadm monitor               # Watch all events"
echo "udevadm monitor --kernel      # Watch kernel events"
echo "udevadm monitor --subsystem-match=usb  # Watch USB events"

EOF

chmod +x udev-rules-demo.sh
./udev-rules-demo.sh
```

## Part 5: sysfs and Device Information

### 5.1 Exploring sysfs

```bash
# Create sysfs exploration script
cat > explore-sysfs.sh << 'EOF'
#!/bin/bash

echo "=== Exploring sysfs Device Information ==="

echo "1. sysfs structure:"
echo "/sys/class/     - Device classes"
echo "/sys/block/     - Block devices"
echo "/sys/devices/   - Device hierarchy"
echo "/sys/bus/       - Bus types"
echo "/sys/module/    - Kernel modules"

# Explore block devices
echo -e "\n2. Block devices in sysfs:"
ls -l /sys/block/ | head -10

# Show device details
if [ -e /sys/block/sda ]; then
    echo -e "\n3. Details for /dev/sda:"
    echo "Size: $(cat /sys/block/sda/size) blocks"
    echo "Removable: $(cat /sys/block/sda/removable)"
    echo "Device path: $(readlink -f /sys/block/sda/device)"
fi

# Explore character device class
echo -e "\n4. Character device classes:"
ls /sys/class/ | grep -E "tty|mem|input" | head -10

# Show TTY device info
if [ -e /sys/class/tty/tty0 ]; then
    echo -e "\n5. TTY device information:"
    ls -l /sys/class/tty/tty0/
fi

# Device uevent information
echo -e "\n6. Device uevent info (sda):"
if [ -e /sys/block/sda/uevent ]; then
    cat /sys/block/sda/uevent
fi

# PCI devices
echo -e "\n7. PCI devices:"
ls /sys/bus/pci/devices/ | head -5

# USB devices
echo -e "\n8. USB devices:"
if [ -d /sys/bus/usb/devices ]; then
    ls /sys/bus/usb/devices/ | head -5
fi

# Module parameters
echo -e "\n9. Kernel module parameters (example):"
if [ -d /sys/module/bluetooth ]; then
    ls /sys/module/bluetooth/parameters/ 2>/dev/null || echo "No parameters"
fi

EOF

chmod +x explore-sysfs.sh
./explore-sysfs.sh
```

## Challenge Exercises

### Challenge 1: Echo Device Driver

Create a simple echo device driver that stores and returns written data:

**Task:**
1. Create character device driver
2. Implement circular buffer (1KB)
3. Write data stores in buffer
4. Read data retrieves from buffer
5. Handle buffer overflow gracefully

<details>
<summary>Solution Outline</summary>

```c
// Key components:
static char buffer[1024];
static int read_pos = 0;
static int write_pos = 0;
static int data_size = 0;

// In write function:
// - Copy data to buffer[write_pos]
// - Update write_pos (circular)
// - Update data_size

// In read function:
// - Copy data from buffer[read_pos]
// - Update read_pos (circular)
// - Update data_size
```
</details>

### Challenge 2: Device with ioctl

Implement a device driver with ioctl commands:

**Task:**
1. Define custom ioctl commands
2. Implement get/set operations
3. Add reset functionality
4. Return device statistics
5. Create user-space test program

<details>
<summary>Hint</summary>

Use `_IO`, `_IOR`, `_IOW`, `_IOWR` macros to define ioctl commands. Implement `unlocked_ioctl` in file_operations. Use `copy_to_user` and `copy_from_user` for data transfer.
</details>

### Challenge 3: Automatic Device Creation

Create a driver that automatically creates device file:

**Task:**
1. Use dynamic major number allocation
2. Create device class
3. Automatically create /dev entry
4. Add sysfs attributes
5. Create udev rule for permissions

<details>
<summary>Hint</summary>

Use `alloc_chrdev_region()`, `class_create()`, `device_create()`. Add attributes with `device_create_file()` and `DEVICE_ATTR` macro. Test with udevadm.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Understand device driver architecture
- [ ] Identify major and minor numbers
- [ ] Create simple kernel modules
- [ ] Implement basic character device driver
- [ ] Use file_operations structure
- [ ] Manage device registration
- [ ] Create device files manually
- [ ] Write udev rules
- [ ] Navigate sysfs hierarchy
- [ ] Build and test drivers

## Quick Reference

```bash
# Device File Management
mknod NAME TYPE MAJOR MINOR     # Create device file manually
ls -l /dev/                      # List device files
cat /proc/devices                # Show registered devices

# Module Management
insmod module.ko                 # Load module
rmmod module                     # Unload module
lsmod                           # List loaded modules
modinfo module.ko               # Show module information

# Kernel Messages
dmesg                           # Show kernel messages
dmesg -w                        # Watch kernel messages
journalctl -k                   # Kernel logs (systemd)

# udev
udevadm info DEVICE             # Show device info
udevadm monitor                 # Monitor udev events
udevadm trigger                 # Trigger events
udevadm control --reload        # Reload rules

# sysfs
ls /sys/class/                  # Device classes
ls /sys/block/                  # Block devices
cat /sys/class/*/device/uevent  # Device info
```

## Cleanup

```bash
# Unload any loaded modules
sudo rmmod hello_device 2>/dev/null
sudo rmmod adv_chardev 2>/dev/null

# Remove build artifacts
cd ~/driver-dev
make clean 2>/dev/null
make -f Makefile.adv clean 2>/dev/null

# Remove scripts and source
rm -f explore-devices.sh major-minor.sh driver-architecture.sh
rm -f test-hello-device.sh test-adv-chardev.sh
rm -f manual-device-files.sh udev-rules-demo.sh explore-sysfs.sh
rm -f hello_device.c adv_chardev.c test_device.c
rm -f Makefile Makefile.adv
rm -f test_device

cd ~
```

## Additional Resources

- Linux Device Drivers (3rd Edition) by O'Reilly
- Kernel documentation: Documentation/driver-api/
- `man mknod`, `man udev`
- Linux kernel source: drivers/ directory
- sysfs documentation

---

**Next Lab:** [Lab 02: Character Device Drivers](lab02-character-drivers.md)
