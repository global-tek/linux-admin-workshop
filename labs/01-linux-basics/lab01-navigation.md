# Lab 1: File System Navigation

## Objective
Master basic Linux navigation commands and understand the directory structure.

## Prerequisites
- Access to a Linux terminal (Ubuntu, WSL, or VM)
- Basic keyboard skills

## Estimated Time
30 minutes

---

## Part 1: Understanding Your Current Location

### Exercise 1.1: Where Am I?

```bash
# Print working directory
pwd

# Expected output similar to:
# /home/yourusername
```

**Task:** Run `pwd` and write down your current directory:
```
Your current directory: _______________________
```

### Exercise 1.2: What's Here?

```bash
# List files in current directory
ls

# List with details
ls -l

# List all files including hidden
ls -la

# List with human-readable sizes
ls -lh
```

**Questions:**
1. How many files are in your home directory? _______
2. How many hidden files (starting with `.`)? _______
3. What is the largest file? _______

---

## Part 2: Moving Around

### Exercise 2.1: Absolute Paths

```bash
# Go to root directory
cd /

# Check where you are
pwd

# Go to /etc directory
cd /etc

# Check again
pwd

# List some files
ls | head -10

# Return to home directory
cd ~
pwd
```

**Task:** Navigate to these directories using absolute paths:
- [ ] /var/log
- [ ] /usr/bin
- [ ] /tmp

### Exercise 2.2: Relative Paths

```bash
# Create a test directory structure
mkdir -p ~/lab/dir1/dir2/dir3

# Navigate using relative paths
cd ~/lab
pwd

# Go one level down
cd dir1
pwd

# Go one level up
cd ..
pwd

# Go two levels down at once
cd dir1/dir2
pwd

# Go back to home
cd ~
```

**Task:** Starting from `~/lab/dir1/dir2/dir3`:
```bash
cd ~/lab/dir1/dir2/dir3
```

Use relative paths to navigate to:
- [ ] ~/lab/dir1/dir2 (hint: `cd ..`)
- [ ] ~/lab (hint: `cd ../..`)
- [ ] ~/lab/dir1/dir2/dir3 again (hint: use relative path from ~/lab)

---

## Part 3: Creating and Removing

### Exercise 3.1: Files

```bash
# Create an empty file
touch ~/lab/test.txt

# Verify it exists
ls -l ~/lab/test.txt

# Create multiple files at once
touch ~/lab/file{1..5}.txt

# List them
ls ~/lab/

# Remove a file
rm ~/lab/test.txt

# Verify it's gone
ls ~/lab/test.txt  # Should show error

# Remove multiple files
rm ~/lab/file{1..3}.txt

# Check what's left
ls ~/lab/
```

### Exercise 3.2: Directories

```bash
# Create a directory
mkdir ~/lab/newdir

# Create nested directories (will fail without -p)
mkdir ~/lab/parent/child  # Error!

# Create with -p flag
mkdir -p ~/lab/parent/child

# Verify structure
ls -R ~/lab/parent/

# Remove empty directory
rmdir ~/lab/newdir

# Try to remove non-empty directory (will fail)
rmdir ~/lab/parent  # Error!

# Remove directory and contents (BE CAREFUL!)
rm -r ~/lab/parent

# Verify it's gone
ls ~/lab/
```

**Warning:** `rm -r` permanently deletes files. There's no recycle bin!

---

## Part 4: Copying and Moving

### Exercise 4.1: Copying Files

```bash
# Create a source file
echo "Hello World" > ~/lab/original.txt

# Copy to new name
cp ~/lab/original.txt ~/lab/copy.txt

# Verify both exist
ls -l ~/lab/*.txt

# Copy to different directory
mkdir ~/lab/backup
cp ~/lab/original.txt ~/lab/backup/

# Copy multiple files
cp ~/lab/*.txt ~/lab/backup/

# Copy directory recursively
cp -r ~/lab/backup ~/lab/backup2
```

### Exercise 4.2: Moving/Renaming Files

```bash
# Rename a file
mv ~/lab/copy.txt ~/lab/renamed.txt

# Verify
ls ~/lab/*.txt

# Move to different directory
mv ~/lab/renamed.txt ~/lab/backup/

# Move multiple files
mv ~/lab/file*.txt ~/lab/backup/

# Rename a directory
mv ~/lab/backup ~/lab/archive
```

---

## Part 5: Wildcards and Patterns

### Exercise 5.1: Wildcard Practice

```bash
# Create test files
cd ~/lab
touch report.txt data.txt info.txt test.log debug.log error.log

# List all .txt files
ls *.txt

# List all .log files
ls *.log

# List files starting with 'r'
ls r*

# List files ending with 't.txt'
ls *t.txt

# List files with exactly 4 characters before .txt
ls ????.txt

# List files that start with 'd' or 'e'
ls [de]*

# List files that DON'T start with 'r'
ls [!r]*
```

**Task:** Create these files and use wildcards to:
```bash
touch file1.txt file2.txt file3.doc data1.csv data2.csv
```

- [ ] List only .txt files
- [ ] List only .csv files
- [ ] List all files starting with 'file'
- [ ] List all files containing '2'

---

## Part 6: Command History and Shortcuts

### Exercise 6.1: History

```bash
# View command history
history

# Re-run last command
!!

# Re-run command 50 from history
!50

# Re-run last command starting with 'ls'
!ls

# Search history with Ctrl+R
# Press Ctrl+R, then type 'mkdir'
# Press Enter to run, or Ctrl+C to cancel
```

### Exercise 6.2: Keyboard Shortcuts

Practice these shortcuts:
- `Ctrl+A` - Move to beginning of line
- `Ctrl+E` - Move to end of line
- `Ctrl+U` - Clear line before cursor
- `Ctrl+K` - Clear line after cursor
- `Ctrl+L` - Clear screen (same as `clear`)
- `Tab` - Auto-complete
- `Tab Tab` - Show all possibilities

**Task:** Type a long command and practice moving cursor and editing.

---

## Part 7: Getting Help

### Exercise 7.1: Man Pages

```bash
# Read the manual for 'ls'
man ls

# Navigate with:
# - Space: next page
# - b: previous page
# - /pattern: search
# - q: quit

# Get brief help
ls --help

# Find which section a command is in
man -f ls

# Search man pages
man -k copy  # Find commands related to 'copy'
```

**Task:** Use man pages to answer:
1. What does `ls -S` do? _______________________
2. What does `cp -i` do? _______________________
3. Find a command to change file permissions: _______

---

## Part 8: Viewing File Contents

### Exercise 8.1: Reading Files

```bash
# Create a test file with content
cat > ~/lab/story.txt << 'EOF'
Line 1: Once upon a time
Line 2: In a directory far away
Line 3: There lived a Linux administrator
Line 4: Who loved to navigate
Line 5: Through the file system
Line 6: With grace and speed
Line 7: The End
EOF

# View entire file
cat ~/lab/story.txt

# View first 3 lines
head -n 3 ~/lab/story.txt

# View last 3 lines
tail -n 3 ~/lab/story.txt

# View one page at a time
less ~/lab/story.txt
# Use 'q' to quit

# Display with line numbers
cat -n ~/lab/story.txt

# Follow file updates (useful for logs)
# In one terminal:
tail -f ~/lab/story.txt
# In another terminal:
echo "New line" >> ~/lab/story.txt
```

---

## Challenge Exercises

### Challenge 1: Directory Explorer
Create this exact directory structure using the fewest commands possible:

```
~/lab-challenge/
├── projects/
│   ├── web/
│   ├── mobile/
│   └── desktop/
├── docs/
│   ├── tutorials/
│   └── references/
└── backups/
```

<details>
<summary>Solution</summary>

```bash
mkdir -p ~/lab-challenge/{projects/{web,mobile,desktop},docs/{tutorials,references},backups}
```
</details>

### Challenge 2: File Organization
You have these files in a directory:
```
report.txt, data.csv, photo.jpg, video.mp4, code.py, notes.txt, image.png
```

Organize them into subdirectories:
- Documents: .txt files
- Data: .csv files
- Media: .jpg, .png, .mp4 files
- Code: .py files

<details>
<summary>Solution</summary>

```bash
mkdir -p ~/organize/{Documents,Data,Media,Code}
cd ~/organize
touch report.txt data.csv photo.jpg video.mp4 code.py notes.txt image.png

mv *.txt Documents/
mv *.csv Data/
mv *.jpg *.png *.mp4 Media/
mv *.py Code/
```
</details>

### Challenge 3: Fastest Path
Starting from `/usr/local/share/doc`, what's the shortest command to:
1. Go to `/etc`
2. Then to `/var/log`
3. Then to your home directory

<details>
<summary>Solution</summary>

```bash
cd /etc
cd /var/log
cd ~
# or even shorter:
cd /etc && cd /var/log && cd ~
```
</details>

---

## Verification Checklist

Before completing this lab, ensure you can:

- [ ] Use `pwd` to find current directory
- [ ] Use `ls` with various flags (-l, -a, -h, -R)
- [ ] Navigate using `cd` with absolute and relative paths
- [ ] Create files with `touch`
- [ ] Create directories with `mkdir` and `mkdir -p`
- [ ] Copy files and directories with `cp` and `cp -r`
- [ ] Move/rename with `mv`
- [ ] Remove files with `rm` and directories with `rm -r`
- [ ] Use wildcards (*, ?, [], [!])
- [ ] View files with `cat`, `less`, `head`, `tail`
- [ ] Use command history and shortcuts
- [ ] Read man pages

---

## Cleanup

```bash
# Remove all lab files
rm -rf ~/lab ~/lab-challenge ~/organize

# Verify
ls ~ | grep -E "lab|organize"
# Should return nothing
```

---

## Next Steps

Proceed to **Lab 2: Working with Text Files** to learn about text processing and manipulation.

---

**Congratulations! You've completed Lab 1: File System Navigation!** 🎉
