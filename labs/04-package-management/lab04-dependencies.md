# Lab 04: Dependency Investigation and Resolution

## Objective

Master package dependency analysis, understand dependency trees, troubleshoot dependency conflicts, resolve broken dependencies, and learn advanced apt-cache techniques for dependency investigation.

**Estimated Time**: 55 minutes

---

## Prerequisites

- Completion of previous package management labs
- Understanding of APT and repositories
- Basic command-line skills
- Sudo privileges

---

## Part 1: Understanding Dependencies

### Exercise 1.1: What Are Dependencies?

```bash
# Install a package with dependencies
sudo apt install tree

# View what was installed
apt list --installed | grep -E "(tree|lib)" | head -10

# Dependencies are other packages required for a package to work
# Libraries, tools, frameworks, etc.
```

### Exercise 1.2: Types of Dependencies

```bash
# Depends: Required for package to function
# Recommends: Strongly suggested but not required
# Suggests: Optional, enhances functionality
# Pre-Depends: Must be installed and configured first
# Breaks: Specifies incompatible packages
# Conflicts: Cannot be installed together

# View dependency types
apt-cache show nginx | grep -E "^(Depends|Recommends|Suggests|Conflicts):"
```

### Exercise 1.3: View Package Dependencies

```bash
# Method 1: apt-cache depends
apt-cache depends vim

# Method 2: apt show
apt show vim | grep -A 10 "^Depends:"

# Method 3: dpkg (for installed packages)
dpkg -s vim 2>/dev/null | grep -E "^Depends:"
```

---

## Part 2: Dependency Discovery

### Exercise 2.1: Show Direct Dependencies

```bash
# Direct dependencies only (packages that vim requires)
apt-cache depends vim | grep "Depends:" | awk '{print $2}'

# Dependencies without recommends
apt-cache depends --no-recommends vim

# Dependencies without suggests or recommends
apt-cache depends --no-recommends --no-suggests vim

# Just required dependencies
apt-cache depends --important vim
```

### Exercise 2.2: Reverse Dependencies

Find what packages depend ON a package:

```bash
# What depends on git?
apt-cache rdepends git | head -20

# Installed packages that depend on libssl3
apt-cache rdepends libssl3 --installed

# Reverse dependencies without recommends
apt-cache rdepends --no-recommends git | head -20
```

### Exercise 2.3: Deep Dependency Tree

```bash
# Install apt-rdepends for recursive dependency viewing
sudo apt install apt-rdepends

# Show full dependency tree
apt-rdepends vim | head -30

# Show only required dependencies (excludes recommends)
apt-rdepends --state-follow=Installed vim | head -30

# Graphviz visualization (if you have graphviz)
# apt-rdepends --dotty vim | dot -Tpng > vim-deps.png
```

### Exercise 2.4: Count Total Dependencies

```bash
# Count all dependencies (recursive)
apt-rdepends vim | grep "^  " | wc -l

# Create dependency counter function
count_deps() {
    local pkg="$1"
    echo "Dependencies for $pkg:"
    echo "  Direct: $(apt-cache depends --no-suggests --no-recommends $pkg | grep Depends | wc -l)"
    echo "  Total (recursive with apt-rdepends): $(apt-rdepends --state-follow=Installed $pkg 2>/dev/null | grep "^  " | sort -u | wc -l)"
}

count_deps nginx
```

---

## Part 3: Dependency Conflicts and Resolution

### Exercise 3.1: Simulate Dependency Problem

```bash
# Download a package without installing
apt download cowsay

# Try to install with dpkg (will show dependency errors)
sudo dpkg -i cowsay*.deb

# Check status - it's in a broken state
dpkg -l cowsay

# See the problem
apt-cache policy cowsay
```

### Exercise 3.2: Fix Broken Dependencies

```bash
# Method 1: apt install -f (fix broken)
sudo apt install -f

# This installs missing dependencies and fixes the broken state

# Verify fix
dpkg -l cowsay
```

### Exercise 3.3: Unmet Dependencies Investigation

```bash
# Create a test scenario (educational)
# Force removal of a library (DANGEROUS - don't do in production)

# Alternative: Just examine what would happen
apt-cache depends python3 | grep Depends

# Simulate removing a dependency
sudo apt-get --simulate remove libpython3.10-stdlib

# See what else would be removed (cascade effect)
```

### Exercise 3.4: Held Broken Packages

```bash
# Hold a package
sudo apt-mark hold git

# Try to upgrade
sudo apt upgrade
# If git has updates, they'll be held back

# Show held packages
apt-mark showhold

# Release hold
sudo apt-mark unhold git
```

---

## Part 4: Advanced Dependency Analysis

### Exercise 4.1: Find Orphaned Packages

```bash
# Install deborphan
sudo apt install deborphan

# Find orphaned libraries (nothing depends on them)
deborphan

# Find all orphans (including non-libraries)
deborphan --all-packages

# Remove orphans (be careful!)
# sudo apt autoremove --purge $(deborphan)
```

### Exercise 4.2: List Manually Installed Packages

```bash
# Packages you explicitly installed (not dependencies)
apt-mark showmanual | head -20

# Compare with all installed packages
echo "Manual: $(apt-mark showmanual | wc -l)"
echo "Auto: $(apt-mark showauto | wc -l)"
echo "Total: $(dpkg -l | grep ^ii | wc -l)"
```

### Exercise 4.3: Change Package Installation Reason

```bash
# Mark package as manually installed
sudo apt-mark manual tree

# Mark as automatically installed (dependency)
sudo apt-mark auto tree

# Now tree might be removed by autoremove if nothing depends on it
apt-mark showmanual | grep tree
```

### Exercise 4.4: Find Packages by Dependency

```bash
# Find packages that depend on libssl
apt-cache rdepends libssl3 | grep -v "^  " | head -20

# Find packages providing a virtual package
apt-cache showpkg mail-transport-agent

# See what provides vim
apt-cache showpkg vim | grep "^Reverse Provides:" -A 5
```

---

## Part 5: Why Packages Are Installed

### Exercise 5.1: Install Package with Deps

```bash
# Install a package with many dependencies
sudo apt install nginx

# It installs nginx plus dependencies
# Record what was installed
apt list --installed | grep nginx
```

### Exercise 5.2: Trace Installation Reason

```bash
# Why is a specific library installed?
# Example: nginx-common

# Check if manually installed
apt-mark showmanual | grep nginx-common

# If not in showmanual, it's a dependency
# Find what depends on it
apt-cache rdepends nginx-common --installed

# Trace back to original manually installed package
```

### Exercise 5.3: Create Dependency Chain Script

```bash
# Create script to show dependency chain
cat > ~/find-why-installed.sh << 'EOF'
#!/bin/bash

PKG="$1"

if [ -z "$PKG" ]; then
    echo "Usage: $0 <package-name>"
    exit 1
fi

# Check if manually installed
if apt-mark showmanual | grep -qx "$PKG"; then
    echo "$PKG was manually installed"
    exit 0
fi

# Check if installed at all
if ! dpkg -l "$PKG" 2>/dev/null | grep -q ^ii; then
    echo "$PKG is not installed"
    exit 1
fi

echo "$PKG is automatically installed (dependency)"
echo ""
echo "Installed packages that depend on $PKG:"
apt-cache rdepends --installed "$PKG" | grep -v "^  " | grep -v "^$PKG$" | head -10

EOF

chmod +x ~/find-why-installed.sh

# Test it
~/find-why-installed.sh nginx-common
~/find-why-installed.sh nginx
```

---

## Part 6: Dependency Troubleshooting Scenarios

### Exercise 6.1: Handle apt-get vs apt Differences

```bash
# apt-get by default doesn't install recommends
sudo apt-get install --no-install-recommends sl

# apt does install recommends by default
# sudo apt install sl

# Check what was installed
apt list --installed | grep sl

# Remove
sudo apt remove sl
```

### Exercise 6.2: Resolve Version Conflicts

```bash
# Check available versions
apt-cache madison vim

# Install specific version
# sudo apt install vim=2:8.2.3995-1ubuntu2

# Check installed version
dpkg -l vim | grep ^ii

# Prevent upgrades
sudo apt-mark hold vim

# Try to upgrade
sudo apt upgrade | grep vim

# Unhold
sudo apt-mark unhold vim
```

### Exercise 6.3: Investigate Pending Updates

```bash
# List upgradable packages
apt list --upgradable

# Show what would be upgraded
apt-get upgrade --dry-run | grep "^Inst"

# Show why package isn't upgrading (dependency issues)
apt-get upgrade --simulate | grep -A 5 "held back"
```

### Exercise 6.4: Force Override Dependencies (DANGEROUS)

```bash
# Download a package
apt download neofetch

# Force install without dependencies (educational only!)
# sudo dpkg --force-depends -i neofetch*.deb

# This BREAKS things! Don't do this in production!

# Fix it
# sudo apt install -f

# Remove package
# sudo apt remove neofetch
rm neofetch*.deb 2>/dev/null
```

---

## Part 7: Dependency Analysis Tools

### Exercise 7.1: Use aptitude for Dependency Resolution

```bash
# Install aptitude (more powerful dependency resolver)
sudo apt install aptitude

# Use aptitude's visual TUI
# sudo aptitude

# Search for packages
aptitude search nginx

# Show package info
aptitude show nginx

# Aptitude can sometimes resolve conflicts apt can't
```

### Exercise 7.2: Analyze Package Size and Dependencies

```bash
# Show package sizes
dpkg-query -W --showformat='${Installed-Size}\t${Package}\n' | \
    sort -rn | head -20

# Show package with dependencies size (approximate)
get_total_size() {
    local pkg="$1"
    local total=0
    
    echo "Calculating size for $pkg and dependencies..."
    
    # Get package size
    size=$(dpkg-query -W --showformat='${Installed-Size}' "$pkg" 2>/dev/null)
    total=$((total + size))
    
    # Get dependency sizes (simplified - excludes already installed)
    apt-cache depends --no-recommends --no-suggests "$pkg" | \
        grep "Depends:" | awk '{print $2}' | while read dep; do
            dep_size=$(dpkg-query -W --showformat='${Installed-Size}' "$dep" 2>/dev/null)
            if [ ! -z "$dep_size" ]; then
                echo "$dep_size" >&3
            fi
        done 3>&1 | paste -sd+ | bc
    
    echo "Approximate total: $total KB"
}

# Get size (simplified version)
dpkg-query -W --showformat='${Package}: ${Installed-Size} KB\n' nginx nginx-common
```

### Exercise 7.3: Build Dependency Graph

```bash
# Create simple dependency visualizer
cat > ~/show-deps.sh << 'EOF'
#!/bin/bash

show_deps() {
    local pkg="$1"
    local indent="${2:-}"
    
    echo "${indent}$pkg"
    
    if [ ${#indent} -gt 8 ]; then
        return  # Prevent infinite recursion
    fi
    
    apt-cache depends --no-recommends --no-suggests "$pkg" 2>/dev/null | \
        grep "Depends:" | awk '{print $2}' | head -3 | while read dep; do
            show_deps "$dep" "${indent}  "
        done
}

if [ -z "$1" ]; then
    echo "Usage: $0 <package>"
    exit 1
fi

show_deps "$1"
EOF

chmod +x ~/show-deps.sh

# Test it
~/show-deps.sh curl
```

---

## Challenge Exercises

### Challenge 1: Dependency Analyzer

Create a comprehensive dependency analysis tool.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

analyze_package() {
    local pkg="$1"
    
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║  Dependency Analysis: $pkg"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    
    # Check if package exists
    if ! apt-cache show "$pkg" &>/dev/null; then
        echo "❌ Package not found: $pkg"
        return 1
    fi
    
    # Installation status
    echo "📦 Installation Status:"
    if dpkg -l "$pkg" 2>/dev/null | grep -q ^ii; then
        echo "   ✓ Installed"
        installed_version=$(dpkg -l "$pkg" | grep ^ii | awk '{print $3}')
        echo "   Version: $installed_version"
        
        if apt-mark showmanual | grep -qx "$pkg"; then
            echo "   Manual installation"
        else
            echo "   Auto-installed (dependency)"
        fi
    else
        echo "   ✗ Not installed"
    fi
    echo ""
    
    # Direct dependencies
    echo "🔗 Direct Dependencies:"
    deps=($(apt-cache depends --no-recommends --no-suggests "$pkg" 2>/dev/null | \
            grep "Depends:" | awk '{print $2}'))
    
    if [ ${#deps[@]} -eq 0 ]; then
        echo "   None"
    else
        echo "   Count: ${#deps[@]}"
        for dep in "${deps[@]}"; do
            if dpkg -l "$dep" 2>/dev/null | grep -q ^ii; then
                echo "   ✓ $dep"
            else
                echo "   ✗ $dep (not installed)"
            fi
        done
    fi
    echo ""
    
    # Reverse dependencies
    echo "🔙 Reverse Dependencies (what depends on this):"
    rdeps=$(apt-cache rdepends --installed "$pkg" 2>/dev/null | grep -v "^  " | grep -v "^$pkg" | wc -l)
    echo "   Installed packages depending on this: $rdeps"
    
    if [ $rdeps -gt 0 ]; then
        apt-cache rdepends --installed "$pkg" 2>/dev/null | \
            grep -v "^  " | grep -v "^$pkg" | head -5 | while read rdep; do
                echo "   ← $rdep"
            done
        if [ $rdeps -gt 5 ]; then
            echo "   ... and $((rdeps - 5)) more"
        fi
    fi
    echo ""
    
    # Recommends
    echo "💡 Recommended Packages:"
    recommends=$(apt-cache depends "$pkg" 2>/dev/null | grep "Recommends:" | awk '{print $2}')
    if [ -z "$recommends" ]; then
        echo "   None"
    else
        echo "$recommends" | head -5 | while read rec; do
            if dpkg -l "$rec" 2>/dev/null | grep -q ^ii; then
                echo "   ✓ $rec"
            else
                echo "   ○ $rec (not installed)"
            fi
        done
    fi
    echo ""
    
    # Size information
    echo "💾 Size Information:"
    if dpkg -l "$pkg" 2>/dev/null | grep -q ^ii; then
        size=$(dpkg-query -W --showformat='${Installed-Size}' "$pkg" 2>/dev/null)
        echo "   Installed size: $size KB"
    else
        size=$(apt-cache show "$pkg" 2>/dev/null | grep "^Installed-Size:" | awk '{print $2}')
        echo "   Would install: $size KB"
    fi
    echo ""
    
    # Version information
    echo "📌 Available Versions:"
    apt-cache madison "$pkg" | head -3 | while read line; do
        echo "   $line"
    done
    echo ""
}

# Main
if [ -z "$1" ]; then
    echo "Usage: $0 <package-name>"
    exit 1
fi

analyze_package "$1"
```
</details>

### Challenge 2: Dependency Conflict Resolver

Create a tool to diagnose and suggest fixes for dependency conflicts.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

check_system_health() {
    echo "=== System Package Health Check ==="
    echo ""
    
    # Check for broken packages
    echo "1. Checking for broken packages..."
    broken=$(dpkg -l | grep "^iU\|^iF" | wc -l)
    if [ $broken -gt 0 ]; then
        echo "   ❌ Found $broken broken package(s)"
        dpkg -l | grep "^iU\|^iF"
        echo "   Fix: sudo apt install -f"
    else
        echo "   ✓ No broken packages"
    fi
    echo ""
    
    # Check for held packages
    echo "2. Checking for held packages..."
    held=$(apt-mark showhold | wc -l)
    if [ $held -gt 0 ]; then
        echo "   ⚠  $held package(s) held:"
        apt-mark showhold | head -10
        echo "   Fix: sudo apt-mark unhold <package>"
    else
        echo "   ✓ No held packages"
    fi
    echo ""
    
    # Check for upgradable packages with issues
    echo "3. Checking for upgrade issues..."
    if sudo apt-get upgrade --dry-run 2>&1 | grep -q "held back"; then
        echo "   ⚠  Some packages are held back:"
        sudo apt-get upgrade --dry-run 2>&1 | grep "held back" | head -5
        echo "   Try: sudo apt full-upgrade --dry-run"
    else
        echo "   ✓ No upgrade issues"
    fi
    echo ""
    
    # Check for unmet dependencies
    echo "4. Checking for unmet dependencies..."
    if ! apt-get check 2>&1 | grep -q "0 not upgraded"; then
        echo "   ❌ Unmet dependencies found:"
        apt-get check 2>&1
        echo "   Fix: sudo apt install -f"
    else
        echo "   ✓ All dependencies met"
    fi
    echo ""
    
    # Check for orphaned packages
    echo "5. Checking for orphaned packages..."
    if command -v deborphan &>/dev/null; then
        orphans=$(deborphan | wc -l)
        if [ $orphans -gt 0 ]; then
            echo "   ℹ  $orphans orphaned package(s)"
            deborphan | head -5
            echo "   Remove: sudo apt autoremove --purge \$(deborphan)"
        else
            echo "   ✓ No orphaned packages"
        fi
    else
        echo "   ℹ  Install deborphan to check: sudo apt install deborphan"
    fi
    echo ""
    
    # Check for auto-removable packages
    echo "6. Checking for auto-removable packages..."
    autoremove_count=$(apt-get autoremove --dry-run 2>/dev/null | grep "^Remv" | wc -l)
    if [ $autoremove_count -gt 0 ]; then
        echo "   ℹ  $autoremove_count package(s) can be auto-removed"
        echo "   Remove: sudo apt autoremove"
    else
        echo "   ✓ No auto-removable packages"
    fi
    echo ""
    
    # Check package cache
    echo "7. Checking package cache..."
    cache_size=$(du -sh /var/cache/apt/archives | awk '{print $1}')
    echo "   Cache size: $cache_size"
    echo "   Clean: sudo apt clean"
    echo ""
    
    # Summary
    echo "=== Summary ==="
    total_issues=$((broken + held))
    if [ $total_issues -eq 0 ]; then
        echo "✅ System is healthy!"
    else
        echo "⚠  Found $total_issues issue(s) requiring attention"
    fi
}

resolve_conflicts() {
    echo "=== Attempting Automatic Conflict Resolution ==="
    echo ""
    
    echo "Step 1: Fix broken packages..."
    sudo apt install -f
    echo ""
    
    echo "Step 2: Update package lists..."
    sudo apt update
    echo ""
    
    echo "Step 3: Reconfigure packages..."
    sudo dpkg --configure -a
    echo ""
    
    echo "Step 4: Check system again..."
    apt-get check
    echo ""
    
    echo "Resolution complete!"
}

case "${1:-check}" in
    check)
        check_system_health
        ;;
    fix)
        resolve_conflicts
        check_system_health
        ;;
    *)
        echo "Usage: $0 {check|fix}"
        echo "  check - Analyze system for dependency issues"
        echo "  fix   - Attempt automatic resolution"
        ;;
esac
```
</details>

### Challenge 3: Minimal Dependency Installer

Create a tool that installs packages with minimal dependencies.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

install_minimal() {
    local pkg="$1"
    
    echo "=== Minimal Installation: $pkg ==="
    echo ""
    
    # Show current dependencies
    echo "Default installation would install:"
    echo "─────────────────────────────────────"
    sudo apt-get install --simulate "$pkg" 2>/dev/null | grep "^Inst" | wc -l
    echo "packages"
    echo ""
    
    echo "Minimal installation (no recommends):"
    echo "─────────────────────────────────────"
    minimal_count=$(sudo apt-get install --no-install-recommends --simulate "$pkg" 2>/dev/null | grep "^Inst" | wc -l)
    echo "$minimal_count packages"
    echo ""
    
    # Show difference
    echo "Packages that would be skipped:"
    comm -13 \
        <(sudo apt-get install --no-install-recommends --simulate "$pkg" 2>/dev/null | grep "^Inst" | awk '{print $2}' | sort) \
        <(sudo apt-get install --simulate "$pkg" 2>/dev/null | grep "^Inst" | awk '{print $2}' | sort) | \
        head -10
    echo ""
    
    # Interactive install
    read -p "Install with minimal dependencies? (yes/no): " confirm
    
    if [ "$confirm" = "yes" ]; then
        sudo apt-get install --no-install-recommends "$pkg"
        echo "✓ Minimal installation complete"
    else
        echo "Installation cancelled"
    fi
}

compare_sizes() {
    local pkg="$1"
    
    echo "=== Size Comparison: $pkg ==="
    echo ""
    
    # Full install size
    full_size=$(sudo apt-get install --simulate "$pkg" 2>/dev/null | grep "^Need to get" | awk '{print $4, $5}')
    echo "Full install: $full_size"
    
    # Minimal install size
    minimal_size=$(sudo apt-get install --no-install-recommends --simulate "$pkg" 2>/dev/null | grep "^Need to get" | awk '{print $4, $5}')
    echo "Minimal install: $minimal_size"
    echo ""
    
    # Package count
    full_count=$(sudo apt-get install --simulate "$pkg" 2>/dev/null | grep "^Inst" | wc -l)
    minimal_count=$(sudo apt-get install --no-install-recommends --simulate "$pkg" 2>/dev/null | grep "^Inst" | wc -l)
    
    echo "Package count:"
    echo "  Full: $full_count packages"
    echo "  Minimal: $minimal_count packages"
    echo "  Saved: $((full_count - minimal_count)) packages"
}

list_skipped() {
    local pkg="$1"
    
    echo "=== Recommended packages that won't be installed ==="
    apt-cache depends "$pkg" | grep "Recommends:" | awk '{print $2}' | while read rec; do
        desc=$(apt-cache show "$rec" 2>/dev/null | grep "^Description:" | cut -d: -f2- | xargs)
        echo "• $rec"
        echo "  $desc"
        echo ""
    done
}

if [ -z "$1" ]; then
    echo "Usage: $0 <package-name>"
    exit 1
fi

compare_sizes "$1"
echo ""
list_skipped "$1"
echo ""
install_minimal "$1"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] View package dependencies with apt-cache depends
- [ ] Find reverse dependencies with apt-cache rdepends
- [ ] Use apt-rdepends for recursive dependency trees
- [ ] Fix broken dependencies with apt install -f
- [ ] Identify orphaned packages
- [ ] Distinguish between manually and automatically installed packages
- [ ] Hold and unhold packages to control upgrades
- [ ] Investigate why a package is installed
- [ ] Use aptitude for advanced dependency resolution
- [ ] Analyze dependency conflicts and propose solutions
- [ ] Install packages with minimal dependencies

---

## Quick Reference

### Dependency Commands
```bash
apt-cache depends package         # Show dependencies
apt-cache rdepends package        # Show reverse dependencies
apt-rdepends package              # Recursive dependency tree
apt-cache showpkg package         # Detailed package info
```

### Fixing Issues
```bash
sudo apt install -f               # Fix broken dependencies
sudo dpkg --configure -a          # Configure unpacked packages
sudo apt-get check                # Verify dependencies
sudo apt autoremove               # Remove orphaned packages
```

### Package Marks
```bash
apt-mark showmanual               # List manually installed
apt-mark showauto                 # List auto-installed
apt-mark hold/unhold package      # Prevent/allow upgrades
apt-mark manual/auto package      # Change installation reason
```

### Analysis Tools
```bash
deborphan                         # Find orphaned packages
aptitude                          # Advanced package manager
apt list --upgradable             # Show available upgrades
apt-get upgrade --dry-run         # Simulate upgrade
```

---

## Cleanup

```bash
# Remove test packages
sudo apt remove cowsay 2>/dev/null
sudo apt autoremove

# Clean up downloaded files
rm *.deb 2>/dev/null
rm ~/show-deps.sh ~/find-why-installed.sh 2>/dev/null
```

---

## Key Takeaways

1. **Dependencies** are other packages required for software to function
2. **apt-cache depends** shows what a package needs
3. **apt-cache rdepends** shows what needs a package
4. **apt install -f** fixes broken dependencies
5. **Orphaned packages** are no longer needed by anything
6. **Manual vs auto** installation affects autoremove behavior
7. **Recommends** are optional but suggested packages
8. **Holding packages** prevents unwanted upgrades
9. **aptitude** can resolve conflicts apt cannot
10. Understanding dependencies helps troubleshoot installation issues

**Next Lab**: [Lab 05 - Compiling from Source](lab05-source.md)
