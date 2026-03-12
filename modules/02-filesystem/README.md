# Module 02: Linux File System & Directory Structure

## Overview

Understanding the Linux file system hierarchy and structure is fundamental to effective system administration. This module explores how Linux organizes files, the purpose of key directories, filesystem types, mounting, inodes, and links.

**Time to Complete**: 4-6 hours  
**Difficulty**: Beginner  
**Prerequisites**: Module 01 - Linux Basics

---

## Learning Objectives

By the end of this module, you will be able to:

- Navigate and understand the Filesystem Hierarchy Standard (FHS)
- Explain the purpose of major system directories
- Work with different filesystem types (ext4, xfs, tmpfs, etc.)
- Mount and unmount filesystems
- Understand inodes and how Linux tracks files
- Create and work with hard links and symbolic links
- Perform basic disk partitioning and formatting
- Use df, du, and other disk management tools
- Understand file system permissions at the inode level

---

## Table of Contents

1. [Linux Filesystem Hierarchy Standard (FHS)](#1-linux-filesystem-hierarchy-standard-fhs)
2. [Essential System Directories](#2-essential-system-directories)
3. [Filesystem Types](#3-filesystem-types)
4. [Understanding Inodes](#4-understanding-inodes)
5. [Hard Links vs Symbolic Links](#5-hard-links-vs-symbolic-links)
6. [Mounting and Unmounting Filesystems](#6-mounting-and-unmounting-filesystems)
7. [Disk Usage and Management](#7-disk-usage-and-management)
8. [Partitioning Disks](#8-partitioning-disks)
9. [Filesystem Operations](#9-filesystem-operations)
10. [Best Practices](#10-best-practices)

---

## 1. Linux Filesystem Hierarchy Standard (FHS)

### The Everything is a File Philosophy

In Linux, **everything is treated as a file**:
- Regular files (text, binaries, data)
- Directories (special files containing references to other files)
- Devices (hard drives, keyboards, mice are represented as files)
- Sockets (for inter-process communication)
- Pipes (for streaming data between processes)

### The Root Directory

All files and directories in Linux stem from a single root directory: `/`

```
/
├── bin/        # Essential user binaries
├── boot/       # Boot loader files
├── dev/        # Device files
├── etc/        # System configuration
├── home/       # User home directories
├── lib/        # Shared libraries
├── media/      # Removable media mount points
├── mnt/        # Temporary mount points
├── opt/        # Optional software packages
├── proc/       # Virtual filesystem for process info
├── root/       # Root user's home directory
├── run/        # Runtime data
├── sbin/       # System binaries
├── srv/        # Service data
├── sys/        # Virtual filesystem for kernel info
├── tmp/        # Temporary files
├── usr/        # User programs and data
└── var/        # Variable data (logs, caches, etc.)
```

### Absolute vs Relative Paths

**Absolute Path**: Starts from root (`/`)
```bash
/home/username/documents/file.txt
/etc/nginx/nginx.conf
/var/log/syslog
```

**Relative Path**: Starts from current directory
```bash
documents/file.txt        # If you're in /home/username/
../other_user/file.txt    # Parent directory, then subdirectory
./script.sh               # Current directory
```

---

## 2. Essential System Directories

### `/bin` - Essential User Binaries

Contains essential command-line binaries needed by all users:
```bash
ls /bin/
# Examples: bash, cat, cp, mv, ls, grep, mkdir, rm
```

These commands must be available even in single-user mode or when `/usr` is not mounted.

**Try it:**
```bash
which bash  # Usually /bin/bash or /usr/bin/bash
which ls    # Usually /bin/ls
```

---

### `/sbin` - System Binaries

Contains essential system administration binaries:
```bash
ls /sbin/
# Examples: fdisk, fsck, init, reboot, shutdown, iptables
```

These are typically only run by root or system administrators.

**Try it:**
```bash
which fdisk    # /sbin/fdisk
which shutdown # /sbin/shutdown
```

---

### `/etc` - Configuration Files

Contains **all system-wide configuration files**:

```bash
/etc/
├── passwd          # User account information
├── shadow          # Encrypted passwords
├── group           # Group information
├── hostname        # System hostname
├── hosts           # Static hostname-to-IP mappings
├── fstab           # Filesystem mount configuration
├── network/        # Network configuration
├── ssh/            # SSH server configuration
├── nginx/          # Web server configuration
├── apt/            # APT package manager configuration
└── systemd/        # Systemd service configuration
```

**Try it:**
```bash
cat /etc/hostname           # View your system's hostname
cat /etc/os-release         # View OS information
ls -la /etc/ssh/            # SSH configuration
```

---

### `/home` - User Home Directories

Each regular user has a directory here:

```bash
/home/
├── alice/
│   ├── Documents/
│   ├── Downloads/
│   ├── .bashrc         # User's bash configuration
│   └── .ssh/           # User's SSH keys
├── bob/
└── charlie/
```

**Try it:**
```bash
echo $HOME              # Your home directory
cd ~                    # Shortcut to home directory
ls -la ~/               # List all files including hidden
```

---

### `/root` - Root User's Home

The root (superuser) account's home directory. **Not** under `/home/`.

```bash
sudo ls -la /root/
```

⚠️ **Security Note**: Regular users cannot access `/root/` by default.

---

### `/var` - Variable Data

Contains files that are expected to grow or change:

```bash
/var/
├── log/            # System and application logs
├── cache/          # Application cache data
├── tmp/            # Temporary files (persistent across reboots)
├── mail/           # User mailboxes
├── spool/          # Queued tasks (print jobs, cron jobs)
├── lib/            # State information
└── www/            # Web server content
```

**Try it:**
```bash
sudo ls -lh /var/log/           # View system logs
sudo tail /var/log/syslog       # View recent system messages
sudo journalctl -n 20           # View systemd journal
```

---

### `/tmp` - Temporary Files

Temporary storage cleared on reboot (usually):

```bash
# Create temporary files
cd /tmp
echo "test" > mytemp.txt
ls -l /tmp/
```

⚠️ **Note**: Anyone can write to `/tmp/`, but the sticky bit (`t`) prevents users from deleting others' files.

```bash
ls -ld /tmp/
# drwxrwxrwt  (note the 't' at the end)
```

---

### `/usr` - User Programs

Contains the majority of user applications and utilities:

```bash
/usr/
├── bin/            # User commands
├── sbin/           # System administration commands
├── lib/            # Libraries
├── local/          # Locally installed software
├── share/          # Architecture-independent data
└── src/            # Source code
```

**Try it:**
```bash
ls /usr/bin/ | wc -l        # Count binaries
which python3               # Likely in /usr/bin/
which gcc                   # Likely in /usr/bin/
```

---

### `/boot` - Boot Loader Files

Contains files needed to boot the system:

```bash
sudo ls -lh /boot/
# vmlinuz-*     # Linux kernel
# initrd.img-*  # Initial RAM disk
# grub/         # GRUB bootloader configuration
```

---

### `/dev` - Device Files

Contains device files (character and block devices):

```bash
ls -l /dev/
```

**Common devices:**
- `/dev/sda`, `/dev/sdb` - Hard drives (SATA/SCSI)
- `/dev/nvme0n1` - NVMe drives
- `/dev/null` - Bit bucket (discards all data)
- `/dev/zero` - Provides infinite zeros
- `/dev/random`, `/dev/urandom` - Random number generators
- `/dev/tty` - Terminal devices

**Try it:**
```bash
ls -l /dev/sda*             # View disk devices
echo "test" > /dev/null     # Send data to nowhere
head -c 10 /dev/zero        # Read 10 zero bytes
```

---

### `/proc` - Process Information (Virtual Filesystem)

A **virtual filesystem** that doesn't exist on disk. Created in RAM by the kernel.

Contains runtime process and system information:

```bash
ls /proc/
```

**Key files/directories:**
- `/proc/cpuinfo` - CPU information
- `/proc/meminfo` - Memory information
- `/proc/[pid]/` - Information about process with that PID
- `/proc/sys/` - Kernel parameters (tunable)

**Try it:**
```bash
cat /proc/cpuinfo | grep "model name" | head -1
cat /proc/meminfo | grep MemTotal
cat /proc/uptime        # System uptime in seconds
ls /proc/self/          # Information about current process
```

---

### `/sys` - System Information (Virtual Filesystem)

Another virtual filesystem for kernel and device information:

```bash
ls /sys/
```

Provides structured information about:
- Hardware devices
- Kernel modules
- Filesystems
- Device drivers

**Try it:**
```bash
ls /sys/class/net/          # Network interfaces
cat /sys/class/thermal/thermal_zone0/temp  # CPU temperature (if available)
```

---

### `/mnt` and `/media` - Mount Points

**`/mnt/`**: Temporary mount point for filesystems
**`/media/`**: Auto-mounted removable media (USB drives, CDs)

```bash
ls /mnt/
ls /media/
```

---

## 3. Filesystem Types

Linux supports many filesystem types. Each has different features and use cases.

### Common Filesystem Types

| Filesystem | Description | Use Case |
|------------|-------------|----------|
| **ext4** | Fourth Extended Filesystem | Default for most Linux distros, general purpose |
| **xfs** | High-performance journaling filesystem | Large files, high I/O, RHEL/CentOS default |
| **btrfs** | B-tree filesystem with advanced features | Snapshots, compression, subvolumes |
| **tmpfs** | Temporary filesystem in RAM | Fast temporary storage, `/tmp`, `/run` |
| **vfat/FAT32** | Windows-compatible filesystem | USB drives, cross-platform compatibility |
| **ntfs** | Windows NT filesystem | Reading/writing Windows partitions |
| **nfs** | Network File System | Network-attached storage |
| **iso9660** | CD-ROM filesystem | Optical media |

### View Filesystem Types

```bash
# View mounted filesystems and their types
df -T

# Or use mount command
mount | column -t

# View filesystem type of a specific partition
sudo file -s /dev/sda1
```

### ext4 Filesystem (Most Common)

**Features:**
- Journaling (protects against crashes)
- Large file support (up to 16 TB)
- Large partition support (up to 1 EB)
- Backward compatible with ext2/ext3
- Delayed allocation (better performance)

**Check ext4 filesystem:**
```bash
# View ext4 features
sudo tune2fs -l /dev/sda1 | grep features

# View filesystem stats
sudo dumpe2fs /dev/sda1 | head
```

---

## 4. Understanding Inodes

An **inode** (index node) is a data structure that stores metadata about a file.

### What Inodes Store

Each file has an inode that contains:
- File size
- File permissions (read, write, execute)
- Owner (UID) and Group (GID)
- Timestamps (created, modified, accessed)
- Number of hard links
- Pointers to data blocks on disk

**What inodes do NOT store:**
- Filename (stored in directory entry)
- File contents (stored in data blocks)

### View Inode Information

```bash
# Show inode numbers
ls -li

# Example output:
# 1234567 -rw-r--r-- 1 user user 1024 Mar 11 10:00 file.txt
#   ↑
#   Inode number
```

**Detailed inode info:**
```bash
stat filename.txt
```

### Inode Number Uniqueness

- Inode numbers are **unique within a filesystem**
- Different filesystems can have the same inode numbers
- Files on different partitions can share inode numbers (but are different files)

### Inode Exhaustion

You can run out of inodes even if you have disk space!

```bash
# Check inode usage
df -i

# Example:
# Filesystem      Inodes  IUsed   IFree IUse% Mounted on
# /dev/sda1      6000000 150000 5850000    3% /
```

**Testing inode limits:**
```bash
# Create many tiny files (will consume inodes)
mkdir /tmp/inode_test
cd /tmp/inode_test
for i in {1..1000}; do touch file_$i; done
df -i /tmp/inode_test
```

---

## 5. Hard Links vs Symbolic Links

Linux supports two types of links: **hard links** and **symbolic (soft) links**.

### Hard Links

A hard link is an **additional directory entry** for the same inode.

**Characteristics:**
- Points directly to the inode
- Shares the same inode number as the original file
- Cannot link to directories (prevents circular references)
- Cannot cross filesystem boundaries
- Deleting original file doesn't affect hard link

**Create hard link:**
```bash
echo "Hello World" > original.txt
ln original.txt hardlink.txt

# Both files share the same inode
ls -li original.txt hardlink.txt
```

**Diagram:**
```
Directory Entry 1: "original.txt" ──┐
                                    ├──> Inode 12345 ──> Data Blocks
Directory Entry 2: "hardlink.txt" ──┘
```

**Test deletion:**
```bash
rm original.txt
cat hardlink.txt      # Still works! Data preserved
```

### Symbolic Links (Symlinks)

A symlink is a **special file** that contains a path to another file.

**Characteristics:**
- Has its own inode
- Contains path to target file (like a shortcut)
- Can link to directories
- Can cross filesystem boundaries
- Breaking if target is deleted ("broken link")

**Create symbolic link:**
```bash
ln -s /path/to/original.txt symlink.txt

# Different inode numbers
ls -li original.txt symlink.txt
```

**Diagram:**
```
Symlink Inode 67890 ──> "/path/to/original.txt"
Original Inode 12345 ──> Data Blocks
```

**Test deletion:**
```bash
ln -s target.txt mylink
rm target.txt
cat mylink           # Error: No such file or directory (broken link)
ls -l mylink         # Shows in red (broken)
```

### Comparison Table

| Feature | Hard Link | Symbolic Link |
|---------|-----------|---------------|
| Inode | Same as original | Different inode |
| Crosses filesystems | No | Yes |
| Links to directories | No | Yes |
| Breaks when target deleted | No | Yes |
| Overhead | None | Minimal (path string) |
| Use case | Backups, deduplication | Shortcuts, alternate paths |

### Practical Examples

```bash
# Find all hard links to a file
find / -inum $(ls -i file.txt | awk '{print $1}') 2>/dev/null

# Find all symbolic links in a directory
find /etc -type l

# Find broken symbolic links
find /home -xtype l
```

---

## 6. Mounting and Unmounting Filesystems

**Mounting** is the process of making a filesystem accessible at a certain point in the directory tree (mount point).

### View Mounted Filesystems

```bash
# Method 1: mount command
mount | column -t

# Method 2: df command
df -h

# Method 3: /proc/mounts
cat /proc/mounts

# Method 4: findmnt (more readable)
findmnt
```

### Mount a Filesystem

**Syntax:**
```bash
sudo mount [options] <device> <mount_point>
```

**Example: Mount USB drive**
```bash
# Create mount point
sudo mkdir -p /mnt/usb

# Mount the device
sudo mount /dev/sdb1 /mnt/usb

# Verify
df -h | grep usb
ls /mnt/usb
```

**Common mount options:**
```bash
# Read-only mount
sudo mount -o ro /dev/sdb1 /mnt/usb

# Mount with specific filesystem type
sudo mount -t vfat /dev/sdb1 /mnt/usb

# Mount with specific permissions
sudo mount -o uid=1000,gid=1000 /dev/sdb1 /mnt/usb
```

### Unmount a Filesystem

```bash
# Unmount
sudo umount /mnt/usb

# Force unmount (if busy)
sudo umount -f /mnt/usb

# Lazy unmount (unmount when no longer busy)
sudo umount -l /mnt/usb
```

**Check what's using a filesystem:**
```bash
# Find processes using a mount point
sudo lsof /mnt/usb

# Or use fuser
sudo fuser -m /mnt/usb
```

### The `/etc/fstab` File

The `fstab` (filesystem table) contains information about filesystems to mount at boot.

**View fstab:**
```bash
cat /etc/fstab
```

**Format:**
```
<device>  <mount_point>  <type>  <options>  <dump>  <pass>
```

**Example entry:**
```
UUID=1234-5678  /data  ext4  defaults  0  2
```

**Fields explained:**
1. **Device**: UUID, label, or device path
2. **Mount Point**: Where to mount
3. **Type**: Filesystem type (ext4, xfs, etc.)
4. **Options**: Mount options (defaults, ro, rw, etc.)
5. **Dump**: Backup frequency (0 = don't backup)
6. **Pass**: fsck check order (0 = don't check, 1 = root, 2 = others)

**Mount all entries in fstab:**
```bash
sudo mount -a
```

### Using UUIDs (Recommended)

UUIDs (Universally Unique Identifiers) are more reliable than device names:

```bash
# Find UUID of a device
sudo blkid /dev/sda1

# Or use lsblk
lsblk -f
```

**Example fstab with UUID:**
```
UUID=abc123-def4-5678-90ab-cdef12345678  /data  ext4  defaults  0  2
```

---

## 7. Disk Usage and Management

### `df` - Disk Free Space

Shows available disk space on mounted filesystems:

```bash
# Human-readable format
df -h

# Show inode usage
df -i

# Show filesystem type
df -T

# Specific filesystem
df -h /home
```

### `du` - Disk Usage

Shows disk usage of files and directories:

```bash
# Human-readable sizes
du -h filename

# Summary of directory
du -sh /var/log/

# Top-level directories only
du -h --max-depth=1 /var/

# Sort by size
du -h /var/ | sort -h

# Top 10 largest directories
du -h /var/ | sort -rh | head -10
```

### `lsblk` - List Block Devices

Shows block devices in a tree structure:

```bash
lsblk

# Show filesystem type and UUID
lsblk -f

# Show size in bytes
lsblk -b
```

**Example output:**
```
NAME   MAJ:MIN RM   SIZE RO TYPE MOUNTPOINT
sda      8:0    0 238.5G  0 disk 
├─sda1   8:1    0   512M  0 part /boot/efi
├─sda2   8:2    0     1G  0 part /boot
└─sda3   8:3    0   237G  0 part /
```

### Finding Large Files

```bash
# Find files larger than 100MB
find / -type f -size +100M 2>/dev/null

# Find and show sizes
find / -type f -size +100M -exec ls -lh {} \; 2>/dev/null

# Top 20 largest files
find / -type f -exec ls -s {} \; 2>/dev/null | sort -rn | head -20
```

---

## 8. Partitioning Disks

⚠️ **Warning**: Partitioning can destroy data. Practice on virtual machines first!

### View Partitions

```bash
# Using fdisk
sudo fdisk -l

# Using parted
sudo parted -l

# Using lsblk
lsblk
```

### `fdisk` - Partition Table Manipulator

**Interactive partitioning:**
```bash
sudo fdisk /dev/sdb
```

**Common fdisk commands:**
- `m` - Help menu
- `p` - Print partition table
- `n` - Create new partition
- `d` - Delete partition
- `t` - Change partition type
- `w` - Write changes to disk
- `q` - Quit without saving

### `parted` - More Advanced Tool

Supports GPT partition tables:

```bash
# Interactive mode
sudo parted /dev/sdb

# Non-interactive
sudo parted /dev/sdb mklabel gpt
sudo parted /dev/sdb mkpart primary ext4 0% 50%
```

### Creating a Filesystem

After creating a partition, format it:

```bash
# Create ext4 filesystem
sudo mkfs.ext4 /dev/sdb1

# Create XFS filesystem
sudo mkfs.xfs /dev/sdb1

# Create FAT32 filesystem
sudo mkfs.vfat /dev/sdb1

# With label
sudo mkfs.ext4 -L "MyData" /dev/sdb1
```

---

## 9. Filesystem Operations

### Checking Filesystems

```bash
# Check ext4 filesystem (unmount first!)
sudo umount /dev/sdb1
sudo fsck.ext4 /dev/sdb1

# Force check
sudo fsck.ext4 -f /dev/sdb1

# Automatic repair
sudo fsck.ext4 -p /dev/sdb1
```

### Tuning Filesystems

```bash
# View ext4 parameters
sudo tune2fs -l /dev/sda1

# Set mount count before check
sudo tune2fs -c 30 /dev/sda1

# Set reserved blocks percentage
sudo tune2fs -m 1 /dev/sda1

# Add filesystem label
sudo tune2fs -L "RootFS" /dev/sda1
```

### Resizing Filesystems

```bash
# Resize ext4 (offline - unmounted)
sudo resize2fs /dev/sdb1

# Resize to specific size
sudo resize2fs /dev/sdb1 50G

# Resize XFS (online - mounted)
sudo xfs_growfs /mount/point
```

---

## 10. Best Practices

### Directory Organization
✅ Keep user data in `/home`  
✅ Keep system configs in `/etc`  
✅ Keep logs in `/var/log`  
✅ Keep temporary files in `/tmp` or `/var/tmp`  
✅ Install custom software in `/opt` or `/usr/local`

### Mounting
✅ Use UUIDs in `/etc/fstab` instead of device names  
✅ Always unmount before physically removing devices  
✅ Use appropriate mount options (ro, noexec, nosuid)  
✅ Test fstab changes with `sudo mount -a` before rebooting

### Disk Management
✅ Monitor disk usage regularly with `df -h`  
✅ Set up alerts for disk space thresholds (>90%)  
✅ Use separate partitions for `/home`, `/var`, `/tmp`  
✅ Keep filesystem overhead in mind (5% reserved by default on ext4)

### Links
✅ Use hard links for efficient backups  
✅ Use symlinks for flexible path management  
✅ Document symlink targets  
✅ Check for broken symlinks periodically

---

## Hands-On Labs

### Lab 1: Exploring the Filesystem Hierarchy

**Objective**: Navigate and understand the purpose of key directories.

```bash
# 1. List root directory with details
ls -lh /

# 2. Find the size of /var/log
sudo du -sh /var/log

# 3. Count files in /etc
find /etc -type f | wc -l

# 4. View your shell's path
echo $PATH

# 5. Find where 'grep' command is located
which grep
type grep

# 6. List all mounted filesystems
findmnt -t ext4,xfs

# 7. View system information from /proc
cat /proc/cpuinfo | grep "model name" | head -1
cat /proc/meminfo | grep MemTotal
```

---

### Lab 2: Working with Inodes

**Objective**: Understand inodes and their properties.

```bash
# Create test directory
mkdir ~/inode-lab
cd ~/inode-lab

# 1. Create a file and check its inode
echo "Test content" > file1.txt
ls -li file1.txt
stat file1.txt

# 2. Find files with the same inode number
INODE=$(ls -i file1.txt | awk '{print $1}')
find ~ -inum $INODE 2>/dev/null

# 3. Check inode usage on your filesystem
df -i ~

# 4. Create many files and observe inode consumption
mkdir many_files
cd many_files
for i in {1..100}; do
    touch file_$i
done
df -i .

# 5. View inode details
stat file_1
```

**Questions:**
- What information does the inode store?
- How many hard links does file1.txt have?
- What happens to inode count as you create more files?

---

### Lab 3: Hard Links vs Symbolic Links

**Objective**: Practice creating and understanding both link types.

```bash
# Setup
mkdir ~/link-lab
cd ~/link-lab

# 1. Create original file
echo "Original content" > original.txt
cat original.txt

# 2. Create hard link
ln original.txt hardlink.txt
ls -li original.txt hardlink.txt
# Note: Same inode number!

# 3. Modify via hard link
echo "Modified via hardlink" >> hardlink.txt
cat original.txt
# Both files show the change

# 4. Create symbolic link
ln -s original.txt symlink.txt
ls -li original.txt symlink.txt
# Note: Different inode numbers

# 5. View symlink target
readlink symlink.txt
file symlink.txt

# 6. Delete original and observe
rm original.txt
cat hardlink.txt    # Still works
cat symlink.txt     # Broken link!
ls -l symlink.txt   # Shows broken

# 7. Create directory symlink
mkdir target_dir
ln -s target_dir dir_link
ls -ld dir_link

# 8. Find all symlinks in current directory
find . -type l -ls
```

**Challenge:**
- Why can't you create hard links to directories?
- Create a chain of symlinks (A → B → C) and test access

---

### Lab 4: Mounting and Filesystems

**Objective**: Practice mounting and working with different filesystems.

```bash
# 1. View currently mounted filesystems
mount | column -t
df -hT

# 2. Create a file-backed filesystem (loopback device)
cd ~
dd if=/dev/zero of=disk.img bs=1M count=100
ls -lh disk.img

# 3. Create ext4 filesystem on the image
sudo mkfs.ext4 disk.img

# 4. Create mount point
sudo mkdir -p /mnt/test_disk

# 5. Mount the image
sudo mount -o loop disk.img /mnt/test_disk
df -h | grep test_disk

# 6. Create files on the mounted filesystem
sudo touch /mnt/test_disk/testfile.txt
sudo bash -c 'echo "Hello from virtual disk" > /mnt/test_disk/testfile.txt'
cat /mnt/test_disk/testfile.txt

# 7. Check filesystem info
sudo tune2fs -l disk.img | head -20

# 8. Unmount
sudo umount /mnt/test_disk

# 9. Create tmpfs (RAM-based filesystem)
sudo mkdir -p /mnt/ramdisk
sudo mount -t tmpfs -o size=50M tmpfs /mnt/ramdisk
df -h | grep ramdisk

# 10. Test speed difference
time dd if=/dev/zero of=/tmp/regular_test bs=1M count=10
time dd if=/dev/zero of=/mnt/ramdisk/ram_test bs=1M count=10
# Note the speed difference!

# Cleanup
sudo umount /mnt/ramdisk
rm ~/disk.img
```

---

### Lab 5: Disk Usage Analysis

**Objective**: Find what's consuming disk space.

```bash
# 1. Check overall disk usage
df -h

# 2. Find top-level directories by size
sudo du -h --max-depth=1 / 2>/dev/null | sort -rh | head -10

# 3. Find large files in /var
sudo find /var -type f -size +50M -exec ls -lh {} \; 2>/dev/null | awk '{print $9, $5}'

# 4. Analyze /var/log
sudo du -sh /var/log/*  | sort -rh | head -10

# 5. Find duplicate files (same inode)
mkdir ~/dup-test
cd ~/dup-test
echo "data" > file1
ln file1 file2
ls -li
# Both have same inode

# 6. Create a script to monitor disk usage
cat > ~/disk_monitor.sh << 'EOF'
#!/bin/bash
echo "Disk Space Report - $(date)"
echo "================================"
df -h | grep -E '^(/dev/|Filesystem)'
echo ""
echo "Top 5 Directories in /var:"
sudo du -sh /var/* 2>/dev/null | sort -rh | head -5
EOF

chmod +x ~/disk_monitor.sh
~/disk_monitor.sh
```

---

## Knowledge Check

Test your understanding:

1. What is the difference between `/bin` and `/sbin`?
2. Why can't a hard link point to a directory?
3. What information is stored in an inode?
4. What happens to a symbolic link if its target is deleted?
5. What is the purpose of the sticky bit on `/tmp`?
6. How do you find the UUID of a block device?
7. What command shows inode usage instead of disk space?
8. Why is using UUIDs in `/etc/fstab` better than device names?
9. What's the difference between `/tmp` and `/var/tmp`?
10. How can you run out of disk space even with free inodes?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. `/bin` contains essential user commands; `/sbin` contains system administration commands typically requiring root privileges.

2. Directory hard links would allow circular references and break the tree structure, causing infinite loops. Only root can create them on some filesystems for special cases.

3. Inodes store metadata: size, permissions, ownership, timestamps, link count, and pointers to data blocks. NOT the filename or actual data.

4. The symbolic link becomes "broken" - it still exists but points to a non-existent file.

5. The sticky bit (t) prevents users from deleting files they don't own, even though they can write to `/tmp`.

6. Use `sudo blkid /dev/sdX1` or `lsblk -f`

7. `df -i` shows inode usage statistics.

8. Device names (like `/dev/sda1`) can change based on boot order or hardware changes. UUIDs are permanent identifiers.

9. `/tmp` is often cleared on reboot and may be a tmpfs (RAM-based). `/var/tmp` persists across reboots for longer-term temporary files.

10. You can have disk space available but run out of inodes if you create too many small files. Each file needs an inode regardless of size.

</details>

---

## Advanced Challenges

1. **Inode Investigation**: Create a script that finds all files with more than one hard link on your system.

2. **Filesystem Simulator**: Create a loopback device, partition it, create multiple filesystems, and mount them all.

3. **Symlink Chain**: Create a chain of 5 symbolic links and demonstrate what happens when you delete links in the middle vs. the end.

4. **Custom Mount**: Create a custom mount point that uses specific UIDs/GIDs and test permission behavior.

5. **Disk Usage Report**: Write a script that emails you if any filesystem exceeds 80% capacity.

---

## Additional Resources

- [Filesystem Hierarchy Standard (FHS)](https://refspecs.linuxfoundation.org/fhs.shtml)
- `man hier` - Description of the filesystem hierarchy
- `man fstab` - Filesystem table format
- `man mount` - Mount filesystems
- `man ext4` - ext4 filesystem documentation
- [Linux Documentation Project](https://tldp.org/)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Navigate the Linux filesystem hierarchy confidently
- [ ] Explain the purpose of major system directories
- [ ] Understand and work with inodes
- [ ] Create and differentiate between hard and symbolic links
- [ ] Mount and unmount filesystems
- [ ] Edit `/etc/fstab` safely
- [ ] Analyze disk usage with `df` and `du`
- [ ] Understand filesystem types and their use cases
- [ ] Create and format simple partitions
- [ ] Use UUIDs for device identification

---

**Next Module**: [Module 03 - Users & Permissions](../03-users-permissions/README.md)

---

*Last Updated: March 11, 2026*
