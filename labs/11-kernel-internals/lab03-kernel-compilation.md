# Lab 03: Kernel Compilation

**Estimated Time:** 85 minutes (compilation can take 30-60+ minutes)

## Objective
In this lab, you will learn to download kernel sources, configure kernel build options, compile a custom kernel, install it, and understand the kernel build system. This is essential for customizing kernel behavior and understanding kernel internals.

## Prerequisites
- Completion of Labs 01-02
- At least 20GB free disk space
- Good internet connection (for downloading)
- Sudo/root access
- Build tools installed

## Part 1: Preparation

### 1.1 Install Build Dependencies

```bash
# Update package lists
sudo apt update

# Install required packages
sudo apt install -y build-essential libncurses-dev bison flex \
    libssl-dev libelf-dev bc wget tar make gcc

# Optional but recommended
sudo apt install -y fakeroot kernel-package

# Verify installation
gcc --version
make --version
```

### 1.2 Check Current Kernel

```bash
# Current kernel version
uname -r
uname -a

# Kernel config (if available)
cat /proc/config.gz | gunzip | head -20

# Or from boot
ls -lh /boot/config-$(uname -r)
cat /boot/config-$(uname -r) | head -20

# Loaded modules
lsmod | wc -l

# Kernel command line
cat /proc/cmdline
```

### 1.3 Disk Space Check

```bash
# Check available space
df -h /usr/src
df -h /boot

# Estimate requirements:
# - Source: ~1.5 GB
# - Build: ~15-20 GB
# - Installed: ~200-500 MB

echo "Available in /usr/src: $(df -h /usr/src | tail -1 | awk '{print $4}')"
```

## Part 2: Obtaining Kernel Sources

### 2.1 Download from kernel.org

```bash
# Create working directory
sudo mkdir -p /usr/src/kernels
cd /usr/src/kernels

# Check latest stable version at kernel.org
# For this lab, we'll use a specific version

KERNEL_VERSION=6.1.58  # Use current stable version

# Download kernel source
sudo wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-${KERNEL_VERSION}.tar.xz

# Verify download
ls -lh linux-${KERNEL_VERSION}.tar.xz

# Extract
sudo tar -xf linux-${KERNEL_VERSION}.tar.xz

# Enter source directory
cd linux-${KERNEL_VERSION}

# Explore source tree
ls -la
```

### 2.2 Source Tree Structure

```bash
# Examine kernel source structure
echo "=== Kernel Source Structure ==="

echo -e "\nArchitecture-specific code:"
ls -d arch/*/

echo -e "\nMain kernel components:"
ls -d kernel/ mm/ fs/ net/ drivers/ | xargs ls -d

echo -e "\nDocumentation:"
ls Documentation/ | head -10

echo -e "\nConfiguration files:"
ls arch/x86/configs/

echo -e "\nMakefile:"
head -30 Makefile
```

**Question:** What directories contain the core memory management and networking code?

## Part 3: Kernel Configuration

### 3.1 Using Existing Configuration

```bash
# Copy current system config as base
sudo cp /boot/config-$(uname -r) .config

# Or start with default config for your architecture
# make defconfig  # Minimal default
# make x86_64_defconfig  # x86_64 specific default

# View configuration
head -50 .config
```

### 3.2 Interactive Configuration

```bash
# Menu-based configuration (requires ncurses)
sudo make menuconfig

# Alternative configuration interfaces:
# make config      # Text-based questionnaire
# make xconfig     # Qt-based GUI (requires Qt)
# make gconfig     # GTK-based GUI (requires GTK)

# In menuconfig, explore:
# - General setup
# - Processor type and features
# - Device drivers
# - File systems
# - Networking support
```

**menuconfig Navigation:**
```
Arrow keys    - Navigate
Space/Enter   - Select/Enter submenu
Y             - Built-in (*)
M             - Module (M)
N             - Exclude ( )
/             - Search
?             - Help
ESC ESC       - Exit (save if prompted)
```

### 3.3 Configuration Examples

```bash
# Enable specific features
scripts/config --enable CONFIG_IKCONFIG
scripts/config --enable CONFIG_IKCONFIG_PROC

# Disable debug symbols (faster build, smaller size)
scripts/config --disable CONFIG_DEBUG_INFO
scripts/config --disable CONFIG_DEBUG_KERNEL

# Set local version
scripts/config --set-str CONFIG_LOCALVERSION "-custom1"

# View specific configuration
scripts/config --state CONFIG_IKCONFIG
grep CONFIG_IKCONFIG .config
```

### 3.4 Configuration Quick Reference

```bash
# Create configuration help script
cat > config-guide.sh << 'EOF'
#!/bin/bash

echo "=== Common Kernel Configuration Options ==="

cat << 'CONFIG'

Performance:
  CONFIG_PREEMPT_NONE     - Server (no preemption)
  CONFIG_PREEMPT_VOLUNTARY - Desktop (some preemption)
  CONFIG_PREEMPT          - Low latency (full preemption)

Processor:
  CONFIG_SMP              - Symmetric multiprocessing
  CONFIG_NR_CPUS          - Maximum CPUs
  CONFIG_SCHED_MC         - Multi-core scheduling

Memory:
  CONFIG_HIGHMEM64G       - >4GB RAM support (32-bit)
  CONFIG_TRANSPARENT_HUGEPAGE - Large page support
  CONFIG_ZSWAP            - Compressed swap cache

File Systems:
  CONFIG_EXT4_FS          - ext4 filesystem
  CONFIG_XFS_FS           - XFS filesystem
  CONFIG_BTRFS_FS         - Btrfs filesystem
  CONFIG_FUSE_FS          - FUSE support

Networking:
  CONFIG_INET             - TCP/IP networking
  CONFIG_NETFILTER        - Network packet filtering
  CONFIG_BRIDGE           - Ethernet bridging
  CONFIG_VLAN_8021Q       - VLAN support

Virtualization:
  CONFIG_VIRTUALIZATION   - Virtualization support
  CONFIG_KVM              - KVM hypervisor
  CONFIG_VIRT_DRIVERS     - Paravirtual drivers

Security:
  CONFIG_SECURITY         - Security options
  CONFIG_SECURITY_SELINUX - SELinux
  CONFIG_SECURITY_APPARMOR - AppArmor
CONFIG

EOF

chmod +x config-guide.sh
./config-guide.sh
```

## Part 4: Building the Kernel

### 4.1 Basic Build

```bash
# Clean previous builds (if any)
sudo make clean
sudo make mrproper  # Deep clean (removes .config too!)

# Ensure you have .config
ls -la .config

# Determine number of CPU cores
CORES=$(nproc)
echo "Building with $CORES parallel jobs"

# Build kernel (this takes time!)
time sudo make -j$CORES

# The build includes:
# - Kernel image (vmlinuz)
# - Kernel modules
# - Device tree blobs (if applicable)

# Monitor build progress in another terminal:
# watch -n 1 'ps aux | grep make | head -5'
```

### 4.2 Build Specific Components

```bash
# Build only kernel image
sudo make -j$(nproc) bzImage

# Build only modules
sudo make -j$(nproc) modules

# Build specific module
sudo make M=drivers/net/dummy
```

### 4.3 Handling Build Errors

```bash
# If build fails, check errors carefully

# Common issues:
# 1. Missing dependencies
#    Solution: Install required packages

# 2. Configuration errors
#    Solution: Adjust .config or use make menuconfig

# 3. Insufficient disk space
#    Solution: Free up space or use different partition

# Check last errors
# make 2>&1 | tee build.log
# tail -100 build.log

# Continue failed build
# sudo make -j$(nproc)

# Start fresh if needed
# sudo make mrproper
# cp /boot/config-$(uname -r) .config
# sudo make olddefconfig  # Update config for new kernel version
```

## Part 5: Installing the Kernel

### 5.1 Install Modules

```bash
# Install modules to /lib/modules/
sudo make modules_install

# Verify installation
ls /lib/modules/
ls /lib/modules/$(make kernelrelease)/

# Check module count
find /lib/modules/$(make kernelrelease)/ -name '*.ko' | wc -l
```

### 5.2 Install Kernel Image

```bash
# Install kernel
sudo make install

# This copies:
# - vmlinuz to /boot
# - System.map to /boot
# - .config to /boot
# - Updates bootloader (GRUB)

# Verify installation
ls -lh /boot/vmlinuz-*
ls -lh /boot/System.map-*
ls -lh /boot/config-*

# Check GRUB configuration
sudo grep -E "menuentry|linux" /boot/grub/grub.cfg | head -20
```

### 5.3 Update Bootloader

```bash
# Update GRUB (usually done automatically by make install)
sudo update-grub

# Or manually
sudo grub-mkconfig -o /boot/grub/grub.cfg

# Verify new kernel appears
grep menuentry /boot/grub/grub.cfg | grep $(make kernelrelease)

# Set default boot entry (optional)
# Edit /etc/default/grub
# GRUB_DEFAULT=0  # 0 = first entry
sudo nano /etc/default/grub
# Then update-grub
```

### 5.4 Initial RAM Disk

```bash
# Generate initramfs/initrd
KERNEL_RELEASE=$(make kernelrelease)
sudo update-initramfs -c -k $KERNEL_RELEASE

# Or mkinitramfs
sudo mkinitramfs -o /boot/initrd.img-$KERNEL_RELEASE $KERNEL_RELEASE

# Verify
ls -lh /boot/initrd.img-*
```

## Part 6: Testing and Verification

### 6.1 Pre-Reboot Checks

```bash
# Create pre-boot verification script
cat > verify-kernel.sh << 'EOF'
#!/bin/bash

KERNEL_RELEASE=$(cd /usr/src/kernels/linux-* && make kernelrelease)

echo "=== Kernel Installation Verification ==="
echo "New kernel version: $KERNEL_RELEASE"
echo

echo "Kernel image:"
ls -lh /boot/vmlinuz-$KERNEL_RELEASE

echo -e "\nSystem map:"
ls -lh /boot/System.map-$KERNEL_RELEASE

echo -e "\nInitramfs:"
ls -lh /boot/initrd.img-$KERNEL_RELEASE 2>/dev/null || \
ls -lh /boot/initramfs-$KERNEL_RELEASE.img 2>/dev/null

echo -e "\nModules:"
echo "Count: $(find /lib/modules/$KERNEL_RELEASE/ -name '*.ko' | wc -l)"

echo -e "\nGRUB entries:"
grep menuentry /boot/grub/grub.cfg | grep -n "$KERNEL_RELEASE"

echo -e "\nCurrent kernel:"
uname -r

echo -e "\n=== Ready to reboot ==="
echo "Reboot command: sudo reboot"
EOF

chmod +x verify-kernel.sh
./verify-kernel.sh
```

### 6.2 Reboot and Test

```bash
# Reboot into new kernel
# IMPORTANT: Have access to console/recovery mode in case of issues
sudo reboot

# After reboot, verify
uname -r
uname -a

# Check kernel config
zcat /proc/config.gz | head -20

# Verify custom settings
cat /proc/version

# Test module loading
lsmod | head -20
modinfo dummy  # Test a simple module

# Check system logs
dmesg | head -50
journalctl -k -b | head -50  # Current boot kernel messages
```

### 6.3 Rollback if Needed

```bash
# If new kernel has issues:

# 1. During boot, select old kernel from GRUB menu
#    (Hold Shift or press ESC during boot to see menu)

# 2. After booting old kernel, remove problematic kernel:
sudo rm /boot/vmlinuz-<version>
sudo rm /boot/initrd.img-<version>
sudo rm /boot/System.map-<version>
sudo rm /boot/config-<version>
sudo rm -rf /lib/modules/<version>
sudo update-grub

# 3. Or just set default to old kernel in /etc/default/grub
```

## Part 7: Kernel Customization Examples

### 7.1 Minimal Kernel

```bash
# Create minimal configuration
cd /usr/src/kernels/linux-*
sudo make allnoconfig  # Start with nothing

# Enable only essentials
sudo make menuconfig
# Enable:
# - 64-bit kernel
# - ELF binary support
# - /proc filesystem support
# - ext4 filesystem
# - Basic console drivers

# Build
sudo make -j$(nproc)
# Will be much faster!
```

### 7.2 Performance Optimizations

```bash
# Configure for performance
scripts/config --disable CONFIG_DEBUG_INFO
scripts/config --disable CONFIG_DEBUG_KERNEL
scripts/config --disable CONFIG_PROVE_LOCKING
scripts/config --enable CONFIG_OPTIMIZE_INLINING
scripts/config --set-val CONFIG_HZ_1000 y  # 1000Hz timer
scripts/config --set-val CONFIG_PREEMPT_NONE y  # Server preemption

# Enable compiler optimizations (use with caution)
# Edit .config or use menuconfig
# Processor type -> Processor family (select your CPU)
```

## Challenge Exercises

### Challenge 1: Custom Module Integration

Build a custom module into the kernel:

**Task:**
1. Create a simple kernel module
2. Place it in appropriate drivers/ subdirectory
3. Add Kconfig and Makefile entries
4. Configure to build as built-in [*]
5. Compile and verify it's included

<details>
<summary>Hint</summary>

Create module in `drivers/misc/custom/`, add Kconfig entry, modify `drivers/misc/Makefile`, run menuconfig to enable, build kernel.
</details>

### Challenge 2: Kernel Patch Application

Download and apply a kernel patch:

**Task:**
1. Find a patch for your kernel version
2. Apply the patch
3. Resolve any conflicts
4. Build patched kernel
5. Verify patch functionality

<details>
<summary>Hint</summary>

Use `patch -p1 < patchfile` in kernel source root. Check with `git apply --check` if using git tree. Build and test.
</details>

### Challenge 3: Cross-Compilation

Build kernel for different architecture:

**Task:**
1. Install cross-compiler (e.g., ARM)
2. Configure for target architecture
3. Build kernel and modules
4. Package for target system

<details>
<summary>Hint</summary>

Install `gcc-arm-linux-gnueabi`, use `make ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- defconfig`, then build with same flags.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Download kernel sources
- [ ] Navigate kernel source tree
- [ ] Configure kernel with menuconfig
- [ ] Enable/disable kernel features
- [ ] Build kernel image
- [ ] Build kernel modules
- [ ] Install kernel modules
- [ ] Install kernel image
- [ ] Update bootloader
- [ ] Boot into custom kernel
- [ ] Verify kernel version and config
- [ ] Rollback to previous kernel if needed

## Quick Reference

```bash
# Configuration
make menuconfig          # Interactive menu config
make defconfig           # Default configuration
make oldconfig           # Update old config
make olddefconfig        # Update old config (use defaults)
make localmodconfig      # Config based on loaded modules

# Building
make -j$(nproc)          # Build all
make -j$(nproc) bzImage  # Build kernel only
make -j$(nproc) modules  # Build modules only
make M=path/to/module    # Build specific module

# Installation
make modules_install     # Install modules
make install             # Install kernel
make headers_install     # Install headers

# Cleaning
make clean               # Remove built files
make mrproper            # Deep clean (removes .config)
make distclean           # Even deeper clean

# Information
make kernelrelease       # Show kernel version string
make help                # Show all targets
```

## Cleanup

```bash
# Clean build files (keeps source for future builds)
cd /usr/src/kernels/linux-*
sudo make clean

# Remove entire source tree (optional, but frees space)
# sudo rm -rf /usr/src/kernels/linux-*
# sudo rm /usr/src/kernels/linux-*.tar.xz
```

## Additional Resources

- https://kernel.org - Linux kernel official site
- `make help` - Build system help
- Documentation/kbuild/ - Kernel build system docs
- Documentation/admin-guide/README.rst - Building kernel
- "Linux Kernel in a Nutshell" by Greg Kroah-Hartman (free online)

---

**Next Lab:** [Lab 04: Kernel Parameters and Tuning](lab04-kernel-tuning.md)
