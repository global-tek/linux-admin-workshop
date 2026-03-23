# Lab 02: Working with .deb Package Files

## Objective

Learn how to work directly with .deb package files, understand their structure, extract and inspect packages, and install packages manually using dpkg.

**Estimated Time**: 45 minutes

---

## Prerequisites

- Completion of Lab 01 (APT Basics)
- Understanding of package management concepts
- Access to a Debian/Ubuntu system

---

## Part 1: Understanding .deb Package Structure

### Exercise 1.1: Download a Package

```bash
# Create working directory
mkdir ~/deb-lab
cd ~/deb-lab

# Download a package (without installing)
apt download neofetch

# List the file
ls -lh *.deb
```

### Exercise 1.2: Inspect Package Contents

```bash
# List files that would be installed
dpkg -c neofetch*.deb

# View more organized
dpkg -c neofetch*.deb | grep -E "bin/|etc/|usr/" | head -20

# Count files in package
dpkg -c neofetch*.deb | wc -l
```

### Exercise 1.3: View Package Metadata

```bash
# View control information
dpkg -I neofetch*.deb

# This shows:
# - Package name and version
# - Architecture
# - Dependencies
# - Maintainer
# - Description
# - Size

# Extract just the dependencies
dpkg -I neofetch*.deb | grep "Depends:"
```

### Exercise 1.4: Extract Package Contents

```bash
# Extract data files (doesn't install)
dpkg-deb -x neofetch*.deb extracted_data/

# Explore extracted files
ls -R extracted_data/

# View the executable
cat extracted_data/usr/bin/neofetch | head -20

# Extract control files
dpkg-deb -e neofetch*.deb extracted_control/

# View control file details
cat extracted_control/control
ls extracted_control/
```

---

## Part 2: Manual Package Installation with dpkg

### Exercise 2.1: Install Package with dpkg

```bash
cd ~/deb-lab

# Install the package
sudo dpkg -i neofetch*.deb

# If there are dependency errors, note them
# (We'll fix dependencies later)

# Verify installation
dpkg -l | grep neofetch

# Test the program
neofetch
```

### Exercise 2.2: Query Installed Package

```bash
# List files installed by package
dpkg -L neofetch

# View package status
dpkg -s neofetch

# Find which package owns a file
dpkg -S /usr/bin/neofetch

# View package version
dpkg -l neofetch
```

### Exercise 2.3: Handle Missing Dependencies

```bash
# Download a package with dependencies
apt download libreoffice-writer

# Try to install it
sudo dpkg -i libreoffice-writer*.deb
# This will likely fail with dependency errors

# Fix the dependencies automatically
sudo apt install -f

# Now check if it installed
dpkg -l | grep libreoffice-writer

# Clean up (remove it)
sudo apt remove libreoffice-writer
```

### Exercise 2.4: Remove Packages with dpkg

```bash
# Remove neofetch (keeps configuration)
sudo dpkg -r neofetch

# Check if removed
which neofetch  # command not found

# Check if configuration remains
dpkg -l | grep neofetch
# Shows 'rc' status = removed but config remains

# Purge completely (removes config)
sudo dpkg -P neofetch

# Verify complete removal
dpkg -l | grep neofetch  # No longer listed
```

---

## Part 3: Working with Multiple Packages

### Exercise 3.1: Download Dependencies

```bash
cd ~/deb-lab

# Download package and its dependencies
mkdir htop-packages
cd htop-packages

# Get package and dependencies
apt-get download htop $(apt-cache depends --recurse --no-recommends \
    --no-suggests --no-conflicts --no-breaks --no-replaces --no-enhances \
    htop | grep "^\w" | grep -v "htop$" | sort -u)

# List downloaded packages
ls -lh *.deb
echo "Total packages: $(ls *.deb | wc -l)"
```

### Exercise 3.2: Install Multiple Packages

```bash
# Install all .deb files in directory
sudo dpkg -i *.deb

# If there are dependency errors, fix them
sudo apt install -f

# Verify htop is installed
which htop
htop  # Press 'q' to quit
```

### Exercise 3.3: Batch Package Information

```bash
# Get info from all .deb files
for deb in *.deb; do
    echo "=== $deb ==="
    dpkg -I "$deb" | grep -E "Package:|Version:|Size:"
    echo ""
done
```

---

## Part 4: Package Verification and Integrity

### Exercise 4.1: Check Package Integrity

```bash
cd ~/deb-lab

# Download a package
apt download curl

# Verify package integrity
dpkg-deb --validate curl*.deb && echo "Package is valid" || echo "Package is corrupted"

# Check package format
ar t curl*.deb
# Should show: debian-binary, control.tar.??, data.tar.??
```

### Exercise 4.2: Extract and Examine Package Components

```bash
# Create extraction directory
mkdir package-anatomy
cd package-anatomy

# Extract ar archive components
ar x ../curl*.deb

# List extracted files
ls -la

# View debian-binary (package format version)
cat debian-binary

# Extract control archive
tar -tzf control.tar.* | head -20

# Extract data archive
tar -tzf data.tar.* | head -20

# Full extraction
mkdir control data
tar -xzf control.tar.* -C control/
tar -xzf data.tar.* -C data/

# Explore
cat control/control
ls -R data/ | head -30
```

### Exercise 4.3: Compare Package Versions

```bash
cd ~/deb-lab

# Download two different versions if available
mkdir version-compare
cd version-compare

# Get package info
apt policy curl

# Compare what would change in upgrade
apt-get changelog curl | head -20
```

---

## Part 5: Creating a Simple .deb Package

### Exercise 5.1: Prepare Application

```bash
# Create project directory
mkdir -p ~/deb-lab/myapp-1.0
cd ~/deb-lab/myapp-1.0

# Create simple application
mkdir -p usr/local/bin
cat > usr/local/bin/myapp << 'EOF'
#!/bin/bash
echo "MyApp v1.0"
echo "This is a custom package example"
echo "Installed on: $(date)"
EOF

chmod +x usr/local/bin/myapp

# Create directory structure for DEBIAN metadata
mkdir DEBIAN
```

### Exercise 5.2: Create Control File

```bash
cd ~/deb-lab/myapp-1.0

# Create control file
cat > DEBIAN/control << EOF
Package: myapp
Version: 1.0
Section: utils
Priority: optional
Architecture: all
Maintainer: Your Name <you@example.com>
Description: My custom application
 This is a simple example package created
 for learning purposes.
EOF

# View structure
tree ~/deb-lab/myapp-1.0/ || find ~/deb-lab/myapp-1.0/
```

### Exercise 5.3: Build the Package

```bash
cd ~/deb-lab

# Build .deb package
dpkg-deb --build myapp-1.0

# List the created package
ls -lh myapp-1.0.deb

# Inspect it
dpkg -I myapp-1.0.deb
dpkg -c myapp-1.0.deb
```

### Exercise 5.4: Install and Test Custom Package

```bash
# Install your custom package
sudo dpkg -i myapp-1.0.deb

# Test it
myapp

# Verify installation
dpkg -l | grep myapp
dpkg -L myapp

# Remove it
sudo dpkg -r myapp
```

---

## Part 6: Advanced dpkg Operations

### Exercise 6.1: Package Selection States

```bash
# View all installed packages
dpkg -l | head

# Package states:
# ii = installed
# rc = removed but config remains
# pn = purged
# un = unknown

# Filter by state
echo "Installed packages:"
dpkg -l | grep "^ii" | wc -l

echo "Removed (config remains):"
dpkg -l | grep "^rc"

# Purge all rc packages
dpkg -l | grep "^rc" | awk '{print $2}' | sudo xargs dpkg --purge
```

### Exercise 6.2: File Ownership Queries

```bash
# Find which package owns a file
dpkg -S /bin/ls
dpkg -S /etc/nginx/nginx.conf 2>/dev/null || echo "nginx not installed"

# Find all files from a package
dpkg -L coreutils | grep /bin/ | head -10

# Search for pattern in package files
dpkg -L coreutils | grep "^/bin" | head -20
```

### Exercise 6.3: Package Comparison

```bash
# List all packages
dpkg -l > installed-packages.txt

# Compare with another system (simulate)
echo "Package comparison:"
wc -l installed-packages.txt

# Find large packages
dpkg-query -W --showformat='${Installed-Size}\t${Package}\n' | \
    sort -nr | head -20
```

---

## Part 7: Troubleshooting dpkg Issues

### Exercise 7.1: Fix Broken Packages

```bash
# Check for broken packages
dpkg-query -W -f='${db:Status-Status} ${Package}\n' | \
    grep -v "^installed" || echo "No broken packages"

# Reconfigure failed packages
sudo dpkg --configure -a

# Fix any issues
sudo apt install -f
```

### Exercise 7.2: Force Operations (Use with Caution!)

```bash
# Force options for dpkg (educational only)
# --force-depends: ignore dependency problems
# --force-conflicts: ignore file conflicts
# --force-overwrite: overwrite files from other packages

# Example (don't actually run unless needed):
# sudo dpkg -i --force-overwrite package.deb

# View all force options
dpkg --force-help
```

### Exercise 7.3: Package Database

```bash
# View dpkg database
ls /var/lib/dpkg/

# View package status file
head -100 /var/lib/dpkg/status

# View available packages
head -50 /var/lib/dpkg/available

# Backup dpkg database
sudo tar -czf ~/dpkg-backup.tar.gz /var/lib/dpkg/
```

---

## Challenge Exercises

### Challenge 1: Package Analyzer

Create a script that analyzes .deb packages and extracts detailed information.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

analyze_deb() {
    local deb_file="$1"
    
    if [ ! -f "$deb_file" ]; then
        echo "Error: $deb_file not found"
        return 1
    fi
    
    echo "==================================="
    echo "Package Analysis: $(basename $deb_file)"
    echo "==================================="
    echo ""
    
    # Basic info
    echo "--- Package Information ---"
    dpkg -I "$deb_file" | grep -E "Package:|Version:|Architecture:|Maintainer:|Description:"
    echo ""
    
    # Size information
    echo "--- Size Information ---"
    echo "Package file size: $(du -h "$deb_file" | cut -f1)"
    dpkg -I "$deb_file" | grep "Installed-Size:"
    echo ""
    
    # Dependencies
    echo "--- Dependencies ---"
    dpkg -I "$deb_file" | grep "Depends:"
    echo ""
    
    # File count
    echo "--- File Statistics ---"
    total_files=$(dpkg -c "$deb_file" | wc -l)
    executables=$(dpkg -c "$deb_file" | grep -E "bin/|sbin/" | wc -l)
    configs=$(dpkg -c "$deb_file" | grep -E "etc/" | wc -l)
    docs=$(dpkg -c "$deb_file" | grep -E "doc/|man/" | wc -l)
    
    echo "Total files: $total_files"
    echo "Executables: $executables"
    echo "Config files: $configs"
    echo "Documentation: $docs"
    echo ""
    
    # Top-level directories
    echo "--- Directory Distribution ---"
    dpkg -c "$deb_file" | awk '{print $6}' | \
        sed 's|^\./||' | cut -d/ -f1 | sort | uniq -c | sort -rn | head -10
}

# Main
if [ $# -eq 0 ]; then
    echo "Usage: $0 <package.deb> [package2.deb ...]"
    exit 1
fi

for pkg in "$@"; do
    analyze_deb "$pkg"
    echo ""
done
```
</details>

### Challenge 2: Dependency Downloader

Create a script that downloads a package and all its dependencies.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

download_with_deps() {
    local package="$1"
    local output_dir="${2:-./packages}"
    
    mkdir -p "$output_dir"
    cd "$output_dir"
    
    echo "Downloading $package and dependencies to $output_dir"
    echo ""
    
    # Get list of dependencies
    deps=$(apt-cache depends --no-recommends --no-suggests --no-conflicts \
        --no-breaks --no-replaces --no-enhances "$package" | \
        grep "^\w" | sort -u)
    
    echo "Dependencies found:"
    echo "$deps"
    echo ""
    
    # Download package
    echo "Downloading $package..."
    apt-get download "$package" 2>&1 | grep -v "^Get:"
    
    # Download dependencies
    for dep in $deps; do
        if [ "$dep" != "$package" ]; then
            echo "Downloading $dep..."
            apt-get download "$dep" 2>/dev/null
        fi
    done
    
    echo ""
    echo "Download complete!"
    echo "Total packages: $(ls *.deb 2>/dev/null | wc -l)"
    ls -lh *.deb | tail -10
}

# Main
if [ $# -eq 0 ]; then
    echo "Usage: $0 <package_name> [output_directory]"
    exit 1
fi

download_with_deps "$1" "$2"
```
</details>

### Challenge 3: Package Builder

Create an automated script to build .deb packages from a simple configuration.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

build_package() {
    local pkg_name="$1"
    local version="$2"
    local description="$3"
    local files="$4"  # Format: source:destination
    
    local build_dir="/tmp/${pkg_name}-${version}"
    
    echo "Building package: $pkg_name version $version"
    
    # Create directory structure
    mkdir -p "$build_dir/DEBIAN"
    
    # Copy files
    while IFS=: read -r src dst; do
        dst_dir="$build_dir/$(dirname "$dst")"
        mkdir -p "$dst_dir"
        cp "$src" "$build_dir/$dst"
        chmod +x "$build_dir/$dst" 2>/dev/null  # Make executable if it works
    done <<< "$files"
    
    # Create control file
    cat > "$build_dir/DEBIAN/control" << EOF
Package: $pkg_name
Version: $version
Section: misc
Priority: optional
Architecture: all
Maintainer: Package Builder <builder@localhost>
Description: $description
 Automatically generated package.
EOF
    
    # Build package
    dpkg-deb --build "$build_dir"
    
    # Move to current directory
    mv "/tmp/${pkg_name}-${version}.deb" .
    
    # Cleanup
    rm -rf "$build_dir"
    
    echo "Package built: ${pkg_name}-${version}.deb"
    ls -lh "${pkg_name}-${version}.deb"
}

# Example usage
# build_package "myapp" "1.0" "My custom app" "/path/to/script:/usr/local/bin/myapp"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Download packages with `apt download`
- [ ] List package contents with `dpkg -c`
- [ ] View package metadata with `dpkg -I`
- [ ] Extract packages with `dpkg-deb -x`
- [ ] Install packages with `dpkg -i`
- [ ] Remove and purge packages with `dpkg -r` and `dpkg -P`
- [ ] Query installed packages with `dpkg -l`, `dpkg -L`, `dpkg -S`
- [ ] Fix dependency issues with `apt install -f`
- [ ] Create simple .deb packages
- [ ] Understand package structure (control, data)

---

## Quick Reference

### Downloading Packages
```bash
apt download package                # Download without installing
apt-get download package            # Same as above
```

### Inspecting .deb Files
```bash
dpkg -c package.deb                 # List contents
dpkg -I package.deb                 # Show info/metadata
dpkg-deb -x package.deb dir/        # Extract files
dpkg-deb -e package.deb dir/        # Extract control info
ar t package.deb                    # Show archive components
```

### Installing/Removing with dpkg
```bash
sudo dpkg -i package.deb            # Install package
sudo dpkg -r package                # Remove package
sudo dpkg -P package                # Purge (remove with config)
sudo apt install -f                 # Fix dependencies
```

### Querying Packages
```bash
dpkg -l                             # List all packages
dpkg -l package                     # Show package status
dpkg -L package                     # List package files
dpkg -S /path/to/file               # Find package owning file
dpkg -s package                     # Package details
```

### Building Packages
```bash
dpkg-deb --build directory/         # Build .deb from directory
dpkg-deb --validate package.deb     # Validate package
```

---

## Cleanup

```bash
cd ~
rm -rf deb-lab
sudo apt autoremove
sudo apt clean
```

---

## Key Takeaways

1. **.deb files** are ar archives containing control and data
2. **dpkg** is the low-level tool for .deb package operations
3. **apt download** gets packages without installing
4. **dpkg -i** installs, but doesn't resolve dependencies
5. Use **apt install -f** to fix broken dependencies after dpkg
6. **dpkg -L** lists files, **dpkg -S** finds package owning a file
7. **dpkg -r** removes, **dpkg -P** purges (including config)
8. Building .deb requires **DEBIAN/control** file at minimum
9. Package state codes: **ii**=installed, **rc**=removed+config, **pn**=purged
10. Always prefer **apt** over dpkg for daily operations

**Next Lab**: [Lab 03 - Repository Management](lab03-repositories.md)
