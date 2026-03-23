# Linux Boot Process Diagrams

Detailed visual representation of the Linux boot sequence from power-on to login prompt.

---

## Complete Boot Sequence Overview

```
┌──────────────┐
│  Power On    │
└──────┬───────┘
       │
       ▼
┌──────────────────────────────────────────────────────┐
│  BIOS/UEFI Firmware                                  │
│  - Power-On Self Test (POST)                         │
│  - Initialize hardware (CPU, RAM, devices)           │
│  - Locate boot device (disk, USB, network)           │
│  - Load bootloader from MBR or EFI partition         │
└──────────────┬───────────────────────────────────────┘
               │
               ▼
┌──────────────────────────────────────────────────────┐
│  Bootloader (GRUB2)                                  │
│  - Load kernel and initramfs into memory             │
│  - Pass kernel parameters                            │
│  - Transfer control to kernel                        │
└──────────────┬───────────────────────────────────────┘
               │
               ▼
┌──────────────────────────────────────────────────────┐
│  Kernel Initialization                               │
│  - Decompress kernel                                 │
│  - Setup memory management (paging)                  │
│  - Initialize CPU, interrupts                        │
│  - Detect and initialize hardware                    │
│  - Mount initramfs as temporary root                 │
│  - Execute /init from initramfs                      │
└──────────────┬───────────────────────────────────────┘
               │
               ▼
┌──────────────────────────────────────────────────────┐
│  initramfs (Initial RAM Filesystem)                  │
│  - Load essential drivers (storage, filesystem)      │
│  - Assemble RAID, decrypt LUKS volumes               │
│  - Find and mount real root filesystem              │
│  - Switch to real root (pivot_root)                  │
└──────────────┬───────────────────────────────────────┘
               │
               ▼
┌──────────────────────────────────────────────────────┐
│  systemd (PID 1) - Init System                       │
│  - Read system configuration                         │
│  - Start default.target (usually graphical.target    │
│    or multi-user.target)                             │
│  - Parallel service startup based on dependencies    │
│  - Mount all file systems (/etc/fstab)              │
│  - Start system services (networking, logging, etc.) │
└──────────────┬───────────────────────────────────────┘
               │
               ▼
┌──────────────────────────────────────────────────────┐
│  System Ready                                        │
│  - Login prompt (getty) or graphical login (gdm)     │
│  - User can log in                                   │
│  - System fully operational                          │
└──────────────────────────────────────────────────────┘
```

---

## Detailed Kernel Boot Process

```
Bootloader transfers control to kernel
              │
              ▼
┌──────────────────────────────────────┐
│  1. Kernel Entry Point               │
│     arch/x86/boot/compressed/head_64.S
│  - CPU in real mode                  │
│  - Decompression code executes       │
└──────────────┬───────────────────────┘
               │
               ▼
┌──────────────────────────────────────┐
│  2. Protected Mode Setup             │
│  - Enable A20 line                   │
│  - Setup GDT (Global Descriptor Tbl) │
│  - Switch to protected mode          │
└──────────────┬───────────────────────┘
               │
               ▼
┌──────────────────────────────────────┐
│  3. Decompress Kernel                │
│  - Decompress vmlinuz                │
│  - Jump to decompressed kernel       │
└──────────────┬───────────────────────┘
               │
               ▼
┌──────────────────────────────────────┐
│  4. start_kernel() - init/main.c     │
│  - First C function executed         │
│  - Initialize core subsystems:       │
│                                      │
│    ┌──────────────────────────────┐ │
│    │ • setup_arch()               │ │
│    │   - CPU, memory detection    │ │
│    │   - Setup page tables        │ │
│    └──────────────────────────────┘ │
│                                      │
│    ┌──────────────────────────────┐ │
│    │ • trap_init()                │ │
│    │   - Exception handlers       │ │
│    └──────────────────────────────┘ │
│                                      │
│    ┌──────────────────────────────┐ │
│    │ • mm_init()                  │ │
│    │   - Memory management        │ │
│    │   - Setup buddy allocator    │ │
│    │   - Initialize slab/slub     │ │
│    └──────────────────────────────┘ │
│                                      │
│    ┌──────────────────────────────┐ │
│    │ • sched_init()               │ │
│    │   - Process scheduler        │ │
│    │   - Initialize run queues    │ │
│    └──────────────────────────────┘ │
│                                      │
│    ┌──────────────────────────────┐ │
│    │ • vfs_caches_init()          │ │
│    │   - VFS layer                │ │
│    │   - Inode, dentry caches     │ │
│    └──────────────────────────────┘ │
│                                      │
│    ┌──────────────────────────────┐ │
│    │ • rest_init()                │ │
│    │   - Create kernel_init thread│ │
│    │   - Create kthreadd          │ │
│    └──────────────────────────────┘ │
└──────────────┬───────────────────────┘
               │
               ▼
┌──────────────────────────────────────┐
│  5. kernel_init() - PID 1            │
│  - First user-space process          │
│  - Mount initramfs                   │
│  - Execute /init                     │
└──────────────┬───────────────────────┘
               │
               ▼
           initramfs
```

---

## systemd Boot Process

```
                   systemd (PID 1)
                         │
                         │ Read configuration
                         ▼
              ┌─────────────────────┐
              │  default.target     │
              │  (symlink)          │
              └──────────┬──────────┘
                         │
         ┌───────────────┴───────────────┐
         │                               │
         ▼                               ▼
  ┌──────────────┐              ┌───────────────┐
  │multi-user    │              │graphical      │
  │.target       │              │.target        │
  │(text mode)   │              │(GUI)          │
  └──────┬───────┘              └───┬───────────┘
         │                          │
         │                          └────────────┐
         │                                       │
         ▼                                       ▼
┌────────────────────────────────────────────────────────┐
│              basic.target                              │
│  (Fundamental system services)                         │
└──────────────────────┬─────────────────────────────────┘
                       │
         ┌─────────────┼─────────────┬──────────────┐
         │             │             │              │
         ▼             ▼             ▼              ▼
   ┌─────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐
   │sysinit  │  │sockets   │  │timers    │  │paths     │
   │.target  │  │.target   │  │.target   │  │.target   │
   └────┬────┘  └──────────┘  └──────────┘  └──────────┘
        │
        │
┌───────┴────────────────────────────────────┐
│  Core System Initialization                │
│                                            │
│  ┌──────────────────────────────────────┐ │
│  │  local-fs.target                     │ │
│  │  - Mount /etc/fstab filesystems      │ │
│  │  - fsck if needed                    │ │
│  │  - /home, /var, /tmp, etc.          │ │
│  └──────────────────────────────────────┘ │
│                                            │
│  ┌──────────────────────────────────────┐ │
│  │  swap.target                         │ │
│  │  - Enable swap partitions/files      │ │
│  └──────────────────────────────────────┘ │
│                                            │
│  ┌──────────────────────────────────────┐ │
│  │  systemd-journald.service            │ │
│  │  - Start logging service             │ │
│  └──────────────────────────────────────┘ │
│                                            │
│  ┌──────────────────────────────────────┐ │
│  │  systemd-udevd.service               │ │
│  │  - Device manager                    │ │
│  │  - Load hardware drivers             │ │
│  └──────────────────────────────────────┘ │
│                                            │
│  ┌──────────────────────────────────────┐ │
│  │  systemd-tmpfiles-setup.service      │ │
│  │  - Create volatile files/dirs        │ │
│  └──────────────────────────────────────┘ │
└────────────────────────────────────────────┘
                       │
                       ▼
┌───────────────────────────────────────────────┐
│  System Services (multi-user.target)          │
│                                               │
│  ┌─────────────────────────────────────────┐ │
│  │  networking.service                     │ │
│  │  - Configure network interfaces         │ │
│  │  - Start DHCP client                    │ │
│  └─────────────────────────────────────────┘ │
│                                               │
│  ┌─────────────────────────────────────────┐ │
│  │  sshd.service                           │ │
│  │  - SSH daemon for remote access         │ │
│  └─────────────────────────────────────────┘ │
│                                               │
│  ┌─────────────────────────────────────────┐ │
│  │  cron.service                           │ │
│  │  - Scheduled task daemon                │ │
│  └─────────────────────────────────────────┘ │
│                                               │
│  ┌─────────────────────────────────────────┐ │
│  │  getty@tty1.service                     │ │
│  │  - Login prompt on virtual console     │ │
│  └─────────────────────────────────────────┘ │
│                                               │
│  ... (many more services)                     │
└───────────────────────────────────────────────┘
                       │
                       ▼
┌───────────────────────────────────────────────┐
│  Graphical Environment (if graphical.target)  │
│                                               │
│  ┌─────────────────────────────────────────┐ │
│  │  display-manager.service                │ │
│  │  - GDM, SDDM, LightDM, etc.            │ │
│  │  - Present graphical login             │ │
│  └─────────────────────────────────────────┘ │
└───────────────────────────────────────────────┘
                       │
                       ▼
                System Ready
```

---

## systemd Target Dependencies

```
                        default.target
                              │
                              │ (symlink to one of:)
                              │
                ┌─────────────┴──────────────┐
                │                            │
                ▼                            ▼
        multi-user.target          graphical.target
                │                            │
                │                    Requires│
                │  ┌─────────────────────────┘
                │  │
                ▼  ▼
        ┌────────────────┐
        │  basic.target  │
        └────────┬───────┘
                 │
    ┌────────────┼────────────┬──────────────┐
    │            │            │              │
    ▼            ▼            ▼              ▼
┌────────┐  ┌────────┐  ┌─────────┐  ┌──────────┐
│paths   │  │sockets │  │sysinit  │  │timers    │
│.target │  │.target │  │.target  │  │.target   │
└────────┘  └────────┘  └────┬────┘  └──────────┘
                             │
                ┌────────────┼────────────┬───────────────┐
                │            │            │               │
                ▼            ▼            ▼               ▼
         ┌──────────┐ ┌──────────┐ ┌──────────┐   ┌──────────┐
         │local-fs  │ │swap      │ │cryptsetup│   │systemd-  │
         │.target   │ │.target   │ │.target   │   │journald  │
         └──────────┘ └──────────┘ └──────────┘   └──────────┘
                │
                ├─────────────────────┐
                │                     │
                ▼                     ▼
         ┌─────────────┐       ┌─────────────┐
         │ local-fs-pre│       │ remote-fs   │
         │ .target     │       │ .target     │
         └─────────────┘       └─────────────┘
```

---

## GRUB Boot Menu

```
┌──────────────────────────────────────────────────────────┐
│                   GNU GRUB  version 2.06                 │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  *Ubuntu, with Linux 5.15.0-56-generic                  │
│   Ubuntu, with Linux 5.15.0-56-generic (recovery)       │
│   Ubuntu, with Linux 5.15.0-52-generic                  │
│   Memory test (memtest86+)                              │
│                                                          │
│                                                          │
│                                                          │
│                                                          │
│                                                          │
├──────────────────────────────────────────────────────────┤
│  Use ↑ and ↓ keys to select an entry.                   │
│  Press 'e' to edit commands before booting.             │
│  Press 'c' for a command-line.                          │
└──────────────────────────────────────────────────────────┘

After selection, GRUB:
1. Loads Linux kernel: /boot/vmlinuz-5.15.0-56-generic
2. Loads initramfs: /boot/initrd.img-5.15.0-56-generic
3. Passes kernel parameters: root=UUID=xxx ro quiet splash
4. Transfers control to kernel
```

---

## initramfs Contents and Process

```
initramfs (gzip compressed cpio archive)
│
├── init                      # Main init script
│   └─▶ Executed by kernel as PID 1
│
├── bin/                      # Essential binaries
│   ├── sh, busybox
│   ├── mount, umount
│   └── modprobe
│
├── sbin/                     # System binaries
│   ├── cryptsetup (for LUKS)
│   ├── mdadm (for RAID)
│   └── lvm (for LVM)
│
├── lib/                      # Libraries
│   └── modules/              # Kernel modules
│       └── 5.15.0-56/
│           ├── kernel/
│           │   ├── drivers/
│           │   │   ├── ata/      # SATA drivers
│           │   │   ├── scsi/     # SCSI drivers
│           │   │   ├── md/       # RAID drivers
│           │   │   ├── block/    # Block device drivers
│           │   │   └── nvme/     # NVMe drivers
│           │   └── fs/
│           │       ├── ext4/     # ext4 filesystem
│           │       ├── xfs/      # XFS filesystem
│           │       └── btrfs/    # Btrfs filesystem
│           └── modules.dep       # Module dependencies
│
└── scripts/                  # Helper scripts
    ├── init-top/
    ├── init-premount/
    └── local-bottom/

Process Flow:
┌────────────────────────────────────────────────┐
│ 1. Kernel executes /init from initramfs        │
└────────────┬───────────────────────────────────┘
             │
             ▼
┌────────────────────────────────────────────────┐
│ 2. Load required kernel modules                │
│    - Storage controller drivers (ahci, nvme)   │
│    - Filesystem drivers (ext4, xfs)            │
│    - RAID/LVM modules if needed                │
└────────────┬───────────────────────────────────┘
             │
             ▼
┌────────────────────────────────────────────────┐
│ 3. Assemble storage stack                      │
│    - Detect storage devices                    │
│    - Assemble software RAID (mdadm)            │
│    - Activate LVM volumes (lvm)                │
│    - Decrypt LUKS volumes (cryptsetup)         │
└────────────┬───────────────────────────────────┘
             │
             ▼
┌────────────────────────────────────────────────┐
│ 4. Find root filesystem                        │
│    - Parse root= kernel parameter              │
│    - Wait for root device to appear            │
│    - Mount root filesystem (read-only)         │
└────────────┬───────────────────────────────────┘
             │
             ▼
┌────────────────────────────────────────────────┐
│ 5. Switch to real root                         │
│    - pivot_root to real filesystem             │
│    - Unmount initramfs                         │
│    - exec /sbin/init (systemd) on real root    │
└────────────────────────────────────────────────┘
```

---

## Complete Boot Timeline

```
Time    Phase                 Process
────────────────────────────────────────────────────────
0.0s    BIOS/UEFI            POST, hardware init
0.5s                         Locate boot device
1.0s                         Load GRUB from MBR/EFI

1.5s    GRUB                 Display boot menu
        (menu timeout)       User can select kernel

2.0s                         Load kernel + initramfs
2.5s                         Jump to kernel

3.0s    Kernel               Decompress kernel
3.2s                         CPU init, memory setup
3.5s                         start_kernel()
        
4.0s    initramfs            Load storage drivers
4.5s                         Assemble RAID/LVM
5.0s                         Decrypt LUKS (if password)
        [Wait for password entry]
6.0s                         Mount root filesystem
6.5s                         Switch root, exec systemd

7.0s    systemd              Parse unit files
7.5s                         Start sysinit.target
8.0s                         Mount /etc/fstab
8.5s                         Start udev
9.0s                         Load kernel modules
        
10.0s                        Start basic.target
11.0s                        Start network
12.0s                        Start services (parallel)
        
15.0s                        Reach multi-user.target
15.5s                        Start display manager (if GUI)

16.0s   Login Prompt         System ready for login
────────────────────────────────────────────────────────

Typical boot times:
- Fast SSD system: 5-10 seconds
- HDD system: 15-30 seconds
- With encryption: +5-10 seconds (password entry)
- Slow services: can add 10-60 seconds
```

---

## Boot Process Troubleshooting Points

```
┌─────────────────────────────────────────────────────────┐
│  Rescue/Debug Entry Points                              │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  1. GRUB Command Line (press 'c' at GRUB menu)         │
│     - Edit kernel parameters                           │
│     - Add: init=/bin/bash (emergency shell)            │
│     - Add: systemd.unit=rescue.target                  │
│     - Add: systemd.unit=emergency.target               │
│                                                         │
│  2. initramfs Shell (if init fails)                    │
│     - Kernel drops to BusyBox shell                    │
│     - Can manually load modules                        │
│     - Can manually mount root                          │
│                                                         │
│  3. Single User Mode / Rescue Mode                     │
│     - Select "recovery mode" in GRUB                   │
│     - Minimal system, root shell                       │
│     - Network usually disabled                         │
│                                                         │
│  4. Emergency Mode                                     │
│     - systemd.unit=emergency.target                    │
│     - Even more minimal than rescue                    │
│     - Root filesystem mounted read-only                │
│                                                         │
└─────────────────────────────────────────────────────────┘

Common Boot Issues:

GRUB Error         │ GRUB rescue>
Cause              │ Missing/corrupted GRUB config
Fix                │ Boot from live USB, reinstall GRUB
────────────────────────────────────────────────────────
Kernel Panic       │ Unable to mount root filesystem
Cause              │ Wrong root=, missing driver
Fix                │ Fix kernel parameter or rebuild initramfs
────────────────────────────────────────────────────────
Init Failure       │ Failed to execute /sbin/init
Cause              │ Corrupted systemd binary
Fix                │ Boot to init=/bin/bash, repair
────────────────────────────────────────────────────────
Service Timeout    │ A start job is running for...
Cause              │ Hung service (network, mount)
Fix                │ Ctrl+Alt+Del to reboot, disable service
```

---

This detailed boot process documentation helps understand the Linux startup sequence and troubleshoot boot issues.
