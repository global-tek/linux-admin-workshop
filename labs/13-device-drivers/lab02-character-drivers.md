# Lab 02: Character Device Drivers

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn to implement complete character device drivers, work with ioctl commands, implement poll/select mechanisms, handle multiple devices, and explore advanced character driver techniques.

## Prerequisites
- Completion of Lab 01
- Understanding of C programming and pointers
- Kernel headers installed
- Root/sudo access

## Part 1: Complete Character Device Implementation

### 1.1 Full-Featured Character Driver

```bash
# Create working directory
mkdir -p ~/chardev-lab
cd ~/chardev-lab

# Create comprehensive character device driver
cat > full_chardev.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/cdev.h>
#include <linux/device.h>
#include <linux/uaccess.h>
#include <linux/slab.h>
#include <linux/mutex.h>

#define DEVICE_NAME "fullchar"
#define CLASS_NAME "full"
#define BUFFER_SIZE 4096
#define NUM_DEVICES 1

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Linux Admin Workshop");
MODULE_DESCRIPTION("Full Featured Character Device Driver");
MODULE_VERSION("1.0");

// Device structure
struct char_device {
    struct cdev cdev;
    char *buffer;
    size_t buffer_size;
    size_t data_size;
    struct mutex lock;
    unsigned long access_count;
    dev_t dev_num;
};

static struct char_device *char_dev;
static struct class *char_class;
static dev_t first_dev;

// Function prototypes
static int device_open(struct inode *, struct file *);
static int device_release(struct inode *, struct file *);
static ssize_t device_read(struct file *, char __user *, size_t, loff_t *);
static ssize_t device_write(struct file *, const char __user *, size_t, loff_t *);
static loff_t device_llseek(struct file *, loff_t, int);
static long device_ioctl(struct file *, unsigned int, unsigned long);

// ioctl commands
#define FULLCHAR_IOC_MAGIC 'k'
#define FULLCHAR_IOCRESET _IO(FULLCHAR_IOC_MAGIC, 0)
#define FULLCHAR_IOCGSIZE _IOR(FULLCHAR_IOC_MAGIC, 1, int)
#define FULLCHAR_IOC SSIZE _IOW(FULLCHAR_IOC_MAGIC, 2, int)
#define FULLCHAR_IOCGSTATS _IOR(FULLCHAR_IOC_MAGIC, 3, unsigned long)

static struct file_operations fops = {
    .owner = THIS_MODULE,
    .open = device_open,
    .release = device_release,
    .read = device_read,
    .write = device_write,
    .llseek = device_llseek,
    .unlocked_ioctl = device_ioctl,
};

static int __init fullchar_init(void) {
    int ret;
    
    printk(KERN_INFO "FullChar: Initializing device driver\n");
    
    // Allocate device structure
    char_dev = kzalloc(sizeof(struct char_device), GFP_KERNEL);
    if (!char_dev) {
        printk(KERN_ERR "FullChar: Failed to allocate memory\n");
        return -ENOMEM;
    }
    
    // Allocate buffer
    char_dev->buffer = kzalloc(BUFFER_SIZE, GFP_KERNEL);
    if (!char_dev->buffer) {
        kfree(char_dev);
        printk(KERN_ERR "FullChar: Failed to allocate buffer\n");
        return -ENOMEM;
    }
    
    char_dev->buffer_size = BUFFER_SIZE;
    char_dev->data_size = 0;
    mutex_init(&char_dev->lock);
    
    // Allocate device numbers
    ret = alloc_chrdev_region(&first_dev, 0, NUM_DEVICES, DEVICE_NAME);
    if (ret < 0) {
        printk(KERN_ERR "FullChar: Failed to allocate device numbers\n");
        kfree(char_dev->buffer);
        kfree(char_dev);
        return ret;
    }
    
    char_dev->dev_num = first_dev;
    printk(KERN_INFO "FullChar: Allocated major=%d, minor=%d\n",
           MAJOR(first_dev), MINOR(first_dev));
    
    // Initialize and add cdev
    cdev_init(&char_dev->cdev, &fops);
    char_dev->cdev.owner = THIS_MODULE;
    
    ret = cdev_add(&char_dev->cdev, first_dev, NUM_DEVICES);
    if (ret < 0) {
        printk(KERN_ERR "FullChar: Failed to add cdev\n");
        unregister_chrdev_region(first_dev, NUM_DEVICES);
        kfree(char_dev->buffer);
        kfree(char_dev);
        return ret;
    }
    
    // Create device class
    char_class = class_create(THIS_MODULE, CLASS_NAME);
    if (IS_ERR(char_class)) {
        cdev_del(&char_dev->cdev);
        unregister_chrdev_region(first_dev, NUM_DEVICES);
        kfree(char_dev->buffer);
        kfree(char_dev);
        printk(KERN_ERR "FullChar: Failed to create class\n");
        return PTR_ERR(char_class);
    }
    
    // Create device
    if (IS_ERR(device_create(char_class, NULL, first_dev, NULL, DEVICE_NAME))) {
        class_destroy(char_class);
        cdev_del(&char_dev->cdev);
        unregister_chrdev_region(first_dev, NUM_DEVICES);
        kfree(char_dev->buffer);
        kfree(char_dev);
        printk(KERN_ERR "FullChar: Failed to create device\n");
        return PTR_ERR(char_class);
    }
    
    printk(KERN_INFO "FullChar: Device initialized successfully\n");
    return 0;
}

static void __exit fullchar_exit(void) {
    device_destroy(char_class, first_dev);
    class_destroy(char_class);
    cdev_del(&char_dev->cdev);
    unregister_chrdev_region(first_dev, NUM_DEVICES);
    
    printk(KERN_INFO "FullChar: Total accesses: %lu\n", char_dev->access_count);
    
    kfree(char_dev->buffer);
    kfree(char_dev);
    
    printk(KERN_INFO "FullChar: Device removed\n");
}

static int device_open(struct inode *inodep, struct file *filep) {
    // Store device pointer in private_data
    filep->private_data = char_dev;
    
    if (!mutex_trylock(&char_dev->lock)) {
        printk(KERN_WARNING "FullChar: Device busy\n");
        return -EBUSY;
    }
    
    char_dev->access_count++;
    printk(KERN_INFO "FullChar: Device opened (access #%lu)\n", 
           char_dev->access_count);
    
    return 0;
}

static int device_release(struct inode *inodep, struct file *filep) {
    struct char_device *dev = filep->private_data;
    
    mutex_unlock(&dev->lock);
    printk(KERN_INFO "FullChar: Device closed\n");
    
    return 0;
}

static ssize_t device_read(struct file *filep, char __user *buffer, 
                          size_t len, loff_t *offset) {
    struct char_device *dev = filep->private_data;
    size_t bytes_to_read;
    
    // Check if offset is beyond data
    if (*offset >= dev->data_size)
        return 0;
    
    // Calculate bytes to read
    bytes_to_read = dev->data_size - *offset;
    if (bytes_to_read > len)
        bytes_to_read = len;
    
    // Copy to user space
    if (copy_to_user(buffer, dev->buffer + *offset, bytes_to_read)) {
        printk(KERN_ERR "FullChar: Failed to copy to user\n");
        return -EFAULT;
    }
    
    *offset += bytes_to_read;
    
    printk(KERN_INFO "FullChar: Read %zu bytes at offset %lld\n", 
           bytes_to_read, *offset - bytes_to_read);
    
    return bytes_to_read;
}

static ssize_t device_write(struct file *filep, const char __user *buffer,
                           size_t len, loff_t *offset) {
    struct char_device *dev = filep->private_data;
    size_t bytes_to_write;
    
    // Check if offset is beyond buffer
    if (*offset >= dev->buffer_size)
        return -ENOSPC;
    
    // Calculate bytes to write
    bytes_to_write = dev->buffer_size - *offset;
    if (bytes_to_write > len)
        bytes_to_write = len;
    
    // Copy from user space
    if (copy_from_user(dev->buffer + *offset, buffer, bytes_to_write)) {
        printk(KERN_ERR "FullChar: Failed to copy from user\n");
        return -EFAULT;
    }
    
    *offset += bytes_to_write;
    
    // Update data size if we wrote beyond current data
    if (*offset > dev->data_size)
        dev->data_size = *offset;
    
    printk(KERN_INFO "FullChar: Wrote %zu bytes at offset %lld (total: %zu)\n",
           bytes_to_write, *offset - bytes_to_write, dev->data_size);
    
    return bytes_to_write;
}

static loff_t device_llseek(struct file *filep, loff_t offset, int whence) {
    struct char_device *dev = filep->private_data;
    loff_t new_pos;
    
    switch (whence) {
        case SEEK_SET:
            new_pos = offset;
            break;
        case SEEK_CUR:
            new_pos = filep->f_pos + offset;
            break;
        case SEEK_END:
            new_pos = dev->data_size + offset;
            break;
        default:
            return -EINVAL;
    }
    
    if (new_pos < 0 || new_pos > dev->buffer_size)
        return -EINVAL;
    
    filep->f_pos = new_pos;
    
    printk(KERN_INFO "FullChar: Seeked to position %lld\n", new_pos);
    return new_pos;
}

static long device_ioctl(struct file *filep, unsigned int cmd, unsigned long arg) {
    struct char_device *dev = filep->private_data;
    int ret = 0;
    int size;
    unsigned long stats;
    
    // Check magic number
    if (_IOC_TYPE(cmd) != FULLCHAR_IOC_MAGIC)
        return -ENOTTY;
    
    switch (cmd) {
        case FULLCHAR_IOCRESET:
            printk(KERN_INFO "FullChar: Reset buffer\n");
            memset(dev->buffer, 0, dev->buffer_size);
            dev->data_size = 0;
            filep->f_pos = 0;
            break;
            
        case FULLCHAR_IOCGSIZE:
            size = dev->data_size;
            if (copy_to_user((int __user *)arg, &size, sizeof(size)))
                ret = -EFAULT;
            else
                printk(KERN_INFO "FullChar: Get size: %d\n", size);
            break;
            
        case FULLCHAR_IOCSSIZE:
            if (copy_from_user(&size, (int __user *)arg, sizeof(size))) {
                ret = -EFAULT;
            } else if (size < 0 || size > dev->buffer_size) {
                ret = -EINVAL;
            } else {
                dev->data_size = size;
                printk(KERN_INFO "FullChar: Set size: %d\n", size);
            }
            break;
            
        case FULLCHAR_IOCGSTATS:
            stats = dev->access_count;
            if (copy_to_user((unsigned long __user *)arg, &stats, sizeof(stats)))
                ret = -EFAULT;
            else
                printk(KERN_INFO "FullChar: Get stats: %lu\n", stats);
            break;
            
        default:
            ret = -ENOTTY;
            break;
    }
    
    return ret;
}

module_init(fullchar_init);
module_exit(fullchar_exit);
EOF

# Create Makefile
cat > Makefile << 'EOF'
obj-m += full_chardev.o

KDIR := /lib/modules/$(shell uname -r)/build
PWD := $(shell pwd)

all:
	make -C $(KDIR) M=$(PWD) modules

clean:
	make -C $(KDIR) M=$(PWD) clean

install:
	sudo insmod full_chardev.ko

uninstall:
	sudo rmmod full_chardev

test:
	sudo dmesg | tail -20
EOF

echo "Created full-featured character device driver"
```

### 1.2 User-Space Test Program

```bash
# Create comprehensive test program
cat > test_fullchar.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <string.h>
#include <sys/ioctl.h>

#define DEVICE "/dev/fullchar"

// ioctl commands (must match kernel driver)
#define FULLCHAR_IOC_MAGIC 'k'
#define FULLCHAR_IOCRESET _IO(FULLCHAR_IOC_MAGIC, 0)
#define FULLCHAR_IOCGSIZE _IOR(FULLCHAR_IOC_MAGIC, 1, int)
#define FULLCHAR_IOCSSIZE _IOW(FULLCHAR_IOC_MAGIC, 2, int)
#define FULLCHAR_IOCGSTATS _IOR(FULLCHAR_IOC_MAGIC, 3, unsigned long)

void print_menu() {
    printf("\n=== Character Device Test Menu ===\n");
    printf("1. Write data\n");
    printf("2. Read data\n");
    printf("3. Seek to position\n");
    printf("4. Get buffer size\n");
    printf("5. Set buffer size\n");
    printf("6. Reset buffer\n");
    printf("7. Get statistics\n");
    printf("8. Run automated tests\n");
    printf("0. Exit\n");
    printf("Choice: ");
}

int main() {
    int fd;
    int choice;
    char buffer[1024];
    ssize_t bytes;
    int size;
    unsigned long stats;
    off_t pos;
    
    printf("Opening device %s...\n", DEVICE);
    fd = open(DEVICE, O_RDWR);
    if (fd < 0) {
        perror("Failed to open device");
        return 1;
    }
    
    while (1) {
        print_menu();
        scanf("%d", &choice);
        getchar(); // consume newline
        
        switch (choice) {
            case 0:
                goto cleanup;
                
            case 1: // Write
                printf("Enter data to write: ");
                fgets(buffer, sizeof(buffer), stdin);
                bytes = write(fd, buffer, strlen(buffer));
                if (bytes < 0) {
                    perror("Write failed");
                } else {
                    printf("Wrote %zd bytes\n", bytes);
                }
                break;
                
            case 2: // Read
                printf("Enter number of bytes to read: ");
                scanf("%d", &size);
                getchar();
                
                bytes = read(fd, buffer, size);
                if (bytes < 0) {
                    perror("Read failed");
                } else {
                    buffer[bytes] = '\0';
                    printf("Read %zd bytes: %s\n", bytes, buffer);
                }
                break;
                
            case 3: // Seek
                printf("Enter position: ");
                scanf("%lld", (long long *)&pos);
                getchar();
                
                pos = lseek(fd, pos, SEEK_SET);
                if (pos < 0) {
                    perror("Seek failed");
                } else {
                    printf("Seeked to position %lld\n", (long long)pos);
                }
                break;
                
            case 4: // Get size
                if (ioctl(fd, FULLCHAR_IOCGSIZE, &size) < 0) {
                    perror("ioctl IOCGSIZE failed");
                } else {
                    printf("Buffer size: %d bytes\n", size);
                }
                break;
                
            case 5: // Set size
                printf("Enter new size: ");
                scanf("%d", &size);
                getchar();
                
                if (ioctl(fd, FULLCHAR_IOCSSIZE, &size) < 0) {
                    perror("ioctl IOCSSIZE failed");
                } else {
                    printf("Buffer size set to %d bytes\n", size);
                }
                break;
                
            case 6: // Reset
                if (ioctl(fd, FULLCHAR_IOCRESET) < 0) {
                    perror("ioctl IOCRESET failed");
                } else {
                    printf("Buffer reset\n");
               }
                break;
                
            case 7: // Stats
                if (ioctl(fd, FULLCHAR_IOCGSTATS, &stats) < 0) {
                    perror("ioctl IOCGSTATS failed");
                } else {
                    printf("Access count: %lu\n", stats);
                }
                break;
                
            case 8: // Automated tests
                printf("\nRunning automated tests...\n");
                
                // Test 1: Write and read
                printf("Test 1: Write and read... ");
                lseek(fd, 0, SEEK_SET);
                strcpy(buffer, "Test data\n");
                write(fd, buffer, strlen(buffer));
                lseek(fd, 0, SEEK_SET);
                memset(buffer, 0, sizeof(buffer));
                read(fd, buffer, 10);
                if (strncmp(buffer, "Test data\n", 10) == 0)
                    printf("PASSED\n");
                else
                    printf("FAILED\n");
                
                // Test 2: Seek and write
                printf("Test 2: Seek and write... ");
                lseek(fd, 5, SEEK_SET);
                write(fd, "INSERTED", 8);
                lseek(fd, 0, SEEK_SET);
                read(fd, buffer, 20);
                printf("Result: %s\n", buffer);
                
                // Test 3: Reset
                printf("Test 3: Reset... ");
                ioctl(fd, FULLCHAR_IOCRESET);
                lseek(fd, 0, SEEK_SET);
                bytes = read(fd, buffer, 100);
                if (bytes == 0)
                    printf("PASSED\n");
                else
                    printf("FAILED (read %zd bytes)\n", bytes);
                
                printf("Tests complete\n");
                break;
                
            default:
                printf("Invalid choice\n");
        }
    }
    
cleanup:
    close(fd);
    printf("Device closed\n");
    return 0;
}
EOF

# Compile test program
cat > compile-test.sh << 'EOF'
#!/bin/bash
gcc -o test_fullchar test_fullchar.c
echo "Compiled test_fullchar"
EOF

chmod +x compile-test.sh
./compile-test.sh
```

### 1.3 Build and Test Script

```bash
# Create comprehensive build and test script
cat > build-and-test.sh << 'EOF'
#!/bin/bash

set -e

echo "=== Building Full Character Device Driver ==="

# Clean and build
echo "1. Building kernel module..."
make clean
make

# Check if build successful
if [ ! -f full_chardev.ko ]; then
    echo "Build failed!"
    exit 1
fi

# Show module info
echo -e "\n2. Module information:"
modinfo full_chardev.ko

# Load module
echo -e "\n3. Loading module..."
sudo insmod full_chardev.ko

# Wait for device creation
sleep 1

# Check device file
echo -e "\n4. Device file:"
ls -l /dev/fullchar

# Set permissions
sudo chmod 666 /dev/fullchar

# Run interactive test
echo -e "\n5. Running interactive test..."
echo "Run: ./test_fullchar"

EOF

chmod +x build-and-test.sh
```

## Part 2: Multiple Device Instances

### 2.1 Multi-Device Driver

```bash
# Create driver supporting multiple devices
cat > multi_chardev.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/cdev.h>
#include <linux/device.h>
#include <linux/uaccess.h>
#include <linux/slab.h>
#include <linux/mutex.h>

#define DEVICE_NAME "multichar"
#define CLASS_NAME "multi"
#define NUM_DEVICES 4
#define BUFFER_SIZE 1024

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Multiple Character Devices");

struct multi_device {
    struct cdev cdev;
    char *buffer;
    size_t data_size;
    struct mutex lock;
    int device_id;
};

static struct multi_device *devices[NUM_DEVICES];
static struct class *multi_class;
static dev_t first_dev;

static int device_open(struct inode *inodep, struct file *filep) {
    struct multi_device *dev;
    int minor = MINOR(inodep->i_rdev);
    
    if (minor >= NUM_DEVICES)
        return -ENODEV;
    
    dev = devices[minor];
    filep->private_data = dev;
    
    if (!mutex_trylock(&dev->lock))
        return -EBUSY;
    
    printk(KERN_INFO "MultiChar: Device %d opened\n", dev->device_id);
    return 0;
}

static int device_release(struct inode *inodep, struct file *filep) {
    struct multi_device *dev = filep->private_data;
    mutex_unlock(&dev->lock);
    printk(KERN_INFO "MultiChar: Device %d closed\n", dev->device_id);
    return 0;
}

static ssize_t device_read(struct file *filep, char __user *buffer,
                          size_t len, loff_t *offset) {
    struct multi_device *dev = filep->private_data;
    size_t bytes_to_read;
    
    if (*offset >= dev->data_size)
        return 0;
    
    bytes_to_read = dev->data_size - *offset;
    if (bytes_to_read > len)
        bytes_to_read = len;
    
    if (copy_to_user(buffer, dev->buffer + *offset, bytes_to_read))
        return -EFAULT;
    
    *offset += bytes_to_read;
    
    printk(KERN_INFO "MultiChar: Device %d read %zu bytes\n",
           dev->device_id, bytes_to_read);
    
    return bytes_to_read;
}

static ssize_t device_write(struct file *filep, const char __user *buffer,
                           size_t len, loff_t *offset) {
    struct multi_device *dev = filep->private_data;
    size_t bytes_to_write;
    
    if (*offset >= BUFFER_SIZE)
        return -ENOSPC;
    
    bytes_to_write = BUFFER_SIZE - *offset;
    if (bytes_to_write > len)
        bytes_to_write = len;
    
    if (copy_from_user(dev->buffer + *offset, buffer, bytes_to_write))
        return -EFAULT;
    
    *offset += bytes_to_write;
    if (*offset > dev->data_size)
        dev->data_size = *offset;
    
    printk(KERN_INFO "MultiChar: Device %d wrote %zu bytes\n",
           dev->device_id, bytes_to_write);
    
    return bytes_to_write;
}

static struct file_operations fops = {
    .owner = THIS_MODULE,
    .open = device_open,
    .release = device_release,
    .read = device_read,
    .write = device_write,
};

static int __init multi_init(void) {
    int i, ret;
    
    // Allocate device numbers
    ret = alloc_chrdev_region(&first_dev, 0, NUM_DEVICES, DEVICE_NAME);
    if (ret < 0)
        return ret;
    
    // Create class
    multi_class = class_create(THIS_MODULE, CLASS_NAME);
    if (IS_ERR(multi_class)) {
        unregister_chrdev_region(first_dev, NUM_DEVICES);
        return PTR_ERR(multi_class);
    }
    
    // Create devices
    for (i = 0; i < NUM_DEVICES; i++) {
        devices[i] = kzalloc(sizeof(struct multi_device), GFP_KERNEL);
        if (!devices[i])
            goto fail;
        
        devices[i]->buffer = kzalloc(BUFFER_SIZE, GFP_KERNEL);
        if (!devices[i]->buffer) {
            kfree(devices[i]);
            goto fail;
        }
        
        devices[i]->device_id = i;
        mutex_init(&devices[i]->lock);
        
        cdev_init(&devices[i]->cdev, &fops);
        devices[i]->cdev.owner = THIS_MODULE;
        
        ret = cdev_add(&devices[i]->cdev, MKDEV(MAJOR(first_dev), i), 1);
        if (ret < 0) {
            kfree(devices[i]->buffer);
            kfree(devices[i]);
            goto fail;
        }
        
        device_create(multi_class, NULL, MKDEV(MAJOR(first_dev), i),
                     NULL, "multichar%d", i);
        
        printk(KERN_INFO "MultiChar: Created device %d\n", i);
    }
    
    printk(KERN_INFO "MultiChar: Initialized %d devices\n", NUM_DEVICES);
    return 0;
    
fail:
    while (--i >= 0) {
        device_destroy(multi_class, MKDEV(MAJOR(first_dev), i));
        cdev_del(&devices[i]->cdev);
        kfree(devices[i]->buffer);
        kfree(devices[i]);
    }
    class_destroy(multi_class);
    unregister_chrdev_region(first_dev, NUM_DEVICES);
    return -ENOMEM;
}

static void __exit multi_exit(void) {
    int i;
    
    for (i = 0; i < NUM_DEVICES; i++) {
        device_destroy(multi_class, MKDEV(MAJOR(first_dev), i));
        cdev_del(&devices[i]->cdev);
        kfree(devices[i]->buffer);
        kfree(devices[i]);
    }
    
    class_destroy(multi_class);
    unregister_chrdev_region(first_dev, NUM_DEVICES);
    
    printk(KERN_INFO "MultiChar: Removed %d devices\n", NUM_DEVICES);
}

module_init(multi_init);
module_exit(multi_exit);
EOF

echo "Created multi-device character driver"
```

### 2.2 Test Multiple Devices

```bash
# Create test script for multiple devices
cat > test-multi-devices.sh << 'EOF'
#!/bin/bash

echo "=== Testing Multiple Character Devices ==="

# Build module (if Makefile exists)
echo "1. Building multi-device module..."
cat > Makefile.multi << 'MAKE'
obj-m += multi_chardev.o
KDIR := /lib/modules/$(shell uname -r)/build
PWD := $(shell pwd)
all:
	make -C $(KDIR) M=$(PWD) modules
clean:
	make -C $(KDIR) M=$(PWD) clean
MAKE

make -f Makefile.multi clean
make -f Makefile.multi

# Load module
echo -e "\n2. Loading module..."
sudo insmod multi_chardev.ko

# Wait for device creation
sleep 1

# List created devices
echo -e "\n3. Created devices:"
ls -l /dev/multichar*

# Set permissions
sudo chmod 666 /dev/multichar*

# Test writing to different devices
echo -e "\n4. Writing to each device..."
for i in {0..3}; do
    echo "Data for device $i" | sudo tee /dev/multichar$i > /dev/null
    echo "Wrote to /dev/multichar$i"
done

# Test reading from devices
echo -e "\n5. Reading from each device..."
for i in {0..3}; do
    echo "/dev/multichar$i contains:"
    cat /dev/multichar$i
done

# Test concurrent access
echo -e "\n6. Testing concurrent access..."
(cat /dev/multichar0 > /tmp/test0.txt) &
(cat /dev/multichar1 > /tmp/test1.txt) &
(cat /dev/multichar2 > /tmp/test2.txt) &
(cat /dev/multichar3 > /tmp/test3.txt) &
wait

echo "Concurrent reads complete"

# Check kernel messages
echo -e "\n7. Kernel messages:"
dmesg | tail -20

# Cleanup
echo -e "\n8. Unloading module..."
sudo rmmod multi_chardev

rm -f /tmp/test*.txt

EOF

chmod +x test-multi-devices.sh
```

## Part 3: Poll and Select Support

### 3.1 Device with Poll/Select

```bash
# Create driver with poll support
cat > poll_chardev.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/cdev.h>
#include <linux/device.h>
#include <linux/uaccess.h>
#include <linux/slab.h>
#include <linux/poll.h>
#include <linux/wait.h>

#define DEVICE_NAME "pollchar"
#define BUFFER_SIZE 1024

MODULE_LICENSE("GPL");

struct poll_device {
    struct cdev cdev;
    char *buffer;
    size_t data_size;
    wait_queue_head_t read_queue;
    wait_queue_head_t write_queue;
    spinlock_t lock;
};

static struct poll_device *poll_dev;
static struct class *poll_class;
static dev_t dev_num;

static int device_open(struct inode *inodep, struct file *filep) {
    filep->private_data = poll_dev;
    return 0;
}

static int device_release(struct inode *inodep, struct file *filep) {
    return 0;
}

static ssize_t device_read(struct file *filep, char __user *buffer,
                          size_t len, loff_t *offset) {
    struct poll_device *dev = filep->private_data;
    unsigned long flags;
    size_t bytes_to_read;
    
    // Wait for data if none available
    if (wait_event_interruptible(dev->read_queue, dev->data_size > 0))
        return -ERESTARTSYS;
    
    spin_lock_irqsave(&dev->lock, flags);
    
    bytes_to_read = dev->data_size;
    if (bytes_to_read > len)
        bytes_to_read = len;
    
    if (copy_to_user(buffer, dev->buffer, bytes_to_read)) {
        spin_unlock_irqrestore(&dev->lock, flags);
        return -EFAULT;
    }
    
    // Move remaining data to beginning
    memmove(dev->buffer, dev->buffer + bytes_to_read, 
            dev->data_size - bytes_to_read);
    dev->data_size -= bytes_to_read;
    
    spin_unlock_irqrestore(&dev->lock, flags);
    
    // Wake up writers
    wake_up_interruptible(&dev->write_queue);
    
    return bytes_to_read;
}

static ssize_t device_write(struct file *filep, const char __user *buffer,
                           size_t len, loff_t *offset) {
    struct poll_device *dev = filep->private_data;
    unsigned long flags;
    size_t bytes_to_write;
    
    // Wait for space if buffer full
    if (wait_event_interruptible(dev->write_queue, 
                                dev->data_size < BUFFER_SIZE))
        return -ERESTARTSYS;
    
    spin_lock_irqsave(&dev->lock, flags);
    
    bytes_to_write = BUFFER_SIZE - dev->data_size;
    if (bytes_to_write > len)
        bytes_to_write = len;
    
    if (copy_from_user(dev->buffer + dev->data_size, buffer, bytes_to_write)) {
        spin_unlock_irqrestore(&dev->lock, flags);
        return -EFAULT;
    }
    
    dev->data_size += bytes_to_write;
    
    spin_unlock_irqrestore(&dev->lock, flags);
    
    // Wake up readers
    wake_up_interruptible(&dev->read_queue);
    
    return bytes_to_write;
}

static unsigned int device_poll(struct file *filep, poll_table *wait) {
    struct poll_device *dev = filep->private_data;
    unsigned int mask = 0;
    unsigned long flags;
    
    poll_wait(filep, &dev->read_queue, wait);
    poll_wait(filep, &dev->write_queue, wait);
    
    spin_lock_irqsave(&dev->lock, flags);
    
    if (dev->data_size > 0)
        mask |= POLLIN | POLLRDNORM;  // Readable
    
    if (dev->data_size < BUFFER_SIZE)
        mask |= POLLOUT | POLLWRNORM;  // Writable
    
    spin_unlock_irqrestore(&dev->lock, flags);
    
    return mask;
}

static struct file_operations fops = {
    .owner = THIS_MODULE,
    .open = device_open,
    .release = device_release,
    .read = device_read,
    .write = device_write,
    .poll = device_poll,
};

static int __init poll_init(void) {
    int ret;
    
    poll_dev = kzalloc(sizeof(struct poll_device), GFP_KERNEL);
    if (!poll_dev)
        return -ENOMEM;
    
    poll_dev->buffer = kzalloc(BUFFER_SIZE, GFP_KERNEL);
    if (!poll_dev->buffer) {
        kfree(poll_dev);
        return -ENOMEM;
    }
    
    init_waitqueue_head(&poll_dev->read_queue);
    init_waitqueue_head(&poll_dev->write_queue);
    spin_lock_init(&poll_dev->lock);
    
    ret = alloc_chrdev_region(&dev_num, 0, 1, DEVICE_NAME);
    if (ret < 0) {
        kfree(poll_dev->buffer);
        kfree(poll_dev);
        return ret;
    }
    
    cdev_init(&poll_dev->cdev, &fops);
    poll_dev->cdev.owner = THIS_MODULE;
    
    ret = cdev_add(&poll_dev->cdev, dev_num, 1);
    if (ret < 0) {
        unregister_chrdev_region(dev_num, 1);
        kfree(poll_dev->buffer);
        kfree(poll_dev);
        return ret;
    }
    
    poll_class = class_create(THIS_MODULE, "poll");
    if (IS_ERR(poll_class)) {
        cdev_del(&poll_dev->cdev);
        unregister_chrdev_region(dev_num, 1);
        kfree(poll_dev->buffer);
        kfree(poll_dev);
        return PTR_ERR(poll_class);
    }
    
    device_create(poll_class, NULL, dev_num, NULL, DEVICE_NAME);
    
    printk(KERN_INFO "PollChar: Device initialized\n");
    return 0;
}

static void __exit poll_exit(void) {
    device_destroy(poll_class, dev_num);
    class_destroy(poll_class);
    cdev_del(&poll_dev->cdev);
    unregister_chrdev_region(dev_num, 1);
    kfree(poll_dev->buffer);
    kfree(poll_dev);
    
    printk(KERN_INFO "PollChar: Device removed\n");
}

module_init(poll_init);
module_exit(poll_exit);
EOF

echo "Created poll/select character device"
```

### 3.2 Test Poll/Select

```bash
# Create test program for poll
cat > test_poll.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <poll.h>
#include <string.h>

#define DEVICE "/dev/pollchar"

int main() {
    int fd;
    struct pollfd pfd;
    char buffer[256];
    int ret;
    
    fd = open(DEVICE, O_RDWR | O_NONBLOCK);
    if (fd < 0) {
        perror("Failed to open device");
        return 1;
    }
    
    pfd.fd = fd;
    pfd.events = POLLIN | POLLOUT;
    
    printf("Monitoring device with poll()...\n");
    printf("Write some data to the device from another terminal:\n");
    printf("  echo 'test data' > %s\n\n", DEVICE);
    
    while (1) {
        ret = poll(&pfd, 1, 5000);  // 5 second timeout
        
        if (ret < 0) {
            perror("poll failed");
            break;
        } else if (ret == 0) {
            printf("Poll timeout - still waiting for data...\n");
            continue;
        }
        
        if (pfd.revents & POLLIN) {
            printf("Device is readable!\n");
            ret = read(fd, buffer, sizeof(buffer)-1);
            if (ret > 0) {
                buffer[ret] = '\0';
                printf("Read: %s\n", buffer);
            }
        }
        
        if (pfd.revents & POLLOUT) {
            printf("Device is writable\n");
        }
        
        printf("\nWaiting for more data (Ctrl+C to exit)...\n");
    }
    
    close(fd);
    return 0;
}
EOF

# Compile poll test
gcc -o test_poll test_poll.c
echo "Compiled test_poll"
```

## Challenge Exercises

### Challenge 1: Ring Buffer Device

Implement a character device with circular/ring buffer:

**Task:**
1. Create circular buffer in kernel
2. Handle wrap-around correctly
3. Support concurrent readers/writers
4. Implement FIFO behavior
5. Add buffer status ioctl

<details>
<summary>Hint</summary>

Use separate read/write pointers, track buffer full/empty states, use spinlocks for synchronization, implement modulo arithmetic for wrap-around.
</details>

### Challenge 2: Character Device with Async I/O

Implement a device with asynchronous I/O support:

**Task:**
1. Implement fasync file operation
2. Send SIGIO signals
3. Support F_SETOWN fcntl
4. Test with signal handlers
5. Handle async notifications properly

<details>
<summary>Solution Outline</summary>

```c
// In device structure:
struct fasync_struct *async_queue;

// In file_operations:
.fasync = device_fasync,

// Implementation:
static int device_fasync(int fd, struct file *filp, int mode) {
    return fasync_helper(fd, filp, mode, &dev->async_queue);
}

// When data available:
if (dev->async_queue)
    kill_fasync(&dev->async_queue, SIGIO, POLL_IN);
```
</details>

### Challenge 3: Procfs/Sysfs Integration

Add procfs and sysfs interfaces to character device:

**Task:**
1. Create /proc entry for statistics
2. Add sysfs attributes for config
3. Implement show/store functions
4. Make runtime configurable
5. Add debugging interface

<details>
<summary>Hint</summary>

Use `proc_create()`, `DEVICE_ATTR()`, implement attribute show/store functions, use `device_create_file()` to add to sysfs.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Implement complete character device driver
- [ ] Use multiple device instances
- [ ] Implement ioctl commands
- [ ] Add seek (llseek) support
- [ ] Implement poll/select
- [ ] Handle concurrent access
- [ ] Use wait queues
- [ ] Create user-space test programs
- [ ] Debug driver issues
- [ ] Understand file_operations structure

## Quick Reference

```bash
# Build and Load
make                                    # Build module
sudo insmod module.ko                   # Load module
sudo rmmod module                       # Unload module

# Device Testing  
echo "data" > /dev/device              # Write to device
cat /dev/device                         # Read from device
dd if=/dev/device of=file bs=1 count=10 # Read specific bytes

# ioctl Testing
# Use custom C program with ioctl() calls

# Debugging
dmesg | tail                           # Kernel messages
strace ./program                       # Trace system calls
cat /proc/devices                      # List devices

# Multiple Devices
ls -l /dev/device*                     # List all device files
```

## Cleanup

```bash
# Unload all modules
sudo rmmod full_chardev 2>/dev/null
sudo rmmod multi_chardev 2>/dev/null
sudo rmmod poll_chardev 2>/dev/null

# Clean build artifacts
cd ~/chardev-lab
make clean 2>/dev/null
make -f Makefile.multi clean 2>/dev/null

# Remove compiled programs
rm -f test_fullchar test_poll

# Remove source files if desired
# rm -f *.c *.sh Makefile*
```

## Additional Resources

- Linux Device Drivers (LDD3)
- Kernel Documentation: Documentation/driver-api/
- `man ioctl`, `man poll`
- Kernel source: drivers/char/

---

**Next Lab:** [Lab 03: Block Device Drivers](lab03-block-drivers.md)
