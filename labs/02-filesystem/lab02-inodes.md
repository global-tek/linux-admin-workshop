# Lab 2: Working with Inodes and File Metadata

## Objective
Understand inodes, their structure, and how they relate to files and directories in Linux filesystems.

## Prerequisites
- Completion of Module 01 and Lab 1 of Module 02
- Understanding of basic file operations

## Estimated Time
40 minutes

---

## Part 1: Understanding Inodes

### Exercise 1.1: Viewing Inode Information

```bash
# Setup
mkdir -p ~/workshop/inode-lab
cd ~/workshop/inode-lab

# Create a test file
echo "Hello, Inodes!" > testfile.txt

# View inode number
ls -li testfile.txt

# Get detailed inode information
stat testfile.txt

# Alternative: use ls to see inode
ls -i testfile.txt

# View multiple files with inodes
touch file1.txt file2.txt file3.txt
ls -li
```

**Questions:**
1. What is the inode number of testfile.txt? _______________________
2. What information does `stat` show that `ls -l` doesn't? _______________________

### Exercise 1.2: Inode Contents Analysis

```bash
# Examine what information is stored in an inode
stat testfile.txt

# Extract specific information
stat -c "Inode: %i" testfile.txt
stat -c "Size: %s bytes" testfile.txt
stat -c "Permissions: %a (%A)" testfile.txt
stat -c "Owner: UID=%u, GID=%g" testfile.txt
stat -c "Links: %h" testfile.txt
stat -c "Last Access: %x" testfile.txt
stat -c "Last Modify: %y" testfile.txt
stat -c "Last Change: %z" testfile.txt

# View all at once
stat -c "File: %n
Inode: %i
Size: %s
Blocks: %b
Permissions: %A (%a)
Owner: %U (%u)
Group: %G (%g)
Hard Links: %h
Access: %x
Modify: %y
Change: %z" testfile.txt
```

---

## Part 2: Inode Limits and Usage

### Exercise 2.1: Checking Inode Usage

```bash
# Check inode usage for current filesystem
df -i .

# More detailed view
df -i

# Show inode statistics with percentages
df -ih

# Compare blocks vs inodes
df -h  # Blocks (space)
df -i  # Inodes

# Find filesystem with most inode usage
df -i | sort -k5 -rn | head -5
```

### Exercise 2.2: Testing Inode Exhaustion

```bash
# Create many small files to consume inodes
mkdir many_files
cd many_files

# Check inodes before
df -i .

# Create 1000 small files
for i in {1..1000}; do
    echo "File $i" > file_$i.txt
done

# Check inodes after
df -i .

# Calculate inodes consumed
ls -l | wc -l

# View inode usage per directory
sudo du --inodes -d 1 ~ 2>/dev/null | sort -rn | head -10

cd ..
```

**Question:**
3. How many inodes were consumed by creating 1000 files? _______________________

---

## Part 3: Finding Files by Inode

### Exercise 3.1: Searching by Inode Number

```bash
cd ~/workshop/inode-lab

# Get inode number
INODE=$(ls -i testfile.txt | awk '{print $1}')
echo "Searching for inode: $INODE"

# Find all files with this inode
find ~/workshop/inode-lab -inum $INODE

# Create a hard link (same inode)
ln testfile.txt hardlink.txt

# Find again
find ~/workshop/inode-lab -inum $INODE

# Verify same inode
ls -li testfile.txt hardlink.txt
```

### Exercise 3.2: Broken Symlink Detection

```bash
# Create a file and symlink
echo "Target content" > target.txt
ln -s target.txt symlink.txt

# Verify symlink works
cat symlink.txt

# View inode of symlink vs target
ls -li target.txt symlink.txt

# Delete target
rm target.txt

# Try to access symlink (will fail)
cat symlink.txt 2>&1

# Find broken symlinks
find . -type l ! -exec test -e {} \; -print

# Create more broken symlinks for testing
ln -s nonexistent1.txt broken1.txt
ln -s nonexistent2.txt broken2.txt

# Find all broken symlinks
find . -xtype l
```

---

## Part 4: Inode Timestamps

### Exercise 4.1: Understanding the Three Timestamps

```bash
# Create new file
echo "New file" > timestamps.txt

# View all timestamps
stat timestamps.txt

# Access time (atime) - read the file
cat timestamps.txt > /dev/null
stat timestamps.txt | grep Access

# Modify time (mtime) - change content
sleep 2
echo "Modified content" >> timestamps.txt
stat timestamps.txt | grep Modify

# Change time (ctime) - change metadata
sleep 2
chmod 644 timestamps.txt
stat timestamps.txt | grep Change

# Compare all three
stat -c "atime: %x
mtime: %y
ctime: %z" timestamps.txt
```

### Exercise 4.2: Finding Files by Time

```bash
# Find files modified in last 24 hours
find . -type f -mtime -1

# Find files accessed today
find . -type f -atime 0

# Find files modified in last 10 minutes
find . -type f -mmin -10

# Find files NOT modified in last 30 days
find . -type f -mtime +30

# Find files modified between 2-5 days ago
find . -type f -mtime +2 -mtime -5

# Find files newer than a reference file
touch reference.txt
sleep 2
touch newer.txt
find . -newer reference.txt

# Find and display with timestamps
find . -type f -printf "%T+ %p\n" | sort
```

---

## Part 5: Inode Internals

### Exercise 5.1: Direct and Indirect Blocks

```bash
# Create files of different sizes
dd if=/dev/zero of=small.dat bs=1K count=1 2>/dev/null
dd if=/dev/zero of=medium.dat bs=1K count=100 2>/dev/null
dd if=/dev/zero of=large.dat bs=1M count=10 2>/dev/null

# View inode details with stat
stat small.dat | grep -E "Blocks|Size"
stat medium.dat | grep -E "Blocks|Size"
stat large.dat | grep -E "Blocks|Size"

# Calculate space efficiency
for file in small.dat medium.dat large.dat; do
    size=$(stat -c %s $file)
    blocks=$(stat -c %b $file)
    block_size=$(stat -c %B $file)
    actual=$((blocks * block_size))
    echo "$file: Size=$size, Actual space=$actual"
done

# Use debugfs to view inode details (requires sudo)
# Get filesystem device
device=$(df . | tail -1 | awk '{print $1}')
inode=$(ls -i large.dat | awk '{print $1}')

# View inode details
sudo debugfs -R "stat <$inode>" $device 2>/dev/null || echo "debugfs requires root/sudo"
```

### Exercise 5.2: Understanding Link Count

```bash
# Create file and check link count
echo "Test" > original.txt
stat -c "Links: %h" original.txt

# Create hard links
ln original.txt link1.txt
ln original.txt link2.txt
ln original.txt link3.txt

# Check link count
stat -c "Links: %h" original.txt
ls -li original.txt link*.txt

# Delete one link
rm link1.txt
stat -c "Links: %h" original.txt

# Create directory and check its link count
mkdir testdir
stat -c "Links: %h" testdir

# Create subdirectory
mkdir testdir/subdir
stat -c "Links: %h" testdir

# Explain: . and .. entries create links!
ls -lai testdir
```

---

## Part 6: Practical Inode Applications

### Exercise 6.1: Finding Large Files by Inode

```bash
# Find files using many blocks
find . -type f -printf "%b\t%p\n" | sort -rn | head -10

# Find sparse files (fewer blocks than expected)
find . -type f -printf "%s\t%b\t%p\n" | awk '$1 > $2 * 512' 2>/dev/null

# Create a sparse file
dd if=/dev/zero of=sparse.dat bs=1 count=0 seek=10M 2>/dev/null

# Compare sparse vs regular
stat -c "%n: Size=%s, Blocks=%b, Actual=%b*%B" sparse.dat
du -h sparse.dat
du --apparent-size -h sparse.dat
```

### Exercise 6.2: Recovering Files by Inode

```bash
# Scenario: You deleted a file but know its inode
# Create and note inode
echo "Important data" > important.txt
original_inode=$(ls -i important.txt | awk '{print $1}')
echo "Inode of important file: $original_inode"

# Create hard link backup
ln important.txt .backup_link

# "Accidentally" delete
rm important.txt

# File is gone from ls
ls important.txt 2>&1

# But still accessible via hard link!
cat .backup_link

# Find all filenames for this inode
find . -inum $original_inode

# Recover by renaming hard link
mv .backup_link important_recovered.txt
cat important_recovered.txt
```

---

## Challenge Exercises

### Challenge 1: Inode Audit Script

Create a script that audits inode usage and reports:
- Total inodes available
- Inodes used
- Percentage used
- Directories consuming most inodes

<details>
<summary>Solution</summary>

```bash
cat > inode_audit.sh << 'EOF'
#!/bin/bash

echo "=== Inode Usage Audit ==="
echo "Date: $(date)"
echo ""

# Get inode statistics
df -i | grep -v "Filesystem" | while read line; do
    filesystem=$(echo $line | awk '{print $1}')
    total=$(echo $line | awk '{print $2}')
    used=$(echo $line | awk '{print $3}')
    available=$(echo $line | awk '{print $4}')
    percent=$(echo $line | awk '{print $5}')
    mount=$(echo $line | awk '{print $6}')
    
    echo "Filesystem: $mount ($filesystem)"
    echo "  Total inodes: $total"
    echo "  Used inodes: $used"
    echo "  Available: $available"
    echo "  Usage: $percent"
    echo ""
done

echo "Top 10 Directories by Inode Count:"
sudo du --inodes -d 2 / 2>/dev/null | sort -rn | head -10

echo ""
echo "Audit complete!"
EOF

chmod +x inode_audit.sh
./inode_audit.sh
```
</details>

### Challenge 2: Find Duplicate Inodes

Write a command to find all files that share the same inode (hard links).

<details>
<summary>Solution</summary>

```bash
# Find files with more than 1 link
find . -type f -links +1 -printf "%i\t%p\n" | sort -n

# Group by inode
find . -type f -links +1 -printf "%i\t%p\n" | sort -n | awk '{if (prev==$1) print prev_file " <-> " $2; prev=$1; prev_file=$2}'
```
</details>

### Challenge 3: Timestamp Modification

Create a script that sets file timestamps to a specific date.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

if [ $# -ne 2 ]; then
    echo "Usage: $0 <filename> <timestamp>"
    echo "Example: $0 file.txt '2026-01-01 12:00:00'"
    exit 1
fi

# Set modification time
touch -d "$2" "$1"

# Verify
stat "$1" | grep Modify
```
</details>

---

## Verification Checklist

- [ ] Viewed inode numbers with ls -i
- [ ] Examined detailed inode info with stat
- [ ] Checked inode usage with df -i
- [ ] Created files and monitored inode consumption
- [ ] Found files by inode number
- [ ] Understood the three timestamps (atime, mtime, ctime)
- [ ] Found files by timestamp
- [ ] Understood link counts
- [ ] Worked with sparse files
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# View inode information
ls -i file                  # Show inode number
ls -li file                 # Show inode and details
stat file                   # Detailed inode info

# Find by inode
find . -inum INODE_NUM     # Find files with specific inode

# Inode usage
df -i                      # Show inode usage
du --inodes DIR            # Count inodes in directory

# Timestamps
find . -mtime -1           # Modified in last 24 hours
find . -atime 0            # Accessed today
find . -newer REF_FILE     # Newer than reference

# Stat format
stat -c "%i"              # Inode number
stat -c "%s"              # Size in bytes
stat -c "%h"              # Hard link count
stat -c "%a"              # Permissions (octal)
```

---

## Cleanup

```bash
cd ~
rm -rf ~/workshop/inode-lab

# Verify
ls ~/workshop/ 2>/dev/null || echo "Inode lab cleanup complete"
```

---

## Next Steps

Proceed to **Lab 3: Hard Links vs Symbolic Links** to understand the differences and use cases.

---

**Congratulations! You've completed Lab 2: Working with Inodes and File Metadata!** 🔢
