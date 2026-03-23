# Lab 03: Repository Management and PPAs

## Objective

Master the management of APT repositories, add and remove PPAs, understand repository configuration, manage signing keys, and configure custom package sources.

**Estimated Time**: 50 minutes

---

## Prerequisites

- Completion of previous package management labs
- Understanding of APT and dpkg
- Access to a Debian/Ubuntu system with internet connection
- Sudo privileges

---

## Part 1: Understanding Repository Structure

### Exercise 1.1: View Current Repositories

```bash
# Main sources list
cat /etc/apt/sources.list

# Additional repository files
ls -la /etc/apt/sources.list.d/

# View all active repositories
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null
```

### Exercise 1.2: Understanding sources.list Format

Repository line format:
```
deb|deb-src  URL  DISTRIBUTION  COMPONENTS
```

Example:
```bash
# Main Ubuntu repositories
deb http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
```

Fields:
- **deb** = binary packages, **deb-src** = source packages
- **URL** = repository location
- **DISTRIBUTION** = Ubuntu codename (jammy, focal, etc.)
- **COMPONENTS** = main, restricted, universe, multiverse

```bash
# Check your Ubuntu codename
lsb_release -cs

# Find matching repositories
grep "$(lsb_release -cs)" /etc/apt/sources.list | head -5
```

### Exercise 1.3: Repository Components

Ubuntu repository components:
- **main**: Officially supported, open-source software
- **restricted**: Officially supported, proprietary software
- **universe**: Community-maintained, open-source
- **multiverse**: Not officially supported, proprietary

```bash
# See which components you have enabled
grep ^deb /etc/apt/sources.list | awk '{print $4, $5, $6, $7}' | sort -u
```

---

## Part 2: Managing Repository Sources

### Exercise 2.1: Backup Repository Configuration

```bash
# Create backup directory
mkdir -p ~/apt-backup

# Backup main sources list
sudo cp /etc/apt/sources.list ~/apt-backup/sources.list.backup

# Backup additional sources
sudo cp -r /etc/apt/sources.list.d/ ~/apt-backup/sources.list.d.backup/

# Verify backup
ls -la ~/apt-backup/
```

### Exercise 2.2: Update Package Lists

```bash
# Update from all repositories
sudo apt update

# Observe which repositories are contacted
# Note any errors or warnings
```

### Exercise 2.3: Enable Source Repositories

```bash
# Check if source repositories are enabled
grep ^deb-src /etc/apt/sources.list

# Enable source repositories for main
sudo sed -i 's/^# deb-src/deb-src/' /etc/apt/sources.list

# Update
sudo apt update

# Now you can get source code
apt source coreutils  # Downloads source (doesn't require sudo)
ls coreutils*/

# Cleanup
rm -rf coreutils*/
```

### Exercise 2.4: Disable a Component

```bash
# Temporarily disable multiverse (example)
sudo cp /etc/apt/sources.list /etc/apt/sources.list.pre-modify

# Comment out multiverse-related lines (educational - don't actually do this)
# sudo sed -i '/multiverse/s/^deb/#deb/' /etc/apt/sources.list

# Restore
sudo cp /etc/apt/sources.list.pre-modify /etc/apt/sources.list
```

---

## Part 3: Working with PPAs

### Exercise 3.1: What is a PPA?

PPA = Personal Package Archive
- Hosted on Launchpad
- Allows users to distribute packages
- Often has newer versions than Ubuntu repos

```bash
# Install add-apt-repository tool (if not present)
sudo apt install software-properties-common
```

### Exercise 3.2: Add a PPA

```bash
# Add Git PPA (for latest Git version)
sudo add-apt-repository ppa:git-core/ppa

# This does several things:
# 1. Adds repository to /etc/apt/sources.list.d/
# 2. Downloads and adds GPG key
# 3. Runs apt update

# View what was added
cat /etc/apt/sources.list.d/git-core-ubuntu-ppa-*.list
```

### Exercise 3.3: Check Available Versions

```bash
# Before PPA
apt policy git

# Check if newer version available from PPA
apt  list --upgradable | grep git

# View all available versions
apt-cache madison git
```

### Exercise 3.4: Remove a PPA

```bash
# Remove the PPA
sudo add-apt-repository --remove ppa:git-core/ppa

# Manual removal alternative:
# sudo rm /etc/apt/sources.list.d/git-core-ubuntu-ppa-*.list
# sudo apt update

# Verify removal
ls /etc/apt/sources.list.d/ | grep git
```

### Exercise 3.5: Add PPA Manually

```bash
# Instead of add-apt-repository, do it manually

# 1. Create repository file
echo "deb http://ppa.launchpad.net/deadsnakes/ppa/ubuntu $(lsb_release -cs) main" | \
    sudo tee /etc/apt/sources.list.d/deadsnakes-ppa.list

# 2. Add GPG key
sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys F23C5A6CF475977595C89F51BA6932366A755776

# 3. Update
sudo apt update

# 4. Remove (cleanup)
sudo rm /etc/apt/sources.list.d/deadsnakes-ppa.list
sudo apt update
```

---

## Part 4: managing GPG Keys

### Exercise 4.1: List Repository Keys

```bash
# List all trusted keys
apt-key list 2>/dev/null || echo "apt-key is deprecated"

# New method (Ubuntu 22.04+)
ls /etc/apt/trusted.gpg.d/

# View key details
gpg --show-keys /etc/apt/trusted.gpg.d/*.gpg 2>/dev/null | head -20
```

### Exercise 4.2: Add a GPG Key

```bash
# Old method (deprecated but still works)
# sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys KEYID

# New method: Download and add key
wget -qO - https://download.docker.com/linux/ubuntu/gpg | \
    gpg --dearmor | \
    sudo tee /etc/apt/trusted.gpg.d/docker.gpg > /dev/null

# Verify key was added
ls -la /etc/apt/trusted.gpg.d/docker.gpg

# Cleanup
sudo rm /etc/apt/trusted.gpg.d/docker.gpg
```

### Exercise 4.3: Troubleshoot Key Errors

```bash
# Simulate unsigned repository error
echo "deb http://ppa.launchpad.net/example/ppa/ubuntu $(lsb_release -cs) main" | \
    sudo tee /etc/apt/sources.list.d/test-unsigned.list

# Update (will show key error)
sudo apt update 2>&1 | grep -i "key\|signature"

# Remove test repository
sudo rm /etc/apt/sources.list.d/test-unsigned.list
sudo apt update
```

---

## Part 5: Custom Repositories

### Exercise 5.1: Add Third-Party Repository

```bash
# Example: Add Node.js repository
# 1. Import GPG key
curl -fsSL https://deb.nodesource.com/gpgkey/nodesource.gpg.key | \
    sudo gpg --dearmor -o /etc/apt/trusted.gpg.d/nodesource.gpg 2>/dev/null || \
    echo "Network required for this exercise"

# 2. Add repository
# echo "deb https://deb.nodesource.com/node_18.x $(lsb_release -cs) main" | \
#     sudo tee /etc/apt/sources.list.d/nodesource.list

# 3. Update
# sudo apt update

# 4. Check available
# apt policy nodejs

# Cleanup (comment these out if you actually added it)
# sudo rm /etc/apt/sources.list.d/nodesource.list
# sudo rm /etc/apt/trusted.gpg.d/nodesource.gpg
# sudo apt update
```

### Exercise 5.2: Repository Priorities

```bash
# Create preferences file to set repository priority
sudo mkdir -p /etc/apt/preferences.d/

# Example: Prefer packages from Ubuntu repositories
cat << 'EOF' | sudo tee /etc/apt/preferences.d/ubuntu-priority
Package: *
Pin: release o=Ubuntu
Pin-Priority: 900

Package: *
Pin: origin ppa.launchpad.net
Pin-Priority: 800
EOF

# View priorities
apt-cache policy | head -20

# Check specific package policy
apt-cache policy git

# Cleanup
sudo rm /etc/apt/preferences.d/ubuntu-priority
```

### Exercise 5.3: Pin Specific Package Version

```bash
# Prevent a package from being upgraded
sudo apt-mark hold ansible

# View held packages
apt-mark showhold

# Release the hold
sudo apt-mark unhold ansible

# Alternative: Using preferences
# cat << 'EOF' | sudo tee /etc/apt/preferences.d/hold-ansible
# Package: ansible
# Pin: version 2.10.*
# Pin-Priority: 1001
# EOF
```

---

## Part 6: Repository Troubleshooting

### Exercise 6.1: Diagnose Repository Problems

```bash
# Check repository accessibility
sudo apt update --print-uris | grep "^'" | head -10

# Test specific repository URL
curl -I http://archive.ubuntu.com/ubuntu/dists/$(lsb_release -cs)/Release

# Check DNS resolution
nslookup archive.ubuntu.com

# Verify proxy settings (if applicable)
echo $http_proxy
echo $https_proxy
```

### Exercise 6.2: Handle Mirror Issues

```bash
# Use different mirror
sudo sed -i 's|http://archive.ubuntu.com/ubuntu|http://us.archive.ubuntu.com/ubuntu|g' \
    /etc/apt/sources.list.backup

# Or use mirror selector
# sudo apt install netselect-apt
# sudo netselect-apt

# Restore original
sudo cp ~/apt-backup/sources.list.backup /etc/apt/sources.list.restore
```

### Exercise 6.3: Clean Repository Cache

```bash
# Remove downloaded package files
sudo apt clean

# Remove old package files
sudo apt autoclean

# Remove repository lists
sudo rm -rf /var/lib/apt/lists/*

# Rebuild cache
sudo apt update
```

---

## Part 7: Advanced Repository Management

### Exercise 7.1: Set Up Local Repository Mirror

```bash
# Install required tools
sudo apt install apt-mirror

# View configuration
cat /etc/apt/mirror.list

# Note: Actually running apt-mirror downloads gigabytes of data
# so we'll just understand the concept

echo "Local mirrors are useful for:"
echo "- Offline installations"
echo "- Saving bandwidth"
echo "- Faster updates for multiple systems"
```

### Exercise 7.2: Create Simple Local Repository

```bash
# Create directory for local repo
mkdir -p ~/local-repo
cd ~/local-repo

# Download some packages
apt download htop neofetch sl

# Create package index
dpkg-scanpackages . /dev/null | gzip -9c > Packages.gz

# Add to sources (for testing)
echo "deb [trusted=yes] file:///home/$USER/local-repo ./" | \
    sudo tee /etc/apt/sources.list.d/local-repo.list

# Update
sudo apt update

# Should see your local repository listed

# Cleanup
sudo rm /etc/apt/sources.list.d/local-repo.list
sudo apt update
cd ~
rm -rf local-repo
```

### Exercise 7.3: Repository Reporting

```bash
# Count enabled repositories
echo "Total enabled repositories:"
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | wc -l

# List unique repository hosts
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | \
    awk '{print $2}' | sort -u

# Show repository distribution
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | \
    awk '{print $3}' | sort | uniq -c
```

---

## Challenge Exercises

### Challenge 1: Repository Auditor

Create a script that audits repository configuration and reports issues.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

echo "=== APT Repository Audit ==="
echo ""

# Backup status
echo "1. Checking backups..."
if [ -f ~/apt-backup/sources.list.backup ]; then
    echo "   ✓ Backup exists"
    echo "   Last backup: $(stat -c %y ~/apt-backup/sources.list.backup | cut -d. -f1)"
else
    echo "   ✗ No backup found - run: sudo cp /etc/apt/sources.list ~/apt-backup/"
fi
echo ""

# Count repositories
echo "2. Repository count:"
total=$(grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | wc -l)
ppas=$(grep -h ppa /etc/apt/sources.list.d/* 2>/dev/null | wc -l)
echo "   Total: $total"
echo "   PPAs: $ppas"
echo ""

# Check for duplicate entries
echo "3. Checking for duplicates..."
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | \
    sort | uniq -d | while read line; do
        echo "   ⚠  Duplicate: $line"
    done
echo ""

# Check repository accessibility
echo "4. Testing repository URLs..."
grep -h ^deb /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | \
    awk '{print $2}' | sort -u | while read url; do
        host=$(echo $url | sed 's|.*://||' | cut -d/ -f1)
        if ping -c 1 -W 2 $host >/dev/null 2>&1; then
            echo "   ✓ $host reachable"
        else
            echo "   ✗ $host unreachable"
        fi
    done
echo ""

# Check for deprecated apt-key
echo "5. Checking key management..."
if apt-key list 2>&1 | grep -q "Warning"; then
    echo "   ⚠  apt-key is deprecated, migrate to /etc/apt/trusted.gpg.d/"
else
    echo "   ✓ Using modern key management"
fi
echo ""

# Source repositories
echo "6. Source repositories:"
src_count=$(grep -h ^deb-src /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null | wc -l)
echo "   Enabled: $src_count"
echo ""

echo "Audit complete"
```
</details>

### Challenge 2: PPA Manager

Create a comprehensive PPA management tool.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

list_ppas() {
echo "=== Installed PPAs ==="
    grep -r "^deb.*ppa" /etc/apt/sources.list.d/ 2>/dev/null | \
        cut -d: -f2 | awk '{print $2}' | sed 's|http://ppa.launchpad.net/||' | \
        sed 's|/ubuntu.*||' | sort -u | nl
}

add_ppa() {
    local ppa="$1"
    echo "Adding PPA: $ppa"
    sudo add-apt-repository -y "ppa:$ppa"
    echo "✓ PPA added"
}

remove_ppa() {
    local ppa="$1"
    echo "Removing PPA: $ppa"
    sudo add-apt-repository -y --remove "ppa:$ppa"
    echo "✓ PPA removed"
}

purge_ppas() {
    echo "Removing ALL PPAs..."
    read -p "Are you sure? (yes/no): " confirm
    if [ "$confirm" = "yes" ]; then
        sudo rm /etc/apt/sources.list.d/*ppa*.list
        sudo apt update
        echo "✓ All PPAs removed"
    else
        echo "Cancelled"
    fi
}

check_ppa_packages() {
    local ppa="$1"
    echo "Packages from PPA: $ppa"
    
    # This is simplified - real implementation would parse apt-cache policy
    apt list --installed 2>/dev/null | grep -i "$ppa" || echo "No packages found"
}

case "${1:-list}" in
    list)
        list_ppas
        ;;
    add)
        if [ -z "$2" ]; then
            echo "Usage: $0 add <ppa-name>"
            echo "Example: $0 add git-core/ppa"
            exit 1
        fi
        add_ppa "$2"
        ;;
    remove)
        if [ -z "$2" ]; then
            echo "Usage: $0 remove <ppa-name>"
            exit 1
        fi
        remove_ppa "$2"
        ;;
    packages)
        if [ -z "$2" ]; then
            echo "Usage: $0 packages <ppa-name>"
            exit 1
        fi
        check_ppa_packages "$2"
        ;;
    purge)
        purge_ppas
        ;;
    *)
        echo "Usage: $0 {list|add|remove|packages|purge} [ppa-name]"
        ;;
esac
```
</details>

### Challenge 3: Repository Backup and Restore

Create a comprehensive backup/restore tool for repository configuration.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

BACKUP_DIR="$HOME/apt-config-backup-$(date +%Y%m%d-%H%M%S)"

backup_repos() {
    echo "Creating repository backup..."
    mkdir -p "$BACKUP_DIR"
    
    # Backup sources.list
    sudo cp /etc/apt/sources.list "$BACKUP_DIR/"
    
    # Backup sources.list.d
    sudo cp -r /etc/apt/sources.list.d/ "$BACKUP_DIR/"
    
    # Backup preferences
    if [ -d /etc/apt/preferences.d/ ]; then
        sudo cp -r /etc/apt/preferences.d/ "$BACKUP_DIR/"
    fi
    
    # Backup keys
    sudo cp -r /etc/apt/trusted.gpg.d/ "$BACKUP_DIR/"
    if [ -f /etc/apt/trusted.gpg ]; then
        sudo cp /etc/apt/trusted.gpg "$BACKUP_DIR/"
    fi
    
    # Create manifest
    cat > "$BACKUP_DIR/manifest.txt" << EOF
Backup created: $(date)
System: $(lsb_release -d | cut -f2-)
Codename: $(lsb_release -cs)

Repositories backed up:
$(grep -h ^deb "$BACKUP_DIR/sources.list" "$BACKUP_DIR/sources.list.d/*" 2>/dev/null | wc -l)

PPAs backed up:
$(grep -rh ppa "$BACKUP_DIR/sources.list.d/" 2>/dev/null | wc -l)
EOF
    
    # Change ownership
    sudo chown -R $USER:$USER "$BACKUP_DIR"
    
    echo "✓ Backup created: $BACKUP_DIR"
    cat "$BACKUP_DIR/manifest.txt"
}

restore_repos() {
    local backup_dir="$1"
    
    if [ ! -d "$backup_dir" ]; then
        echo "Error: Backup directory not found: $backup_dir"
        exit 1
    fi
    
    echo "WARNING: This will replace current repository configuration"
    echo "Backup location: $backup_dir"
    cat "$backup_dir/manifest.txt"
    echo ""
    read -p "Continue with restore? (yes/no): " confirm
    
    if [ "$confirm" != "yes" ]; then
        echo "Restore cancelled"
        exit 0
    fi
    
    echo "Restoring repositories..."
    
    # Restore sources.list
    sudo cp "$backup_dir/sources.list" /etc/apt/
    
    # Restore sources.list.d
    sudo rm -rf /etc/apt/sources.list.d/*
    sudo cp -r "$backup_dir/sources.list.d/"* /etc/apt/sources.list.d/
    
    # Restore preferences
    if [ -d "$backup_dir/preferences.d" ]; then
        sudo cp -r "$backup_dir/preferences.d/"* /etc/apt/preferences.d/
    fi
    
    # Restore keys
    sudo cp -r "$backup_dir/trusted.gpg.d/"* /etc/apt/trusted.gpg.d/
    if [ -f "$backup_dir/trusted.gpg" ]; then
        sudo cp "$backup_dir/trusted.gpg" /etc/apt/
    fi
    
    # Update
    sudo apt update
    
    echo "✓ Restore complete"
}

case "${1:-backup}" in
    backup)
        backup_repos
        ;;
    restore)
        if [ -z "$2" ]; then
            echo "Available backups:"
            ls -d ~/apt-config-backup-* 2>/dev/null || echo "No backups found"
            echo ""
            echo "Usage: $0 restore <backup_directory>"
            exit 1
        fi
        restore_repos "$2"
        ;;
    *)
        echo "Usage: $0 {backup|restore} [backup_directory]"
        ;;
esac
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] View and understand /etc/apt/sources.list format
- [ ] Add and remove PPAs using add-apt-repository
- [ ] Manually add repositories to sources.list.d/
- [ ] Manage GPG signing keys
- [ ] Set repository priorities with apt preferences
- [ ] Hold and unhold package versions
- [ ] Troubleshoot repository errors
- [ ] Create backup of repository configuration
- [ ] Understand difference between main, restricted, universe, multiverse

---

## Quick Reference

### Repository Files
```bash
/etc/apt/sources.list               # Main repository list
/etc/apt/sources.list.d/            # Additional repositories
/etc/apt/preferences.d/             # Repository priorities
/etc/apt/trusted.gpg.d/             # GPG keys
```

### Managing PPAs
```bash
sudo add-apt-repository ppa:name/ppa    # Add PPA
sudo add-apt-repository --remove ppa:name/ppa  # Remove PPA
```

### Repository Commands
```bash
sudo apt update                     # Update package lists
sudo apt edit-sources               # Edit sources interactively
apt-cache policy package            # View available versions
```

### Holding Packages
```bash
sudo apt-mark hold package          # Prevent upgrades
sudo apt-mark unhold package        # Allow upgrades
apt-mark showhold                   # List held packages
```

---

## Cleanup

```bash
# Restore original configuration if modified
sudo cp ~/apt-backup/sources.list.backup /etc/apt/sources.list
sudo rm /etc/apt/sources.list.d/test-*.list 2>/dev/null
sudo apt update
```

---

## Key Takeaways

1. **sources.list** contains main Ubuntu repositories
2. **sources.list.d/** holds additional repository files
3. **PPAs** provide newer/alternative software versions
4. **GPG keys** ensure package authenticity
5. **apt update** refreshes package lists from repositories
6. Use **add-apt-repository** for PPAs (easier than manual)
7. **Repository priorities** control which version gets installed
8. **Hold packages** to prevent unwanted upgrades
9. Always **backup** before modifying repository configuration
10. **Test repository changes** carefully to avoid broken systems

**Next Lab**: [Lab 04 - Dependency Investigation](lab04-dependencies.md)
