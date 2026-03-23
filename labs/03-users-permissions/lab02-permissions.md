# Lab 02: File Permissions Mastery

## Objective

Master Linux file permissions including reading, setting, and modifying permissions using both symbolic and numeric notation. Understand how permissions affect file access and directory traversal.

**Estimated Time**: 60 minutes

---

## Prerequisites

- Completion of Lab 01 (User Management)
- Understanding of users, groups, and file ownership
- Access to a Linux terminal

---

## Part 1: Understanding Permission Representation

### Exercise 1.1: Reading Permissions

```bash
# Create lab directory
mkdir ~/perm-lab
cd ~/perm-lab

# Create test files
touch file1.txt
mkdir dir1
echo "#!/bin/bash\necho 'Hello'" > script.sh

# View permissions
ls -l
```

Output format: `-rwxr-xr--`
- Position 1: File type (`-` file, `d` directory, `l` link)
- Positions 2-4: Owner permissions (rwx)
- Positions 5-7: Group permissions (r-x)
- Positions 8-10: Others permissions (r--)

**Exercise**: For each file, identify:
- Who can read it?
- Who can write to it?
- Who can execute it?

### Exercise 1.2: Permission Values

Permissions have both symbolic and numeric representations:

```bash
# Permission values:
# r (read)    = 4
# w (write)   = 2
# x (execute) = 1
# - (none)    = 0

# Examples:
# rwx = 4+2+1 = 7
# r-x = 4+0+1 = 5
# r-- = 4+0+0 = 4
# rw- = 4+2+0 = 6
```

**Practice**: Convert these permissions to numeric:
```bash
# 1. rwxr-xr-x = ?
# 2. rw-rw-r-- = ?
# 3. r-------- = ?
# 4. rwxrwx--- = ?
# 5. rw-r--r-- = ?
```

<details>
<summary>Click to see answers</summary>

1. 755
2. 664
3. 400
4. 770
5. 644
</details>

### Exercise 1.3: Default Permissions

```bash
# Check current umask
umask

# Create files and directories with defaults
umask 0022
touch default_file.txt
mkdir default_dir

ls -l default_file.txt   # Usually 644 (rw-r--r--)
ls -ld default_dir       # Usually 755 (rwxr-xr-x)

# Try different umask
umask 0077
touch private_file.txt
mkdir private_dir

ls -l private_file.txt   # 600 (rw-------)
ls -ld private_dir       # 700 (rwx------)

# Restore default
umask 0022
```

**Question**: How does umask calculate the final permissions?

---

## Part 2: Changing Permissions with chmod

### Exercise 2.1: Symbolic Mode

```bash
cd ~/perm-lab

# Create test file
touch symbolic.txt
ls -l symbolic.txt

# Add execute for owner
chmod u+x symbolic.txt
ls -l symbolic.txt       # -rwxr--r--

# Add write for group
chmod g+w symbolic.txt
ls -l symbolic.txt       # -rwxrw-r--

# Remove read for others
chmod o-r symbolic.txt
ls -l symbolic.txt       # -rwxrw----

# Add execute for all
chmod a+x symbolic.txt
ls -l symbolic.txt       # -rwxrwx--x

# Set exact permissions for group
chmod g=r symbolic.txt
ls -l symbolic.txt       # -rwxr-----x
```

### Exercise 2.2: Numeric Mode

```bash
# Create fresh file
touch numeric.txt

# Set permission 644 (rw-r--r--)
chmod 644 numeric.txt
ls -l numeric.txt

# Set permission 755 (rwxr-xr-x)
chmod 755 numeric.txt
ls -l numeric.txt

# Set permission 600 (rw-------)
chmod 600 numeric.txt
ls -l numeric.txt

# Set permission 777 (rwxrwxrwx) - usually too permissive!
chmod 777 numeric.txt
ls -l numeric.txt

# Common permission patterns:
# 644: Standard file (owner rw, others read)
# 755: Executable/directory (owner rwx, others rx)
# 600: Private file (owner only)
# 700: Private directory (owner only)
# 664: Shared file in group project
# 775: Shared directory in group project
```

### Exercise 2.3: Practice Permission Changes

Complete these exercises:

```bash
# 1. Create a file only the owner can read and write
touch secret.txt
chmod 600 secret.txt
ls -l secret.txt

# 2. Create a file everyone can read but only owner can modify
touch public_doc.txt
chmod 644 public_doc.txt
ls -l public_doc.txt

# 3. Create a script everyone can execute
touch everyone_script.sh
chmod 755 everyone_script.sh
ls -l everyone_script.sh

# 4. Create a file the group can modify but others can't access
touch team_file.txt
chmod 660 team_file.txt
ls -l team_file.txt

# 5. Remove all permissions then add read for user only
touch locked.txt
chmod 000 locked.txt
ls -l locked.txt         # ----------
chmod u+r locked.txt
ls -l locked.txt         # -r--------
```

---

## Part 3: Directory Permissions

### Exercise 3.1: Understanding Directory Permissions

Directory permissions work differently:
- **r (read)**: List contents (`ls`)
- **w (write)**: Create/delete files
- **x (execute)**: Enter directory (`cd`)

```bash
# Create test directory structure
mkdir testdir
touch testdir/file.txt

# Remove execute permission
chmod u-x testdir
ls -ld testdir           # drw-r--r--

# Try to access
cd testdir               # Permission denied!
ls testdir               # Can still list (has read)
cat testdir/file.txt     # Cannot access (no execute)

# Restore execute
chmod u+x testdir
cd testdir               # Works now
cd ..
```

### Exercise 3.2: Directory Read vs Execute

```bash
# Create test setup
mkdir dir_test
touch dir_test/file1.txt dir_test/file2.txt

# Test 1: Execute only (no read)
chmod 311 dir_test       # -wx--x--x
ls dir_test              # Cannot list
cd dir_test              # Can enter!
cat file1.txt            # Can read if you know the name
cd ..

# Test 2: Read only (no execute)
chmod 411 dir_test       # dr----x--x
ls dir_test              # Can list
cd dir_test              # Cannot enter!
cat dir_test/file1.txt   # Cannot access

# Test 3: Read and execute (typical)
chmod 555 dir_test       # dr-xr-xr-x
ls dir_test              # Can list
cd dir_test              # Can enter
cat file1.txt            # Can read files
cd ..
```

### Exercise 3.3: Directory Write Permission

```bash
# Create directory
mkdir writable_test
chmod 755 writable_test

# Create file
cd writable_test
touch myfile.txt
cd ..

# Remove write from directory
chmod 555 writable_test

# Try to create file
cd writable_test
touch newfile.txt        # Permission denied!
rm myfile.txt            # Permission denied!

# But can still modify existing files
echo "test" >> myfile.txt  # Works! (if file has write permission)

cd ..
chmod 755 writable_test  # Restore
```

---

## Part 4: Recursive Operations

### Exercise 4.1: Recursive chmod

```bash
# Create directory structure
mkdir -p project/{src,docs,bin}
touch project/src/{main.c,util.c}
touch project/docs/{readme.md,manual.md}
touch project/bin/app

# View all permissions
ls -lR project/

# Change all files to 644
find project -type f -exec chmod 644 {} \;

# Change all directories to 755
find project -type d -exec chmod 755 {} \;

# Or use chmod -R (but less precise)
chmod -R 755 project/   # Changes everything

# Better approach: Set base permissions then adjust
chmod -R u=rwX,g=rX,o=rX project/
# X (capital) means: execute only if file is directory
# or already has execute permission
```

### Exercise 4.2: Selective Permission Changes

```bash
# Make only .sh files executable
find project -name "*.sh" -type f -exec chmod +x {} \;

# Make only .c files read-only for group/others
find project -name "*.c" -type f -exec chmod 644 {} \;

# Set all directories to 755
find project -type d -exec chmod 755 {} \;
```

---

## Part 5: Changing Ownership

### Exercise 5.1: Using chown

```bash
# Create test file
touch ownership_test.txt
ls -l ownership_test.txt

# Change owner (requires sudo)
sudo chown root ownership_test.txt
ls -l ownership_test.txt

# Try to modify now
echo "test" > ownership_test.txt  # Permission denied!

# Change back
sudo chown $USER ownership_test.txt
echo "test" > ownership_test.txt  # Works now
```

### Exercise 5.2: Using chgrp

```bash
# View current group
ls -l ownership_test.txt

# Create a test group (requires sudo)
sudo groupadd testgroup

# Change group
sudo chgrp testgroup ownership_test.txt
ls -l ownership_test.txt

# Change user and group together
sudo chown $USER:$USER ownership_test.txt
ls -l ownership_test.txt

# Cleanup
sudo groupdel testgroup
```

### Exercise 5.3: Recursive Ownership

```bash
# Create test structure
mkdir -p shared/team
touch shared/file1.txt
touch shared/team/file2.txt

# Change ownership recursively (demonstration)
sudo chown -R $USER:$USER shared/
ls -lR shared/
```

---

## Part 6: Common Permission Patterns

### Exercise 6.1: Web Server Files

```bash
# Typical web server permissions
mkdir ~/webroot
cd ~/webroot

# HTML files: readable by all, writable by owner
touch index.html
chmod 644 index.html

# Directories: executable by all
mkdir css js images
chmod 755 css js images

# Uploaded files: owner and web server group
mkdir uploads
chmod 775 uploads        # or 755 depending on requirements
```

### Exercise 6.2: Shared Project Directory

```bash
# Team project setup
mkdir ~/team-project
cd ~/team-project

# Group members can read/write, others can't access
chmod 770 .

# Files: group can modify
touch team-doc.txt
chmod 660 team-doc.txt

# Scripts: group can execute
touch deploy.sh
chmod 770 deploy.sh
```

### Exercise 6.3: Log Files

```bash
# Log file: owner writes, others can read
touch ~/app.log
chmod 644 ~/app.log

# Or owner writes, group reads, others nothing
chmod 640 ~/app.log
```

---

## Part 7: Permission Troubleshooting

### Exercise 7.1: Diagnose Permission Issues

```bash
# Create permission problem scenarios
mkdir ~/trouble
cd ~/trouble

# Scenario 1: Can't execute script
echo '#!/bin/bash
echo "Hello"' > script.sh
chmod 644 script.sh
./script.sh              # Permission denied

# Fix:
chmod +x script.sh
./script.sh              # Works

# Scenario 2: Can't create file in directory
mkdir locked
chmod 555 locked
touch locked/file.txt    # Permission denied

# Fix:
chmod 755 locked
touch locked/file.txt    # Works

# Scenario 3: Can read file but can't access
mkdir hidden
touch hidden/secret.txt
chmod 644 hidden/secret.txt
chmod 644 hidden         # No execute on directory
cat hidden/secret.txt    # Permission denied

# Fix:
chmod 755 hidden
cat hidden/secret.txt    # Works
```

### Exercise 7.2: Create Permission Checker

```bash
cat > ~/perm-lab/check-perms.sh << 'EOF'
#!/bin/bash

FILE="${1:-.}"

if [ ! -e "$FILE" ]; then
    echo "Error: $FILE does not exist"
    exit 1
fi

echo "=== Permission Analysis for $FILE ==="
echo ""

# Basic info
ls -ld "$FILE"

echo ""
echo "Owner: $(stat -c '%U' "$FILE")"
echo "Group: $(stat -c '%G' "$FILE")"
echo "Mode: $(stat -c '%a' "$FILE") ($(stat -c '%A' "$FILE"))"

echo ""
echo "Your access:"

# Check user access
if [ -r "$FILE" ]; then echo "  ✓ You can read"; else echo "  ✗ You cannot read"; fi
if [ -w "$FILE" ]; then echo "  ✓ You can write"; else echo "  ✗ You cannot write"; fi
if [ -x "$FILE" ]; then echo "  ✓ You can execute"; else echo "  ✗ You cannot execute"; fi

echo ""
EOF

chmod +x ~/perm-lab/check-perms.sh

# Test it
./perm-lab/check-perms.sh ~/perm-lab/secret.txt
```

---

## Challenge Exercises

### Challenge 1: Permission Calculator

Create a script that converts between symbolic and numeric permission notation.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

symbolic_to_numeric() {
    local perms="$1"
    local result=0
    
    # User permissions
    [[ "${perms:0:1}" == "r" ]] && result=$((result + 400))
    [[ "${perms:1:1}" == "w" ]] && result=$((result + 200))
    [[ "${perms:2:1}" == "x" || "${perms:2:1}" == "s" || "${perms:2:1}" == "S" ]] && result=$((result + 100))
    
    # Group permissions
    [[ "${perms:3:1}" == "r" ]] && result=$((result + 40))
    [[ "${perms:4:1}" == "w" ]] && result=$((result + 20))
    [[ "${perms:5:1}" == "x" || "${perms:5:1}" == "s" || "${perms:5:1}" == "S" ]] && result=$((result + 10))
    
    # Other permissions
    [[ "${perms:6:1}" == "r" ]] && result=$((result + 4))
    [[ "${perms:7:1}" == "w" ]] && result=$((result + 2))
    [[ "${perms:8:1}" == "x" || "${perms:8:1}" == "t" || "${perms:8:1}" == "T" ]] && result=$((result + 1))
    
    echo "$result"
}

numeric_to_symbolic() {
    local num="$1"
    local result=""
    
    # User
    (( (num / 100) & 4 )) && result+="r" || result+="-"
    (( (num / 100) & 2 )) && result+="w" || result+="-"
    (( (num / 100) & 1 )) && result+="x" || result+="-"
    
    # Group
    (( ((num % 100) / 10) & 4 )) && result+="r" || result+="-"
    (( ((num % 100) / 10) & 2 )) && result+="w" || result+="-"
    (( ((num % 100) / 10) & 1 )) && result+="x" || result+="-"
    
    # Other
    (( (num % 10) & 4 )) && result+="r" || result+="-"
    (( (num % 10) & 2 )) && result+="w" || result+="-"
    (( (num % 10) & 1 )) && result+="x" || result+="-"
    
    echo "$result"
}

case "$1" in
    [0-7][0-7][0-7])
        echo "Numeric: $1"
        echo "Symbolic: $(numeric_to_symbolic $1)"
        ;;
    [r-][w-][x-][r-][w-][x-][r-][w-][x-])
        echo "Symbolic: $1"
        echo "Numeric: $(symbolic_to_numeric $1)"
        ;;
    *)
        echo "Usage: $0 {755|rwxr-xr-x}"
        exit 1
        ;;
esac
```
</details>

### Challenge 2: Permission Audit Tool

Create a script that audits a directory for:
- World-writable files (security risk)
- Files with unusual permissions
- Files owned by non-existent users

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

DIR="${1:-.}"

echo "=== Permission Audit for $DIR ==="
echo ""

# World-writable files
echo "World-writable files (potential security risk):"
find "$DIR" -type f -perm -0002 2>/dev/null | while read file; do
    echo "  WARNING: $file"
    ls -l "$file"
done

echo ""

# World-writable directories without sticky bit
echo "World-writable directories without sticky bit:"
find "$DIR" -type d -perm -0002 ! -perm -1000 2>/dev/null | while read dir; do
    echo "  WARNING: $dir"
    ls -ld "$dir"
done

echo ""

# Setuid/setgid files
echo "Setuid/setgid files:"
find "$DIR" \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | while read file; do
    echo "  NOTICE: $file"
    ls -l "$file"
done

echo ""

# Files with no group or user
echo "Files with numeric-only ownership (possibly deleted users):"
find "$DIR" -printf "%u %g %p\n" 2>/dev/null | grep "^[0-9]" | while read line; do
    echo "  WARNING: $line"
done

echo ""

# Overly permissive files
echo "Overly permissive files (777):"
find "$DIR" -type f -perm 0777 2>/dev/null | while read file; do
    echo "  WARNING: $file"
    ls -l "$file"
done
```
</details>

### Challenge 3: Smart Permission Fixer

Create a script that intelligently sets permissions based on file type:
- .sh files: 755
- .txt, .md files: 644
- Directories: 755
- Other files: 644

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

DIR="${1:-.}"
DRY_RUN="${2:-false}"

fix_permissions() {
    local file="$1"
    local target_perm="$2"
    local current_perm=$(stat -c "%a" "$file")
    
    if [ "$current_perm" != "$target_perm" ]; then
        echo "Fixing: $file ($current_perm -> $target_perm)"
        if [ "$DRY_RUN" != "true" ]; then
            chmod "$target_perm" "$file"
        fi
    fi
}

echo "=== Smart Permission Fixer ==="
echo "Directory: $DIR"
if [ "$DRY_RUN" = "true" ]; then
    echo "Mode: DRY RUN (no changes will be made)"
fi
echo ""

# Fix directories
find "$DIR" -type d | while read dir; do
    fix_permissions "$dir" "755"
done

# Fix shell scripts
find "$DIR" -type f -name "*.sh" | while read file; do
    fix_permissions "$file" "755"
done

# Fix text files
find "$DIR" -type f \( -name "*.txt" -o -name "*.md" \) | while read file; do
    fix_permissions "$file" "644"
done

# Fix Python scripts
find "$DIR" -type f -name "*.py" | while read file; do
    # Check if Python file has shebang
    if head -1 "$file" | grep -q "^#!"; then
        fix_permissions "$file" "755"
    else
        fix_permissions "$file" "644"
    fi
done

# Fix other files
find "$DIR" -type f ! -name "*.sh" ! -name "*.txt" ! -name "*.md" ! -name "*.py" | while read file; do
    fix_permissions "$file" "644"
done

echo ""
echo "Permission fixing complete!"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Read and interpret permission strings like `rwxr-xr--`
- [ ] Convert between symbolic and numeric permission notation
- [ ] Use `chmod` with both symbolic and numeric modes
- [ ] Understand how directory permissions differ from file permissions
- [ ] Explain what read, write, and execute mean for directories
- [ ] Change file ownership with `chown` and `chgrp`
- [ ] Apply permissions recursively
- [ ] Set appropriate permissions for different use cases
- [ ] Troubleshoot common permission problems
- [ ] Understand the security implications of overly permissive settings

---

## Quick Reference

### Symbolic Mode
```bash
chmod u+x file          # Add execute for user
chmod g-w file          # Remove write for group
chmod o=r file          # Set others to read-only
chmod a+x file          # Add execute for all
chmod u=rwx,g=rx,o=r file  # Set all explicitly
```

### Numeric Mode
```bash
chmod 644 file          # rw-r--r--
chmod 755 file          # rwxr-xr-x
chmod 600 file          # rw-------
chmod 700 dir           # rwx------
chmod 775 dir           # rwxrwxr-x
```

### Common Patterns
```
644: Regular file (owner rw, others read)
755: Directory or executable (owner rwx, others rx)
600: Private file (owner only)
700: Private directory (owner only)
664: Shared file (owner and group rw)
775: Shared directory (owner and group rwx)
```

### Ownership
```bash
chown user file         # Change owner
chgrp group file        # Change group
chown user:group file   # Change both
chown -R user dir/      # Recursive
```

---

## Cleanup

```bash
cd ~
rm -rf perm-lab trouble webroot team-project
```

---

## Key Takeaways

1. **r, w, x** have different meanings for files vs directories
2. **Execute (x)** on a directory means you can `cd` into it
3. **Numeric permissions** are three octal digits (user, group, other)
4. **644** is standard for files, **755** for directories and executables
5. **Capital X** in chmod applies execute only to directories
6. Always be careful with **777** permissions - usually too permissive
7. Permission changes require careful consideration of security implications
8. Directory execute permission is required to access files within
9. Write permission on a directory allows creating/deleting files
10. Use `chown` carefully - usually requires sudo privileges

**Next Lab**: [Lab 03 - Special Permissions](lab03-special-permissions.md)
