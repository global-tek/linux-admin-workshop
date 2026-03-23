# Lab 03: Block Device Drivers

**Estimated Time:** 85 minutes

## Objective
In this lab, you will learn to implement block device drivers, understand block I/O subsystem, work with request queues, implement RAM disk driver, and explore block device operations.

## Prerequisites
- Completion of Labs 01-02
- Understanding of block devices and filesystems
- Kernel headers installed
- Root/sudo access

## Part 1: Block Device Fundamentals

### 1.1 Understanding Block Devices

```bash
# Create block device exploration script
cat > explore-blockdevs.sh << 'EOF'
#!/bin/bash

echo "=== Block Device Exploration ==="

echo "1. Block devices in /dev:"
ls -l /dev | grep "^b" | head -15

echo -e "\n2. Block devices in /sys/block:"
ls -l /sys/block/

echo -e "\n3. Block device information (sda):"
if [ -b /dev/sda ]; then
    echo "Size: $(cat /sys/block/sda/size) sectors"
    echo "Size (bytes): $(cat /sys/block/sda/size | awk '{print $1 * 512}')"
    echo "Queue size: $(cat /sys/block/sda/queue/nr_requests)"
    echo "Scheduler: $(cat /sys/block/sda/queue/scheduler)"
    echo "Read-ahead: $(cat /sys/block/sda/queue/read_ahead_kb) KB"
fi

echo -e "\n4. Partition information:"
cat /proc/partitions

echo -e "\n5. I/O Scheduler information:"
for dev in /sys/block/sd*/queue/scheduler; do
    if [ -f "$dev" ]; then
        echo "$(dirname $(dirname $dev)): $(cat $dev)"
    fi
done | head -5

EOF

chmod +x explore-blockdevs.sh
./explore-blockdevs.sh
```

**Question:** What is the difference between sector size and block size?

### 1.2 Block Device Architecture

```bash
# Create architecture overview
cat > block-architecture.sh << 'EOF'
#!/bin/bash

cat << 'ARCH'
=== Block Device Driver Architecture ===

1. User Space
   applications → system calls (read,write) → Page cache
   
2. VFS (Virtual File System)
   File operations
   
3. Block Layer
   - Generic Block Layer
   - I/O Scheduler (noop, deadline, cfq, mq-deadline)
   - Request Queue
   
4. Block Device Driver
   - Request handler
   - Make request function
   - Device-specific operations
   
5. Hardware - Physical block device

Key Structures:
- struct gendisk: Represents disk
- struct request_queue: I/O request queue
- struct bio: Basic I/O unit
- struct request: Collection of bios

ARCH

EOF

chmod +x block-architecture.sh
./block-architecture.sh
```

## Part 2: Simple RAM Disk Driver

### 2.1 Basic RAM Block Device

```bash
# Create working directory
mkdir -p ~/blockdev-lab
cd ~/blockdev-lab

# Create simple RAM disk driver
cat > simple_ramdisk.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/fs.h>
#include <linux/blkdev.h>
#include <linux/bio.h>
#include <linux/vmalloc.h>

#define DEVICE_NAME "sramdisk"
#define SECTOR_SIZE 512
#define NSECTORS 2048  // 1MB

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Simple RAM Disk");

static int major_num = 0;
static struct gendisk *ramdisk_disk;
static struct request_queue *ramdisk_queue;
static u8 *ramdisk_data;

static blk_qc_t ramdisk_make_request(struct request_queue *q, struct bio *bio) {
    struct bio_vec bvec;
    struct bvec_iter iter;
    sector_t sector = bio->bi_iter.bi_sector;
    void *buffer;
    unsigned long offset;
    size_t len;
    
    if (bio_end_sector(bio) > get_capacity(bio->bi_disk)) {
        bio_io_error(bio);
        return BLK_QC_T_NONE;
    }
    
    bio_for_each_segment(bvec, bio, iter) {
        buffer = kmap_atomic(bvec.bv_page);
        offset = sector * SECTOR_SIZE;
        len = bvec.bv_len;
        
        if (bio_data_dir(bio) == WRITE)
            memcpy(ramdisk_data + offset, buffer + bvec.bv_offset, len);
        else
            memcpy(buffer + bvec.bv_offset, ramdisk_data + offset, len);
        
        kunmap_atomic(buffer);
        sector += len / SECTOR_SIZE;
    }
    
    bio_endio(bio);
    return BLK_QC_T_NONE;
}

static struct block_device_operations ramdisk_ops = {
    .owner = THIS_MODULE,
};

static int __init ramdisk_init(void) {
    ramdisk_data = vmalloc(NSECTORS * SECTOR_SIZE);
    if (!ramdisk_data)
        return -ENOMEM;
    memset(ramdisk_data, 0, NSECTORS * SECTOR_SIZE);
    
    major_num = register_blkdev(0, DEVICE_NAME);
    if (major_num < 0) {
        vfree(ramdisk_data);
        return major_num;
    }
    
    ramdisk_queue = blk_alloc_queue(GFP_KERNEL);
    if (!ramdisk_queue) {
        unregister_blkdev(major_num, DEVICE_NAME);
        vfree(ramdisk_data);
        return -ENOMEM;
    }
    
    blk_queue_make_request(ramdisk_queue, ramdisk_make_request);
    blk_queue_logical_block_size(ramdisk_queue, SECTOR_SIZE);
    
    ramdisk_disk = alloc_disk(1);
    if (!ramdisk_disk) {
        blk_cleanup_queue(ramdisk_queue);
        unregister_blkdev(major_num, DEVICE_NAME);
        vfree(ramdisk_data);
        return -ENOMEM;
    }
    
    ramdisk_disk->major = major_num;
    ramdisk_disk->first_minor = 0;
    ramdisk_disk->fops = &ramdisk_ops;
    ramdisk_disk->queue = ramdisk_queue;
    snprintf(ramdisk_disk->disk_name, 32, "sramdisk");
    set_capacity(ramdisk_disk, NSECTORS);
    
    add_disk(ramdisk_disk);
    printk(KERN_INFO "sramdisk: Device created (%dKB)\n", NSECTORS/2);
    
    return 0;
}

static void __exit ramdisk_exit(void) {
    del_gendisk(ramdisk_disk);
    put_disk(ramdisk_disk);
    blk_cleanup_queue(ramdisk_queue);
    unregister_blkdev(major_num, DEVICE_NAME);
    vfree(ramdisk_data);
    printk(KERN_INFO "sramdisk: Device removed\n");
}

module_init(ramdisk_init);
module_exit(ramdisk_exit);
EOF

# Create Makefile
cat > Makefile << 'EOF'
obj-m += simple_ramdisk.o
KDIR := /lib/modules/$(shell uname -r)/build
all:
	make -C $(KDIR) M=$(PWD) modules
clean:
	make -C $(KDIR) M=$(PWD) clean
EOF

echo "Created simple RAM disk driver"
```

### 2.2 Testing RAM Disk

```bash
# Create test script
cat > test-ramdisk.sh << 'EOF'
#!/bin/bash

echo "=== Testing Simple RAM Disk ==="

make clean && make
sudo insmod simple_ramdisk.ko
sleep 1

ls -l /dev/sramdisk
echo "Test data" | sudo dd of=/dev/sramdisk bs=512 count=1
sudo dd if=/dev/sramdisk bs=512 count=1 2>/dev/null

sudo mkfs.ext4 /dev/sramdisk
sudo mkdir -p /mnt/ramdisk
sudo mount /dev/sramdisk /mnt/ramdisk
echo "RAM disk file" | sudo tee /mnt/ramdisk/test.txt
cat /mnt/ramdisk/test.txt
df -h /mnt/ramdisk

sudo umount /mnt/ramdisk
sudo rmmod simple_ramdisk
EOF

chmod +x test-ramdisk.sh
```

## Part 3: Block Device Monitoring

### 3.1 Block I/O Statistics

```bash
cat > blockdev-info.sh << 'EOF'
#!/bin/bash

DEVICE=${1:-sda}

echo "=== Block Device: /dev/$DEVICE ==="

if [ -d /sys/block/$DEVICE ]; then
    echo "Size: $(cat /sys/block/$DEVICE/size) sectors"
    echo "Scheduler: $(cat /sys/block/$DEVICE/queue/scheduler)"
    echo "Read-ahead: $(cat /sys/block/$DEVICE/queue/read_ahead_kb) KB"
    echo -e "\nI/O Stats:"
    cat /sys/block/$DEVICE/stat
fi

echo -e "\nDevice info:"
blockdev --report /dev/$DEVICE

EOF

chmod +x blockdev-info.sh
./blockdev-info.sh
```

## Challenge Exercises

### Challenge 1: Partitioned RAM Disk

Create RAM disk supporting partitions:

**Task:**
1. Allocate multiple minors
2. Support partition table
3. Test with fdisk

<details>
<summary>Hint</summary>

Use `alloc_disk(16)` for partitions, set GENHD_FL_EXT_DEVT, implement getgeo operation.
</details>

### Challenge 2: Block Device Cache

Implement write-back cache:

**Task:**
1. Add cache layer
2. Delayed writes
3. Flush operation
4. Monitor hit/miss

<details>
<summary>Hint</summary>

Create cache_entry structures with dirty flags, implement cache_lookup(), cache_flush(), use timers for delayed writes.
</details>

### Challenge 3: Performance Testing

Build performance test suite:

**Task:**
1. Sequential read/write tests
2. Random I/O tests
3. Compare schedulers
4. Generate report

<details>
<summary>Hint</summary>

Use dd with various block sizes, fio for advanced testing, test O_DIRECT, measure with different schedulers.
</details>

## Verification Checklist

- [ ] Understand block device architecture
- [ ] Create RAM disk driver
- [ ] Handle block I/O operations
- [ ] Mount filesystem on block device
- [ ] Monitor block statistics
- [ ] Debug block driver issues

## Quick Reference

```bash
# Block Commands
blockdev --report DEVICE
blockdev --getsize64 DEVICE
mkfs.ext4 /dev/device
mount /dev/device /mnt

# Testing
dd if=/dev/zero of=/dev/device bs=4k
dd if=/dev/device of=/dev/null bs=4k
hdparm -tT /dev/device

# Monitoring
iostat -x 1
cat /sys/block/*/stat
```

## Cleanup

```bash
sudo umount /mnt/ramdisk 2>/dev/null
sudo rmmod simple_ramdisk 2>/dev/null
cd ~/blockdev-lab && make clean
```

## Additional Resources

- Linux Device Drivers (Chapter 16)
- Kernel Documentation: Documentation/block/
- `man blockdev`

---

**Next Lab:** [Lab 04: USB Drivers and udev](lab04-usb-udev.md)
