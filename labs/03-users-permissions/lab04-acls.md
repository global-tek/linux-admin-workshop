# Lab 04: Access Control Lists (ACLs)

## Objective

Learn how to use Access Control Lists (ACLs) to implement fine-grained file permissions beyond the traditional Unix permission model. Master getfacl, setfacl, and understand default ACLs.

**Estimated Time**: 50 minutes

---

## Prerequisites

- Completion of previous permission labs
- Understanding of standard Unix permissions
- Access to a Linux system (ACLs usually enabled by default on modern systems)

---

## Part 1: Understanding ACL Basics

### Exercise 1.1: Why ACLs Exist

Traditional Unix permissions have limitations:

```bash
# Create scenario directory
mkdir ~/acl-lab
cd ~/acl-lab

# Create a file
echo "Confidential project data" > project.txt

# Standard permissions: only owner can read
chmod 600 project.txt
ls -l project.txt       # -rw-------

# Problem: How do you give ONE specific user read access
# without giving ALL users access?
# Traditional solution: Create a group (tedious)
# ACL solution: Grant permission to specific user!
```

### Exercise 1.2: Check If ACLs Are Supported

```bash
# Check if filesystem supports ACLs
mount | grep "$(df . | tail -1 | awk '{print $1}')"

# Most modern Linux filesystems (ext4, xfs) support ACLs by default

# Check if ACL tools are installed
which getfacl setfacl
```

### Exercise 1.3: View Default ACLs

```bash
# Create test file
touch test.txt

# View standard permissions
ls -l test.txt

# View ACL (initially should match standard permissions)
getfacl test.txt
```

Output explained:
```
# file: test.txt
# owner: username
# group: groupname
user::rw-           # Owner permissions
group::r--          # Group permissions
other::r--          # Other permissions
```

---

## Part 2: Basic ACL Operations

### Exercise 2.1: Add User ACL Entry

```bash
cd ~/acl-lab

# Create test file
echo "sensitive data" > sensitive.txt
chmod 600 sensitive.txt

# View current ACLs
getfacl sensitive.txt

# Give user 'www-data' read permission
setfacl -m u:www-data:r sensitive.txt

# Notice the '+' sign
ls -l sensitive.txt     # -rw-r-----+ (the + indicates ACLs)

# View the ACLs
getfacl sensitive.txt
```

Now you'll see:
```
user::rw-
user:www-data:r--       # ← New ACL entry!
group::---
mask::r--              # ← Mask limits maximum permissions
other::---
```

### Exercise 2.2: Add Group ACL Entry

```bash
# Create file
echo "team document" > team.txt
chmod 640 team.txt

# Add group ACL
setfacl -m g:developers:rw team.txt

# View
getfacl team.txt

# You can add multiple entries at once
setfacl -m u:alice:r,g:managers:r team.txt
getfacl team.txt
```

### Exercise 2.3: Modify Existing ACL Entry

```bash
# Change www-data from read-only to read-write
setfacl -m u:www-data:rw sensitive.txt

getfacl sensitive.txt
# user:www-data:rw-    # Changed from r--
```

### Exercise 2.4: Remove ACL Entries

```bash
# Remove specific user entry
setfacl -x u:www-data sensitive.txt

getfacl sensitive.txt
# user:www-data entry is gone

# Remove specific group entry
setfacl -x g:developers team.txt

# Remove ALL ACLs (back to standard permissions)
setfacl -b team.txt
ls -l team.txt          # No more '+' sign
getfacl team.txt        # Back to basic permissions
```

---

## Part 3: Understanding the ACL Mask

### Exercise 3.1: What Is the Mask?

The mask defines the maximum permissions for all ACL entries (except owner and other).

```bash
cd ~/acl-lab

# Create file
touch masked.txt
chmod 600 masked.txt

# Add user with read-write permission
setfacl -m u:www-data:rw masked.txt

getfacl masked.txt
# Notice the mask::rw- line

# Set mask to read-only
setfacl -m m::r masked.txt

getfacl masked.txt
# user:www-data:rw-     # ACL says read-write
# Effective:   r--      # But mask Limits it to read-only
```

### Exercise 3.2: Viewing Effective Permissions

```bash
# View with effective permissions shown
getfacl --access masked.txt

# The effective rights show what the user actually gets
# which is the intersection of ACL entry and mask
```

### Exercise 3.3: chmod and the Mask

Important: When you use `chmod`, it updates the mask!

```bash
# Set ACL
setfacl -m u:www-data:rwx masked.txt

getfacl masked.txt
# user:www-data:rwx
# mask::rwx

# Use chmod to change group permissions
chmod g-w masked.txt

getfacl masked.txt
# user:www-data:rwx
# mask::r-x            # Mask changed!
# The user effectively has r-x, not rwx
```

---

## Part 4: Default ACLs for Directories

### Exercise 4.1: What Are Default ACLs?

Default ACLs are inherited by new files/directories created within a directory.

```bash
cd ~/acl-lab

# Create a directory
mkdir shared_dir

# Set default ACL
setfacl -d -m u:www-data:rx shared_dir

# View default ACLs
getfacl shared_dir
```

Output shows both access and default:
```
# Access ACLs (for the directory itself)
user::rwx
group::r-x
other::r-x

# Default ACLs (inherited by new files)
default:user::rwx
default:user:www-data:r-x
default:group::r-x
default:mask::r-x
default:other::r-x
```

### Exercise 4.2: Test Default ACL Inheritance

```bash
# Create file in directory with default ACLs
touch shared_dir/newfile.txt

# Check its ACLs
getfacl shared_dir/newfile.txt
# It automatically has the www-data ACL entry!

# Create subdirectory
mkdir shared_dir/subdir

# Check its ACLs
getfacl shared_dir/subdir
# Subdirectory inherits BOTH access and default ACLs
```

### Exercise 4.3: Set Multiple Default ACLs

```bash
# Create project directory
mkdir project_dir

# Set comprehensive default ACLs
setfacl -d -m u:www-data:rwx project_dir
setfacl -d -m g:developers:rwx project_dir
setfacl -d -m o::--- project_dir

# View
getfacl project_dir

# Test
touch project_dir/code.c
getfacl project_dir/code.c
# File inherits all default ACLs
```

### Exercise 4.4: Remove Default ACLs

```bash
# Remove all default ACLs
setfacl -k project_dir

getfacl project_dir
# Default ACLs are gone

# Or remove specific default ACL
setfacl -x d:u:www-data shared_dir
```

---

## Part 5: Advanced ACL Operations

### Exercise 5.1: Recursive ACL Operations

```bash
# Create directory structure
mkdir -p recursive_test/{dir1,dir2}
touch recursive_test/file1.txt
touch recursive_test/dir1/file2.txt

# Apply ACL recursively
setfacl -R -m u:www-data:r recursive_test/

# Verify
getfacl recursive_test/file1.txt
getfacl recursive_test/dir1/file2.txt
getfacl recursive_test/dir1
```

### Exercise 5.2: Copy ACLs Between Files

```bash
# Create source file with ACLs
touch source.txt
setfacl -m u:www-data:rw source.txt
setfacl -m g:developers:r source.txt

# Get ACLs from source
getfacl source.txt > acl_backup.txt

# Create target file
touch target.txt

# Apply ACLs from backup
setfacl --set-file=acl_backup.txt target.txt

# Verify
getfacl target.txt
```

### Exercise 5.3: Backup and Restore ACLs

```bash
# Backup ACLs for entire directory
getfacl -R recursive_test > all_acls.txt

# View backup file
cat all_acls.txt

# Remove all ACLs
setfacl -R -b recursive_test/

# Restore from backup
setfacl --restore=all_acls.txt

# Verify
getfacl recursive_test/file1.txt
```

### Exercise 5.4: mod ACLs vs Set ACLs

```bash
# Test difference between -m (modify) and --set (replace)

# Create file with ACLs
touch modtest.txt
setfacl -m u:www-data:r modtest.txt
setfacl -m g:developers:r modtest.txt

getfacl modtest.txt
# Has both entries

# Using -m adds/modifies without removing others
setfacl -m u:nobody:r modtest.txt
getfacl modtest.txt
# All three entries present

# Using --set replaces ALL entries
setfacl --set u::rw,g::r,o::r modtest.txt
getfacl modtest.txt
# Only basic permissions remain (ACLs cleared)
```

---

## Part 6: Practical Use Cases

### Exercise 6.1: Web Server Document Root

```bash
# Simulate web server scenario
mkdir ~/acl-lab/webroot
cd ~/acl-lab/webroot

# Owner can manage files
# Web server (www-data) can read files
# Public has no access

# Set permissions
chmod 700 .

# Add www-data read access via ACL
setfacl -m u:www-data:rx .
setfacl -d -m u:www-data:r .

# Create test file
touch index.html
echo "<h1>Test</h1>" > index.html

# Verify www-data can access
getfacl index.html
ls -l index.html
```

### Exercise 6.2: Shared Logs Directory

```bash
# Multiple applications log to same directory
# Each app can append to its own log
# Each app can read others' logs
# Users can't modify logs

mkdir ~/acl-lab/logs

# Different apps/users
setfacl -m u:app1:rwx logs/
setfacl -m u:app2:rwx logs/
setfacl -m g:developers:rx logs/

# Set defaults for new log files
setfacl -d -m u:app1:rw logs/
setfacl -d -m u:app2:rw logs/
setfacl -d -m g:developers:r logs/

# Create test logs
touch logs/app1.log
touch logs/app2.log

getfacl logs/app1.log
```

### Exercise 6.3: Collaboration Directory

```bash
# Team workspace where:
# - All team members can read/write
# - Specific external consultant can read only
# - Public has no access

mkdir ~/acl-lab/team_workspace

chmod 770 team_workspace/
setfacl -m u:consultant:rx team_workspace/

# Default ACLs for new files
setfacl -d -m u:consultant:r team_workspace/
setfacl -d -m g:developers:rw team_workspace/

# Test
touch team_workspace/document.txt
getfacl team_workspace/document.txt
```

---

## Challenge Exercises

### Challenge 1: ACL Reporter

Create a script that scans a directory and reports all files with ACLs.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

DIR="${1:-.}"

echo "=== ACL Report for $DIR ==="
echo ""

# Find files with ACLs (those with + in ls -l)
find "$DIR" -exec ls -ld {} \; 2>/dev/null | grep "+" | while read line; do
    filename=$(echo "$line" | awk '{print $NF}')
    
    echo "File: $filename"
    echo "Permissions: $(echo $line | awk '{print $1}')"
    echo "ACL Entries:"
    
    getfacl --omit-header "$filename" 2>/dev/null | grep -v "^#" | while read acl; do
        echo "  $acl"
    done
    
    echo ""
done

echo "Summary:"
total=$(find "$DIR" -exec ls -ld {} \; 2>/dev/null | grep -c "+")
echo "Total files/directories with ACLs: $total"
```
</details>

### Challenge 2: ACL Template System

Create a system to apply ACL templates to directories.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

TEMPLATE_DIR="$HOME/.acl_templates"
mkdir -p "$TEMPLATE_DIR"

create_template() {
    local name="$1"
    local file="$TEMPLATE_DIR/$name.acl"
    
    echo "Creating template: $name"
    echo "Enter ACL entries (one per line, empty line to finish):"
    echo "Format: u:username:perms or g:groupname:perms"
    
    > "$file"  # Clear file
    
    while read line; do
        [ -z "$line" ] && break
        echo "$line" >> "$file"
    done
    
    echo "Template saved to $file"
}

list_templates() {
    echo "Available templates:"
    ls -1 "$TEMPLATE_DIR"/*.acl 2>/dev/null | while read f; do
        echo "  $(basename $f .acl)"
    done
}

apply_template() {
    local name="$1"
    local target="$2"
    local file="$TEMPLATE_DIR/$name.acl"
    
    if [ ! -f "$file" ]; then
        echo "Error: Template $name not found"
        return 1
    fi
    
    if [ ! -e "$target" ]; then
        echo "Error: Target $target does not exist"
        return 1
    fi
    
    echo "Applying template $name to $target..."
    
    while read acl_entry; do
        echo "  Setting: $acl_entry"
        setfacl -m "$acl_entry" "$target"
        
        # Also set as default if target is directory
        if [ -d "$target" ]; then
            setfacl -d -m "$acl_entry" "$target"
        fi
    done < "$file"
    
    echo "Done"
}

show_template() {
    local name="$1"
    local file="$TEMPLATE_DIR/$name.acl"
    
    if [ ! -f "$file" ]; then
        echo "Error: Template $name not found"
        return 1
    fi
    
    echo "Template: $name"
    cat "$file"
}

case "${1:-help}" in
    create)
        create_template "$2"
        ;;
    list)
        list_templates
        ;;
    apply)
        apply_template "$2" "$3"
        ;;
    show)
        show_template "$2"
        ;;
    *)
        echo "Usage: $0 {create|list|apply|show} [name] [target]"
        echo ""
        echo "Commands:"
        echo "  create <name>          - Create new ACL template"
        echo "  list                   - List all templates"
        echo "  show <name>            - Show template contents"
        echo "  apply <name> <target>  - Apply template to file/directory"
        ;;
esac
```
</details>

### Challenge 3: ACL Conflict Resolver

Create a tool that analyzes ACLs and identifies permissions conflicts or overlaps.

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

analyze_acl() {
    local file="$1"
    
    if [ ! -e "$file" ]; then
        echo "Error: $file does not exist"
        return 1
    fi
    
    echo "=== ACL Analysis for $file ==="
    echo ""
    
    # Get ACL entries
    local acl_data=$(getfacl --omit-header "$file" 2>/dev/null)
    
    # Check for conflicts
    echo "Checking for permission conflicts..."
    
    # Extract user entries
    local user_perms=$(echo "$acl_data" | grep "^user:" | grep -v "^user::")
    
    if [ -n "$user_perms" ]; then
        echo ""
        echo "User ACL entries:"
        echo "$user_perms" | while read entry; do
            user=$(echo "$entry" | cut -d: -f2)
            perms=$(echo "$entry" | cut -d: -f3)
            effective=$(echo "$entry" | grep "#effective" | sed 's/.*#effective:\(.*\)/\1/')
            
            if [ -n "$effective" ] && [ "$perms" != "$effective" ]; then
                echo "  ⚠️  $user: Requested=$perms, Effective=$effective (limited by mask)"
            else
                echo "  ✓ $user: $perms"
            fi
        done
    fi
    
    # Extract group entries
    local group_perms=$(echo "$acl_data" | grep "^group:" | grep -v "^group::")
    
    if [ -n "$group_perms" ]; then
        echo ""
        echo "Group ACL entries:"
        echo "$group_perms" | while read entry; do
            group=$(echo "$entry" | cut -d: -f2)
            perms=$(echo "$entry" | cut -d: -f3)
            echo "  ✓ $group: $perms"
        done
    fi
    
    # Check mask
    local mask=$(echo "$acl_data" | grep "^mask::" | cut -d: -f3)
    if [ -n "$mask" ]; then
        echo ""
        echo "Mask: $mask (limits maximum permissions for ACL entries)"
    fi
    
    # Security warnings
    echo ""
    echo "Security Analysis:"
    
    # Check for overly permissive entries
    if echo "$acl_data" | grep -q "rwx"; then
        echo "  ⚠️  Warning: Some entries have full permissions (rwx)"
    fi
    
    # Check if other has permissions
    local other_perms=$(echo "$acl_data" | grep "^other::" | cut -d: -f3)
    if [ "$other_perms" != "---" ]; then
        echo "  ⚠️  Warning: 'other' has permissions: $other_perms"
    fi
    
    # Count total ACL entries
    local acl_count=$(echo "$acl_data" | grep -c "^user:\|^group:")
    if [ "$acl_count" -gt 10 ]; then
        echo "  ⚠️  Notice: $acl_count ACL entries (consider simplifying)"
    fi
}

# Run analysis
analyze_acl "$1"
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Check if a filesystem supports ACLs
- [ ] View ACLs with `getfacl`
- [ ] Set ACLs with `setfacl -m`
- [ ] Remove ACLs with `setfacl -x` and `setfacl -b`
- [ ] Identify files with ACLs (+ in `ls -l`)
- [ ] Understand the purpose of the ACL mask
- [ ] Set default ACLs for directories
- [ ] Apply ACLs recursively
- [ ] Backup and restore ACLs
- [ ] Explain when to use ACLs vs traditional permissions
- [ ] Understand effective permissions with masks

---

## Quick Reference

### Viewing ACLs
```bash
getfacl file                    # View ACLs
getfacl -R dir/                 # Recursive
getfacl file > backup.acl       # Backup to file
ls -l                           # '+' indicates ACLs present
```

### Setting ACLs
```bash
setfacl -m u:user:rwx file      # Add/modify user ACL
setfacl -m g:group:rx file      # Add/modify group ACL
setfacl -m m::r file            # Set mask
setfacl -m u:user:rw,g:group:r file  # Multiple entries
```

### Default ACLs (Directories)
```bash
setfacl -d -m u:user:rx dir/    # Set default ACL
setfacl -k dir/                 # Remove all default ACLs
```

### Removing ACLs
```bash
setfacl -x u:user file          # Remove specific entry
setfacl -b file                 # Remove all ACLs
setfacl -R -b dir/              # Recursive removal
```

### Advanced Operations
```bash
setfacl --set-file=acl.txt file     # Apply from file
setfacl --restore=backup.acl        # Restore backup
setfacl -R -m u:user:r dir/         # Recursive set
```

### Common Patterns
```
u:username:rwx       # User with full access
g:groupname:r-x      # Group with read-execute
u::rw-              # Owner permissions
g::r--              # Group permissions
o::---              # Other permissions (no access)
m::rw-              # Mask (limits ACL entries)
```

---

## Cleanup

```bash
cd ~
rm -rf acl-lab
```

---

## Key Takeaways

1. **ACLs extend** traditional Unix permissions for fine-grained control
2. **getfacl** views ACLs, **setfacl** modifies them
3. **Plus sign (+)** in `ls -l` indicates ACLs are present
4. **Mask** defines maximum permissions for ACL entries (except owner/other)
5. **Default ACLs** on directories are inherited by new files
6. Use `-m` to modify/add, `-x` to remove specific, `-b` to remove all
7. **Recursive operations** use `-R` flag
8. ACLs can be **backed up** with `getfacl > file` and restored with `--restore`
9. ACLs are useful when traditional permissions aren't flexible enough
10. **chmod** modifies the mask, potentially limiting ACL effective permissions

**Next Lab**: [Lab 05 - Sudo Configuration](lab05-sudo.md)
