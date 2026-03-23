# Lab 02: Kernel Modules

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn to work with kernel modules, understand module loading and unloading, create simple kernel modules, explore module dependencies, and manage kernel module parameters.

## Prerequisites
- Completion of Lab 01
- Understanding of C programming
- Root/sudo access
- Kernel headers installed: `sudo apt install linux-headers-$(uname -r)`
- Build tools: `sudo apt install build-essential`

## Part 1: Working with Existing Modules

### 1.1 Listing and Inspecting Modules

```bash
# List all loaded modules
lsmod

# List with more details
lsmod | head -20

# Count loaded modules
lsmod | wc -l

# Module information
modinfo e1000  # Network driver (if available)
modinfo bluetooth
modinfo vboxguest  # VirtualBox (if running in VM)

# Show specific module details
modinfo -F description e1000
modinfo -F author e1000
modinfo -F license e1000
modinfo -F parm e1000

# Find module file
modinfo -F filename e1000

# Module dependencies
modinfo -F depends e1000

# Module parameters
ls /sys/module/*/parameters/
cat /sys/module/printk/parameters/time  # Example parameter
```

**Question:** What information does `lsmod` provide compared to `modinfo`?

### 1.2 Loading and Unloading Modules

```bash
# Load a module (example - may need different module on your system)
sudo modprobe dummy  # Dummy network interface

# Verify loaded
lsmod | grep dummy

# Check dmesg for module messages
dmesg | tail -20

# Module info
modinfo dummy

# Unload module
sudo modprobe -r dummy

# Verify unloaded
lsmod | grep dummy

# Load with parameters
sudo modprobe dummy numdummies=2

# Check created interfaces
ip link show

# Unload
sudo modprobe -r dummy

# Alternative: insmod and rmmod (lower level)
# insmod requires full path and explicit dependencies
# modprobe is preferred (handles dependencies automatically)
```

### 1.3 Module Dependencies

```bash
# Show module dependency tree
lsmod | head -1
lsmod | grep -E "^(bluetooth|btusb)" | awk '{print $1, $4}'

# Detailed dependency information
modprobe --show-depends bluetooth 2>/dev/null || echo "Module not available"

# Module dependency configuration
cat /lib/modules/$(uname -r)/modules.dep | head -10

# Update module dependencies
sudo depmod -a

# Module aliases
cat /lib/modules/$(uname -r)/modules.alias | grep net | head -10
```

## Part 2: Creating Simple Kernel Modules

### 2.1 Hello World Module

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
    printk(KERN_INFO "Hello: Module loaded\n");
    printk(KERN_INFO "Hello: Initializing...\n");
    return 0;  // 0 = success
}

static void __exit hello_exit(void) {
    printk(KERN_INFO "Hello: Module unloaded\n");
    printk(KERN_INFO "Hello: Goodbye!\n");
}

module_init(hello_init);
module_exit(hello_exit);
```

```makefile
# Makefile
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

Build and test:
```bash
# Create directory
mkdir -p ~/kernel-modules/hello
cd ~/kernel-modules/hello

# Create the files above, then build
make

# List generated files
ls -lh
# Should see: hello.ko (kernel object)

# Load module
sudo insmod hello.ko

# Check if loaded
lsmod | grep hello

# View kernel messages
dmesg | tail -5

# Remove module
sudo rmmod hello

# Check messages again
dmesg | tail -5

# Clean build files
make clean
```

### 2.2 Module with Parameters

```c
// param_module.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/moduleparam.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("Module demonstrating parameters");

// Module parameters
static int count = 1;
static char *name = "World";
static int numbers[5] = {1, 2, 3, 4, 5};
static int arr_argc = 0;

// Define parameter permissions (0644 = rw-r--r--)
module_param(count, int, 0644);
MODULE_PARM_DESC(count, "Number of times to print message");

module_param(name, charp, 0644);
MODULE_PARM_DESC(name, "Name to print in message");

module_param_array(numbers, int, &arr_argc, 0644);
MODULE_PARM_DESC(numbers, "Array of numbers");

static int __init param_init(void) {
    int i;
    
    printk(KERN_INFO "ParamModule: Loaded with parameters\n");
    printk(KERN_INFO "ParamModule: count=%d, name=%s\n", count, name);
    
    for (i = 0; i < count && i < 10; i++) {
        printk(KERN_INFO "ParamModule: Hello %s (%d/%d)\n", name, i+1, count);
    }
    
    printk(KERN_INFO "ParamModule: Array has %d elements:\n", arr_argc);
    for (i = 0; i < arr_argc; i++) {
        printk(KERN_INFO "ParamModule:   numbers[%d] = %d\n", i, numbers[i]);
    }
    
    return 0;
}

static void __exit param_exit(void) {
    printk(KERN_INFO "ParamModule: Goodbye %s\n", name);
}

module_init(param_init);
module_exit(param_exit);
```

```makefile
# Makefile
obj-m += param_module.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

Build and test:
```bash
mkdir -p ~/kernel-modules/params
cd ~/kernel-modules/params

# Create files and build
make

# Load with default parameters
sudo insmod param_module.ko
dmesg | tail -10

# Unload
sudo rmmod param_module

# Load with custom parameters
sudo insmod param_module.ko count=3 name=Linux
dmesg | tail -15

# Check parameter values in sysfs
ls /sys/module/param_module/parameters/
cat /sys/module/param_module/parameters/count
cat /sys/module/param_module/parameters/name

# Modify parameter while module is loaded
echo 5 | sudo tee /sys/module/param_module/parameters/count
cat /sys/module/param_module/parameters/count

# Load with array parameter
sudo rmmod param_module
sudo insmod param_module.ko numbers=10,20,30,40,50
dmesg | tail -10

sudo rmmod param_module
make clean
```

### 2.3 Module with Device File

```c
// chardev.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/uaccess.h>

#define DEVICE_NAME "chardev"
#define BUFFER_SIZE 1024

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("Simple character device driver");

static int major_number;
static char message[BUFFER_SIZE] = {0};
static short message_size;
static int times_opened = 0;

// Function prototypes
static int dev_open(struct inode *, struct file *);
static int dev_release(struct inode *, struct file *);
static ssize_t dev_read(struct file *, char __user *, size_t, loff_t *);
static ssize_t dev_write(struct file *, const char __user *, size_t, loff_t *);

static struct file_operations fops = {
    .open = dev_open,
    .read = dev_read,
    .write = dev_write,
    .release = dev_release,
};

static int __init chardev_init(void) {
    major_number = register_chrdev(0, DEVICE_NAME, &fops);
    
    if (major_number < 0) {
        printk(KERN_ALERT "CharDev: Failed to register device\n");
        return major_number;
    }
    
    printk(KERN_INFO "CharDev: Registered with major number %d\n", major_number);
    printk(KERN_INFO "CharDev: Create device: sudo mknod /dev/%s c %d 0\n",
           DEVICE_NAME, major_number);
    
    return 0;
}

static void __exit chardev_exit(void) {
    unregister_chrdev(major_number, DEVICE_NAME);
    printk(KERN_INFO "CharDev: Unregistered device\n");
}

static int dev_open(struct inode *inodep, struct file *filep) {
    times_opened++;
    printk(KERN_INFO "CharDev: Device opened %d time(s)\n", times_opened);
    return 0;
}

static int dev_release(struct inode *inodep, struct file *filep) {
    printk(KERN_INFO "CharDev: Device closed\n");
    return 0;
}

static ssize_t dev_read(struct file *filep, char __user *buffer,
                        size_t len, loff_t *offset) {
    int error_count = 0;
    
    if (*offset >= message_size) {
        return 0;  // EOF
    }
    
    if (*offset + len > message_size) {
        len = message_size - *offset;
    }
    
    error_count = copy_to_user(buffer, message + *offset, len);
    
    if (error_count == 0) {
        printk(KERN_INFO "CharDev: Sent %zu characters\n", len);
        *offset += len;
        return len;
    } else {
        printk(KERN_INFO "CharDev: Failed to send %d characters\n", error_count);
        return -EFAULT;
    }
}

static ssize_t dev_write(struct file *filep, const char __user *buffer,
                         size_t len, loff_t *offset) {
    if (len > BUFFER_SIZE - 1) {
        len = BUFFER_SIZE - 1;
    }
    
    if (copy_from_user(message, buffer, len)) {
        return -EFAULT;
    }
    
    message[len] = '\0';
    message_size = len;
    
    printk(KERN_INFO "CharDev: Received %zu characters: %s\n", len, message);
    return len;
}

module_init(chardev_init);
module_exit(chardev_exit);
```

```makefile
# Makefile
obj-m += chardev.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

Build and test:
```bash
mkdir -p ~/kernel-modules/chardev
cd ~/kernel-modules/chardev

# Build
make

# Load module
sudo insmod chardev.ko

# Check dmesg for major number
dmesg | tail -5

# Create device file (use major number from dmesg)
MAJOR=$(dmesg | grep "CharDev: Registered" | tail -1 | awk '{print $NF}')
sudo mknod /dev/chardev c $MAJOR 0
sudo chmod 666 /dev/chardev

# Test the device
echo "Hello from userspace" > /dev/chardev
cat /dev/chardev

# Check kernel messages
dmesg | tail -10

# Write more data
echo "Testing character device" > /dev/chardev
dd if=/dev/chardev bs=10 count=1 2>/dev/null

# Cleanup
sudo rmmod chardev
sudo rm /dev/chardev
make clean
```

## Part 3: Advanced Module Concepts

### 3.1 Module Symbol Export

```c
// math_module.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

MODULE_LICENSE("GPL");

int add_numbers(int a, int b) {
    return a + b;
}
EXPORT_SYMBOL(add_numbers);  // Export for other modules

int multiply_numbers(int a, int b) {
    return a * b;
}
EXPORT_SYMBOL(multiply_numbers);

static int __init math_init(void) {
    printk(KERN_INFO "MathModule: Loaded\n");
    return 0;
}

static void __exit math_exit(void) {
    printk(KERN_INFO "MathModule: Unloaded\n");
}

module_init(math_init);
module_exit(math_exit);
```

```c
// calc_module.c
#include <linux/init.h>
#include <linux/module.h>
#include <linux/kernel.h>

MODULE_LICENSE("GPL");

// Declare external symbols from math_module
extern int add_numbers(int a, int b);
extern int multiply_numbers(int a, int b);

static int __init calc_init(void) {
    int sum, product;
    
    sum = add_numbers(5, 3);
    product = multiply_numbers(5, 3);
    
    printk(KERN_INFO "CalcModule: 5 + 3 = %d\n", sum);
    printk(KERN_INFO "CalcModule: 5 * 3 = %d\n", product);
    
    return 0;
}

static void __exit calc_exit(void) {
    printk(KERN_INFO "CalcModule: Unloaded\n");
}

module_init(calc_init);
module_exit(calc_exit);
```

```makefile
# Makefile
obj-m += math_module.o calc_module.o

all:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) modules

clean:
	make -C /lib/modules/$(shell uname -r)/build M=$(PWD) clean
```

Build and test:
```bash
mkdir -p ~/kernel-modules/symbols
cd ~/kernel-modules/symbols

# Build both modules
make

# Load math_module first (provides symbols)
sudo insmod math_module.ko

# Load calc_module (uses exported symbols)
sudo insmod calc_module.ko

# Check messages
dmesg | tail -5

# Check module dependencies
lsmod | grep -E "(math_module|calc_module)"

# Unload (must unload dependent module first)
sudo rmmod calc_module
sudo rmmod math_module

# Attempting to load calc_module first will fail
sudo insmod calc_module.ko  # Will fail with unresolved symbols

dmesg | tail -3
make clean
```

### 3.2 Module Information and Debugging

```bash
# Create debug script
cat > module-debug.sh << 'EOF'
#!/bin/bash

MODULE=$1

if [ -z "$MODULE" ]; then
    echo "Usage: $0 <module_name>"
    exit 1
fi

echo "=== Module Information ==="
modinfo $MODULE 2>/dev/null || echo "Module not found"

echo -e "\n=== Module Dependencies ==="
modprobe --show-depends $MODULE 2>/dev/null || echo "N/A"

echo -e "\n=== Module Parameters ==="
if [ -d "/sys/module/$MODULE/parameters" ]; then
    ls -la /sys/module/$MODULE/parameters/
else
    echo "Module not loaded or no parameters"
fi

echo -e "\n=== Recent Kernel Messages ==="
dmesg | grep -i $MODULE | tail -10

echo -e "\n=== Module Usage ==="
lsmod | grep "^$MODULE"
EOF

chmod +x module-debug.sh
```

## Challenge Exercises

### Challenge 1: Proc File Module

Create a kernel module that creates a /proc entry:

**Task:**
1. Create /proc/mymodule entry
2. Reading returns module statistics
3. Writing sets a parameter
4. Clean up on module unload

<details>
<summary>Hint</summary>

Use `proc_create()` and `proc_remove()`. Define `struct file_operations` with read/write functions. Use `copy_to_user()` and `copy_from_user()`.
</details>

### Challenge 2: Timer Module

Implement a module with kernel timer:

**Task:**
1. Start timer when module loads
2. Timer fires every 5 seconds
3. Print message to kernel log
4. Cancel timer on module unload

<details>
<summary>Hint</summary>

Use `timer_setup()`, `mod_timer()`, and `del_timer()`. Timer callback uses `printk()`. Remember to stop timer in exit function.
</details>

### Challenge 3: Linked List Module

Create a module managing a kernel linked list:

**Task:**
1. Maintain a linked list of integers
2. Add entries via module parameter
3. Print list on load
4. Free all entries on unload

<details>
<summary>Hint</summary>

Use kernel's `list.h` API: `struct list_head`, `INIT_LIST_HEAD()`, `list_add()`, `list_for_each_entry()`, `list_del()`.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] List loaded kernel modules
- [ ] Get module information with modinfo
- [ ] Load modules with modprobe and insmod
- [ ] Unload modules with modprobe -r and rmmod
- [ ] Understand module dependencies
- [ ] Write a basic kernel module
- [ ] Use module parameters
- [ ] Export and import module symbols
- [ ] Create a character device driver
- [ ] Debug module loading issues

## Quick Reference

```bash
# Module Management
lsmod                    # List loaded modules
modinfo <module>         # Module information
modprobe <module>        # Load module (with dependencies)
modprobe -r <module>     # Unload module
insmod <path/to/mod.ko>  # Load module (no dependencies)
rmmod <module>           # Unload module
depmod -a                # Update module dependencies

# Module Building
make                     # Build module
make clean               # Clean build files
make install             # Install module (custom)

# Debugging
dmesg                    # Kernel messages
dmesg -w                 # Watch kernel messages
journalctl -k -f         # Follow kernel messages

# Module Locations
/lib/modules/$(uname -r)/             # Installed modules
/sys/module/                          # Loaded module info
/proc/modules                         # Loaded modules list
```

## Cleanup

```bash
cd ~
rm -rf ~/kernel-modules
```

## Additional Resources

- `man lsmod` - List loaded modules
- `man modprobe` - Load/unload modules
- `man modinfo` - Module information
- "Linux Device Drivers" book (free online)
- Linux kernel module programming guide
- Kernel documentation: Documentation/kbuild/modules.txt

---

**Next Lab:** [Lab 03: Kernel Compilation](lab03-kernel-compilation.md)
