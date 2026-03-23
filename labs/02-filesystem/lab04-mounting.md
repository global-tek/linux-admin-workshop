# Lab 04: Mounting and Unmounting Filesystems

## Objective

Learn how to mount and unmount filesystems, understand mount points, work with `/etc/fstab`, and manage removable media and network filesystems.

**Estimated Time**: 60 minutes

---

## Prerequisites

- Completion of previous filesystem labs
- Understanding of filesystem types and block devices
- Access to a Linux system with sudo privileges
- Optional: USB drive or spare partition for practice

---

## Part 1: Understanding Mounted Filesystems

### Exercise 1.1: View Currently Mounted Filesystems

```bash
# Method 1: Using mount command
mount | column -t

# Method 2: Using df (disk free)
df -h

# Method 3: View /proc/mounts
cat /proc/mounts

# Method 4: Using findmnt (tree view)
findmnt

# Method 5: Only show specific filesystem type
mount -t ext4
```

**Question**: How many filesystems are currently mounted on your system?

### Exercise 1.2: Analyze Mount Information

```bash
# View detailed mount information
findmnt --real

# Show only physical devices
findmnt --real --type noautofs,noproc,nosysfs,notmpfs

# View mount options for root filesystem
findmnt -no OPTIONS /

# Check what filesystem type is used for /home
findmnt -no FSTYPE /home
```

**Question**: What mount options are used for your root filesystem?

### Exercise 1.3: Explore Mount Points

```bash
# List all mount points
findmnt -l | awk '{print $1}' | sort

# Find what is mounted on a specific directory
df /var/log

# Check if a directory is a mount point
mountpoint /
mountpoint /home
mountpoint ~/Desktop
```

---

## Part 2: Mounting Filesystems Manually

### Exercise 2.1: Create and Mount a Loop Device

Loop devices let you mount regular files as if they were block devices:

```bash
# Create a directory for practice
mkdir ~/mount-lab
cd ~/mount-lab

# Create a 100MB file
dd if=/dev/zero of=disk.img bs=1M count=100

# Create an ext4 filesystem on it
sudo mkfs.ext4 disk.img

# Create a mount point
sudo mkdir /mnt/loop-test

# Mount the image
sudo mount -o loop disk.img /mnt/loop-test

# Verify the mount
df -h /mnt/loop-test
mount | grep loop-test
```

### Exercise 2.2: Use the Mounted Filesystem

```bash
# Create files on the mounted filesystem
sudo bash -c 'echo "Hello from loop device" > /mnt/loop-test/test.txt'

# View the content
sudo cat /mnt/loop-test/test.txt

# Check disk usage
df -h /mnt/loop-test

# Create more files
sudo bash -c 'for i in {1..5}; do
    echo "File $i" > /mnt/loop-test/file$i.txt
done'

# List files
sudo ls -lh /mnt/loop-test/
```

### Exercise 2.3: Unmount the Filesystem

```bash
# First, make sure you're not in the mount point
cd ~

# Unmount
sudo umount /mnt/loop-test

# Verify it's unmounted
mount | grep loop-test
df -h | grep loop-test
```

**Question**: What happens if you try to unmount while you're in the mounted directory?

---

## Part 3: Mount Options

### Exercise 3.1: Read-Only Mounts

```bash
cd ~/mount-lab

# Mount as read-only
sudo mount -o ro,loop disk.img /mnt/loop-test

# Try to create a file (should fail)
sudo bash -c 'echo "test" > /mnt/loop-test/readonly_test.txt'

# Verify existing files are readable
sudo cat /mnt/loop-test/test.txt

# Check mount options
mount | grep loop-test

# Remount as read-write
sudo mount -o remount,rw /mnt/loop-test

# Now try again
sudo bash -c 'echo "Now it works" > /mnt/loop-test/readonly_test.txt'
sudo cat /mnt/loop-test/readonly_test.txt

# Cleanup
sudo umount /mnt/loop-test
```

### Exercise 3.2: Mount with Specific Permissions

```bash
# Create a FAT32 filesystem (supports uid/gid options)
dd if=/dev/zero of=usb.img bs=1M count=50
sudo mkfs.vfat usb.img

# Mount with specific user ownership
sudo mount -o loop,uid=$(id -u),gid=$(id -g) usb.img /mnt/loop-test

# Create file as regular user (no sudo needed)
echo "User-owned file" > /mnt/loop-test/userfile.txt

# Check ownership
ls -l /mnt/loop-test/

# Cleanup
sudo umount /mnt/loop-test
```

### Exercise 3.3: No-Exec Mount Option

```bash
# Create a test script
sudo mount -o loop disk.img /mnt/loop-test

# Create an executable script
sudo bash -c 'cat > /mnt/loop-test/script.sh << EOF
#!/bin/bash
echo "Script executed successfully"
EOF'

sudo chmod +x /mnt/loop-test/script.sh

# Execute it (should work)
sudo /mnt/loop-test/script.sh

# Remount with noexec
sudo mount -o remount,noexec /mnt/loop-test

# Try to execute again (should fail)
sudo /mnt/loop-test/script.sh

# But you can still read it
sudo cat /mnt/loop-test/script.sh

# Cleanup
sudo umount /mnt/loop-test
```

---

## Part 4: Working with /etc/fstab

### Exercise 4.1: Understanding /etc/fstab Format

```bash
# View the current fstab
cat /etc/fstab

# View with comments removed
grep -v '^#' /etc/fstab | grep -v '^$'
```

The format is: `<device> <mount_point> <type> <options> <dump> <pass>`

Example:
```
UUID=abc-123  /data  ext4  defaults  0  2
```

### Exercise 4.2: Find Device UUIDs

```bash
# Method 1: Using blkid (requires sudo)
sudo blkid

# Method 2: Using lsblk
lsblk -f

# Method 3: Check /dev/disk/by-uuid/
ls -l /dev/disk/by-uuid/

# Get UUID of our loop device
sudo blkid disk.img
```

### Exercise 4.3: Create a Persistent Mount (Simulated)

```bash
# Create a custom fstab for testing (NOT the real /etc/fstab)
cat > ~/mount-lab/test-fstab << 'EOF'
# <device>              <mount_point>      <type>  <options>  <dump> <pass>
/home/$USER/mount-lab/disk.img  /mnt/loop-test  ext4    loop,defaults  0  2
EOF

# View it
cat ~/mount-lab/test-fstab

# Note: In production, you would add this to /etc/fstab
# and then run: sudo mount -a
```

**Exercise**: Explain each field in the fstab entry above.

### Exercise 4.4: Test Mount Options from fstab

```bash
# Test which options would be used
sudo mount -o defaults /mnt/loop-test

# Show active options
findmnt -no OPTIONS /mnt/loop-test

sudo umount /mnt/loop-test
```

---

## Part 5: Troubleshooting Mounts

### Exercise 5.1: Dealing with "Device Busy" Errors

```bash
# Mount the filesystem
sudo mount -o loop disk.img /mnt/loop-test

# Change into the mount point
cd /mnt/loop-test

# Try to unmount (will fail)
sudo umount /mnt/loop-test

# Find what's using it
sudo lsof /mnt/loop-test

# Alternative: use fuser
sudo fuser -m /mnt/loop-test

# See which process
sudo fuser -vm /mnt/loop-test

# Change out of the directory
cd ~

# Now unmount works
sudo umount /mnt/loop-test
```

### Exercise 5.2: Force and Lazy Unmounts

```bash
# Mount again
sudo mount -o loop disk.img /mnt/loop-test
cd /mnt/loop-test

# Lazy unmount (unmounts when no longer busy)
sudo umount -l /mnt/loop-test

# Check - mount point appears unmounted immediately
mount | grep loop-test

# But we can still access files!
ls

# Leave the directory
cd ~

# Now it's truly unmounted
ls /mnt/loop-test
```

**Warning**: Use lazy unmount carefully - it can hide problems!

### Exercise 5.3: Check Filesystem Before Mounting

```bash
# Unmount if mounted
sudo umount /mnt/loop-test 2>/dev/null

# Check filesystem integrity
sudo fsck -n disk.img

# Force check (use on unmounted filesystems only!)
sudo fsck -f disk.img
```

---

## Part 6: Special Filesystems

### Exercise 6.1: tmpfs (RAM-based Filesystem)

```bash
# Create mount point
sudo mkdir /mnt/ramdisk

# Mount tmpfs (size limited to 100MB)
sudo mount -t tmpfs -o size=100M tmpfs /mnt/ramdisk

# Verify
df -h /mnt/ramdisk

# Create files (in RAM!)
sudo bash -c 'for i in {1..10}; do
    echo "File $i in RAM" > /mnt/ramdisk/file$i.txt
done'

# Check it
ls /mnt/ramdisk/

# Check memory usage
free -h

# Unmount
sudo umount /mnt/ramdisk
```

**Question**: What happens to the data in tmpfs after unmounting?

### Exercise 6.2: Bind Mounts

Bind mounts let you make a directory accessible at another location:

```bash
# Create source and target directories
mkdir -p ~/mount-lab/source
mkdir -p ~/mount-lab/target

# Create test files in source
echo "Original file" > ~/mount-lab/source/file.txt

# Create bind mount
sudo mount --bind ~/mount-lab/source ~/mount-lab/target

# View file through the bind mount
cat ~/mount-lab/target/file.txt

# Modify through bind mount
echo "Modified through bind" > ~/mount-lab/target/file.txt

# Check original
cat ~/mount-lab/source/file.txt

# They're the same!
ls -li ~/mount-lab/source/file.txt ~/mount-lab/target/file.txt

# Cleanup
sudo umount ~/mount-lab/target
```

### Exercise 6.3: Mount Subdirectories of Images

```bash
# Create a partition table on our disk image
dd if=/dev/zero of=multi.img bs=1M count=200

# Note: Advanced partitioning would require losetup
# For this exercise, we'll use offset mounting

# Cleanup from exercise
```

---

## Part 7: Mount Automation and Management

### Exercise 7.1: Auto-mounting with systemd

```bash
# View systemd mount units
systemctl list-units --type=mount

# View a specific mount
systemctl status -.mount  # root filesystem

# View mount dependencies
systemctl list-dependencies -.mount
```

### Exercise 7.2: Using autofs (If Installed)

```bash
# Check if autofs is installed
which automount

# If not: sudo apt install autofs (Ubuntu/Debian)

# View autofs configuration
cat /etc/auto.master 2>/dev/null || echo "autofs not configured"
```

### Exercise 7.3: Create Mount Helper Script

```bash
cat > ~/mount-lab/mount-helper.sh << 'EOF'
#!/bin/bash

IMAGE="$1"
MOUNTPOINT="${2:-/mnt/temp}"

if [ -z "$IMAGE" ]; then
    echo "Usage: $0 <image_file> [mount_point]"
    exit 1
fi

if [ ! -f "$IMAGE" ]; then
    echo "Error: $IMAGE not found"
    exit 1
fi

# Create mount point if needed
sudo mkdir -p "$MOUNTPOINT"

# Mount
echo "Mounting $IMAGE on $MOUNTPOINT..."
sudo mount -o loop "$IMAGE" "$MOUNTPOINT"

if [ $? -eq 0 ]; then
    echo "Success!"
    echo "Contents:"
    sudo ls -lh "$MOUNTPOINT"
else
    echo "Mount failed!"
    exit 1
fi
EOF

chmod +x ~/mount-lab/mount-helper.sh

# Test it
~/mount-lab/mount-helper.sh ~/mount-lab/disk.img /mnt/test-mount

# Cleanup
sudo umount /mnt/test-mount
```

---

## Challenge Exercises

### Challenge 1: Mount Manager Script

Create a script that provides a menu for:
- Listing all mounts
- Mounting an image file
- Unmounting by mount point
- Checking what's using a mount point

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

list_mounts() {
    echo "=== Currently Mounted Filesystems ==="
    findmnt --real -o TARGET,SOURCE,FSTYPE,SIZE,USED,AVAIL,USE%
}

mount_image() {
    read -p "Image file path: " image
    read -p "Mount point [/mnt/image]: " mountpoint
    mountpoint=${mountpoint:-/mnt/image}
    
    if [ ! -f "$image" ]; then
        echo "Error: Image file not found"
        return 1
    fi
    
    sudo mkdir -p "$mountpoint"
    sudo mount -o loop "$image" "$mountpoint"
    
    if [ $? -eq 0 ]; then
        echo "Successfully mounted $image on $mountpoint"
        df -h "$mountpoint"
    fi
}

unmount_fs() {
    read -p "Mount point to unmount: " mountpoint
    
    if ! mountpoint -q "$mountpoint"; then
        echo "Error: $mountpoint is not a mount point"
        return 1
    fi
    
    # Check what's using it
    if sudo lsof "$mountpoint" >/dev/null 2>&1; then
        echo "Warning: Mount point is in use:"
        sudo lsof "$mountpoint"
        read -p "Force unmount? (y/n): " force
        if [ "$force" = "y" ]; then
            sudo umount -l "$mountpoint"
        fi
    else
        sudo umount "$mountpoint"
        echo "Unmounted $mountpoint"
    fi
}

check_usage() {
    read -p "Mount point to check: " mountpoint
    
    echo "=== Processes using $mountpoint ==="
    sudo lsof "$mountpoint" || echo "No processes using this mount point"
    
    echo -e "\n=== Users with files open ==="
    sudo fuser -vm "$mountpoint" 2>&1 || echo "None"
}

while true; do
    echo -e "\n=== Mount Manager ==="
    echo "1. List mounts"
    echo "2. Mount image"
    echo "3. Unmount filesystem"
    echo "4. Check mount usage"
    echo "5. Exit"
    read -p "Choice: " choice
    
    case $choice in
        1) list_mounts ;;
        2) mount_image ;;
        3) unmount_fs ;;
        4) check_usage ;;
        5) exit 0 ;;
        *) echo "Invalid choice" ;;
    esac
done
```
</details>

### Challenge 2: Mount Point Monitor

Create a script that monitors mount points and alerts if:
- Filesystem is >90% full
- Mount point becomes unavailable
- Mount options change

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

LOG_FILE="/tmp/mount-monitor.log"

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

check_capacity() {
    while read line; do
        fs=$(echo "$line" | awk '{print $1}')
        mount=$(echo "$line" | awk '{print $6}')
        usage=$(echo "$line" | awk '{print $5}' | tr -d '%')
        
        if [ "$usage" -gt 90 ]; then
            log_msg "WARNING: $mount ($fs) is ${usage}% full!"
        fi
    done < <(df -h | tail -n +2)
}

check_availability() {
    # Read mount points from findmnt
    while read mount; do
        if ! timeout 2 ls "$mount" >/dev/null 2>&1; then
            log_msg "ERROR: Mount point $mount is not responding!"
        fi
    done < <(findmnt --real -lno TARGET)
}

check_mount_options() {
    if [ -f /tmp/mount_options.cache ]; then
        while read line; do
            mount=$(echo "$line" | cut -d: -f1)
            old_opts=$(echo "$line" | cut -d: -f2)
            new_opts=$(findmnt -no OPTIONS "$mount" 2>/dev/null)
            
            if [ "$old_opts" != "$new_opts" ] && [ -n "$new_opts" ]; then
                log_msg "NOTICE: Mount options changed for $mount"
                log_msg "  Old: $old_opts"
                log_msg "  New: $new_opts"
            fi
        done < /tmp/mount_options.cache
    fi
    
    # Update cache
    findmnt --real -lno TARGET,OPTIONS | \
        awk '{print $1":"$2}' > /tmp/mount_options.cache
}

log_msg "Mount monitor started"

while true; do
    check_capacity
    check_availability
    check_mount_options
    sleep 60
done
```
</details>

### Challenge 3: Disk Image Manager

Create a comprehensive disk image management system that can:
- Create formatted disk images
- Mount/unmount images
- Resize images
- Backup/restore image contents

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

IMAGE_DIR="$HOME/disk-images"
MOUNT_BASE="/mnt/images"

create_image() {
    read -p "Image name: " name
    read -p "Size (MB) [100]: " size
    size=${size:-100}
    read -p "Filesystem [ext4]: " fs
    fs=${fs:-ext4}
    
    mkdir -p "$IMAGE_DIR"
    image_path="$IMAGE_DIR/$name.img"
    
    echo "Creating ${size}MB image..."
    dd if=/dev/zero of="$image_path" bs=1M count=$size status=progress
    
    echo "Formatting as $fs..."
    sudo mkfs.$fs "$image_path"
    
    echo "Image created: $image_path"
}

mount_image() {
    images=($(ls "$IMAGE_DIR"/*.img 2>/dev/null))
    
    if [ ${#images[@]} -eq 0 ]; then
        echo "No images found in $IMAGE_DIR"
        return 1
    fi
    
    echo "Available images:"
    for i in "${!images[@]}"; do
        echo "$((i+1)). $(basename ${images[$i]})"
    done
    
    read -p "Select image: " idx
    image="${images[$((idx-1))]}"
    
    mountpoint="$MOUNT_BASE/$(basename "$image" .img)"
    sudo mkdir -p "$mountpoint"
    sudo mount -o loop "$image" "$mountpoint"
    
    echo "Mounted on $mountpoint"
    df -h "$mountpoint"
}

unmount_all() {
    echo "Unmounting all images..."
    for mp in "$MOUNT_BASE"/*; do
        if mountpoint -q "$mp"; then
            sudo umount "$mp"
            echo "Unmounted $mp"
        fi
    done
}

resize_image() {
    read -p "Image name: " name
    image_path="$IMAGE_DIR/$name.img"
    
    if [ ! -f "$image_path" ]; then
        echo "Image not found"
        return 1
    fi
    
    current_size=$(du -m "$image_path" | cut -f1)
    echo "Current size: ${current_size}MB"
    
    read -p "New size (MB): " new_size
    
    dd if=/dev/zero bs=1M count=$((new_size - current_size)) >> "$image_path"
    sudo resize2fs "$image_path"
    
    echo "Image resized to ${new_size}MB"
}

case "${1:-menu}" in
    create) create_image ;;
    mount) mount_image ;;
    unmount) unmount_all ;;
    resize) resize_image ;;
    *)
        echo "Usage: $0 {create|mount|unmount|resize}"
        echo "Or run without arguments for interactive menu"
        ;;
esac
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] List all mounted filesystems with `mount`, `df`, and `findmnt`
- [ ] Mount a filesystem manually with `mount`
- [ ] Unmount a filesystem with `umount`
- [ ] Create and mount loop devices
- [ ] Use mount options: `ro`, `rw`, `noexec`, `remount`
- [ ] Understand the `/etc/fstab` format
- [ ] Find device UUIDs with `blkid` and `lsblk`
- [ ] Troubleshoot "device busy" errors with `lsof` and `fuser`
- [ ] Use lazy unmount when necessary
- [ ] Create and use tmpfs filesystems
- [ ] Create bind mounts
- [ ] Understand the difference between `dump` and `pass` in fstab

---

## Quick Reference

### Viewing Mounts
```bash
mount | column -t                   # All mounted filesystems
df -h                               # Disk usage of mounts
findmnt                             # Tree view of mounts
findmnt /path                       # What's mounted at path
mountpoint /path                    # Check if path is mount point
```

### Mounting
```bash
sudo mount device /mnt/point        # Basic mount
sudo mount -o loop image.img /mnt   # Mount image file
sudo mount -o ro,noexec /dev/sdb1 /mnt  # With options
sudo mount -t ext4 /dev/sdb1 /mnt   # Specify filesystem type
sudo mount -a                       # Mount all in /etc/fstab
```

### Unmounting
```bash
sudo umount /mnt/point              # Basic unmount
sudo umount -f /mnt/point           # Force unmount
sudo umount -l /mnt/point           # Lazy unmount
```

### Troubleshooting
```bash
sudo lsof /mnt/point                # What's using mount
sudo fuser -vm /mnt/point           # Verbose process list
sudo fsck /dev/sdb1                 # Check filesystem
findmnt -l                          # List all mounts flat
```

### Device Information
```bash
sudo blkid                          # List UUIDs
lsblk -f                            # Filesystems and UUIDs
sudo fdisk -l                       # List partitions
```

---

## Cleanup

Remove lab files:

```bash
# Unmount any remaining mounts
sudo umount /mnt/loop-test 2>/dev/null
sudo umount /mnt/ramdisk 2>/dev/null
sudo umount /mnt/test-mount 2>/dev/null

# Remove lab directory
cd ~
rm -rf mount-lab
```

---

## Key Takeaways

1. **Mount** makes a filesystem accessible at a mount point
2. **UUIDs** are more reliable than device names in `/etc/fstab`
3. Use `lsof` or `fuser` to find what's keeping a filesystem busy
4. **tmpfs** provides fast RAM-based storage
5. **Bind mounts** make directories accessible at multiple locations
6. Always unmount filesystems cleanly before system shutdown
7. Lazy unmount (`-l`) should be used sparingly
8. Loop devices let you mount regular files as block devices
9. Mount options control permissions, execution, and read/write access
10. The 6th field in `/etc/fstab` controls `fsck` order

**Next Lab**: [Lab 05 - Disk Usage and Management](lab05-disk-usage.md)
