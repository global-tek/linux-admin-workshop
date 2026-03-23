# Lab 03: Special Permissions (setuid, setgid, sticky bit)

## Objective

Understand and work with Linux special permissions including setuid, setgid, and the sticky bit. Learn their security implications and appropriate use cases.

**Estimated Time**: 55 minutes

---

## Prerequisites

- Completion of Lab 02 (File Permissions)
- Understanding of file permissions and ownership
- Access to a Linux system with sudo privileges and gcc compiler

---

## Part 1: Understanding setuid (Set User ID)

### Exercise 1.1: Identify setuid Binaries

The setuid bit allows a program to run with the permissions of its owner.

```bash
# Find setuid binaries on your system
find /usr/bin -perm -4000 -type f 2>/dev/null | head -10

# View them with details
ls -l /usr/bin/passwd
ls -l /usr/bin/sudo

# Notice the 's' in owner execute position: -rwsr-xr-x
```

**Question**: Why does `/usr/bin/passwd` need setuid?

<details>
<summary>Click to see answer</summary>

`passwd` needs to modify `/etc/shadow` (owned by root), so it must run with root privileges to allow regular users to change their own passwords.
</details>

### Exercise 1.2: How setuid Works

```bash
# Create test directory
mkdir ~/setuid-lab
cd ~/setuid-lab

# Create a simple C program
cat > whoami.c << 'EOF'
#include <stdio.h>
#include <unistd.h>

int main() {
    printf("Real User ID (who ran it): %d\n", getuid());
    printf("Effective User ID (who it runs as): %d\n", geteuid());
    printf("Real user: ");
    system("whoami");
    return 0;
}
EOF

# Compile it
gcc whoami.c -o whoami

# Run normally
./whoami
# Real and Effective UIDs are the same (your UID)
```

### Exercise 1.3: Setting the setuid Bit

```bash
# Set setuid bit
chmod u+s whoami
ls -l whoami            # -rwsr-xr-x (note the 's')

# Run it again
./whoami
# Still runs as you (you own it)

# Change owner to root
sudo chown root:root whoami
ls -l whoami

# Run it now
./whoami
# Effective UID is now 0 (root)!
```

**Security Note**: This is why setuid programs must be carefully audited!

### Exercise 1.4: Capital S vs Lowercase s

```bash
# Remove execute permission
chmod u-x whoami
ls -l whoami            # -rwSr-xr-x (capital S)

# Capital S means setuid is set but executable bit is NOT set
# This is useless - the file can't run

# Restore
chmod u+x whoami
ls -l whoami            # -rwsr-xr-x (lowercase s)
```

### Exercise 1.5: Numeric Mode for setuid

```bash
# Setuid uses the 4th digit
# Format: SPECIAL USER GROUP OTHER
# 4000 = setuid

# Set 4755 = setuid + rwxr-xr-x
chmod 4755 whoami
ls -l whoami

# View the full numeric mode
stat -c "%a %A" whoami  # 4755 -rwsr-xr-x

# Remove setuid
chmod 0755 whoami
ls -l whoami            # -rwxr-xr-x
```

---

## Part 2: Understanding setgid (Set Group ID)

### Exercise 2.1: setgid on Files

The setgid bit on files makes the program run with the group's permissions.

```bash
cd ~/setuid-lab

# Create a group test
cat > grouptest.c << 'EOF'
#include <stdio.h>
#include <unistd.h>

int main() {
    printf("Real Group ID: %d\n", getgid());
    printf("Effective Group ID: %d\n", getegid());
    return 0;
}
EOF

gcc grouptest.c -o grouptest

# Run normally
./grouptest

# Set setgid bit
chmod g+s grouptest
ls -l grouptest         # -rwxr-sr-x (note the 's' in group execute)

# Run again
./grouptest
# Effective GID is now the group owner of the file
```

### Exercise 2.2: setgid on Directories (More Common)

The setgid bit on directories is extremely useful for shared workspaces.

```bash
cd ~/setuid-lab

# Create a shared project directory
mkdir shared_project
ls -ld shared_project   # drwxr-xr-x

# Create test group
sudo groupadd developers

# Set group ownership and setgid
sudo chgrp developers shared_project
chmod g+s shared_project
ls -ld shared_project   # drwxr-sr-x (note the 's')

# Add yourself to the group (for testing)
sudo usermod -aG developers $USER

# Create file in the directory
touch shared_project/file1.txt
ls -l shared_project/file1.txt

# Note: You might need to log out and back in for group changes
# Or use: newgrp developers

# Check the group ownership
ls -l shared_project/file1.txt
# The file inherits the 'developers' group!
```

### Exercise 2.3: Why setgid on Directories Matters

```bash
# Without setgid
mkdir normal_dir
sudo chgrp developers normal_dir
# Don't set setgid!

touch normal_dir/file2.txt
ls -l normal_dir/file2.txt
# File has YOUR primary group, not 'developers'

# Compare:
ls -l shared_project/file1.txt    # Group: developers
ls -l normal_dir/file2.txt        # Group: your primary group

echo "This demonstrates why setgid is useful for team directories"
```

### Exercise 2.4: Numeric Mode for setgid

```bash
# setgid uses 2000 in the 4th digit
chmod 2775 shared_project
ls -ld shared_project   # drwxrwsr-x

stat -c "%a %A" shared_project  # 2775 drwxrwsr-x
```

---

## Part 3: Understanding the Sticky Bit

### Exercise 3.1: The Problem Sticky Bit Solves

```bash
cd ~/setuid-lab

# Create a world-writable directory
mkdir temp_without_sticky
chmod 777 temp_without_sticky
ls -ld temp_without_sticky  # drwxrwxrwx

# Create a file as yourself
touch temp_without_sticky/myfile.txt

# Simulate another user trying to delete it
# (In reality, a different user could delete your file!)
# This is a security problem for directories like /tmp
```

### Exercise 3.2: Apply the Sticky Bit

```bash
# Create directory with sticky bit
mkdir temp_with_sticky
chmod 1777 temp_with_sticky
ls -ld temp_with_sticky     # drwxrwxrwt (note the 't')

# Check /tmp
ls -ld /tmp                 # drwxrwxrwt

# The sticky bit means:
# "Only the file owner (or root) can delete the file"
# Even though everyone has write permission on the directory
```

### Exercise 3.3: Symbolic Mode for Sticky Bit

```bash
# Set sticky bit
chmod +t temp_with_sticky
ls -ld temp_with_sticky     # drwxrwxrwt

# Remove sticky bit
chmod -t temp_with_sticky
ls -ld temp_with_sticky     # drwxrwxrwx

# Set again
chmod +t temp_with_sticky
```

### Exercise 3.4: Capital T vs Lowercase t

```bash
# Remove execute permission for others
chmod o-x temp_with_sticky
ls -ld temp_with_sticky     # drwxrwxrwT (capital T)

# Capital T means sticky bit set but no execute for others
# Restore execute
chmod o+x temp_with_sticky
ls -ld temp_with_sticky     # drwxrwxrwt (lowercase t)
```

---

## Part 4: Combining Special Permissions

### Exercise 4.1: Understanding the 4-Digit Notation

```bash
# Full numeric mode: SPECIAL USER GROUP OTHER
# SPECIAL digit:
#   4 = setuid
#   2 = setgid  
#   1 = sticky bit
#   Add them for combinations

# Examples:
mkdir examples
cd examples

# 4755 = setuid + rwxr-xr-x
touch test1
chmod 4755 test1
ls -l test1             # -rwsr-xr-x

# 2755 = setgid + rwxr-xr-x
touch test2
chmod 2755 test2
ls -l test2             # -rwxr-sr-x

# 1777 = sticky + rwxrwxrwx
mkdir test3
chmod 1777 test3
ls -ld test3            # drwxrwxrwt

# 6755 = setuid + setgid + rwxr-xr-x
touch test4
chmod 6755 test4
ls -l test4             # -rwsr-sr-x

# 7777 = setuid + setgid + sticky + rwxrwxrwx (rarely used!)
mkdir test5
chmod 7777 test5
ls -ld test5
```

### Exercise 4.2: Practical Combinations

```bash
cd ~/setuid-lab

# Scenario 1: Shared project with setgid
mkdir team_project
sudo chgrp developers team_project
chmod 2775 team_project
ls -ld team_project     # drwxrwsr-x

# Scenario 2: Public drop folder (sticky + world-writable)
mkdir public_drop
chmod 1777 public_drop
ls -ld public_drop      # drwxrwxrwt

# Scenario 3: Viewing all special bits
stat -c "%a %A %n" team_project public_drop
```

---

## Part 5: Security Implications

### Exercise 5.1: Finding Setuid/Setgid Files

```bash
# Find ALL setuid files on the system
sudo find / -perm -4000 -type f 2>/dev/null

# Find ALL setgid files
sudo find / -perm -2000 -type f 2>/dev/null

# Find files with ANY special permission
sudo find / -perm /7000 -type f 2>/dev/null

# Count them
sudo find /usr -perm /7000 -type f 2>/dev/null | wc -l
```

### Exercise 5.2: Audit Script for Special Permissions

```bash
cat > ~/setuid-lab/audit-special.sh << 'EOF'
#!/bin/bash

echo "=== Setuid Files (run as owner) ==="
sudo find /usr -perm -4000 -type f 2>/dev/null | while read file; do
    ls -l "$file"
done | head -10

echo ""
echo "=== Setgid Files (run as group) ==="
sudo find /usr -perm -2000 -type f 2>/dev/null | while read file; do
    ls -l "$file"
done | head -10

echo ""
echo "=== Setgid Directories (inherit group) ==="
find /home -perm -2000 -type d 2>/dev/null | while read dir; do
    ls -ld "$dir"
done

echo ""
echo "=== Sticky Bit Directories ==="
find / -maxdepth 3 -perm -1000 -type d 2>/dev/null | while read dir; do
    ls -ld "$dir"
done
EOF

chmod +x ~/setuid-lab/audit-special.sh
./setuid-lab/audit-special.sh
```

### Exercise 5.3: Security Best Practices

```bash
# Create security check script
cat > ~/setuid-lab/security-check.sh << 'EOF'
#!/bin/bash

echo "=== Security Check: Special Permissions ==="
echo ""

# Check for world-writable files with setuid
echo "World-writable setuid files (CRITICAL):"
sudo find / -perm -4002 -type f 2>/dev/null
echo ""

# Check for unusual setuid files in /tmp or /home
echo "Setuid files in /tmp or /home (SUSPICIOUS):"
sudo find /tmp /home -perm -4000 -type f 2>/dev/null
echo ""

# Check for directories without sticky bit but world-writable
echo "World-writable directories without sticky bit:"
sudo find /tmp -perm -0002 ! -perm -1000 -type d 2>/dev/null
echo ""

echo "Check complete."
EOF

chmod +x ~/setuid-lab/security-check.sh
./setuid-lab/security-check.sh
```

---

## Part 6: Practical Applications

### Exercise 6.1: Shared Team Directory

```bash
# Real-world setup for a development team
cd ~/setuid-lab

# Create team workspace
mkdir -p team_workspace/{src,docs,builds}

# Set up permissions
sudo chgrp developers team_workspace
chmod 2775 team_workspace
find team_workspace -type d -exec chmod 2775 {} \;

# Verify
ls -lR team_workspace
```

### Exercise 6.2: Temporary Upload Directory

```bash
# Create secure upload directory
mkdir uploads
chmod 1733 uploads
ls -ld uploads          # drwx-wx-wt

# Users can:
# - Enter the directory (execute)
# - Create files (write)
# - Read their own files
# But CANNOT:
# - List the directory (no read)
# - Delete others' files (sticky bit)

# This is common for upload directories
```

### Exercise 6.3: Safe Script Execution

```bash
# Create a script that needs elevated privileges
cat > system-info.sh << 'EOF'
#!/bin/bash
# This script needs to read /etc/shadow (root only)

if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root"
    exit 1
fi

echo "System users:"
cut -d: -f1 /etc/shadow | head -5
EOF

chmod 755 system-info.sh

# Option 1: User runs with sudo
# sudo ./system-info.sh

# Option 2: Make it setuid (DANGEROUS - for education only!)
sudo chown root:root system-info.sh
sudo chmod 4755 system-info.sh

# Now anyone can run it as root (BE VERY CAREFUL!)
# This is why setuid scripts are often disabled in Linux
```

---

## Challenge Exercises

### Challenge 1: Special Permission Manager

Create a script to manage special permissions on a directory tree.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

show_special() {
    echo "=== Files/Directories with Special Permissions ==="
    find "${1:-.}" \( -perm -4000 -o -perm -2000 -o -perm -1000 \) \
        -exec stat -c "%a %A %U:%G %n" {} \;
}

set_team_dir() {
    local dir="$1"
    local group="${2:-developers}"
    
    if [ ! -d "$dir" ]; then
        echo "Error: Directory $dir does not exist"
        return 1
    fi
    
    echo "Setting up $dir as team directory (group: $group)..."
    sudo chgrp "$group" "$dir"
    chmod 2775 "$dir"
    find "$dir" -type d -exec chmod 2775 {} \;
    echo "Done. All new files will inherit group '$group'"
}

set_drop_dir() {
    local dir="$1"
    
    if [ ! -d "$dir" ]; then
        echo "Error: Directory $dir does not exist"
        return 1
    fi
    
    echo "Setting up $dir as drop directory..."
    chmod 1733 "$dir"
    echo "Done. Users can upload but not list or delete others' files"
}

remove_special() {
    local path="$1"
    
    echo "Removing special permissions from $path..."
    if [ -f "$path" ]; then
        chmod u-s,g-s "$path"
    elif [ -d "$path" ]; then
        chmod -t "$path"
        find "$path" -type d -exec chmod -t {} \;
    fi
    echo "Done"
}

case "${1:-help}" in
    show)
        show_special "$2"
        ;;
    team)
        set_team_dir "$2" "$3"
        ;;
    drop)
        set_drop_dir "$2"
        ;;
    remove)
        remove_special "$2"
        ;;
    *)
        echo "Usage: $0 {show|team|drop|remove} [path] [options]"
        echo ""
        echo "Commands:"
        echo "  show [path]         - Show all special permissions"
        echo "  team <dir> [group]  - Setup team directory with setgid"
        echo "  drop <dir>          - Setup drop directory with sticky bit"
        echo "  remove <path>       - Remove special permissions"
        ;;
esac
```
</details>

### Challenge 2: Permission Inheritance Tester

Create a script that tests and demonstrates how setgid affects file creation.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

test_dir="${1:-./test_inheritance}"

echo "=== setgid Inheritance Test ==="
echo ""

# Create test directories
mkdir -p "$test_dir"/{with_setgid,without_setgid}

# Create test group
if ! getent group testgroup >/dev/null; then
    sudo groupadd testgroup
fi

# Setup with setgid
sudo chgrp testgroup "$test_dir/with_setgid"
chmod 2775 "$test_dir/with_setgid"

# Setup without setgid
sudo chgrp testgroup "$test_dir/without_setgid"
chmod 775 "$test_dir/without_setgid"

# Show configuration
echo "Configuration:"
ls -ld "$test_dir/with_setgid"
ls -ld "$test_dir/without_setgid"
echo ""

# Create files in both
touch "$test_dir/with_setgid/file1.txt"
touch "$test_dir/without_setgid/file2.txt"

# Create subdirectories
mkdir "$test_dir/with_setgid/subdir"
mkdir "$test_dir/without_setgid/subdir"

# Show results
echo "Files created in directory WITH setgid:"
ls -l "$test_dir/with_setgid/"
ls -ld "$test_dir/with_setgid/subdir"
echo ""

echo "Files created in directory WITHOUT setgid:"
ls -l "$test_dir/without_setgid/"
ls -ld "$test_dir/without_setgid/subdir"
echo ""

echo "Notice:"
echo "- Files in 'with_setgid' directory inherit the 'testgroup' group"
echo "- Files in 'without_setgid' directory use your primary group"
echo "- Subdirectories in 'with_setgid' also get setgid bit"

# Cleanup
read -p "Remove test directories? (y/n): " answer
if [ "$answer" = "y" ]; then
    rm -rf "$test_dir"
    sudo groupdel testgroup 2>/dev/null
    echo "Cleanup complete"
fi
```
</details>

### Challenge 3: Sticky Bit Demonstrator

Create an interactive demonstration of sticky bit behavior.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

demo_dir="./sticky_demo"

echo "=== Sticky Bit Demonstration ==="
echo ""

# Create test directory
mkdir -p "$demo_dir"/{with_sticky,without_sticky}

# Setup
chmod 1777 "$demo_dir/with_sticky"
chmod 777 "$demo_dir/without_sticky"

echo "Setup:"
ls -ld "$demo_dir/with_sticky"
ls -ld "$demo_dir/without_sticky"
echo ""

# Create files as current user
touch "$demo_dir/with_sticky/myfile.txt"
touch "$demo_dir/without_sticky/myfile.txt"

echo "Created files as $USER:"
ls -l "$demo_dir/with_sticky/myfile.txt"
ls -l "$demo_dir/without_sticky/myfile.txt"
echo ""

echo "Attempting to delete files:"
echo ""

# Try to delete from directory WITHOUT sticky bit
echo "1. Deleting from directory WITHOUT sticky bit:"
rm "$demo_dir/without_sticky/myfile.txt" 2>&1 && \
    echo "   Success: File deleted (even though you don't own the directory)" || \
    echo "   Failed: Could not delete"
echo ""

# Try to delete from directory WITH sticky bit
echo "2. Deleting from directory WITH sticky bit:"
echo "   You can delete your own file:"
rm "$demo_dir/with_sticky/myfile.txt" 2>&1 && \
    echo "   Success: Deleted own file" || \
    echo "   Failed: Could not delete"
echo ""

echo "Key Points:"
echo "- WITHOUT sticky bit: Anyone with write permission can delete files"
echo "- WITH sticky bit: Only file owner (or root) can delete files"
echo "- This is why /tmp has the sticky bit set!"
echo ""

# Cleanup
rm -rf "$demo_dir"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Identify setuid files by the 's' in owner execute position
- [ ] Identify setgid files by the 's' in group execute position
- [ ] Identify sticky bit by the 't' in others execute position
- [ ] Set special permissions using both symbolic and numeric modes
- [ ] Explain the security purpose of setuid on executables
- [ ] Explain how setgid on directories helps team collaboration
- [ ] Explain how sticky bit protects /tmp
- [ ] Find all setuid/setgid files on a system
- [ ] Understand the difference between 's' and 'S' (or 't' and 'T')
- [ ] Use 4-digit numeric notation for special permissions
- [ ] Recognize the security risks of setuid programs

---

## Quick Reference

### Special Permission Bits
```
setuid (4):  -rwsr-xr-x  (runs as file owner)
setgid (2):  -rwxr-sr-x  (runs as file group)
sticky (1):  drwxrwxrwt  (only owner can delete)
```

### Symbolic Mode
```bash
chmod u+s file          # Set setuid
chmod g+s file          # Set setgid
chmod +t dir            # Set sticky bit
chmod u-s file          # Remove setuid
```

### Numeric Mode
```bash
chmod 4755 file         # setuid + rwxr-xr-x
chmod 2775 dir          # setgid + rwxrwxr-x
chmod 1777 dir          # sticky + rwxrwxrwx
chmod 6755 file         # setuid + setgid + rwxr-xr-x
```

### Finding Special Files
```bash
find / -perm -4000 -type f      # Find setuid files
find / -perm -2000 -type f      # Find setgid files
find / -perm -1000 -type d      # Find sticky directories
find / -perm /7000              # Find any special permissions
```

### Common Patterns
```
2775: Team directory (setgid + rwxrwxr-x)
1777: Public temp directory (sticky + rwxrwxrwx)
4755: Setuid program (setuid + rwxr-xr-x)
```

---

## Cleanup

```bash
cd ~
rm -rf setuid-lab
sudo groupdel developers 2>/dev/null
sudo groupdel testgroup 2>/dev/null
```

---

## Key Takeaways

1. **setuid (s in user)**: Program runs as file owner (usually root)
2. **setgid (s in group)**: Program runs as group, or directory inheritance
3. **sticky bit (t in other)**: Only owner can delete files in directory
4. **Capital S or T**: Special bit set but execute bit is NOT set
5. Numeric notation: **4**=setuid, **2**=setgid, **1**=sticky
6. `/tmp` has sticky bit (1777) to prevent users from deleting each other's files
7. setuid programs are **potential security risks** and should be audited
8. setgid on directories is **very useful** for team projects
9. Find setuid files with: `find / -perm -4000`
10. **Never** make shell scripts setuid - it's a security risk

**Next Lab**: [Lab 04 - Access Control Lists (ACLs)](lab04-acls.md)
