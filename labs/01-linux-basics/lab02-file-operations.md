# Lab 2: File and Directory Operations

## Objective
Master creating, copying, moving, and organizing files and directories in Linux.

## Prerequisites
- Completion of Lab 1 (Navigation Basics)
- Basic terminal familiarity

## Estimated Time
40 minutes

---

## Part 1: Creating Files and Directories

### Exercise 1.1: Multiple Ways to Create Files

```bash
# Navigate to home directory
cd ~

# Create workshop directory structure
mkdir -p workshop/lab02

cd workshop/lab02

# Method 1: Using touch
touch file1.txt
ls -l file1.txt

# Method 2: Using redirection
echo "Creating file with redirection" > file2.txt
cat file2.txt

# Method 3: Using cat with heredoc
cat > file3.txt << 'EOF'
Line 1: This is file3
Line 2: Created with heredoc
Line 3: Multiple lines
EOF

cat file3.txt

# Method 4: Create multiple files at once
touch report1.txt report2.txt report3.txt
ls -l report*.txt
```

**Questions:**
1. What's the difference between `>` and `>>`? _______________________
2. What does touch do if the file already exists? _______________________

### Exercise 1.2: Directory Structures

```bash
# Create nested directories in one command
mkdir -p project/{src/{main,test,resources},docs/{api,user},bin,lib}

# Visualize the structure
tree project/
# If tree is not installed:
find project/ -print | sed -e 's;[^/]*/;|____;g;s;____|; |;g'

# Or use ls -R
ls -R project/
```

---

## Part 2: Copying Files and Directories

### Exercise 2.1: Basic Copy Operations

```bash
# Copy a file
cp file1.txt file1_backup.txt
ls -l file1*

# Copy with interactive mode (asks before overwriting)
cp -i file1.txt file1_backup.txt

# Copy and preserve timestamps and permissions
cp -p file1.txt file1_preserved.txt
ls -l file1*

# Copy multiple files to a directory
mkdir backups
cp file1.txt file2.txt file3.txt backups/
ls backups/
```

### Exercise 2.2: Copying Directories

```bash
# Try to copy directory without -r (will fail)
cp project/ project_copy/
# Should give error: cp: -r not specified; omitting directory

# Copy directory recursively
cp -r project/ project_copy/

# Verify the copy
ls -R project_copy/

# Copy with verbose output
cp -rv project/ project_verbose_copy/
```

### Exercise 2.3: Advanced Copy Options

```bash
# Copy only newer files
echo "Original content" > source.txt
cp source.txt dest.txt
sleep 2
echo "Updated content" > source.txt

# Update only if source is newer
cp -u source.txt dest.txt
cat dest.txt

# Create a backup if destination exists
cp --backup=numbered file1.txt file2.txt
ls -l file2*
```

---

## Part 3: Moving and Renaming

### Exercise 3.1: Basic Move Operations

```bash
# Rename a file
mv file1.txt renamed_file.txt
ls -l renamed_file.txt

# Move file to directory
mv file2.txt backups/
ls backups/

# Move and rename simultaneously
mv file3.txt backups/file3_relocated.txt
ls backups/

# Move multiple files
touch temp1.txt temp2.txt temp3.txt
mv temp*.txt backups/
ls backups/
```

### Exercise 3.2: Moving Directories

```bash
# Create and move directory
mkdir old_location
touch old_location/data.txt
mkdir archive

# Move directory
mv old_location/ archive/
ls -R archive/

# Rename directory
mv project_copy/ project_renamed/
ls -ld project_renamed/
```

### Exercise 3.3: Interactive and Safe Moving

```bash
# Create test files
echo "Important data" > important.txt
echo "Old data" > backups/important.txt

# Interactive move (asks before overwriting)
mv -i important.txt backups/

# No-clobber mode (prevents overwriting)
echo "New data" > new_important.txt
mv -n new_important.txt backups/important.txt
cat backups/important.txt  # Should still be old data

# Verbose move
mv -v backups/* archive/
```

---

## Part 4: Deleting Files and Directories

### Exercise 4.1: Safe Deletion Practices

```bash
# Create test files
touch test1.txt test2.txt test3.txt

# Delete single file
rm test1.txt
ls test*.txt

# Interactive deletion (asks for confirmation)
rm -i test2.txt

# Create more test files
touch delete_me_{1..5}.txt
ls delete_me*

# Delete multiple files with pattern
rm delete_me_*.txt
ls delete_me* 2>/dev/null || echo "All files deleted"
```

### Exercise 4.2: Directory Deletion

```bash
# Try to delete non-empty directory (will fail)
mkdir temp_dir
touch temp_dir/file.txt
rm temp_dir/
# Error: rm: temp_dir/: is a directory

# Use rmdir for empty directories
mkdir empty_dir
rmdir empty_dir
ls -ld empty_dir 2>/dev/null || echo "Empty directory removed"

# Try rmdir on non-empty directory (will fail)
rmdir temp_dir
# Error: rmdir: temp_dir: Directory not empty

# Use rm -r for non-empty directories
rm -r temp_dir
ls -ld temp_dir 2>/dev/null || echo "Directory and contents removed"
```

### Exercise 4.3: Dangerous Deletions (Be Careful!)

```bash
# Create test structure
mkdir -p danger_zone/{dir1,dir2,dir3}
touch danger_zone/dir1/file.txt
touch danger_zone/dir2/data.txt

# Safe deletion with confirmation
rm -ri danger_zone/

# Create again for verbose deletion
mkdir -p danger_zone/{dir1,dir2}
touch danger_zone/dir1/file.txt

# Verbose deletion
rm -rv danger_zone/

# NEVER DO THIS (shown for education only):
# rm -rf /  # Deletes EVERYTHING on your system!
# rm -rf /*  # Also deletes everything!
# Always double-check before using rm -rf!
```

---

## Part 5: Organizing Files

### Exercise 5.1: Batch File Operations

```bash
# Create test files with different extensions
for i in {1..3}; do
    echo "Text content" > document_$i.txt
    echo "#!/bin/bash" > script_$i.sh
    echo "# Configuration" > config_$i.conf
    echo "Log entry" > log_$i.log
done

ls

# Organize by file type
mkdir -p organized/{documents,scripts,configs,logs}

# Move files by extension
mv *.txt organized/documents/
mv *.sh organized/scripts/
mv *.conf organized/configs/
mv *.log organized/logs/

# Verify organization
tree organized/ || ls -R organized/
```

### Exercise 5.2: Creating Archive Structure

```bash
# Create a project template
mkdir -p myapp/{src/{controllers,models,views},config,public/{css,js,images},tests,docs}

# Create sample files
touch myapp/src/controllers/UserController.php
touch myapp/src/models/User.php
touch myapp/src/views/home.html
touch myapp/config/database.yml
touch myapp/public/css/style.css
touch myapp/public/js/app.js
touch myapp/tests/UserTest.php
touch myapp/README.md

# View structure
tree myapp/ || find myapp/ -print | sed -e 's;[^/]*/;|____;g;s;____|; |;g'
```

---

## Part 6: File Linking

### Exercise 6.1: Hard Links

```bash
# Create original file
echo "Original content" > original.txt
ls -li original.txt  # Note the inode number

# Create hard link
ln original.txt hardlink.txt
ls -li original.txt hardlink.txt

# Both have same inode number!
cat hardlink.txt

# Modify through hard link
echo "Added via hardlink" >> hardlink.txt
cat original.txt  # Changes appear in original!

# Delete original
rm original.txt
cat hardlink.txt  # Hard link still works!
```

### Exercise 6.2: Symbolic Links

```bash
# Create original file
echo "Important data" > data.txt
ls -li data.txt

# Create symbolic link
ln -s data.txt symlink.txt
ls -li data.txt symlink.txt  # Different inode numbers

# Symbolic links show with ->
ls -l symlink.txt

# Use the symbolic link
cat symlink.txt

# Delete original file
rm data.txt
cat symlink.txt 2>&1
# Error: broken symbolic link!

ls -l symlink.txt  # Shows as broken (red in color terminals)
```

### Exercise 6.3: Practical Linking

```bash
# Create versioned configuration
echo "version=1.0" > config-v1.0.txt
echo "version=2.0" > config-v2.0.txt

# Create symlink to current version
ln -s config-v2.0.txt current-config.txt
cat current-config.txt

# Switch to different version
rm current-config.txt
ln -s config-v1.0.txt current-config.txt
cat current-config.txt

# Link directories
mkdir source_code
ln -s source_code src
ls -ld src
```

---

## Part 7: Finding Files

### Exercise 7.1: Finding by Name

```bash
# Create test files in various locations
mkdir -p findtest/{dir1,dir2,dir3}
touch findtest/test.txt
touch findtest/dir1/test.txt
touch findtest/dir2/data.txt
touch findtest/dir3/Test.txt

# Find all .txt files
find findtest/ -name "*.txt"

# Find case-insensitive
find findtest/ -iname "test.txt"

# Find only in current directory (not recursive)
find findtest/ -maxdepth 1 -name "*.txt"
```

### Exercise 7.2: Finding by Type and Size

```bash
# Create files of different sizes
dd if=/dev/zero of=findtest/small.dat bs=1K count=1 2>/dev/null
dd if=/dev/zero of=findtest/medium.dat bs=1M count=1 2>/dev/null
dd if=/dev/zero of=findtest/large.dat bs=1M count=10 2>/dev/null

# Find only files
find findtest/ -type f

# Find only directories
find findtest/ -type d

# Find files larger than 1MB
find findtest/ -type f -size +1M

# Find files smaller than 100K
find findtest/ -type f -size -100k

# Find files exactly 1MB
find findtest/ -type f -size 1M
```

### Exercise 7.3: Finding and Executing

```bash
# Find and delete
find findtest/ -name "*.dat" -delete
find findtest/ -name "*.dat"  # Should return nothing

# Find and execute command
find findtest/ -name "*.txt" -exec ls -lh {} \;

# Find and execute with confirmation
find findtest/ -name "*.txt" -ok rm {} \;

# Find and count
find findtest/ -type f | wc -l
```

---

## Challenge Exercises

### Challenge 1: Bulk Rename

Rename all files with `.txt` extension to `.bak` extension in a directory.

<details>
<summary>Solution</summary>

```bash
# Method 1: Using a loop
for file in *.txt; do
    mv "$file" "${file%.txt}.bak"
done

# Method 2: Using rename command (if available)
rename 's/\.txt$/.bak/' *.txt

# Method 3: Using find and mv
find . -name "*.txt" -exec sh -c 'mv "$1" "${1%.txt}.bak"' _ {} \;
```
</details>

### Challenge 2: Organize Downloads

Create a script that organizes files in ~/Downloads by:
- Moving images to Images/
- Moving documents to Documents/
- Moving videos to Videos/
- Moving archives to Archives/

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

cd ~/Downloads || exit

mkdir -p Images Documents Videos Archives

# Move images
find . -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.gif" \) -exec mv {} Images/ \;

# Move documents
find . -maxdepth 1 -type f \( -iname "*.pdf" -o -iname "*.doc" -o -iname "*.docx" -o -iname "*.txt" \) -exec mv {} Documents/ \;

# Move videos
find . -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.avi" -o -iname "*.mkv" \) -exec mv {} Videos/ \;

# Move archives
find . -maxdepth 1 -type f \( -iname "*.zip" -o -iname "*.tar" -o -iname "*.gz" \) -exec mv {} Archives/ \;

echo "Organization complete!"
```
</details>

### Challenge 3: Disk Space Analyzer

Find the 10 largest files in your home directory.

<details>
<summary>Solution</summary>

```bash
# Method 1: Using find and sort
find ~ -type f -exec ls -lh {} \; 2>/dev/null | sort -k5 -hr | head -10

# Method 2: Using du
find ~ -type f -exec du -h {} \; 2>/dev/null | sort -hr | head -10

# Method 3: Better formatted
find ~ -type f -printf '%s %p\n' 2>/dev/null | sort -rn | head -10 | awk '{printf "%.2f MB\t%s\n", $1/1024/1024, $2}'
```
</details>

---

## Verification Checklist

- [ ] Created files using touch, redirection, and heredoc
- [ ] Created nested directory structures with mkdir -p
- [ ] Copied files and directories with various options
- [ ] Moved and renamed files and directories
- [ ] Safely deleted files and directories
- [ ] Understood the difference between hard and symbolic links
- [ ] Created and used both types of links
- [ ] Found files using various criteria (name, type, size)
- [ ] Used find with -exec option
- [ ] Completed at least one challenge exercise

---

## Quick Reference

```bash
# Create
touch file.txt                    # Create empty file
mkdir dir                         # Create directory
mkdir -p path/to/dir             # Create nested directories

# Copy
cp source dest                    # Copy file
cp -r source dest                 # Copy directory
cp -p source dest                 # Preserve attributes
cp -u source dest                 # Update only if newer

# Move/Rename
mv source dest                    # Move or rename
mv -i source dest                 # Interactive (ask before overwrite)
mv -n source dest                 # No clobber (don't overwrite)

# Delete
rm file                          # Delete file
rm -i file                       # Interactive deletion
rm -r dir                        # Delete directory recursively
rmdir dir                        # Delete empty directory only

# Link
ln source hardlink               # Create hard link
ln -s source symlink             # Create symbolic link

# Find
find . -name "*.txt"            # Find by name
find . -type f                   # Find files only
find . -size +10M                # Find files larger than 10MB
find . -name "*.txt" -delete     # Find and delete
```

---

## Cleanup

```bash
cd ~
rm -rf workshop/lab02
rm -rf organized myapp findtest
rm -f hardlink.txt symlink.txt config-*.txt current-config.txt
rm -rf archive project_renamed project_verbose_copy

# Verify cleanup
ls workshop/ 2>/dev/null || echo "Lab 02 cleanup complete"
```

---

## Next Steps

Proceed to **Lab 3: Text Processing and Pattern Matching** to master grep, sed, and awk.

---

**Congratulations! You've completed Lab 2: File and Directory Operations!** 📁
