# Lab 03: Control Flow and Conditionals

**Estimated Time:** 70 minutes

## Objective
In this lab, you will learn how to control program flow using conditionals (if/elif/else), loops (for, while, until), and case statements. You'll build scripts that make decisions and repeat operations.

## Prerequisites
- Completion of Labs 01-02
- Understanding of variables and basic scripting
- Familiarity with exit status codes

## Part 1: Test Conditions

### 1.1 The test Command

```bash
# Create a script to demonstrate test
cat > test-demo.sh << 'EOF'
#!/bin/bash

# Using test command
if test -f /etc/passwd; then
    echo "/etc/passwd is a file"
fi

# Using [ ] (same as test)
if [ -d /etc ]; then
    echo "/etc is a directory"
fi

# Using [[ ]] (enhanced, Bash-specific)
if [[ -r /etc/passwd ]]; then
    echo "/etc/passwd is readable"
fi

# Numeric comparison
NUM=10
if [ $NUM -eq 10 ]; then
    echo "NUM equals 10"
fi

# String comparison
NAME="Alice"
if [ "$NAME" = "Alice" ]; then
    echo "Name is Alice"
fi
EOF

chmod +x test-demo.sh
./test-demo.sh
```

**Question:** What's the difference between `[ ]` and `[[ ]]`?

### 1.2 File Test Operators

```bash
cat > file-tests.sh << 'EOF'
#!/bin/bash

FILE="/etc/passwd"
DIR="/etc"
LINK="/usr/bin/python3"

echo "File Tests:"
[ -e "$FILE" ] && echo "  $FILE exists"
[ -f "$FILE" ] && echo "  $FILE is a regular file"
[ -d "$DIR" ] && echo "  $DIR is a directory"
[ -r "$FILE" ] && echo "  $FILE is readable"
[ -w "$FILE" ] && echo "  $FILE is writable (probably not)"
[ -x "/bin/ls" ] && echo "  /bin/ls is executable"
[ -s "$FILE" ] && echo "  $FILE is not empty"
[ -L "$LINK" ] && echo "  $LINK is a symbolic link"

# File comparison
FILE1="/etc/passwd"
FILE2="/etc/passwd"
[ "$FILE1" -ef "$FILE2" ] && echo "  Same file (same inode)"

# Age comparison
touch /tmp/newer
sleep 1
touch /tmp/older
[ /tmp/newer -nt /tmp/older ] && echo "  /tmp/newer is newer than /tmp/older"
[ /tmp/older -ot /tmp/newer ] && echo "  /tmp/older is older than /tmp/newer"

rm /tmp/newer /tmp/older
EOF

chmod +x file-tests.sh
./file-tests.sh
```

### 1.3 Numeric Comparisons

```bash
cat > numeric-tests.sh << 'EOF'
#!/bin/bash

A=10
B=20

echo "Numeric Comparisons (A=$A, B=$B):"

[ $A -eq $B ] && echo "  Equal" || echo "  Not equal"
[ $A -ne $B ] && echo "  Not equal (test passed)"
[ $A -lt $B ] && echo "  $A less than $B"
[ $A -le $B ] && echo "  $A less than or equal to $B"
[ $A -gt $B ] || echo "  $A not greater than $B"
[ $A -ge $B ] || echo "  $A not greater than or equal to $B"

# Using (( )) for arithmetic (Bash-specific, more intuitive)
echo ""
echo "Using (( )) notation:"
(( A < B )) && echo "  $A < $B"
(( A <= B )) && echo "  $A <= $B"
(( A == 10 )) && echo "  A == 10"
(( A != B )) && echo "  A != B"
EOF

chmod +x numeric-tests.sh
./numeric-tests.sh
```

### 1.4 String Comparisons

```bash
cat > string-tests.sh << 'EOF'
#!/bin/bash

STR1="hello"
STR2="world"
EMPTY=""

echo "String Comparisons:"

# Equality
[ "$STR1" = "hello" ] && echo "  STR1 equals 'hello'"
[ "$STR1" != "$STR2" ] && echo "  STR1 not equal to STR2"

# Empty/non-empty
[ -z "$EMPTY" ] && echo "  EMPTY is zero length"
[ -n "$STR1" ] && echo "  STR1 is non-zero length"

# Using [[ ]] for pattern matching
echo ""
echo "Pattern Matching with [[  ]]:"
if [[ "$STR1" == hel* ]]; then
    echo "  STR1 starts with 'hel'"
fi

if [[ "$STR2" == *ld ]]; then
    echo "  STR2 ends with 'ld'"
fi

# Regex matching (Bash 3+)
if [[ "$STR1" =~ ^[a-z]+$ ]]; then
    echo "  STR1 contains only lowercase letters"
fi
EOF

chmod +x string-tests.sh
./string-tests.sh
```

## Part 2: If Statements

### 2.1 Basic If-Then-Else

```bash
cat > if-else.sh << 'EOF'
#!/bin/bash

# Simple if
if [ -f /etc/passwd ]; then
    echo "Password file exists"
fi

# If-else
if [ $# -eq 0 ]; then
    echo "No arguments provided"
else
    echo "Arguments: $@"
fi

# If-elif-else
read -p "Enter a number (1-3): " num

if [ "$num" = "1" ]; then
    echo "You entered one"
elif [ "$num" = "2" ]; then
    echo "You entered two"
elif [ "$num" = "3" ]; then
    echo "You entered three"
else
    echo "Invalid number"
fi
EOF

chmod +x if-else.sh
./if-else.sh 123
```

### 2.2 Logical Operators

```bash
cat > logical-ops.sh << 'EOF'
#!/bin/bash

AGE=25
NAME="Alice"

# AND operator with [ ]
if [ $AGE -ge 18 ] && [ "$NAME" = "Alice" ]; then
    echo "Adult named Alice"
fi

# OR operator with [ ]
if [ $AGE -lt 13 ] || [ $AGE -gt 65 ]; then
    echo "Child or senior"
else
    echo "Working age adult"
fi

# AND with -a (deprecated, use && instead)
if [ $AGE -ge 18 -a $AGE -le 65 ]; then
    echo "Working age (using -a)"
fi

# Using [[ ]] with && and ||
if [[ $AGE -ge 18 && "$NAME" == "Alice" ]]; then
    echo "Adult named Alice (using [[]])"
fi

# Negation
if [ ! -f /nonexistent ]; then
    echo "File does not exist"
fi

# Complex conditions
if [[ $AGE -gt 20 && ( "$NAME" == "Alice" || "$NAME" == "Bob" ) ]]; then
    echo "Age over 20, name is Alice or Bob"
fi
EOF

chmod +x logical-ops.sh
./logical-ops.sh
```

### 2.3 Practical If Examples

```bash
cat > file-backup.sh << 'EOF'
#!/bin/bash

# Check if file exists before backing up
FILE="$1"

if [ -z "$FILE" ]; then
    echo "Usage: $0 <filename>"
    exit 1
fi

if [ ! -f "$FILE" ]; then
    echo "Error: $FILE does not exist"
    exit 1
fi

if [ ! -r "$FILE" ]; then
    echo "Error: $FILE is not readable"
    exit 1
fi

# Create backup
BACKUP="${FILE}.bak"

if [ -f "$BACKUP" ]; then
    read -p "$BACKUP exists. Overwrite? (y/n): " answer
    if [ "$answer" != "y" ]; then
        echo "Backup cancelled"
        exit 0
    fi
fi

cp "$FILE" "$BACKUP"
echo "Backup created: $BACKUP"
EOF

chmod +x file-backup.sh
# Test it
echo "test content" > testfile.txt
./file-backup.sh testfile.txt
ls -l testfile.txt*
rm testfile.txt*
```

## Part 3: Case Statements

### 3.1 Basic Case Statement

```bash
cat > case-demo.sh << 'EOF'
#!/bin/bash

read -p "Enter a command (start/stop/restart/status): " cmd

case "$cmd" in
    start)
        echo "Starting service..."
        ;;
    stop)
        echo "Stopping service..."
        ;;
    restart)
        echo "Restarting service..."
        ;;
    status)
        echo "Checking status..."
        ;;
    *)
        echo "Unknown command: $cmd"
        echo "Usage: start|stop|restart|status"
        exit 1
        ;;
esac
EOF

chmod +x case-demo.sh
./case-demo.sh
```

### 3.2 Pattern Matching in Case

```bash
cat > case-patterns.sh << 'EOF'
#!/bin/bash

FILE="$1"

case "$FILE" in
    *.txt)
        echo "Text file"
        ;;
    *.jpg|*.jpeg|*.png|*.gif)
        echo "Image file"
        ;;
    *.sh)
        echo "Shell script"
        ;;
    *.tar.gz|*.tgz)
        echo "Compressed archive"
        ;;
    *)
        echo "Unknown or no file type"
        ;;
esac

# Using ranges
read -p "Enter a letter: " letter

case "$letter" in
    [a-z])
        echo "Lowercase letter"
        ;;
    [A-Z])
        echo "Uppercase letter"
        ;;
    [0-9])
        echo "Digit"
        ;;
    *)
        echo "Special character or multiple characters"
        ;;
esac
EOF

chmod +x case-patterns.sh
./case-patterns.sh document.txt
```

### 3.3 Menu System with Case

```bash
cat > menu.sh << 'EOF'
#!/bin/bash

while true; do
    echo ""
    echo "==== System Menu ===="
    echo "1. Show disk usage"
    echo "2. Show memory usage"
    echo "3. Show current users"
    echo "4. Show system uptime"
    echo "5. Exit"
    echo "===================="
    
    read -p "Choose an option: " choice
    
    case "$choice" in
        1)
            df -h
            ;;
        2)
            free -h
            ;;
        3)
            who
            ;;
        4)
            uptime
            ;;
        5)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            echo "Invalid option"
            ;;
    esac
    
    read -p "Press Enter to continue..."
done
EOF

chmod +x menu.sh
# Run interactively:
# ./menu.sh
```

## Part 4: For Loops

### 4.1 Basic For Loops

```bash
cat > for-loop.sh << 'EOF'
#!/bin/bash

# Loop over a list
echo "Fruits:"
for fruit in apple banana cherry; do
    echo "  - $fruit"
done

# Loop over numbers
echo "Numbers 1-5:"
for num in 1 2 3 4 5; do
    echo "  Number: $num"
done

# C-style for loop
echo "Even numbers 0-10:"
for (( i=0; i<=10; i+=2 )); do
    echo "  $i"
done

# Loop over command output
echo "Users logged in:"
for user in $(who | awk '{print $1}' | sort -u); do
    echo "  - $user"
done
EOF

chmod +x for-loop.sh
./for-loop.sh
```

### 4.2 Looping Over Files

```bash
cat > file-loop.sh << 'EOF'
#!/bin/bash

# Create some test files
mkdir -p test-dir
touch test-dir/file{1..5}.txt

# Loop over files
echo "Text files in test-dir:"
for file in test-dir/*.txt; do
    echo "  - $(basename "$file")"
done

# Loop with glob patterns
echo ""
echo "All files (including hidden):"
for file in test-dir/* test-dir/.*; do
    [ -f "$file" ] && echo "  - $(basename "$file")"
done

# Safe iteration (handles spaces in filenames)
echo ""
echo "Creating files with spaces:"
touch "test-dir/file with spaces.txt"
touch "test-dir/another file.txt"

for file in test-dir/*; do
    [ -f "$file" ] && echo "  Processing: $file"
done

# Cleanup
rm -rf test-dir
EOF

chmod +x file-loop.sh
./file-loop.sh
```

### 4.3 Break and Continue

```bash
cat > break-continue.sh << 'EOF'
#!/bin/bash

# Continue: skip current iteration
echo "Odd numbers from 1-10:"
for num in {1..10}; do
    # Skip even numbers
    if [ $(( num % 2 )) -eq 0 ]; then
        continue
    fi
    echo "  $num"
done

echo ""

# Break: exit loop
echo "Numbers until we hit 5:"
for num in {1..10}; do
    if [ $num -eq 5 ]; then
        echo "  Found 5, stopping"
        break
    fi
    echo "  $num"
done

echo ""

# Practical example: search for file
echo "Searching for .bashrc in home directory:"
for file in ~/.*; do
    if [ -f "$file" ]; then
        if [[ "$(basename "$file")" == ".bashrc" ]]; then
            echo "  Found: $file"
            break
        fi
    fi
done
EOF

chmod +x break-continue.sh
./break-continue.sh
```

## Part 5: While and Until Loops

### 5.1 While Loops

```bash
cat > while-loop.sh << 'EOF'
#!/bin/bash

# Basic while loop
COUNT=1
echo "Counting to 5:"
while [ $COUNT -le 5 ]; do
    echo "  Count: $COUNT"
    COUNT=$(( COUNT + 1 ))
done

echo ""

# Reading file line by line
echo "Reading /etc/passwd (first 5 lines):"
COUNT=0
while IFS=: read -r username x uid gid comment home shell; do
    COUNT=$(( COUNT + 1 ))
    echo "  User: $username (UID: $uid, Home: $home)"
    [ $COUNT -ge 5 ] && break
done < /etc/passwd

echo ""

# Infinite loop with break
echo "Menu with while true:"
while true; do
    read -p "Enter 'quit' to exit: " input
    if [ "$input" = "quit" ]; then
        echo "Exiting..."
        break
    fi
    echo "You entered: $input"
done
EOF

chmod +x while-loop.sh
# Run interactively:
# ./while-loop.sh
```

### 5.2 Until Loops

```bash
cat > until-loop.sh << 'EOF'
#!/bin/bash

# Until loop (runs while condition is false)
COUNT=1
echo "Count until we reach 5:"
until [ $COUNT -gt 5 ]; do
    echo "  Count: $COUNT"
    COUNT=$(( COUNT + 1 ))
done

echo ""

# Practical example: wait for file
echo "Waiting for file to appear..."
TESTFILE="/tmp/test-marker-$$"

# Remove if exists
rm -f "$TESTFILE"

# Start background process to create file
(sleep 3; touch "$TESTFILE") &

# Wait until file appears
SECONDS=0
until [ -f "$TESTFILE" ]; do
    echo "  Waiting... (${SECONDS}s)"
    sleep 1
done

echo "File appeared after ${SECONDS} seconds!"
rm -f "$TESTFILE"
EOF

chmod +x until-loop.sh
./until-loop.sh
```

### 5.3 Reading Input in Loops

```bash
cat > read-loop.sh << 'EOF'
#!/bin/bash

# Read lines from here-document
echo "Reading from here-document:"
while read line; do
    echo "  Line: $line"
done << EOF
First line
Second line
Third line
EOF

echo ""

# Read from command output
echo "Top 5 largest directories in /etc:"
du -sh /etc/* 2>/dev/null | sort -rh | head -5 | while read size dir; do
    echo "  $size - $(basename "$dir")"
done

echo ""

# Read CSV file
echo "Creating and reading CSV:"
cat > /tmp/users.csv << 'CSV'
Alice,30,Engineer
Bob,25,Designer
Charlie,35,Manager
CSV

while IFS=, read -r name age role; do
    echo "  $name is $age years old and works as a $role"
done < /tmp/users.csv

rm /tmp/users.csv
EOF

chmod +x read-loop.sh
./read-loop.sh
```

## Part 6: Nested Loops and Complex Flow

### 6.1 Nested Loops

```bash
cat > nested-loops.sh << 'EOF'
#!/bin/bash

# Simple multiplication table
echo "Multiplication Table (1-5):"
for i in {1..5}; do
    for j in {1..5}; do
        result=$(( i * j ))
        printf "%4d" $result
    done
    echo ""
done

echo ""

# File operations in nested directories
mkdir -p test/{dir1,dir2,dir3}
touch test/dir{1..3}/file{1..3}.txt

echo "Files in nested directories:"
for dir in test/*; do
    if [ -d "$dir" ]; then
        echo "Directory: $(basename "$dir")"
        for file in "$dir"/*; do
            [ -f "$file" ] && echo "  - $(basename "$file")"
        done
    fi
done

rm -rf test
EOF

chmod +x nested-loops.sh
./nested-loops.sh
```

### 6.2 Select Loop (Menu Creation)

```bash
cat > select-loop.sh << 'EOF'
#!/bin/bash

# Select loop for creating menus
echo "Choose your favorite color:"

select color in Red Green Blue Yellow Quit; do
    case "$color" in
        Red|Green|Blue|Yellow)
            echo "You chose: $color"
            break
            ;;
        Quit)
            echo "Goodbye!"
            break
            ;;
        *)
            echo "Invalid selection"
            ;;
    esac
done

echo ""

# File selection
echo "Select a file from /etc:"
select file in /etc/*.conf Quit; do
    case "$REPLY" in
        $(($(ls /etc/*.conf 2>/dev/null | wc -l) + 1)))
            echo "Quit selected"
            break
            ;;
        *)
            if [ -n "$file" ]; then
                echo "Selected: $file"
                echo "First 3 lines:"
                head -3 "$file" 2>/dev/null || echo "Cannot read file"
                break
            else
                echo "Invalid selection"
            fi
            ;;
    esac
done
EOF

chmod +x select-loop.sh
# Run interactively:
# ./select-loop.sh
```

## Challenge Exercises

### Challenge 1: Password Validator

Create a script that validates password strength:

**Task:**
1. Read password from user (hidden)
2. Check length (min 8 characters)
3. Require uppercase, lowercase, digit, special char
4. Allow 3 attempts
5. Report what's missing

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# password-validator.sh

MAX_ATTEMPTS=3

for attempt in $(seq 1 $MAX_ATTEMPTS); do
    echo "Attempt $attempt of $MAX_ATTEMPTS"
    read -sp "Enter password: " password
    echo ""
    
    # Check length
    if [ ${#password} -lt 8 ]; then
        echo "❌ Too short (minimum 8 characters)"
        continue
    fi
    
    # Check for uppercase
    if ! [[ "$password" =~ [A-Z] ]]; then
        echo "❌ Must contain at least one uppercase letter"
        continue
    fi
    
    # Check for lowercase
    if ! [[ "$password" =~ [a-z] ]]; then
        echo "❌ Must contain at least one lowercase letter"
        continue
    fi
    
    # Check for digit
    if ! [[ "$password" =~ [0-9] ]]; then
        echo "❌ Must contain at least one digit"
        continue
    fi
    
    # Check for special character
    if ! [[ "$password" =~ [^a-zA-Z0-9] ]]; then
        echo "❌ Must contain at least one special character"
        continue
    fi
    
    # All checks passed
    echo "✓ Password is strong!"
    exit 0
done

echo ""
echo "Maximum attempts reached. Password validation failed."
exit 1
```
</details>

### Challenge 2: Directory Tree Walker

Create a script that recursively walks a directory tree:

**Task:**
1. Accept directory as argument
2. Display directory structure with indentation
3. Count files and subdirectories
4. Show total size
5. Handle errors gracefully

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# tree-walker.sh

walk_directory() {
    local dir="$1"
    local indent="$2"
    local -i file_count=0
    local -i dir_count=0
    
    # Check if directory is accessible
    if [ ! -d "$dir" ] || [ ! -r "$dir" ]; then
        echo "${indent}[Cannot access: $dir]"
        return
    fi
    
    # List contents
    for item in "$dir"/*; do
        # Skip if glob didn't match
        [ -e "$item" ] || continue
        
        local name=$(basename "$item")
        
        if [ -d "$item" ]; then
            echo "${indent}📁 $name/"
            ((dir_count++))
            walk_directory "$item" "$indent  "
        elif [ -f "$item" ]; then
            local size=$(du -h "$item" 2>/dev/null | cut -f1)
            echo "${indent}📄 $name ($size)"
            ((file_count++))
        fi
    done
    
    return 0
}

# Main script
START_DIR="${1:-.}"

if [ ! -d "$START_DIR" ]; then
    echo "Error: $START_DIR is not a directory"
    exit 1
fi

echo "Directory tree of: $START_DIR"
echo "===================="

# Walk the tree
walk_directory "$START_DIR" ""

# Calculate statistics
TOTAL_SIZE=$(du -sh "$START_DIR" 2>/dev/null | cut -f1)
TOTAL_FILES=$(find "$START_DIR" -type f 2>/dev/null | wc -l)
TOTAL_DIRS=$(find "$START_DIR" -type d 2>/dev/null | wc -l)

echo ""
echo "===================="
echo "Total  size: $TOTAL_SIZE"
echo "Total files: $TOTAL_FILES"
echo "Total directories: $TOTAL_DIRS"
```
</details>

### Challenge 3: System Health Monitor

Create a monitoring script that checks system health:

**Task:**
1. Check CPU, memory, disk usage
2. Alert if any exceed threshold
3. Run in loop with configurable interval
4. Log alerts to file
5. Allow graceful shutdown

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# health-monitor.sh

# Configuration
CPU_THRESHOLD=80
MEMORY_THRESHOLD=80
DISK_THRESHOLD=85
CHECK_INTERVAL=5
LOG_FILE="/var/log/health-monitor.log"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Trap Ctrl+C
trap 'echo ""; echo "Monitoring stopped."; exit 0' INT TERM

log_alert() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

check_cpu() {
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d% -f1)
    local cpu_int=${cpu_usage%.*}
    
    if [ "$cpu_int" -ge "$CPU_THRESHOLD" ]; then
        echo -e "${RED}⚠  CPU: ${cpu_usage}%${NC}"
        log_alert "ALERT: High CPU usage: ${cpu_usage}%"
    else
        echo -e "${GREEN}✓ CPU: ${cpu_usage}%${NC}"
    fi
}

check_memory() {
    local mem_usage=$(free | grep Mem | awk '{printf "%.0f", $3/$2 * 100}')
    
    if [ "$mem_usage" -ge "$MEMORY_THRESHOLD" ]; then
        echo -e "${RED}⚠  Memory: ${mem_usage}%${NC}"
        log_alert "ALERT: High memory usage: ${mem_usage}%"
    else
        echo -e "${GREEN}✓ Memory: ${mem_usage}%${NC}"
    fi
}

check_disk() {
    while read line; do
        local usage=$(echo "$line" | awk '{print $5}' | tr -d '%')
        local mount=$(echo "$line" | awk '{print $6}')
        
        if [ "$usage" -ge "$DISK_THRESHOLD" ]; then
            echo -e "${RED}⚠  Disk $mount: ${usage}%${NC}"
            log_alert "ALERT: High disk usage on $mount: ${usage}%"
        else
            echo -e "${GREEN}✓ Disk $mount: ${usage}%${NC}"
        fi
    done < <(df -h | grep '^/dev/')
}

echo "System Health Monitor Started"
echo "Thresholds: CPU:${CPU_THRESHOLD}% MEM:${MEMORY_THRESHOLD}% DISK:${DISK_THRESHOLD}%"
echo "Checking every ${CHECK_INTERVAL} seconds (Ctrl+C to stop)"
echo "=========================================="

while true; do
    echo ""
    echo "Check at: $(date '+%H:%M:%S')"
    echo "----------"
    
    check_cpu
    check_memory
    check_disk
    
    sleep "$CHECK_INTERVAL"
done
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Use test conditions for files, strings, and numbers
- [ ] Write if/elif/else  statements
- [ ] Combine conditions with AND (&&) and OR (||)
- [ ] Create case statements with pattern matching
- [ ] Write for loops with different syntaxes
- [ ] Use while and until loops
- [ ] Implement break and continue
- [ ] Read files line-by-line in loops
- [ ] Create nested loops
- [ ] Build menu systems with select
- [ ] Handle user input validation
- [ ] Create scripts with proper error handling

## Quick Reference

```bash
# Test conditions
[ -f file ]                 # File exists and is regular file
[ -d dir ]                  # Directory exists
[ -r file ]                 # File is readable
[ -w file ]                 # File is writable
[ -x file ]                 # File is executable
[ -s file ]                 # File is not empty

# Numeric comparisons
[ $a -eq $b ]               # Equal
[ $a -ne $b ]               # Not equal
[ $a -lt $b ]               # Less than
[ $a -le $b ]               # Less than or equal
[ $a -gt $b ]               # Greater than
[ $a -ge $b ]               # Greater than or equal

# String comparisons
[ "$a" = "$b" ]             # Equal
[ "$a" != "$b" ]            # Not equal
[ -z "$a" ]                 # Empty string
[ -n "$a" ]                 # Non-empty string

# If statement
if [ condition ]; then
    # commands
elif [ condition ]; then
    # commands
else
    # commands
fi

# Case statement
case "$var" in
    pattern1) commands ;;
    pattern2) commands ;;
    *) default commands ;;
esac

# For loops
for item in list; do commands; done
for (( i=0; i<10; i++ )); do commands; done

# While/Until
while [ condition ]; do commands; done
until [ condition ]; do commands; done

# Select
select item in list; do commands; break; done
```

## Cleanup

```bash
# Remove all test scripts
rm -f test-demo.sh file-tests.sh numeric-tests.sh string-tests.sh
rm -f if-else.sh logical-ops.sh file-backup.sh
rm -f case-demo.sh case-patterns.sh menu.sh
rm -f for-loop.sh file-loop.sh break-continue.sh
rm -f while-loop.sh until-loop.sh read-loop.sh
rm -f nested-loops.sh select-loop.sh
rm -f password-validator.sh tree-walker.sh health-monitor.sh

# Remove test directories and files
rm -rf test test-dir
```

## Additional Resources

- `man test` - Test command documentation
- `man bash` - Section on CONDITIONAL EXPRESSIONS
- Advanced Bash-Scripting Guide - Tests and Conditionals
- Loops and control flow best practices

---

**Next Lab:** [Lab 04: Functions and Arrays](lab04-functions-arrays.md)
