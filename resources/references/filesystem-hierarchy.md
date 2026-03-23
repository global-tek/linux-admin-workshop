# Linux File System Hierarchy Reference

## Standard Directory Structure

The Filesystem Hierarchy Standard (FHS) defines the directory structure and directory contents in Linux distributions.

---

## Root Directory: `/`

The root directory - the top of the filesystem hierarchy. Everything starts here.

---

## `/bin` - Essential User Binaries

**Purpose**: Essential command binaries needed in single-user mode and for all users

**Contents**:
- Basic shell commands: `ls`, `cp`, `mv`, `rm`, `mkdir`
- Text utilities: `cat`, `grep`, `sed`
- File utilities: `chmod`, `chown`
- Network utilities: `ping`, `hostname`

**Notes**:
- Must be available to boot the system
- No subdirectories
- Often symlinked to `/usr/bin` on modern systems

**Examples**:
```bash
/bin/bash              # Bourne Again Shell
/bin/ls                # List directory contents
/bin/cat               # Concatenate files
/bin/grep              # Pattern matching
```

---

## `/sbin` - System Binaries

**Purpose**: Essential system binaries for system administration

**Contents**:
- System management: `init`, `shutdown`, `reboot`
- Filesystem tools: `fsck`, `mkfs`, `mount`
- Network configuration: `ifconfig`, `route`, `iptables`

**Access**: Typically requires root privileges

**Examples**:
```bash
/sbin/init             # System initialization
/sbin/shutdown         # Shut down system
/sbin/fsck             # File system check
/sbin/iptables         # Firewall management
```

---

## `/etc` - Configuration Files

**Purpose**: System-wide configuration files and scripts

**Key Subdirectories**:
- `/etc/network/` - Network configuration
- `/etc/systemd/` - Systemd configuration
- `/etc/ssh/` - SSH configuration
- `/etc/apache2/` or `/etc/httpd/` - Web server config

**Important Files**:
```bash
/etc/passwd            # User account information
/etc/shadow            # Encrypted passwords
/etc/group             # Group information
/etc/fstab             # Filesystem mount table
/etc/hosts             # Static hostname to IP mappings
/etc/resolv.conf       # DNS resolver configuration
/etc/hostname          # System hostname
/etc/sudoers           # Sudo configuration
```

**Notes**:
- Text-based configuration
- Generally requires root to modify
- Backup this directory regularly

---

## `/home` - User Home Directories

**Purpose**: Personal directories for users

**Structure**:
```
/home/
├── user1/
│   ├── Documents/
│   ├── Downloads/
│   ├── .bashrc
│   └── .ssh/
└── user2/
    └── ...
```

**Notes**:
- Each user has a subdirectory
- Contains user-specific configuration files (dotfiles)
- Personal data and documents
- Often on separate partition for easier backups/upgrades

---

## `/root` - Root User Home

**Purpose**: Home directory for root user

**Notes**:
- Separate from `/home` for security and reliability
- Available even if `/home` is on separate partition
- Contains root's configuration files

---

## `/var` - Variable Data

**Purpose**: Files that are expected to grow and change

**Key Subdirectories**:

### `/var/log` - Log Files
```bash
/var/log/syslog        # System log
/var/log/auth.log      # Authentication log
/var/log/kern.log      # Kernel log
/var/log/apache2/      # Web server logs
/var/log/mysql/        # Database logs
```

### `/var/cache` - Application Cache
- Temporary storage that persists across reboots
- Can be deleted without data loss

### `/var/spool` - Spool Directories
- Print queues
- Mail queues
- Cron jobs

### `/var/tmp` - Temporary Files
- Persists across reboots (unlike `/tmp`)
- Not cleaned automatically

### `/var/lib` - Variable State Information
```bash
/var/lib/mysql/        # MySQL databases
/var/lib/postgresql/   # PostgreSQL databases
/var/lib/docker/       # Docker data
```

**Notes**:
- Often on separate partition
- Requires regular monitoring for disk space
- Important for backups (especially `/var/lib`)

---

## `/tmp` - Temporary Files

**Purpose**: Temporary files created by applications

**Characteristics**:
- Cleared on reboot
- Any user can write
- World-readable but with sticky bit (only owner can delete their files)
- Often mounted as tmpfs (RAM-based)

**Mount Options**: Common to mount with `noexec`, `nosuid`, `nodev` for security

**Example**:
```bash
ls -ld /tmp
drwxrwxrwt 12 root root 4096 Mar 12 10:00 /tmp
```

---

## `/usr` - User Binaries & Read-Only Data

**Purpose**: Secondary hierarchy for read-only user data

**Structure**:

### `/usr/bin` - User Commands
- Most user programs
- Non-essential for single-user mode

### `/usr/sbin` - System Administration Binaries
- Non-essential system administration programs

### `/usr/lib` - Libraries
- Shared libraries for binaries in `/usr/bin` and `/usr/sbin`

### `/usr/local` - Locally Installed Software
```
/usr/local/
├── bin/           # Custom binaries
├── lib/           # Custom libraries
├── share/         # Shared data
└── etc/           # Local configuration
```

### `/usr/share` - Architecture-Independent Data
```bash
/usr/share/doc/    # Documentation
/usr/share/man/    # Manual pages
/usr/share/info/   # GNU Info documents
/usr/share/icons/  # Icon files
```

**Notes**:
- Often the largest directory
- Should be mountable read-only
- Contains most applications

---

## `/opt` - Optional/Add-on Software

**Purpose**: Add-on software packages and third-party applications

**Structure**:
```
/opt/
├── google/
│   └── chrome/
├── lampp/
└── custom-app/
```

**Use Cases**:
- Commercial software
- Large software packages
- Self-contained applications

**Notes**:
- Each package in its own subdirectory
- Alternative to `/usr/local` for large applications

---

## `/boot` - Boot Loader Files

**Purpose**: Files needed for system boot

**Contents**:
```bash
/boot/vmlinuz-*        # Linux kernel
/boot/initrd.img-*     # Initial RAM disk
/boot/grub/            # GRUB bootloader files
/boot/config-*         # Kernel configuration
/boot/System.map-*     # Kernel symbol table
```

**Notes**:
- Often on separate partition (especially for encryption)
- Critical for system boot
- Handle with care!

---

## `/dev` - Device Files

**Purpose**: Device files (hardware and virtual devices)

**Types**:
- **Block devices**: Hard drives, USB drives (`/dev/sda`, `/dev/nvme0n1`)
- **Character devices**: Terminals, serial ports (`/dev/tty`)
- **Pseudo devices**: `/dev/null`, `/dev/zero`, `/dev/random`

**Examples**:
```bash
/dev/sda               # First SATA drive
/dev/sda1              # First partition on /dev/sda
/dev/null              # Null device (discards all writes)
/dev/zero              # Provides infinite stream of zeros
/dev/random            # Random number generator
/dev/tty               # Current terminal
```

**Notes**:
- Managed by `udev`
- Created dynamically as devices are detected

---

## `/proc` - Process Information

**Purpose**: Virtual filesystem providing process and kernel information

**Structure**:
```bash
/proc/[pid]/           # Process-specific information
├── cmdline            # Command line
├── environ            # Environment variables
├── fd/                # File descriptors
├── maps               # Memory mappings
└── status             # Process status

/proc/cpuinfo          # CPU information
/proc/meminfo          # Memory information
/proc/version          # Kernel version
/proc/sys/             # Kernel parameters (tunable via sysctl)
```

**Usage**:
```bash
cat /proc/cpuinfo           # View CPU info
cat /proc/meminfo           # View memory info
ls /proc/[pid]/fd/          # View open file descriptors for process
```

**Notes**:
- Virtual filesystem (doesn't exist on disk)
- Dynamic content
- Read-only for most files
- Some files under `/proc/sys/` are writable (for tuning)

---

## `/sys` - Kernel & Device Information

**Purpose**: Virtual filesystem providing kernel and device information

**Contents**:
- Device information
- Kernel modules
- Power management
- Hardware configuration

**Use Cases**:
```bash
/sys/class/net/eth0/   # Network interface info
/sys/class/block/      # Block devices
/sys/devices/          # Device hierarchy
/sys/module/           # Loaded kernel modules
```

**Notes**:
- Virtual filesystem (since kernel 2.6)
- Structured representation of kernel objects
- Used by `udev` for device management

---

## `/run` - Runtime Data

**Purpose**: Runtime data since last boot

**Contents**:
- Process IDs (PID files)
- Socket files
- Lock files
- System information

**Examples**:
```bash
/run/user/1000/        # User runtime directory
/run/systemd/          # Systemd runtime data
/run/lock/             # Lock files
```

**Notes**:
- Replaces older `/var/run`
- Cleared on reboot
- Often tmpfs (RAM-based)

---

## `/mnt` - Mount Points

**Purpose**: Temporary mount point for filesystems

**Usage**:
- Mounting filesystems temporarily
- Manual mount points
- System administrators' mount location

**Example**:
```bash
mount /dev/sdb1 /mnt
cd /mnt
# Use mounted filesystem
umount /mnt
```

---

## `/media` - Removable Media

**Purpose**: Mount points for removable media

**Usage**:
- Automatically mounted removable media
- USB drives, CD-ROMs, external drives

**Example**:
```bash
/media/username/USB_DRIVE/
/media/username/CDROM/
```

**Notes**:
- Managed by desktop environment or `udisks`
- Automatically created and removed

---

## `/srv` - Service Data

**Purpose**: Data for services provided by system

**Usage**:
- Web server data
- FTP server data
- Repository data

**Examples**:
```bash
/srv/www/              # Web server files
/srv/ftp/              # FTP server files
/srv/git/              # Git repositories
```

---

## `/lib` - Essential Libraries

**Purpose**: Essential shared libraries and kernel modules

**Contents**:
- Shared libraries for `/bin` and `/sbin`
- Kernel modules in `/lib/modules/`

**Notes**:
- Required for booting
- Often symlinked to `/usr/lib`

**Variants**:
- `/lib64` - 64-bit libraries
- `/lib32` - 32-bit libraries (on 64-bit systems)

---

## Best Practices

1. **Don't modify system directories** unless necessary
2. **Use `/opt` or `/usr/local`** for custom software
3. **Keep `/home` on separate partition** for easier backups/upgrades
4. **Monitor `/var`** for disk space issues
5. **Backup `/etc`** regularly (configuration)
6. **Never delete `/dev`, `/proc`, `/sys`** - they're virtual
7. **Use package manager** instead of manual installation to `/usr`
8. **Check `/var/log`** for troubleshooting

---

## Quick Reference Table

| Directory | Purpose | Can Delete? | Backup Priority |
|-----------|---------|-------------|-----------------|
| `/` | Root | No | - |
| `/bin` | Essential binaries | No | Low |
| `/boot` | Boot files | No | High |
| `/dev` | Devices | No (virtual) | N/A |
| `/etc` | Configuration | No | **Critical** |
| `/home` | User data | No | **Critical** |
| `/lib` | Libraries | No | Low |
| `/media` | Removable media | Contents: Yes | Low |
| `/mnt` | Temp mounts | Contents: Yes | Low |
| `/opt` | Optional software | Depends | Medium |
| `/proc` | Process info | No (virtual) | N/A |
| `/root` | Root home | No | High |
| `/run` | Runtime data | Auto-cleared | N/A |
| `/sbin` | System binaries | No | Low |
| `/srv` | Service data | Depends | Medium-High |
| `/sys` | System info | No (virtual) | N/A |
| `/tmp` | Temporary files | Yes | N/A |
| `/usr` | User programs | No | Low-Medium |
| `/var` | Variable data | Depends | **Critical** |

---

**Remember**: Understanding the FHS is fundamental to Linux system administration!
