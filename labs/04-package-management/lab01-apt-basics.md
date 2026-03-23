# Lab 1: Package Management with APT

## Objective
Master package management on Ubuntu using APT (Advanced Package Tool) and dpkg.

## Prerequisites
- Ubuntu system with sudo access
- Internet connection for downloading packages
- Completion of Module 01

## Estimated Time
45 minutes

---

## Part 1: Understanding Package Management

### Exercise 1.1: APT Basics

```bash
# Update package index
sudo apt update

# View available upgrades
apt list --upgradable

# View installed packages
apt list --installed | head -20

# Count installed packages
apt list --installed | wc -l

# Search for a package
apt search nginx

# Show package information
apt show nginx

# View package details
apt-cache show nginx
```

**Questions:**
1. How many packages are currently installed? _______________________
2. How many packages can be upgraded? _______________________

### Exercise 1.2: Package Sources

```bash
# View package sources
cat /etc/apt/sources.list

# View additional sources
ls /etc/apt/sources.list.d/

# View repository keys
sudo apt-key list

# View package cache location
ls -lh /var/cache/apt/archives/ | head -20
```

---

## Part 2: Installing Packages

### Exercise 2.1: Basic Installation

```bash
# Install a simple package
sudo apt install tree

# Verify installation
which tree
tree --version

# Install multiple packages
sudo apt install htop curl wget

# Install without interactive prompts
sudo apt install -y vim

# Install specific version (if available)
apt-cache policy nginx
# sudo apt install nginx=<version>

# Simulate installation (dry run)
sudo apt install --dry-run nginx
```

### Exercise 2.2: Installation Options

```bash
# Download package without installing
sudo apt install --download-only cowsay

# View downloaded package
ls -lh /var/cache/apt/archives/cowsay*

# Install from local cache (already downloaded)
sudo apt install cowsay

# Reinstall package
sudo apt install --reinstall tree

# Fix broken installations
sudo apt install -f
```

---

## Part 3: Removing Packages

### Exercise 3.1: Uninstallation Methods

```bash
# Remove package (keep config files)
sudo apt remove cowsay

# Verify binary is gone but check config
which cowsay
dpkg -L cowsay 2>/dev/null | grep etc

# Purge package (remove everything)
sudo apt purge cowsay

# Remove unused dependencies
sudo apt autoremove

# Remove unused dependencies and purge
sudo apt autoremove --purge
```

### Exercise 3.2: Cleaning Up

```bash
# View cache size
du -sh /var/cache/apt/archives/

# Clean package cache (remove .deb files)
sudo apt clean

# View cache size after cleaning
du -sh /var/cache/apt/archives/

# Auto-clean (remove only obsolete packages)
sudo apt autoclean

# Remove old kernels (be careful!)
dpkg -l | grep linux-image
# sudo apt autoremove
```

---

## Part 4: Updating and Upgrading

### Exercise 4.1: System Updates

```bash
# Update package index (refresh metadata)
sudo apt update

# Upgrade installed packages (safe)
sudo apt upgrade

# Simulate upgrade
sudo apt upgrade --dry-run

# Full upgrade (may remove packages if needed)
sudo apt full-upgrade

# Dist upgrade (for distribution upgrades)
# sudo apt dist-upgrade
```

### Exercise 4.2: Selective Updates

```bash
# Hold a package (prevent upgrade)
sudo apt-mark hold vim

# View held packages
apt-mark showhold

# Unhold package
sudo apt-mark unhold vim

# Check if specific package can be upgraded
apt list --upgradable | grep vim

# Upgrade specific package only
# sudo apt install --only-upgrade vim
```

---

## Part 5: Package Information and Dependencies

### Exercise 5.1: Querying Packages

```bash
# Show package details
apt show nginx

# Show package dependencies
apt-cache depends nginx

# Show reverse dependencies (what needs this package)
apt-cache rdepends nginx | head -20

# Show package version in all repositories
apt-cache policy nginx

# List files installed by package
dpkg -L tree

# Find which package owns a file
dpkg -S /usr/bin/tree

# Search for package containing file
apt-file search /usr/bin/tree 2>/dev/null || echo "apt-file not installed"
```

### Exercise 5.2: Package Status

```bash
# Check if package is installed
dpkg -l | grep tree

# Get detailed package status
dpkg -s tree

# List all installed packages
dpkg -l

# List packages with specific pattern
dpkg -l | grep ^ii

# Count installed packages
dpkg -l | grep ^ii | wc -l

# View package selection states
# ii = installed
# rc = removed, config files remain
# un = uninstalled completely
```

---

## Part 6: Working with .deb Files

### Exercise 6.1: Manual Package Installation

```bash
# Download a .deb package manually
cd ~/Downloads
wget http://archive.ubuntu.com/ubuntu/pool/universe/h/hello/hello_2.10-2ubuntu4_amd64.deb 2>/dev/null || \
    echo "Download failed or package unavailable"

# View package contents
dpkg -c hello_*.deb 2>/dev/null || echo "Package not found"

# Install .deb file
sudo dpkg -i hello_*.deb 2>/dev/null || echo "Install dependencies first"

# Fix dependency issues
sudo apt install -f

# Verify installation
which hello
hello

# Remove
sudo dpkg -r hello
```

### Exercise 6.2: Creating Package Lists

```bash
# Export list of installed packages
dpkg --get-selections > installed_packages.txt

# View the list
head installed_packages.txt

# Restore packages on another system:
# sudo dpkg --set-selections < installed_packages.txt
# sudo apt-get dselect-upgrade
```

---

## Part 7: Repository Management

### Exercise 7.1: Adding Repositories

```bash
# Add universe repository (usually already enabled)
sudo add-apt-repository universe

# Add a PPA (Personal Package Archive)
# Example: sudo add-apt-repository ppa:example/ppa

# Update after adding repository
sudo apt update

# List enabled repositories
grep -r --include='*.list' '^deb ' /etc/apt/sources.list /etc/apt/sources.list.d/
```

### Exercise 7.2: Repository Priorities

```bash
# View package priorities
apt-cache policy

# View specific package priority
apt-cache policy nginx

# Create apt preferences (advanced)
# cat /etc/apt/preferences
```

---

##Part 8: Advanced APT Operations

### Exercise 8.1: APT Logs and History

```bash
# View APT history
cat /var/log/apt/history.log | head -50

# View recent installations
grep "install " /var/log/apt/history.log | tail -20

# View dpkg log
cat /var/log/dpkg.log | tail -50

# Find when package was installed
grep "install" /var/log/dpkg.log | grep tree
```

### Exercise 8.2: APT Configuration

```bash
# View APT configuration
apt-config dump | head -20

# View specific config value
apt-config dump | grep Cache-Limit

# Create custom apt configuration
sudo tee /etc/apt/apt.conf.d/99custom << 'EOF'
APT::Get::Show-Upgraded "true";
APT::Get::Show-Versions "true";
EOF

# Test configuration
apt show tree
```

---

## Part 9: Troubleshooting

### Exercise 9.1: Common Issues

```bash
# Fix broken packages
sudo apt install -f

# Reconfigure packages
sudo dpkg --configure -a

# Fix interrupted upgrade
sudo dpkg --configure -a
sudo apt update
sudo apt upgrade

# Clear APT cache and rebuild
sudo rm -rf /var/lib/apt/lists/*
sudo apt update

# Check for held packages
apt-mark showhold

# Check for obsolete packages
dpkg -l | grep ^rc
```

### Exercise 9.2: Verification and Repair

```bash
# Verify package integrity
sudo debsums -c

# Install debsums if not available
sudo apt install -y debsums

# Check specific package
debsums tree

# List changed config files
dpkg-query -W -f='${Conffiles}\n' tree
```

---

## Challenge Exercises

### Challenge 1: Package Audit Script

Create a script that generates a report of:
- Total installed packages
- Recently installed packages (last 7 days)
- Upgradable packages
- Disk space used by package cache

<details>
<summary>Solution</summary>

```bash
cat > package_audit.sh << 'EOF'
#!/bin/bash

echo "=== Package Management Audit ==="
echo "Date: $(date)"
echo ""

echo "Total Installed Packages: $(dpkg -l | grep ^ii | wc -l)"
echo ""

echo "Recently Installed Packages (last 7 days):"
find /var/log/apt -name "history.log*" -mtime -7 -exec cat {} \; | \
    grep "Install:" | tail -10
echo ""

echo "Upgradable Packages:"
apt list --upgradable 2>/dev/null | tail -n +2 | wc -l
apt list --upgradable 2>/dev/null | tail -n +2 | head -10
echo ""

echo "Package Cache Disk Usage:"
du -sh /var/cache/apt/archives/
echo ""

echo "Top 10 Largest Installed Packages:"
dpkg-query -Wf '${Installed-Size}\t${Package}\n' | sort -rn | head -10 | \
    awk '{printf "%8d KB  %s\n", $1, $2}'
echo ""

echo "Audit Complete!"
EOF

chmod +x package_audit.sh
./package_audit.sh
```
</details>

### Challenge 2: Backup Installed Packages

Create a backup script for all installed packages that can restore on a new system.

<details>
<summary>Solution</summary>

```bash
cat > backup_packages.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="$HOME/package_backup"
DATE=$(date +%Y%m%d_%H%M%S)

mkdir -p "$BACKUP_DIR"

# Backup package list
dpkg --get-selections > "$BACKUP_DIR/packages_$DATE.txt"

# Backup sources.list
sudo cp /etc/apt/sources.list "$BACKUP_DIR/sources.list_$DATE"

# Backup source list directory
sudo tar czf "$BACKUP_DIR/sources.list.d_$DATE.tar.gz" /etc/apt/sources.list.d/

echo "Backup created in $BACKUP_DIR"
ls -lh "$BACKUP_DIR"

# To restore:
# sudo dpkg --set-selections < packages.txt
# sudo apt-get dselect-upgrade
EOF

chmod +x backup_packages.sh
./backup_packages.sh
```
</details>

### Challenge 3: Dependency Analyzer

Write a script that shows the full dependency tree for a package.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

if [ $# -ne 1 ]; then
    echo "Usage: $0 <package-name>"
    exit 1
fi

PACKAGE=$1

echo "=== Dependency Tree for $PACKAGE ==="
echo ""

# Check if package exists
if ! apt-cache show $PACKAGE &>/dev/null; then
    echo "Package not found"
    exit 1
fi

# Show direct dependencies
echo "Direct Dependencies:"
apt-cache depends $PACKAGE | grep Depends | awk '{print "  " $2}'
echo ""

# Show reverse dependencies
echo "Packages that depend on $PACKAGE:"
apt-cache rdepends $PACKAGE | tail -n +3 | head -10
echo ""

# Show full tree with apt-rdepends (if installed)
if command -v apt-rdepends &>/dev/null; then
    echo "Full Dependency Tree:"
    apt-rdepends $PACKAGE | head -50
else
    echo "Install apt-rdepends for full tree: sudo apt install apt-rdepends"
fi
```
</details>

---

## Verification Checklist

- [ ] Updated package index with apt update
- [ ] Installed packages with apt install
- [ ] Removed packages with apt remove and purge
- [ ] Upgraded system with apt upgrade
- [ ] Queried package information
- [ ] Worked with .deb files directly
- [ ] Managed repositories
- [ ] Viewed APT logs and history
- [ ] Troubleshot package issues
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# Update and Upgrade
sudo apt update                # Update package index
sudo apt upgrade               # Upgrade packages
sudo apt full-upgrade          # Full upgrade

# Install and Remove
sudo apt install PKG           # Install package
sudo apt remove PKG            # Remove package
sudo apt purge PKG             # Remove with configs
sudo apt autoremove            # Remove unused deps

# Search and Info
apt search PATTERN             # Search packages
apt show PKG                   # Show package info
apt list --installed           # List installed
apt list --upgradable          # List upgradable

# Maintenance
sudo apt clean                 # Clean cache
sudo apt autoclean             # Remove old packages
sudo apt install -f            # Fix broken packages

# Package Query (dpkg)
dpkg -l                        # List packages
dpkg -L PKG                    # List package files
dpkg -S FILE                   # Find package for file
dpkg -s PKG                    # Package status
```

---

## Cleanup

```bash
# Remove test packages
sudo apt remove -y tree cowsay hello 2>/dev/null
sudo apt autoremove -y

# Clean up downloads
rm -f ~/Downloads/hello_*.deb
rm -f installed_packages.txt
rm -f package_audit.sh backup_packages.sh
rm -rf ~/package_backup

echo "Package management lab cleanup complete"
```

---

## Next Steps

Proceed to **Lab 2: Compiling Software from Source** to understand building packages manually.

---

**Congratulations! You've completed Lab 1: Package Management with APT!** 📦
