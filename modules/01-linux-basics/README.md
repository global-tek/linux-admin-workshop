# Module 01: Linux Basics & Command Line Essentials

**Duration**: 1 week | **Difficulty**: Beginner | **Track**: Foundation

## 📋 Module Overview

Welcome to your Linux journey! This module introduces you to the Linux operating system, its history, philosophy, and fundamental command-line operations. By the end of this module, you'll be comfortable navigating Ubuntu via the terminal.

## 🎯 Learning Objectives

By completing this module, you will be able to:

- Understand the history and philosophy of Linux and Unix
- Navigate the command line confidently
- Use essential Linux commands for daily tasks
- Understand command structure and syntax
- Use the manual pages (man pages) effectively
- Work with files and directories at a basic level
- Understand standard input, output, and error streams
- Chain commands using pipes and redirections

## 📚 Topics Covered

### 1. Introduction to Linux
- **What is Linux?**
  - Linux kernel vs. Linux distributions
  - Why Ubuntu?
  - Open source philosophy
  
- **Linux vs. Other Operating Systems**
  - Linux vs. Windows vs. macOS
  - When to use Linux
  
- **Linux History**
  - Unix origins (1969)
  - GNU Project (1983)
  - Linux kernel by Linus Torvalds (1991)
  - Modern Linux ecosystem

### 2. The Linux Philosophy
- Everything is a file
- Small, focused programs that do one thing well
- Ability to chain programs together
- Plain text configuration
- Avoiding captive user interfaces

### 3. Getting Started with the Terminal

#### The Shell
```bash
# What shell am I using?
echo $SHELL

# Common shells: bash, zsh, sh
# Ubuntu default: bash (Bourne Again Shell)
```

#### Basic Command Structure
```
command [options] [arguments]
```

Examples:
```bash
ls -l /home
│  │   └── argument (path)
│  └── option (long format)
└── command (list directory contents)
```

### 4. Essential Commands

#### Navigation Commands
```bash
# Print working directory
pwd

# List directory contents
ls
ls -l        # Long format
ls -la       # Include hidden files
ls -lh       # Human-readable sizes
ls -ltr      # Sort by time, reverse order

# Change directory
cd /home
cd ~         # Go to home directory
cd -         # Go to previous directory
cd ..        # Go up one level
cd ../..     # Go up two levels
```

#### File and Directory Operations
```bash
# Create files
touch file.txt
touch file1.txt file2.txt file3.txt

# Create directories
mkdir mydir
mkdir -p parent/child/grandchild  # Create parent directories

# Copy files and directories
cp source.txt destination.txt
cp -r dir1 dir2              # Copy directory recursively
cp -v file.txt backup.txt    # Verbose mode

# Move/rename files
mv oldname.txt newname.txt
mv file.txt /path/to/destination/

# Remove files and directories
rm file.txt
rm -r directory/        #  Remove directory recursively
rm -i file.txt         # Interactive (ask before delete)
rm -f file.txt         # Force remove
```

⚠️ **Warning**: `rm -rf /` will delete everything! Always double-check before running destructive commands.

#### Viewing File Contents
```bash
# Display entire file
cat file.txt

# View file page by page
less file.txt
more file.txt

# Display first/last lines
head file.txt           # First 10 lines
head -n 20 file.txt     # First 20 lines
tail file.txt           # Last 10 lines
tail -n 50 file.txt     # Last 50 lines
tail -f /var/log/syslog # Follow real-time updates
``

#### Searching and Finding
```bash
# Search for patterns in files
grep "search term" file.txt
grep -i "search" file.txt      # Case-insensitive
grep -r "pattern" directory/   # Recursive search
grep -n "pattern" file.txt     # Show line numbers

# Find files
find /path -name "filename"
find ~ -name "*.txt"           # Find all .txt files
find /var -type f -size +10M   # Files larger than 10MB
```

### 5. Getting Help

#### Man Pages (Manual Pages)
```bash
# View manual for a command
man ls
man cp
man man      # Manual for the manual!

# Search man pages
man -k keyword        # Search by keyword
apropos keyword       # Same as man -k

# Manual sections:
# 1: User commands
# 2: System calls
# 3: Library functions
# 5: File formats
# 8: System administration commands
```

#### Other Help Methods
```bash
# Command help
ls --help
cp --help

# Info pages (more detailed than man)
info ls

# Command description
whatis ls
```

### 6. Working with Text

#### Text Processing
```bash
# Count lines, words, characters
wc file.txt
wc -l file.txt    # Count lines only
wc -w file.txt    # Count words only

# Sort lines
sort file.txt
sort -r file.txt  # Reverse sort
sort -n file.txt  # Numerical sort

# Remove duplicate lines
uniq file.txt
sort file.txt | uniq    # Usually used with sort

# Cut columns
cut -d',' -f1 file.csv  # First column of CSV

# Replace text
sed 's/old/new/' file.txt
sed 's/old/new/g' file.txt  # Replace all occurrences
```

### 7. Input/Output Redirection

#### Standard Streams
- **stdin** (0): Standard input
- **stdout** (1): Standard output
- **stderr** (2): Standard error

#### Redirection Operators
```bash
# Output redirection
command > file.txt         # Overwrite file
command >> file.txt        # Append to file

# Input redirection
command < input.txt

# Error redirection
command 2> error.log       # Redirect only errors
command > output.txt 2>&1  # Redirect both output and errors

# Discard output
command > /dev/null        # Discard stdout
command 2> /dev/null       # Discard stderr
command &> /dev/null       # Discard all output
```

### 8. Pipes and Filters

#### Pipes (`|`)
Connect the output of one command to the input of another:

```bash
# List files and count them
ls | wc -l

# Find processes and search
ps aux | grep firefox

# Chain multiple commands
cat file.txt | grep "error" | sort | uniq | wc -l

# Common pipeline patterns
history | grep "git" | tail -10
df -h | grep "/dev/sd"
cat /etc/passwd | cut -d':' -f1 | sort
```

### 9. Wildcards and Globbing

```bash
# * matches zero or more characters
ls *.txt
rm file*

# ? matches exactly one character
ls file?.txt

# [ ] matches any character in brackets
ls file[123].txt
ls [a-z]*.txt

# { } brace expansion
cp file.txt{,.backup}      # Creates file.txt.backup
mkdir -p project/{src,bin,doc}
```

### 10. Command History and Shortcuts

#### History Commands
```bash
# View command history
history
history | grep "command"

# Execute previous command
!!

# Execute command from history
!100         # Execute command #100
!-2          # Execute 2nd last command
!string      # Execute last command starting with 'string'

# Search history interactively
Ctrl+R       # Reverse search
```

#### Terminal Shortcuts
```
Ctrl+C       # Kill current process
Ctrl+Z       # Suspend current process
Ctrl+D       # Exit shell/logout (EOF)
Ctrl+L       # Clear screen
Ctrl+A       # Move to beginning of line
Ctrl+E       # Move to end of line
Ctrl+U       # Delete from cursor to beginning
Ctrl+K       # Delete from cursor to end
Ctrl+W       # Delete previous word
Alt+.        # Insert last argument of previous command
```

## 🔧 Hands-On Exercises

### Exercise 1: Navigation Basics
```bash
# 1. Find your current directory
pwd

# 2. List all files including hidden ones
ls -la

# 3. Go to /etc directory
cd /etc

# 4. Return to your home directory
cd ~

# 5. Create this directory structure:
mkdir -p ~/workshop/module01/{docs,scripts,backup}

# 6. Navigate to the scripts directory
cd ~/workshop/module01/scripts
```

### Exercise 2: File Operations
```bash
# 1. Create three files
touch file1.txt file2.txt file3.txt

# 2. Add content to a file
echo "Hello, Linux!" > file1.txt

# 3. Append more content
echo "Learning is fun" >> file1.txt

# 4. View the content
cat file1.txt

# 5. Copy the file
cp file1.txt file1_backup.txt

# 6. Create a directory structure
mkdir -p project/{src/{main,test},docs,bin}

# 7. Move files around
mv file2.txt ../docs/
```

### Exercise 3: Search and Filter
```bash
# 1. Create a sample file
cat > sample.txt << EOF
apple
banana
cherry
apple pie
APPLE
Banana
EOF

# 2. Search for "apple" (case-sensitive)
grep "apple" sample.txt

# 3. Search for "apple" (case-insensitive)
grep -i "apple" sample.txt

# 4. Count matching lines
grep -c "apple" sample.txt

# 5. Find files in home directory
find ~ -name "*.txt" -type f | head -20
```

### Exercise 4: Pipeline Practice
```bash
# 1. Find top 10 largest files in /usr/bin
ls -lh /usr/bin | sort -k5 -hr | head -10

# 2. Count how many users are in /etc/passwd
cat /etc/passwd | wc -l

# 3. List unique shells used
cat /etc/passwd | cut -d':' -f7 | sort | uniq

# 4. Find your most used commands
history | awk '{print $2}' | sort | uniq -c | sort -rn | head -10
```

## 📝 Lab: Command Line Scavenger Hunt

Create a file called `scavenger_hunt.sh` with the following tasks:

```bash
#!/bin/bash
# Command Line Scavenger Hunt

# Task 1: What is your username?
# Solution: whoami

# Task 2: What is your user ID?
# Solution: id -u

# Task 3: How many CPUs does your system have?
# Solution: nproc or lscpu | grep "^CPU(s):"

# Task 4: How much RAM is available?
# Solution: free -h

# Task 5: What is your kernel version?
# Solution: uname -r

# Task 6: How long has the system been running?
# Solution: uptime

# Task 7: How many files are in /etc?
# Solution: ls -1 /etc | wc -l

# Task 8: What is the path to the bash executable?
# Solution: which bash

# Task 9: How many lines are in /etc/passwd?
# Solution: wc -l /etc/passwd

# Task 10: What was the last command you ran?
# Solution: history | tail -2 | head -1
```

## ✅ Knowledge Check

Test your understanding:

1. What does the command `ls -latrh` do?
2. How do you redirect both stdout and stderr to the same file?
3. What's the difference between `>` and `>>`?
4. How do you search for a file named "config.txt" in your home directory?
5. What does the pipe `|` operator do?
6. How do you view the manual page for the `cp` command?
7. What command shows your current directory?
8. How do you create nested directories in one command?
9. What's the difference between `rm` and `rm -r`?
10. How do you view the last 20 lines of a file that's being updated in real-time?

## 🚀 Advanced Challenges

1. **Command Alias**: Create an alias called `ll` that runs `ls -lah`
2. **Find and Delete**: Find all `.tmp` files in your home directory and delete them safely
3. **Log Analysis**: Create a command pipeline that shows the top 5 most frequent error types in `/var/log/syslog`
4. **Batch Rename**: Rename all `.txt` files in a directory to have a `.bak` extension
5. **System Report**: Create a one-liner that shows hostname, kernel version, and uptime

## 📖 Additional Resources

- [Linux Command Line Basics](https://ubuntu.com/tutorials/command-line-for-beginners)
- [Bash Reference Manual](https://www.gnu.org/software/bash/manual/)
- [explainshell.com](https://explainshell.com/) - Explains any Linux command
- [tldr pages](https://tldr.sh/) - Simplified man pages

## ✨ Key Takeaways

- The command line is powerful and efficient
- Man pages are your best friend
- Pipes and redirection enable complex workflows
- Small commands can be combined to do big things
- Practice makes perfect!

## 📋 Module Checklist

Track your progress:

- [ ] Understand Linux history and philosophy
- [ ] Navigate directories using `cd`, `pwd`, `ls`
- [ ] Create, copy, move, and delete files/directories
- [ ] View and search file contents
- [ ] Use man pages effectively
- [ ] Understand standard streams (stdin, stdout, stderr)
- [ ] Use pipes to chain commands
- [ ] Master basic text processing
- [ ] Complete all hands-on exercises
- [ ] Pass the knowledge check
- [ ] Complete at least 2 advanced challenges

---

**Next Module**: [02: File System & Directory Structure](../02-filesystem/README.md)

**Questions?** Review the FAQ or practice more with the exercises!
