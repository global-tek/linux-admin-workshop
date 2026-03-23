# Lab 03: Hard Links and Symbolic Links

## Objective

Learn the differences between hard links and symbolic links, understand how Linux references files through inodes, and practice creating and managing both types of links.

**Estimated Time**: 50 minutes

---

## Prerequisites

- Completion of Lab 01 (Filesystem Hierarchy) and Lab 02 (Inodes)
- Basic understanding of inodes and file references
- Access to a Linux terminal with sudo privileges

---

## Part 1: Understanding Hard Links

### Exercise 1.1: Create Your First Hard Link

Hard links are additional directory entries pointing to the same inode.

```bash
# Create a working directory
mkdir ~/link-lab
cd ~/link-lab

# Create an original file
echo "This is the original content" > original.txt

# View the inode number
ls -li original.txt

# Create a hard link
ln original.txt hardlink.txt

# View both files with inode numbers
ls -li original.txt hardlink.txt
```

**Question**: What inode number do both files share?

### Exercise 1.2: Test Hard Link Behavior

```bash
# Check link count
stat original.txt | grep Links

# Modify the hard link
echo "Added via hardlink" >> hardlink.txt

# Read from the original
cat original.txt

# Delete the original file
rm original.txt

# Can we still read the data?
cat hardlink.txt
ls -li hardlink.txt
```

**Question**: What happened to the link count after deleting `original.txt`?

### Exercise 1.3: Explore Hard Link Limitations

```bash
# Try to create a hard link to a directory
mkdir testdir
ln testdir testdir_hardlink
# What error do you see?

# Create a file in /tmp
echo "test" > /tmp/testfile.txt

# Try to create a hard link across filesystems
ln /tmp/testfile.txt ~/link-lab/cross_fs_link
# What error message appears?
```

**Question**: Why can't hard links cross filesystem boundaries?

### Exercise 1.4: Find All Hard Links

```bash
# Create multiple hard links
echo "Shared data" > shared.txt
ln shared.txt link1.txt
ln shared.txt link2.txt
ln shared.txt subdir/link3.txt

# Find the inode number
INODE=$(ls -i shared.txt | awk '{print $1}')
echo "Inode: $INODE"

# Find all hard links to this inode
find ~/link-lab -inum $INODE
```

---

## Part 2: Understanding Symbolic Links

### Exercise 2.1: Create Symbolic Links

Symbolic links are special files containing paths to target files.

```bash
cd ~/link-lab

# Create a target file
echo "Target file content" > target.txt

# Create a symbolic link
ln -s target.txt symlink.txt

# View with detailed listing
ls -li target.txt symlink.txt

# Notice the different inode numbers and the -> indicator
```

**Question**: How can you identify a symbolic link in `ls -l` output?

### Exercise 2.2: Absolute vs Relative Symlinks

```bash
# Create with absolute path
ln -s /home/$USER/link-lab/target.txt absolute_symlink

# Create with relative path
ln -s target.txt relative_symlink

# View both
ls -l *symlink

# Test moving relative symlink to subdirectory
mkdir subdir2
cp -P relative_symlink subdir2/
cd subdir2
cat relative_symlink  # Will this work?

cd ~/link-lab
```

**Question**: Which type of symlink (absolute or relative) is more portable?

### Exercise 2.3: Broken Symbolic Links

```bash
# Create a symlink
ln -s nonexistent.txt broken_link

# Try to read it
cat broken_link  # Error!

# View with ls -l (broken links often show in red)
ls -l broken_link

# Find all broken symlinks
find ~/link-lab -xtype l
```

### Exercise 2.4: Symlinks to Directories

```bash
# Create a directory with content
mkdir original_dir
echo "File 1" > original_dir/file1.txt
echo "File 2" > original_dir/file2.txt

# Create symbolic link to directory
ln -s original_dir linked_dir

# Access files through the link
ls linked_dir/
cat linked_dir/file1.txt

# Add file through the symlink
echo "File 3" > linked_dir/file3.txt

# Verify it appears in original
ls original_dir/
```

---

## Part 3: Comparing Hard Links and Symbolic Links

### Exercise 3.1: Side-by-Side Comparison

```bash
cd ~/link-lab

# Create test file
echo "Comparison test" > compare.txt

# Create both types of links
ln compare.txt hard_compare.txt
ln -s compare.txt soft_compare.txt

# Compare with ls -li
ls -li compare.txt hard_compare.txt soft_compare.txt

# Compare with stat
stat compare.txt
stat hard_compare.txt
stat soft_compare.txt
```

**Question**: Which link type has the same inode as the original?

### Exercise 3.2: Test Deletion Behavior

```bash
# Create test files
echo "Hard test" > hard_test.txt
echo "Soft test" > soft_test.txt

ln hard_test.txt hard_test_link.txt
ln -s soft_test.txt soft_test_link.txt

# Delete originals
rm hard_test.txt soft_test.txt

# Test the links
cat hard_test_link.txt  # Works?
cat soft_test_link.txt  # Works?

ls -l *_link.txt
```

### Exercise 3.3: Performance Comparison

```bash
# Create a large file
dd if=/dev/zero of=large.dat bs=1M count=100

# Create hard link (instant)
time ln large.dat large_hard.dat

# Create symbolic link (also instant)
time ln -s large.dat large_soft.dat

# Compare sizes
ls -lh large*

# Compare disk usage
du -sh large*
```

**Question**: Which link type uses additional disk space?

---

## Part 4: Practical Use Cases

### Exercise 4.1: Software Version Management

Many systems use symlinks to manage software versions:

```bash
mkdir ~/apps
cd ~/apps

# Simulate multiple versions
mkdir python-3.9.0
mkdir python-3.10.0
mkdir python-3.11.0

echo "Python 3.9" > python-3.9.0/python
echo "Python 3.10" > python-3.10.0/python
echo "Python 3.11" > python-3.11.0/python

# Create a symlink to current version
ln -s python-3.11.0 python-current

# "Run" current version
cat python-current/python

# Switch versions
rm python-current
ln -s python-3.10.0 python-current
cat python-current/python
```

### Exercise 4.2: Backup Strategy with Hard Links

Hard links are useful for space-efficient backups:

```bash
mkdir ~/backup-demo
cd ~/backup-demo

# Create original data
echo "Version 1" > data.txt

# First backup (copy)
mkdir backup1
cp data.txt backup1/

# Modify original
echo "Version 2" > data.txt

# Second backup using hard link for unchanged files
mkdir backup2
ln backup1/data.txt backup2/data.txt 2>/dev/null || cp data.txt backup2/

# Check disk usage
du -sh backup*
ls -li backup*/data.txt
```

### Exercise 4.3: Configuration Management

```bash
mkdir ~/config-demo
cd ~/config-demo

# Main configuration directory
mkdir configs

# Create default configs
echo "debug=false" > configs/app.conf.default
echo "timeout=30" > configs/server.conf.default

# User-specific configs (symlinks to defaults)
ln -s configs/app.conf.default app.conf
ln -s configs/server.conf.default server.conf

# User can override by replacing symlink with real file
rm app.conf
echo "debug=true" > app.conf

ls -l *.conf
```

---

## Part 5: Advanced Link Operations

### Exercise 5.1: Recursive Symlink Discovery

```bash
cd ~/link-lab

# Create a chain of symlinks
echo "Final target" > final.txt
ln -s final.txt link1
ln -s link1 link2
ln -s link2 link3

# Follow the chain with readlink
readlink link3
readlink -f link3  # Follow to final target

# Use namei to visualize the chain
namei link3
```

### Exercise 5.2: Update Symlinks in Bulk

```bash
# Create multiple symlinks
mkdir old_location
echo "Data" > old_location/file.txt
ln -s old_location/file.txt link_a
ln -s old_location/file.txt link_b
ln -s old_location/file.txt link_c

# Move data to new location
mkdir new_location
mv old_location/file.txt new_location/

# Update all symlinks at once
find ~/link-lab -type l -lname "*old_location*" -exec bash -c '
    for link; do
        target=$(readlink "$link")
        new_target="${target/old_location/new_location}"
        ln -snf "$new_target" "$link"
    done
' bash {} +

# Verify
ls -l link_*
```

### Exercise 5.3: Safe Symlink Replacement

```bash
# Current symlink
ln -s /old/path current_link

# Replace atomically with -n flag
ln -snf /new/path current_link

# Verify
readlink current_link
```

---

## Part 6: Troubleshooting and Maintenance

### Exercise 6.1: Find and Clean Broken Symlinks

```bash
cd ~/link-lab

# Create some broken symlinks
ln -s /nonexistent/path broken1
ln -s ../missing/file broken2

# Find broken symlinks
find ~/link-lab -xtype l

# Delete broken symlinks
find ~/link-lab -xtype l -delete

# Verify cleanup
find ~/link-lab -type l
```

### Exercise 6.2: Detect Circular Symlinks

```bash
# Create circular reference
ln -s linkA linkB
ln -s linkB linkA

# Try to follow it
cat linkA  # Error: too many levels of symbolic links

# Clean up
rm linkA linkB
```

### Exercise 6.3: Check Link Integrity

```bash
# Create verification script
cat > check_links.sh << 'EOF'
#!/bin/bash

for link in "$@"; do
    if [ -L "$link" ]; then
        target=$(readlink -f "$link")
        if [ -e "$target" ]; then
            echo "✓ $link -> $target (OK)"
        else
            echo "✗ $link -> $target (BROKEN)"
        fi
    else
        echo "  $link (not a symlink)"
    fi
done
EOF

chmod +x check_links.sh

# Test it
./check_links.sh *
```

---

## Challenge Exercises

### Challenge 1: Link Type Analyzer

Create a script that analyzes all files in a directory and reports:
- Number of regular files
- Number of hard links (link count > 1)
- Number of symbolic links
- Number of broken symbolic links

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

dir="${1:-.}"
regular=0
hardlinks=0
symlinks=0
broken=0

while IFS= read -r -d '' file; do
    if [ -L "$file" ]; then
        ((symlinks++))
        if [ ! -e "$file" ]; then
            ((broken++))
        fi
    elif [ -f "$file" ]; then
        links=$(stat -c %h "$file")
        if [ "$links" -gt 1 ]; then
            ((hardlinks++))
        else
            ((regular++))
        fi
    fi
done < <(find "$dir" -type f -o -type l -print0)

echo "File Type Analysis for $dir:"
echo "Regular files: $regular"
echo "Files with hard links: $hardlinks"
echo "Symbolic links: $symlinks"
echo "Broken symlinks: $broken"
```
</details>

### Challenge 2: Smart Backup System

Create a script that performs incremental backups using hard links:
- First backup copies all files
- Subsequent backups only copy changed files
- Unchanged files are hard-linked to previous backup

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

SOURCE="${1:-.}"
BACKUP_DIR="${2:-./backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_PATH="$BACKUP_DIR/backup_$TIMESTAMP"
LATEST_LINK="$BACKUP_DIR/latest"

mkdir -p "$BACKUP_PATH"

if [ -L "$LATEST_LINK" ]; then
    # Incremental backup using hard links
    PREV_BACKUP=$(readlink -f "$LATEST_LINK")
    
    find "$SOURCE" -type f | while read file; do
        rel_path="${file#$SOURCE/}"
        mkdir -p "$BACKUP_PATH/$(dirname "$rel_path")"
        
        if [ -f "$PREV_BACKUP/$rel_path" ]; then
            prev_sum=$(md5sum "$PREV_BACKUP/$rel_path" | cut -d' ' -f1)
            curr_sum=$(md5sum "$file" | cut -d' ' -f1)
            
            if [ "$prev_sum" = "$curr_sum" ]; then
                # File unchanged, create hard link
                ln "$PREV_BACKUP/$rel_path" "$BACKUP_PATH/$rel_path"
            else
                # File changed, copy
                cp "$file" "$BACKUP_PATH/$rel_path"
            fi
        else
            # New file, copy
            cp "$file" "$BACKUP_PATH/$rel_path"
        fi
    done
else
    # First backup, copy all
    cp -r "$SOURCE"/* "$BACKUP_PATH"/
fi

# Update latest link
rm -f "$LATEST_LINK"
ln -s "$BACKUP_PATH" "$LATEST_LINK"

echo "Backup created: $BACKUP_PATH"
du -sh "$BACKUP_PATH"
```
</details>

### Challenge 3: Symlink Farm Manager

Create a script to manage a collection of symlinks pointing to different versions of software, with commands to:
- Add a new version
- Switch active version
- List all versions
- Remove old versions

<details>
<summary>Click to see solution</summary>

```bash
#!/bin/bash

VERSIONS_DIR="$HOME/.versions"
SOFTWARE_NAME="${1:-app}"

case "${2:-}" in
    add)
        VERSION="$3"
        mkdir -p "$VERSIONS_DIR/$SOFTWARE_NAME/$VERSION"
        echo "Added version $VERSION for $SOFTWARE_NAME"
        ;;
    
    switch)
        VERSION="$3"
        if [ -d "$VERSIONS_DIR/$SOFTWARE_NAME/$VERSION" ]; then
            ln -snf "$VERSIONS_DIR/$SOFTWARE_NAME/$VERSION" \
                   "$VERSIONS_DIR/$SOFTWARE_NAME/current"
            echo "Switched $SOFTWARE_NAME to version $VERSION"
        else
            echo "Version $VERSION not found"
            exit 1
        fi
        ;;
    
    list)
        echo "Available versions of $SOFTWARE_NAME:"
        ls -1 "$VERSIONS_DIR/$SOFTWARE_NAME" | grep -v "current"
        if [ -L "$VERSIONS_DIR/$SOFTWARE_NAME/current" ]; then
            current=$(readlink "$VERSIONS_DIR/$SOFTWARE_NAME/current")
            echo ""
            echo "Current: $(basename "$current")"
        fi
        ;;
    
    remove)
        VERSION="$3"
        current=$(readlink "$VERSIONS_DIR/$SOFTWARE_NAME/current" 2>/dev/null)
        if [ "$VERSIONS_DIR/$SOFTWARE_NAME/$VERSION" = "$current" ]; then
            echo "Cannot remove current version"
            exit 1
        fi
        rm -rf "$VERSIONS_DIR/$SOFTWARE_NAME/$VERSION"
        echo "Removed version $VERSION"
        ;;
    
    *)
        echo "Usage: $0 <software> {add|switch|list|remove} [version]"
        exit 1
        ;;
esac
```
</details>

---

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create hard links with `ln`
- [ ] Create symbolic links with `ln -s`
- [ ] Identify hard links by their inode numbers
- [ ] Identify symbolic links in `ls -l` output
- [ ] Understand link count in `stat` output
- [ ] Explain why hard links can't cross filesystems
- [ ] Find all hard links to a specific inode
- [ ] Find and remove broken symbolic links
- [ ] Create both absolute and relative symlinks
- [ ] Update symlinks atomically with `ln -snf`
- [ ] Use `readlink` to view symlink targets
- [ ] Understand when to use hard links vs symlinks

---

## Quick Reference

### Hard Links
```bash
ln source.txt hardlink.txt          # Create hard link
ls -li file.txt                     # View inode number
find . -inum 12345                  # Find by inode
stat file.txt | grep Links          # View link count
```

### Symbolic Links
```bash
ln -s target symlink                # Create symlink
ln -s /absolute/path link           # Absolute path
ln -s relative/path link            # Relative path
readlink link                       # View target
readlink -f link                    # Follow to final target
ls -l link                          # Shows -> target
```

### Finding Links
```bash
find . -type l                      # Find all symlinks
find . -xtype l                     # Find broken symlinks
find . -samefile target.txt         # Find hard links to file
find . -inum 12345                  # Find by inode number
```

### Managing Links
```bash
ln -snf new_target link             # Update symlink atomically
rm link                             # Remove link (not target)
find . -xtype l -delete             # Delete broken symlinks
namei -l path                       # Show path components
```

---

## Cleanup

Remove the lab directory:

```bash
cd ~
rm -rf link-lab backup-demo config-demo apps
```

---

## Key Takeaways

1. **Hard links** share the same inode; deleting one doesn't affect others
2. **Symbolic links** are special files containing paths; they break if target is deleted
3. Hard links cannot cross filesystems or link to directories
4. Symbolic links are more flexible but have slight overhead
5. Use hard links for backups; use symlinks for version management
6. Always use `-n` flag when updating symlinks to avoid following the link
7. `readlink -f` follows symlinks to their final target
8. Broken symlinks can be found with `find . -xtype l`

**Next Lab**: [Lab 04 - Mounting and Unmounting Filesystems](lab04-mounting.md)
