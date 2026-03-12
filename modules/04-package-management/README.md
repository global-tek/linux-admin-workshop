# Module 04: Package Management

## Overview

Package management is fundamental to Linux system administration. This module covers the Debian/Ubuntu package management system (APT/dpkg), repository configuration, dependency resolution, and package compilation from source.

**Time to Complete**: 4-6 hours  
**Difficulty**: Beginner to Intermediate  
**Prerequisites**: Module 01 (Linux Basics), Module 02 (Filesystem), Module 03 (Users & Permissions)

---

## Learning Objectives

By the end of this module, you will be able to:

- Understand the Debian package system (.deb files)
- Use APT commands to install, update, and remove software
- Manage package repositories and PPAs
- Query package information and dependencies
- Handle broken dependencies and package conflicts
- Work with dpkg directly for low-level operations
- Compile and install software from source
- Create basic Debian packages
- Understand package versioning and pinning

---

## Table of Contents

1. [Understanding Package Management](#1-understanding-package-management)
2. [APT - Advanced Package Tool](#2-apt---advanced-package-tool)
3. [Dpkg - Debian Package Manager](#3-dpkg---debian-package-manager)
4. [Managing Repositories](#4-managing-repositories)
5. [Package Information and Search](#5-package-information-and-search)
6. [Dependency Management](#6-dependency-management)
7. [Package Caching and Cleanup](#7-package-caching-and-cleanup)
8. [Compiling from Source](#8-compiling-from-source)
9. [Alternative Package Managers](#9-alternative-package-managers)
10. [Best Practices](#10-best-practices)

---

## 1. Understanding Package Management

### What is a Package?

A **package** is a compressed archive containing:
- Binary executables
- Configuration files
- Documentation
- Metadata (dependencies, version, maintainer)
- Installation/uninstallation scripts

### Debian Package Format (.deb)

Ubuntu uses the Debian package format:
- Extension: `.deb`
- Based on `ar` archive format
- Contains control files and data files

**View package contents:**
```bash
# Download a package (doesn't install)
apt download coreutils

# List contents
dpkg -c coreutils*.deb | head

# Extract package
dpkg-deb -x coreutils*.deb extracted/
ls extracted/
```

### Package Management Layers

```
┌─────────────────────────────────┐
│     apt / apt-get (High-level)  │  ← User-friendly, handles dependencies
├─────────────────────────────────┤
│     dpkg (Low-level)            │  ← Core package installation
├─────────────────────────────────┤
│     .deb files                  │  ← Actual packages
└─────────────────────────────────┘
```

### APT vs APT-GET vs APTITUDE

| Tool | Level | Features | Use Case |
|------|-------|----------|----------|
| **apt** | High | Combined interface, colored output | Daily use (recommended) |
| **apt-get** | High | Stable scripting interface | Scripts, automation |
| **apt-cache** | High | Package search/info | Query operations |
| **aptitude** | High | TUI interface, advanced resolver | Interactive management |
| **dpkg** | Low | Direct package manipulation | Low-level operations |

---

## 2. APT - Advanced Package Tool

### Updating Package Lists

```bash
# Update package index (always do this first!)
sudo apt update

# Example output shows repositories being checked
```

**What it does**: Downloads package lists from repositories (doesn't upgrade packages).

### Upgrading Packages

```bash
# Upgrade all installed packages (safe)
sudo apt upgrade

# Upgrade with intelligent conflict resolution
sudo apt full-upgrade

# Upgrade and remove unnecessary packages
sudo apt dist-upgrade
```

**Differences:**
- `upgrade`: Installs available upgrades, never removes packages
- `full-upgrade`: May remove packages if needed to upgrade
- `dist-upgrade`: For distribution upgrades (older alias for full-upgrade)

### Installing Packages

```bash
# Install single package
sudo apt install package-name

# Install multiple packages
sudo apt install package1 package2 package3

# Install specific version
sudo apt install package=version

# Install without prompting
sudo apt install -y package-name

# Simulate installation (dry run)
sudo apt install -s package-name

# Install .deb file locally
sudo apt install ./package.deb
```

**Examples:**
```bash
# Install vim
sudo apt install vim

# Install development tools
sudo apt install build-essential

# Install specific nginx version
sudo apt install nginx=1.18.0-0ubuntu1
```

### Removing Packages

```bash
# Remove package (keep configuration files)
sudo apt remove package-name

# Remove package and configuration files
sudo apt purge package-name

# Remove automatically installed dependencies no longer needed
sudo apt autoremove

# Remove package, configs, and unused dependencies
sudo apt purge package-name && sudo apt autoremove
```

**Difference between remove and purge:**
- `remove`: Uninstalls package, keeps `/etc` config files
- `purge`: Completely removes package including configs

### Reinstalling Packages

```bash
# Reinstall package (fix corrupted installation)
sudo apt install --reinstall package-name
```

### Holding Packages

Prevent packages from being upgraded:

```bash
# Hold package at current version
sudo apt-mark hold package-name

# Unhold package
sudo apt-mark unhold package-name

# List held packages
apt-mark showhold
```

---

## 3. Dpkg - Debian Package Manager

### Installing with dpkg

```bash
# Install .deb package
sudo dpkg -i package.deb

# Install multiple packages
sudo dpkg -i *.deb

# Force install (override dependencies)
sudo dpkg -i --force-all package.deb  # ⚠️ Dangerous!
```

**Fix broken dependencies after dpkg:**
```bash
sudo dpkg -i package.deb
# If dependency errors occur:
sudo apt install -f  # Fix broken dependencies
```

### Removing with dpkg

```bash
# Remove package (keep configs)
sudo dpkg -r package-name

# Purge package (remove configs)
sudo dpkg -P package-name
```

### Querying Packages

```bash
# List all installed packages
dpkg -l

# List files installed by package
dpkg -L package-name

# Find which package owns a file
dpkg -S /path/to/file

# Show package information
dpkg -s package-name

# List contents of .deb file (not installed)
dpkg -c package.deb

# Show info from .deb file
dpkg -I package.deb
```

**Practical examples:**
```bash
# Find which package provides 'ls' command
dpkg -S $(which ls)
# Output: coreutils: /usr/bin/ls

# List all vim files
dpkg -L vim | head -20

# Check if package is installed
dpkg -l | grep nginx
```

### Reconfiguring Packages

```bash
# Reconfigure package (interactive)
sudo dpkg-reconfigure package-name

# Examples:
sudo dpkg-reconfigure tzdata        # Set timezone
sudo dpkg-reconfigure locales       # Configure locales
sudo dpkg-reconfigure keyboard-configuration
```

### Verifying Package Integrity

```bash
# Verify package installation
dpkg -V package-name

# Audit all packages
dpkg -V

# No output = everything OK
# Output shows changed files
```

---

## 4. Managing Repositories

### Repository Sources

Repositories are configured in:
- `/etc/apt/sources.list` - Main repository file
- `/etc/apt/sources.list.d/*.list` - Additional repositories

### Sources.list Format

```
deb [options] url distribution components
```

**Example:**
```
deb http://archive.ubuntu.com/ubuntu/ focal main restricted universe multiverse
```

**Components:**
- `deb`: Binary packages
- `deb-src`: Source packages
- **URL**: Repository location
- **Distribution**: Ubuntu release (focal, jammy, etc.)
- **Components**: Package categories
  - `main`: Official supported open-source
  - `restricted`: Proprietary drivers
  - `universe`: Community-maintained open-source
  - `multiverse`: Software with copyright/legal restrictions

### View Configured Repositories

```bash
# View main sources
cat /etc/apt/sources.list

# View additional sources
ls /etc/apt/sources.list.d/

# Show all repository URIs
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/*.list
```

### Adding Repositories

**Method 1: Edit sources.list**
```bash
sudo nano /etc/apt/sources.list
# Add line:
# deb http://repository-url/ distribution component
sudo apt update
```

**Method 2: Using add-apt-repository**
```bash
# Add PPA (Personal Package Archive)
sudo add-apt-repository ppa:user/ppa-name
sudo apt update

# Add repository with key
sudo add-apt-repository "deb http://repo-url/ dist component"

# Remove repository
sudo add-apt-repository --remove ppa:user/ppa-name
```

**Method 3: Create separate file**
```bash
# Better practice: separate file in sources.list.d/
echo "deb http://repo-url/ dist component" | \
    sudo tee /etc/apt/sources.list.d/repo-name.list
sudo apt update
```

### Managing Repository Keys

APT uses GPG keys to verify package authenticity:

```bash
# List trusted keys
apt-key list

# Add key from keyserver
sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys KEY_ID

# Add key from URL
wget -qO - https://example.com/key.gpg | sudo apt-key add -

# Modern method (recommended):
wget -qO - https://example.com/key.gpg | sudo gpg --dearmor -o /etc/apt/trusted.gpg.d/repo-name.gpg

# Remove key
sudo apt-key del KEY_ID
```

### Repository Priorities (Pinning)

Control which repository takes precedence:

```bash
# Create preferences file
sudo nano /etc/apt/preferences.d/custom

# Example: prefer packages from specific repo
Package: *
Pin: release o=Ubuntu,a=focal
Pin-Priority: 500

Package: nginx
Pin: version 1.18.*
Pin-Priority: 1001
```

**Priority levels:**
- `<0`: Never install
- `1-99`: Install only if no other version
- `100-499`: Install if not installed
- `500-990`: Prefer this version
- `>1000`: Downgrade to this version if needed

---

## 5. Package Information and Search

### Searching for Packages

```bash
# Search in package names and descriptions
apt search keyword

# Search only in package names
apt search --names-only keyword

# Case-sensitive search
apt search (?i)keyword

# Examples:
apt search nginx
apt search --names-only python
apt search "web server"
```

### Package Information

```bash
# Show package details
apt show package-name

# Show all available versions
apt list -a package-name

# Show installed version
apt list --installed package-name

# Show upgradable packages
apt list --upgradable
```

### Understanding Versions

```bash
# Policy shows version priority
apt policy package-name

# Example output:
# nginx:
#   Installed: 1.18.0-0ubuntu1
#   Candidate: 1.18.0-0ubuntu1.4
#   Version table:
#      1.18.0-0ubuntu1.4 500
#         500 http://archive.ubuntu.com/ubuntu focal-updates/main
#  *** 1.18.0-0ubuntu1 100
#         100 /var/lib/dpkg/status
```

### Dependency Information

```bash
# Show dependencies
apt depends package-name

# Show reverse dependencies (what depends on this)
apt rdepends package-name

# Show why package is installed
apt why package-name
```

**Example:**
```bash
apt depends nginx
# Output shows:
#  Depends: nginx-core (<< 1.18.0-0ubuntu1.1~)
#  Depends: nginx-core (>= 1.18.0-0ubuntu1)
```

### Package Statistics

```bash
# Count installed packages
dpkg -l | grep ^ii | wc -l

# List largest packages
dpkg-query -Wf '${Installed-Size}\t${Package}\n' | sort -rn | head -20

# Disk space used by package
dpkg-query -W -f='${Installed-Size} ${Package}\n' package-name
```

---

## 6. Dependency Management

### Understanding Dependencies

**Types of dependencies:**
- **Depends**: Must be installed
- **Recommends**: Strongly suggested (installed by default)
- **Suggests**: Optional enhancements
- **Conflicts**: Cannot coexist
- **Provides**: Virtual package provision
- **Replaces**: Replaces another package

### Installing Without Recommends

```bash
# Don't install recommended packages
sudo apt install --no-install-recommends package-name

# Make this permanent (in /etc/apt/apt.conf.d/):
echo 'APT::Install-Recommends "false";' | sudo tee /etc/apt/apt.conf.d/99norecommends
```

### Handling Broken Dependencies

```bash
# Fix broken dependencies
sudo apt install -f

# Or:
sudo apt --fix-broken install

# If that fails, try:
sudo dpkg --configure -a
sudo apt install -f
```

### Simulating Operations

```bash
# Dry run - see what would happen
sudo apt install -s package-name

# Show actions without executing
sudo apt install --dry-run package-name

# More detailed simulation
sudo apt-get install -s package-name
```

---

## 7. Package Caching and Cleanup

### Package Cache Location

Downloaded packages are cached in `/var/cache/apt/archives/`

```bash
# View cache size
du -sh /var/cache/apt/archives/

# List cached packages
ls /var/cache/apt/archives/
```

### Cleaning Package Cache

```bash
# Remove downloaded package files (except lock)
sudo apt clean

# Remove outdated downloaded packages
sudo apt autoclean

# Remove unused dependencies
sudo apt autoremove

# Complete cleanup
sudo apt clean && sudo apt autoclean && sudo apt autoremove
```

### Finding Orphaned Packages

```bash
# List packages installed as dependencies but no longer needed
apt list '~o'

# Or use deborphan (install first)
sudo apt install deborphan
deborphan
```

### Analyzing Disk Usage

```bash
# Check apt cache size
du -sh /var/cache/apt/

# Check package database size
du -sh /var/lib/dpkg/

# Check total package sizes
dpkg-query -Wf '${Installed-Size}\t${Package}\n' | awk '{sum+=$1} END {print sum/1024 " MB"}'
```

---

## 8. Compiling from Source

Sometimes you need software not available as a package or need the latest version.

### Prerequisites

```bash
# Install build tools
sudo apt install build-essential

# Common development libraries
sudo apt install \
    build-essential \
    autoconf \
    automake \
    libtool \
    pkg-config \
    libssl-dev \
    libz-dev
```

### Basic Compilation Steps

**Step 1: Download source**
```bash
wget https://example.com/software-1.0.tar.gz
tar -xzf software-1.0.tar.gz
cd software-1.0/
```

**Step 2: Read documentation**
```bash
cat README
cat INSTALL
```

**Step 3: Configure**
```bash
./configure --prefix=/usr/local

# Common options:
# --prefix=/path         Install location
# --enable-feature       Enable optional feature
# --disable-feature      Disable feature
# --with-library=/path   Specify library location
```

**Step 4: Compile**
```bash
make

# Parallel compilation (faster)
make -j$(nproc)
```

**Step 5: Install**
```bash
sudo make install

# Or install to temporary location first
make DESTDIR=/tmp/test-install install
```

**Step 6: Run**
```bash
/usr/local/bin/software --version
```

### Example: Compile Hello World

```bash
# Create simple C program
cat > hello.c << 'EOF'
#include <stdio.h>
int main() {
    printf("Hello from source!\n");
    return 0;
}
EOF

# Compile
gcc hello.c -o hello

# Run
./hello

# Install system-wide
sudo cp hello /usr/local/bin/
which hello
```

### Using checkinstall

`checkinstall` creates a .deb package from `make install`:

```bash
# Install checkinstall
sudo apt install checkinstall

# Instead of 'sudo make install':
sudo checkinstall

# This creates a .deb package and installs it
# Can be removed with: sudo apt remove package-name
```

**Benefits:**
- Package can be cleanly removed
- Tracked by package manager
- Can be distributed to other systems

---

## 9. Alternative Package Managers

### Snap Packages

Universal Linux packages by Canonical:

```bash
# Install snapd
sudo apt install snapd

# Install snap package
sudo snap install package-name

# Install from specific channel
sudo snap install package-name --classic
sudo snap install package-name --edge

# List installed snaps
snap list

# Update snaps
sudo snap refresh

# Remove snap
sudo snap remove package-name

# Find snaps
snap find keyword
```

### Flatpak

Another universal package system:

```bash
# Install flatpak
sudo apt install flatpak

# Add Flathub repository
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# Install application
flatpak install flathub org.app.Name

# Run application
flatpak run org.app.Name

# List installed
flatpak list

# Update
flatpak update
```

### AppImage

Portable application format:

```bash
# Download AppImage
wget https://example.com/App.AppImage

# Make executable
chmod +x App.AppImage

# Run
./App.AppImage
```

### Comparison

| Feature | APT/Dpkg | Snap | Flatpak | AppImage |
|---------|----------|------|---------|----------|
| Isolation | No | Yes (confined) | Yes (sandbox) | Optional |
| Dependencies | System | Bundled | Bundled | Bundled |
| Updates | Manual | Automatic | Manual | Manual |
| Size | Small | Large | Large | Large |
| Speed | Fast | Slower startup | Slower startup | Fast |

---

## 10. Best Practices

### Package Management
✅ Always `sudo apt update` before installing  
✅ Regularly run `sudo apt upgrade` for security  
✅ Use `apt` for interactive use, `apt-get` for scripts  
✅ Review changes before confirming installations  
✅ Keep repositories to minimum necessary  
✅ Use official repositories when possible

### Repository Management
✅ Backup `/etc/apt/sources.list` before changes  
✅ Use separate files in `sources.list.d/` for custom repos  
✅ Remove unused PPAs and repositories  
✅ Verify repository keys before adding  
✅ Be cautious with third-party repositories

### Dependency and Cleanup
✅ Run `sudo apt autoremove` periodically  
✅ Clean package cache: `sudo apt clean`  
✅ Don't blindly install with `--force`  
✅ Test in VM before production systems  
✅ Document custom packages and repositories

### From Source
✅ Use packages when available  
✅ Use `checkinstall` instead of `make install`  
✅ Document compilation steps  
✅ Keep source directory for uninstallation  
✅ Check for security updates manually

---

## Hands-On Labs

### Lab 1: Basic Package Operations

**Objective**: Master common APT commands.

```bash
# 1. Update package lists
sudo apt update

# 2. Search for htop
apt search htop

# 3. View package information
apt show htop

# 4. Check if installed
dpkg -l | grep htop

# 5. Install htop
sudo apt install htop

# 6. Run htop
htop  # Press 'q' to quit

# 7. View files installed by htop
dpkg -L htop

# 8. Check htop version
apt policy htop

# 9. Hold htop at current version
sudo apt-mark hold htop
apt-mark showhold

# 10. Unhold
sudo apt-mark unhold htop

# 11. Simulate upgrade
sudo apt upgrade -s | grep htop

# 12. Remove htop
sudo apt remove htop

# 13. Purge htop (remove configs)
sudo apt purge htop

# 14. Clean up
sudo apt autoremove
```

---

### Lab 2: Working with .deb Files

**Objective**: Download and install .deb packages manually.

```bash
# 1. Create working directory
mkdir ~/deb-lab
cd ~/deb-lab

# 2. Download a package (doesn't install)
apt download sl

# 3. List contents
dpkg -c sl*.deb

# 4. Extract package
dpkg-deb -x sl*.deb extracted/
ls -R extracted/

# 5. View package info
dpkg -I sl*.deb

# 6. Install with dpkg
sudo dpkg -i sl*.deb

# 7. Test installation
which sl
sl  # Watch the train!

# 8. View installed files
dpkg -L sl

# 9. Find package that owns the binary
dpkg -S $(which sl)

# 10. Remove package
sudo dpkg -r sl

# Cleanup
cd ~ && rm -rf deb-lab
```

---

### Lab 3: Repository Management

**Objective**: Add and manage custom repositories.

```bash
# 1. Backup sources.list
sudo cp /etc/apt/sources.list /etc/apt/sources.list.backup

# 2. View current repositories
cat /etc/apt/sources.list
ls /etc/apt/sources.list.d/

# 3. View repository keys
apt-key list | head -20

# 4. Add a PPA (example - git-core)
sudo add-apt-repository ppa:git-core/ppa
sudo apt update

# 5. View what PPA added
cat /etc/apt/sources.list.d/git-core-ubuntu-ppa-*.list

# 6. Check git versions available
apt policy git

# 7. Remove PPA
sudo add-apt-repository --remove ppa:git-core/ppa
sudo apt update

# 8. Create custom repository file
echo "# Custom repository" | sudo tee /etc/apt/sources.list.d/custom.list
# (Add repository line if you have one)

# 9. Remove custom file
sudo rm /etc/apt/sources.list.d/custom.list

# 10. Restore backup if needed
# sudo cp /etc/apt/sources.list.backup /etc/apt/sources.list
```

---

### Lab 4: Dependency Investigation

**Objective**: Understand package dependencies.

```bash
# 1. Install apache2 (web server)
sudo apt install apache2

# 2. View direct dependencies
apt depends apache2

# 3. View all dependencies recursively
apt-cache depends --recurse --no-recommends \
    --no-suggests --no-conflicts --no-breaks \
    --no-replaces --no-enhances apache2 | grep "^\w"

# 4. View reverse dependencies
apt rdepends apache2 | head -20

# 5. Check what would be removed
sudo apt remove -s apache2

# 6. Install without recommends
sudo apt install --no-install-recommends apache2

# 7. View package files
dpkg -L apache2 | grep bin

# 8. Check listening ports
sudo systemctl status apache2
sudo ss -tlnp | grep apache2

# 9. Test apache
curl http://localhost

# 10. Remove apache and dependencies
sudo apt purge apache2
sudo apt autoremove
```

---

### Lab 5: Compile from Source

**Objective**: Build software from source code.

```bash
# 1. Install build tools
sudo apt install build-essential

# 2. Create test program
mkdir ~/source-lab
cd ~/source-lab

cat > hello.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char *argv[]) {
    printf("Hello from compiled source!\n");
    printf("Compiled on: %s at %s\n", __DATE__, __TIME__);
    return 0;
}
EOF

# 3. Compile
gcc -o hello hello.c

# 4. Run
./hello

# 5. View binary info
file hello
ldd hello  # Show dynamic dependencies

# 6. Install to /usr/local/bin
sudo cp hello /usr/local/bin/

# 7. Run from anywhere
cd ~
which hello
hello

# 8. Create Makefile
cd ~/source-lab
cat > Makefile << 'EOF'
CC=gcc
CFLAGS=-Wall -O2
PREFIX=/usr/local

hello: hello.c
	$(CC) $(CFLAGS) -o hello hello.c

install: hello
	install -m 0755 hello $(PREFIX)/bin/

uninstall:
	rm -f $(PREFIX)/bin/hello

clean:
	rm -f hello
EOF

# 9. Use Makefile
make clean
make
sudo make install
sudo make uninstall

# 10. Try checkinstall (if available)
sudo apt install checkinstall
make clean
make
sudo checkinstall --pkgname=hello --pkgversion=1.0 \
    --maintainer="you@example.com" make install
# Creates a .deb package!

# Check if installed as package
dpkg -l | grep hello

# Remove
sudo apt remove hello

# Cleanup
cd ~ && rm -rf source-lab
```

---

## Knowledge Check

Test your understanding:

1. What's the difference between `apt upgrade` and `apt full-upgrade`?
2. What command updates the package index from repositories?
3. How do you install a local .deb file using apt?
4. What's the difference between `apt remove` and `apt purge`?
5. Where are APT repository configurations stored?
6. What does `apt-mark hold` do?
7. How do you fix broken dependencies?
8. What's the benefit of using `checkinstall` instead of `make install`?
9. What command shows which package provides a specific file?
10. How do you prevent recommended packages from being installed?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. - `upgrade`: Installs upgrades but never removes packages
   - `full-upgrade`: May remove packages if needed to resolve conflicts

2. `sudo apt update` - downloads package lists from repositories

3. `sudo apt install ./package.deb` - handles dependencies automatically

4. - `remove`: Uninstalls package but keeps configuration files
   - `purge`: Completely removes package including configuration files

5. - `/etc/apt/sources.list` - main file
   - `/etc/apt/sources.list.d/*.list` - additional repositories

6. Prevents a package from being upgraded (holds at current version)

7. `sudo apt install -f` or `sudo apt --fix-broken install`

8. Creates a .deb package that can be tracked and cleanly removed by the package manager

9. `dpkg -S /path/to/file` or `apt-file search filename`

10. `sudo apt install --no-install-recommends package-name`

</details>

---

## Advanced Challenges

1. **Repository Mirror**: Set up a local APT repository mirror for offline installations.

2. **Custom Package**: Create a complete .deb package with proper control files, pre/post install scripts.

3. **Dependency Resolver**: Write a script that visualizes package dependency trees.

4. **Automated Updates**: Create a cron job that updates packages and emails you a report.

5. **Package Comparison**: Compare the same package from different repositories and determine which would be installed.

---

## Additional Resources

- `man apt` - APT command line interface
- `man dpkg` - Debian package manager
- `man sources.list` - Repository configuration
- [Debian Policy Manual](https://www.debian.org/doc/debian-policy/)
- [Ubuntu Packaging Guide](https://packaging.ubuntu.com/html/)
- [APT HOWTO](https://www.debian.org/doc/manuals/apt-howto/)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Update and upgrade packages using APT
- [ ] Install and remove packages
- [ ] Search for and view package information
- [ ] Manage package repositories
- [ ] Add and remove PPAs
- [ ] Use dpkg for low-level package operations
- [ ] Handle dependency issues
- [ ] Clean package cache
- [ ] Hold packages at specific versions
- [ ] Compile software from source
- [ ] Use checkinstall to create packages
- [ ] Understand snap and flatpak basics

---

**Next Module**: [Module 05 - Process Management](../05-process-management/README.md)

---

*Last Updated: March 11, 2026*
