# Lab 05: Compiling Software from Source

## Objective

Learn to compile and install software from source code using the traditional ./configure, make, make install workflow, understand build dependencies, manage manually installed software, and use checkinstall for better package management.

**Estimated Time**: 60 minutes

---

## Prerequisites

- Completion of previous package management labs
- Understanding of files and permissions
- Basic command-line skills
- Sudo privileges
- Internet connection for downloading source code

---

## Part 1: Understanding Source Compilation

### Exercise 1.1: Why Compile from Source?

Reasons to compile from source:
- Get the latest version not in repositories
- Enable/disable specific features
- Optimize for your hardware
- Learn how software is built
- Required when no binary package exists
- Apply custom patches

```bash
# Check current git version from repository
apt-cache policy git

# Compare with upstream latest
# Visit https://github.com/git/git/releases

echo "Sometimes repositories lag behind upstream releases"
```

### Exercise 1.2: The Build Process

Typical build process:
1. **Download** source code (tarball or git)
2. **Extract** the archive
3. **./configure** - checks dependencies, sets options
4. **make** - compiles the source code
5. **make install** - installs to system (usually /usr/local)

```bash
# Create workspace for building
mkdir -p ~/build-workspace
cd ~/build-workspace
```

### Exercise 1.3: Install Build Tools

```bash
# Essential build tools
sudo apt update
sudo apt install build-essential

# What's included?
dpkg -L build-essential | grep bin

# Verify tools
gcc --version
make --version
g++ --version
```

---

## Part 2: Basic Source Compilation

### Exercise 2.1: Download Source Code

```bash
cd ~/build-workspace

# Download a simple program (hello world)
# We'll use GNU Hello as an example
wget https://ftp.gnu.org/gnu/hello/hello-2.12.1.tar.gz

# Verify download
ls -lh hello-*.tar.gz

# Check file type
file hello-*.tar.gz
```

### Exercise 2.2: Extract Source Archive

```bash
# Extract tarball
tar -xzf hello-2.12.1.tar.gz

# See what was extracted
ls -l hello-2.12.1/

# Enter directory
cd hello-2.12.1/

# Look for important files
ls -1 | grep -E "README|INSTALL|configure|Makefile"
```

### Exercise 2.3: Read Documentation

```bash
# Always read README and INSTALL first
cat README

# View installation instructions
head -50 INSTALL

# Check for dependencies
grep -i "require\|depend" README INSTALL | head -10
```

### Exercise 2.4: Configure Build

```bash
# Run configure script
./configure

# This script:
# - Checks for required tools and libraries
# - Detects system capabilities
# - Sets up Makefile for your system
# - By default installs to /usr/local

# View configure options
./configure --help | head -30

# Common configure options:
# --prefix=/path       # Install location (default /usr/local)
# --enable-feature     # Enable optional feature
# --disable-feature    # Disable feature
# --with-package       # Use specific package
```

### Exercise 2.5: Build the Software

```bash
# Compile the source
make

# This:
# - Compiles source files (.c → .o)
# - Links object files into executables
# - May take seconds to hours depending on size

# Check what was built
ls -lh src/hello

# Test the built program (before installing)
./src/hello
```

### Exercise 2.6: Install the Software

```bash
# Install (copies files to system directories)
sudo make install

# This typically copies to:
# /usr/local/bin       - executables
# /usr/local/lib       - libraries
# /usr/local/share     - data files
# /usr/local/share/man - man pages

# Verify installation
which hello
hello --version

# Check man page
man hello | head -20
```

### Exercise 2.7: Uninstall

```bash
# Most source packages support uninstall
cd ~/build-workspace/hello-2.12.1/
sudo make uninstall

# Verify removal
which hello  # Should return nothing or /usr/local/bin/hello not found

# Cleanup source directory
cd ~/build-workspace
rm -rf hello-2.12.1/
```

---

## Part 3: Advanced Configuration

### Exercise 3.1: Custom Installation Prefix

```bash
cd ~/build-workspace

# Extract hello again
tar -xzf hello-2.12.1.tar.gz
cd hello-2.12.1/

# Install to custom location (no sudo needed)
./configure --prefix=$HOME/custom-software

# Build
make

# Install to your home directory
make install

# Verify
ls -l ~/custom-software/bin/
~/custom-software/bin/hello

# Add to PATH temporarily
export PATH="$HOME/custom-software/bin:$PATH"

# Verify
which hello

# Unset PATH change
export PATH=$(echo $PATH | sed "s|$HOME/custom-software/bin:||")

# Cleanup
cd ~/build-workspace
rm -rf hello-2.12.1/
rm -rf ~/custom-software/
```

### Exercise 3.2: Parallel Builds

```bash
# Extract fresh copy
tar -xzf hello-2.12.1.tar.gz
cd hello-2.12.1/

./configure

# Use multiple CPU cores for faster compilation
# -j = number of parallel jobs
nproc  # See available cores

make -j$(nproc)

# For large projects, this dramatically speeds up compilation

# Cleanup
cd ~/build-workspace
rm -rf hello-2.12.1/
```

### Exercise 3.3: Build with Debug Symbols

```bash
tar -xzf hello-2.12.1.tar.gz
cd hello-2.12.1/

# Configure with debug flags
CFLAGS="-g -O0" ./configure

# -g   = include debug symbols
# -O0  = no optimization (easier debugging)

make

# Check binary size difference
file src/hello

# Debug build is larger
ls -lh src/hello

# Cleanup
cd ~/build-workspace
rm -rf hello-2.12.1/
```

---

## Part 4: Handling Build Dependencies

### Exercise 4.1: Identify Build Dependencies

```bash
# Let's try building a more complex program: tmux
cd ~/build-workspace

# Download tmux source
wget https://github.com/tmux/tmux/releases/download/3.3a/tmux-3.3a.tar.gz
tar -xzf tmux-3.3a.tar.gz
cd tmux-3.3a/

# Try to configure
./configure

# This will likely fail with missing dependencies!
# Note what's missing
```

### Exercise 4.2: Install Build Dependencies

```bash
# Install required libraries
sudo apt install libevent-dev ncurses-dev

# Try configure again
./configure

# Should succeed now

# Build
make -j$(nproc)

# Install
sudo make install

# Test
tmux -V

# Unbind from tmux session:
# Type: Ctrl-b then d

# Uninstall
sudo make uninstall

# Cleanup
cd ~/build-workspace
rm -rf tmux-3.3a/
```

### Exercise 4.3: Use apt-get build-dep

```bash
# For packages in repositories, automatically install build dependencies
# Example: if you wanted to compile nginx from source

# This installs all build dependencies for nginx
sudo apt-get build-dep nginx

# Now you could compile nginx from source
# (We won't actually do this as it's large)

# This is the easiest way to get build dependencies
```

---

## Part 5: Using checkinstall

### Exercise 5.1: Why checkinstall?

Problems with `make install`:
- No easy uninstallation
- No dependency tracking
- Package manager doesn't know about it
- Can overwrite package manager files

Solution: **checkinstall** creates a .deb package

```bash
# Install checkinstall
sudo apt install checkinstall
```

### Exercise 5.2: Build and Package with checkinstall

```bash
cd ~/build-workspace

# Extract hello again
tar -xzf hello-2.12.1.tar.gz
cd hello-2.12.1/

# Configure and build
./configure
make

# Instead of "sudo make install", use checkinstall
sudo checkinstall

# Interactive prompts:
# - Package description
# - Maintainer
# - Version
# Press Enter to accept defaults or customize

# This creates a .deb package AND installs it!
```

### Exercise 5.3: Manage checkinstall Package

```bash
# List the checkinstall-created package
dpkg -l | grep hello

# Now it's a real package!
apt list --installed | grep hello

# Can be removed properly
sudo apt remove hello

# Or using dpkg
# sudo dpkg -r hello

# The .deb file was saved
ls -lh ~/build-workspace/hello-2.12.1/hello*.deb

# Can be installed on other systems
# sudo dpkg -i hello*.deb
```

---

## Part 6: Real-World Example (Git)

### Exercise 6.1: Build Latest Git from Source

```bash
cd ~/build-workspace

# Check current git version
git --version

# Download latest git source
wget https://github.com/git/git/archive/refs/tags/v2.43.0.tar.gz
tar -xzf v2.43.0.tar.gz
cd git-2.43.0/

# Install build dependencies
sudo apt-get build-dep git

# Additional dependencies not covered by build-dep
sudo apt install libcurl4-openssl-dev

# Configure with prefix to avoid conflicting with system git
./configure --prefix=/usr/local

# Build (using all cores)
make -j$(nproc) all

# Optionally build documentation
# make -j$(nproc) doc info

# Install
sudo make install

# Verify
/usr/local/bin/git --version

# Should be newer than system git
which -a git  # Shows all git binaries in PATH
```

### Exercise 6.2: Use checkinstall for Git

```bash
# Better approach: use checkinstall
cd ~/build-workspace

# Clean previous build
cd git-2.43.0/
make clean

# Rebuild
make -j$(nproc) all

# Create package and install
sudo checkinstall \
    --pkgname=git-custom \
    --pkgversion=2.43.0 \
    --provides=git \
    --conflicts=git \
    --replaces=git \
    make install

# Now we have a proper package
dpkg -l | grep git-custom

# Can be removed cleanly
# sudo apt remove git-custom
```

### Exercise 6.3: Understanding Package Manager Integration

```bash
# Files installed by checkinstall package
dpkg -L git-custom | head -20

# Package description
apt show git-custom

# Can be managed like any other package
apt-mark hold git-custom    # Prevent upgrades
apt-mark showhold

# Unhold
apt-mark unhold git-custom
```

---

## Part 7: Cleanup and Best Practices

### Exercise 7.1: Keep or Remove Build Directory?

```bash
# Keep source directory if:
# - You might need to rebuild
# - You want to run "make uninstall"
# - You're testing/developing

# Remove source directory if:
# - Using checkinstall (creates .deb for reinstall)
# - You're done with it
# - You need space

cd ~/build-workspace

# Make tarball of configured source (for future rebuilds)
tar -czf git-2.43.0-configured.tar.gz git-2.43.0/

# Now safe to remove
rm -rf git-2.43.0/

# Can restore later
# tar -xzf git-2.43.0-configured.tar.gz
# cd git-2.43.0/
# make -j$(nproc) all
# sudo make install
```

### Exercise 7.2: Document Manual Installations

```bash
# Create manifest of manually compiled software
cat > ~/manually-installed.txt << EOF
# Software Installed from Source
# Date: $(date)
# Managed with checkinstall: YES

Package: git-custom
Version: 2.43.0
Source: https://github.com/git/git/archive/refs/tags/v2.43.0.tar.gz
Installed: $(date)
Prefix: /usr/local
Notes: Built with all features enabled

EOF

cat ~/manually-installed.txt

# Update this file whenever you compile software
```

### Exercise 7.3: Uninstall Everything

```bash
# Remove checkinstall packages
sudo apt remove git-custom hello 2>/dev/null

# Remove any leftover files in /usr/local
# (Be careful! Only remove what you installed)
# sudo rm /usr/local/bin/hello

# Cleanup build workspace
cd ~
rm -rf ~/build-workspace/

# Remove documentation manifest
rm ~/manually-installed.txt

# Remove build dependencies (optional)
# sudo apt autoremove
```

---

## Challenge Exercises

### Challenge 1: Build Script Generator

Create a script that generates build scripts for common compile patterns.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

generate_build_script() {
    local project="$1"
    local url="$2"
    local prefix="${3:-/usr/local}"
    
    cat > "build-${project}.sh" << EOF
#!/bin/bash
# Auto-generated build script for $project
# Generated: $(date)

set -e  # Exit on error

PROJECT="$project"
BUILD_DIR="\$HOME/build-workspace"
PREFIX="$prefix"

echo "=== Building \$PROJECT ==="

# Create build directory
mkdir -p "\$BUILD_DIR"
cd "\$BUILD_DIR"

# Download source
echo "Downloading source..."
wget "$url" -O source.tar.gz

# Extract
echo "Extracting..."
tar -xzf source.tar.gz
cd \$(tar -tzf source.tar.gz | head -1 | cut -d/ -f1)

# Configure
echo "Configuring..."
./configure --prefix="\$PREFIX"

# Build
echo "Building (using \$(nproc) cores)..."
make -j\$(nproc)

# Install with checkinstall
echo "Installing as package..."
sudo checkinstall \\
    --pkgname="\$PROJECT-custom" \\
    --pkgversion=\$(date +%Y%m%d) \\
    --provides="\$PROJECT" \\
    make install

echo "✓ \$PROJECT installed successfully!"
echo "  Remove with: sudo apt remove \$PROJECT-custom"

EOF

    chmod +x "build-${project}.sh"
    echo "Generated: build-${project}.sh"
}

# Usage
if [ $# -lt 2 ]; then
    echo "Usage: $0 <project-name> <source-url> [prefix]"
    echo ""
    echo "Example:"
    echo "  $0 hello https://ftp.gnu.org/gnu/hello/hello-2.12.1.tar.gz"
    exit 1
fi

generate_build_script "$1" "$2" "$3"
echo ""
echo "To build, run: ./build-$1.sh"
```
</details>

### Challenge 2: Source Package Manager

Create a simple source package manager to track compiled software.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

DB="$HOME/.source-packages.db"

init_db() {
    if [ ! -f "$DB" ]; then
        cat > "$DB" << EOF
# Source Package Database
# Format: NAME|VERSION|PREFIX|SOURCE_URL|INSTALL_DATE
EOF
    fi
}

add_package() {
    local name="$1"
    local version="$2"
    local prefix="$3"
    local url="$4"
    local date=$(date +%Y-%m-%d)
    
    # Check if already exists
    if grep -q "^$name|" "$DB"; then
        echo "Warning: $name already in database"
        read -p "Replace entry? (yes/no): " confirm
        if [ "$confirm" != "yes" ]; then
            return
        fi
        # Remove old entry
        sed -i "/^$name|/d" "$DB"
    fi
    
    echo "$name|$version|$prefix|$url|$date" >> "$DB"
    echo "✓ Added $name to database"
}

list_packages() {
    echo "=== Installed Source Packages ==="
    echo ""
    printf "%-15s %-12s %-15s %s\n" "NAME" "VERSION" "PREFIX" "INSTALLED"
    echo "────────────────────────────────────────────────────────────────"
    
    grep -v "^#" "$DB" | while IFS="|" read name version prefix url date; do
        printf "%-15s %-12s %-15s %s\n" "$name" "$version" "$prefix" "$date"
    done
}

show_package() {
    local name="$1"
    
    entry=$(grep "^$name|" "$DB")
    
    if [ -z "$entry" ]; then
        echo "Package not found: $name"
        return 1
    fi
    
    IFS="|" read pkg_name version prefix url install_date <<< "$entry"
    
    echo "Package Information:"
    echo "───────────────────"
    echo "Name:      $pkg_name"
    echo "Version:   $version"
    echo "Prefix:    $prefix"
    echo "Source:    $url"
    echo "Installed: $install_date"
    echo ""
    
    echo "Installed Files (sample):"
    if [ -d "$prefix/bin" ]; then
        ls "$prefix/bin" 2>/dev/null | grep -i "$pkg_name" | head -5
    fi
}

remove_package() {
    local name="$1"
    
    entry=$(grep "^$name|" "$DB")
    
    if [ -z "$entry" ]; then
        echo "Package not found: $name"
        return 1
    fi
    
    echo "Found: $entry"
    read -p "Remove from database? (yes/no): " confirm
    
    if [ "$confirm" = "yes" ]; then
        sed -i "/^$name|/d" "$DB"
        echo "✓ Removed from database"
        echo ""
        echo "Note: Files not removed. Manual cleanup required at prefix location."
    fi
}

# Main
init_db

case "${1:-list}" in
    add)
        if [ $# -lt 4 ]; then
            echo "Usage: $0 add <name> <version> <prefix> <source-url>"
            exit 1
        fi
        add_package "$2" "$3" "$4" "$5"
        ;;
    list)
        list_packages
        ;;
    show)
        if [ -z "$2" ]; then
            echo "Usage: $0 show <package-name>"
            exit 1
        fi
        show_package "$2"
        ;;
    remove)
        if [ -z "$2" ]; then
            echo "Usage: $0 remove <package-name>"
            exit 1
        fi
        remove_package "$2"
        ;;
    *)
        echo "Usage: $0 {add|list|show|remove} [args...]"
        echo ""
        echo "Commands:"
        echo "  add <name> <version> <prefix> <url>  - Add package to database"
        echo "  list                                  - List all packages"
        echo "  show <name>                           - Show package details"
        echo "  remove <name>                         - Remove from database"
        ;;
esac
```
</details>

### Challenge 3: Automated Build Tester

Create a script that tests if source code will compile before actually installing.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

test_build() {
    local tarball="$1"
    local test_dir="/tmp/build-test-$$"
    
    echo "=== Build Test ==="
    echo "Testing: $tarball"
    echo ""
    
    # Create temporary directory
    mkdir -p "$test_dir"
    cd "$test_dir"
    
    # Extract
    echo "Step 1: Extracting..."
    tar -xzf "$tarball" 2>&1 | grep -v "^x " | head -5
    
    source_dir=$(tar -tzf "$tarball" | head -1 | cut -d/ -f1)
    cd "$source_dir"
    
    # Configure
    echo ""
    echo "Step 2: Configuring..."
    if ./configure --prefix="$test_dir/install" >configure.log 2>&1; then
        echo "   ✓ Configure successful"
    else
        echo "   ✗ Configure failed"
        echo ""
        echo "Last 10 lines of configure log:"
        tail -10 configure.log
        cleanup "$test_dir"
        return 1
    fi
    
    # Build
    echo ""
    echo "Step 3: Building..."
    if make -j$(nproc) >build.log 2>&1; then
        echo "   ✓ Build successful"
    else
        echo "   ✗ Build failed"
        echo ""
        echo "Last 10 lines of build log:"
        tail -10 build.log
        cleanup "$test_dir"
        return 1
    fi
    
    # Test install to temporary location
    echo ""
    echo "Step 4: Testing install..."
    if make install >install.log 2>&1; then
        echo "   ✓ Install test successful"
    else
        echo "   ✗ Install test failed"
        tail -10 install.log
        cleanup "$test_dir"
        return 1
    fi
    
    # Report
    echo ""
    echo "=== Test Summary ==="
    echo "✓ All tests passed!"
    echo ""
    echo "Build artifacts:"
    find "$test_dir/install" -type f | head -10
    echo ""
    echo "To install for real:"
    echo "  cd $(dirname $tarball)"
    echo "  tar -xzf $(basename $tarball)"
    echo "  cd $source_dir"
    echo "  ./configure"
    echo "  make -j$(nproc)"
    echo "  sudo make install"
    echo ""
    
    # Cleanup
    cleanup "$test_dir"
}

cleanup() {
    local dir="$1"
    echo "Cleaning up test directory..."
    rm -rf "$dir"
}

if [ -z "$1" ]; then
    echo "Usage: $0 <source-tarball>"
    echo ""
    echo "Example:"
    echo "  $0 hello-2.12.1.tar.gz"
    exit 1
fi

if [ ! -f "$1" ]; then
    echo "Error: File not found: $1"
    exit 1
fi

test_build "$(realpath $1)"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Download and extract source tarballs
- [ ] Run ./configure to prepare build
- [ ] Use make to compile source code
- [ ] Install compiled software with make install
- [ ] Use custom installation prefix (--prefix)
- [ ] Install build dependencies
- [ ] Use parallel builds with make -j
- [ ] Create packages with checkinstall
- [ ] Manage checkinstall-created packages with apt/dpkg
- [ ] Build real-world software from source
- [ ] Document manually installed software
- [ ] Uninstall source-compiled software

---

## Quick Reference

### Build Process
```bash
./configure                  # Configure build
./configure --prefix=/path   # Custom install location
make                         # Compile
make -j$(nproc)             # Parallel compile
sudo make install            # Install
sudo make uninstall          # Uninstall (if supported)
```

### checkinstall
```bash
sudo checkinstall                        # Create and install package
sudo checkinstall --pkgname=name         # Set package name
sudo checkinstall --pkgversion=1.0       # Set version
sudo checkinstall make install           # Specify install command
```

### Build Dependencies
```bash
sudo apt install build-essential         # Essential build tools  
sudo apt-get build-dep package          # Install build deps for package
sudo apt install libname-dev            # Install library headers
```

### Common Configure Options
```bash
--prefix=/usr/local         # Install location
--enable-feature            # Enable feature
--disable-feature           # Disable feature
--with-library              # Use specific library
```

---

## Cleanup

```bash
# Remove all test packages
sudo apt remove git-custom 2>/dev/null
sudo apt autoremove

# Remove build workspace
rm -rf ~/build-workspace/

# Remove test files
rm ~/manually-installed.txt 2>/dev/null
rm ~/.source-packages.db 2>/dev/null
```

---

## Key Takeaways

1. **./configure, make, make install** is the standard build process
2. **build-essential** provides gcc, make, and other build tools
3. **--prefix** controls where software is installed
4. **make -j$(nproc)** uses all CPU cores for faster builds
5. **checkinstall** creates .deb packages from source
6. **Build dependencies** are libraries needed to compile
7. **apt-get build-dep** installs build dependencies automatically
8. Source installations typically go to **/usr/local**
9. Always **read README and INSTALL** before building
10. Document what you build from source for future reference

**Module Complete!** Continue to [Module 05 - Process Management](../05-process-management/README.md)
