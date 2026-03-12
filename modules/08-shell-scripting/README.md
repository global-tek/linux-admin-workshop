# Module 08: Shell Scripting & Automation

## Overview

Shell scripting is essential for system automation, task scheduling, and efficient Linux administration. This module covers bash scripting fundamentals, control structures, functions, text processing, scheduling with cron, and real-world automation examples.

**Time to Complete**: 6-8 hours  
**Difficulty**: Intermediate  
**Prerequisites**: Module 01 (Linux Basics), Module 02 (Filesystem), Module 05 (Process Management)

---

## Learning Objectives

By the end of this module, you will be able to:

- Write effective bash scripts with proper structure
- Use variables, arrays, and command substitution
- Implement control structures (if, case, loops)
- Create and use functions
- Handle command-line arguments and user input
- Process text with sed, awk, and grep
- Handle errors and exit codes properly
- Schedule tasks with cron and systemd timers
- Debug shell scripts effectively
- Write production-ready automation scripts

---

## Table of Contents

1. [Bash Scripting Basics](#1-bash-scripting-basics)
2. [Variables and Data Types](#2-variables-and-data-types)
3. [User Input and Arguments](#3-user-input-and-arguments)
4. [Control Structures](#4-control-structures)
5. [Functions](#5-functions)
6. [Text Processing](#6-text-processing)
7. [Error Handling](#7-error-handling)
8. [Scheduling and Automation](#8-scheduling-and-automation)
9. [Debugging](#9-debugging)
10. [Best Practices](#10-best-practices)

---

## 1. Bash Scripting Basics

### Creating Your First Script

```bash
#!/bin/bash
# This is a comment
# The above line is called "shebang" - specifies interpreter

echo "Hello, World!"
echo "Current date: $(date)"
echo "Current user: $USER"
```

**Save as `hello.sh` and make executable:**
```bash
chmod +x hello.sh
./hello.sh
```

### Shebang Line

```bash
#!/bin/bash              # Use bash
#!/bin/sh                # Use sh (POSIX compatible)
#!/usr/bin/env bash      # Find bash in PATH (portable)
#!/usr/bin/env python3   # For Python scripts
```

### Script Structure

```bash
#!/bin/bash
#
# Script Name: backup.sh
# Description: Performs system backup
# Author: Your Name
# Date: 2026-03-11
# Version: 1.0
#

# Exit on error
set -e

# Variables
BACKUP_DIR="/backups"
DATE=$(date +%Y%m%d)

# Functions
function create_backup() {
    # Function code here
    :
}

# Main script logic
echo "Starting backup..."
create_backup
echo "Backup complete!"
```

### Running Scripts

```bash
# Method 1: Make executable and run
chmod +x script.sh
./script.sh

# Method 2: Pass to bash
bash script.sh

# Method 3: Source (runs in current shell)
source script.sh
. script.sh

# Method 4: Full path
/path/to/script.sh
```

---

## 2. Variables and Data Types

### Variable Assignment

```bash
# No spaces around =
NAME="John"
AGE=30
IS_ADMIN=true

# Use variables with $
echo "Name: $NAME"
echo "Age: $AGE"

# Curly braces for clarity (recommended)
echo "Name: ${NAME}"
echo "File: file_${NAME}.txt"
```

### Special Variables

```bash
$0      # Script name
$1-$9   # First 9 arguments
$#      # Number of arguments
$@      # All arguments (as separate words)
$*      # All arguments (as single word)
$?      # Exit code of last command
$$      # Process ID of script
$!      # PID of last background command
$_      # Last argument of previous command
```

### Command Substitution

```bash
# Modern syntax (recommended)
CURRENT_DATE=$(date)
FILES=$(ls -l)
USER_COUNT=$(who | wc -l)

# Old syntax (avoid)
CURRENT_DATE=`date`
```

### Arithmetic

```bash
# Method 1: $(( ))
NUM=10
RESULT=$((NUM + 5))
SUM=$((3 + 4))
PRODUCT=$((5 * 6))
DIVISION=$((10 / 2))
REMAINDER=$((10 % 3))

# Increment/Dec

rement
((NUM++))
((NUM--))
((NUM += 5))

# Method 2: let
let "NUM = NUM + 1"
let "SUM = 3 + 4"

# Method 3: expr (older)
NUM=$(expr $NUM + 1)
```

### Arrays

```bash
# Declare array
FRUITS=("apple" "banana" "orange")

# Access elements
echo ${FRUITS[0]}      # First element
echo ${FRUITS[2]}      # Third element
echo ${FRUITS[@]}      # All elements
echo ${#FRUITS[@]}     # Array length

# Add element
FRUITS+=("grape")

# Loop through array
for fruit in "${FRUITS[@]}"; do
    echo "$fruit"
done

# Associative arrays (bash 4+)
declare -A CAPITALS
CAPITALS[USA]="Washington"
CAPITALS[UK]="London"
CAPITALS[France]="Paris"

echo ${CAPITALS[USA]}
```

### Strings

```bash
STRING="Hello World"

# Length
echo ${#STRING}           # 11

# Substring
echo ${STRING:0:5}        # Hello
echo ${STRING:6}          # World

# Replace
echo ${STRING/World/Bash} # Hello Bash
echo ${STRING//o/O}       # HellO WOrld (replace all)

# Uppercase/Lowercase
echo ${STRING^^}          # HELLO WORLD
echo ${STRING,,}          # hello world

# Concatenation
FIRST="Hello"
LAST="World"
FULL="${FIRST} ${LAST}"
```

### Environment Variables

```bash
# Export variable to child processes
export PATH="/usr/local/bin:$PATH"
export EDITOR=vim

# List all environment variables
env
printenv

# Unset variable
unset VAR_NAME
```

---

## 3. User Input and Arguments

### Command-Line Arguments

```bash
#!/bin/bash
# script.sh arg1 arg2 arg3

echo "Script name: $0"
echo "First argument: $1"
echo "Second argument: $2"
echo "All arguments: $@"
echo "Number of arguments: $#"

# Check if arguments provided
if [ $# -eq 0 ]; then
    echo "No arguments provided"
    exit 1
fi

# Loop through arguments
for arg in "$@"; do
    echo "Argument: $arg"
done
```

### Reading User Input

```bash
#!/bin/bash

# Simple read
echo "What is your name?"
read NAME
echo "Hello, $NAME!"

# Read with prompt
read -p "Enter your age: " AGE

# Read password (hidden)
read -sp "Enter password: " PASSWORD
echo  # New line

# Read with timeout (5 seconds)
read -t 5 -p "Quick! Enter something: " RESPONSE

# Read with default value
read -p "Enter name [default: User]: " NAME
NAME=${NAME:-User}

# Read into array
echo "Enter fruits (space-separated):"
read -a FRUITS
echo "You entered: ${FRUITS[@]}"
```

### Option Parsing

**Simple approach:**
```bash
#!/bin/bash

while [ $# -gt 0 ]; do
    case $1 in
        -h|--help)
            echo "Usage: $0 [-v] [-f file] [-o output]"
            exit 0
            ;;
        -v|--verbose)
            VERBOSE=true
            ;;
        -f|--file)
            FILE="$2"
            shift
            ;;
        -o|--output)
            OUTPUT="$2"
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
    shift
done
```

**Using getopts:**
```bash
#!/bin/bash

while getopts "hvf:o:" opt; do
    case $opt in
        h)
            echo "Usage: $0 [-h] [-v] [-f file] [-o output]"
            exit 0
            ;;
        v)
            VERBOSE=true
            ;;
        f)
            FILE="$OPTARG"
            ;;
        o)
            OUTPUT="$OPTARG"
            ;;
        \?)
            echo "Invalid option: -$OPTARG"
            exit 1
            ;;
    esac
done
```

---

## 4. Control Structures

### If Statements

```bash
# Basic if
if [ "$USER" = "root" ]; then
    echo "Running as root"
fi

# If-else
if [ -f "/etc/hosts" ]; then
    echo "File exists"
else
    echo "File does not exist"
fi

# If-elif-else
if [ $AGE -lt 18 ]; then
    echo "Minor"
elif [ $AGE -lt 65 ]; then
    echo "Adult"
else
    echo "Senior"
fi

# Multiple conditions
if [ -f "$FILE" ] && [ -r "$FILE" ]; then
    echo "File exists and is readable"
fi

if [ "$USER" = "root" ] || [ "$UID" -eq 0 ]; then
    echo "Running with root privileges"
fi
```

### Test Conditions

**File tests:**
```bash
[ -e file ]    # Exists
[ -f file ]    # Regular file
[ -d dir ]     # Directory
[ -L link ]    # Symbolic link
[ -r file ]    # Readable
[ -w file ]    # Writable
[ -x file ]    # Executable
[ -s file ]    # Not empty
[ file1 -nt file2 ]  # file1 newer than file2
[ file1 -ot file2 ]  # file1 older than file2
```

**String tests:**
```bash
[ -z "$str" ]       # Empty string
[ -n "$str" ]       # Non-empty string
[ "$s1" = "$s2" ]   # Equal
[ "$s1" != "$s2" ]  # Not equal
[ "$s1" \< "$s2" ]  # Less than (alphabetically)
```

**Numeric tests:**
```bash
[ $a -eq $b ]       # Equal
[ $a -ne $b ]       # Not equal
[ $a -lt $b ]       # Less than
[ $a -le $b ]       # Less than or equal
[ $a -gt $b ]       # Greater than
[ $a -ge $b ]       # Greater than or equal
```

**Modern test syntax (recommended):**
```bash
[[ -f "$file" ]]           # Better than [ ]
[[ $str =~ regex ]]        # Regex matching
[[ $str == pattern ]]      # Pattern matching
```

### Case Statements

```bash
#!/bin/bash

read -p "Enter a fruit: " FRUIT

case $FRUIT in
    apple|Apple)
        echo "Red or green"
        ;;
    banana|Banana)
        echo "Yellow"
        ;;
    orange|Orange)
        echo "Orange color"
        ;;
    *)
        echo "Unknown fruit"
        ;;
esac

# Example: Menu system
case $1 in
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
        echo "Usage: $0 {start|stop|restart|status}"
        exit 1
        ;;
esac
```

### Loops

**For loop:**
```bash
# Iterate over list
for i in 1 2 3 4 5; do
    echo "Number: $i"
done

# Iterate over range
for i in {1..10}; do
    echo $i
done

# C-style for loop
for ((i=0; i<10; i++)); do
    echo $i
done

# Iterate over files
for file in *.txt; do
    echo "Processing: $file"
done

# Iterate over command output
for user in $(cat /etc/passwd | cut -d: -f1); do
    echo "User: $user"
done
```

**While loop:**
```bash
# Basic while
COUNT=1
while [ $COUNT -le 5 ]; do
    echo "Count: $COUNT"
    ((COUNT++))
done

# Read file line by line
while IFS= read -r line; do
    echo "Line: $line"
done < file.txt

# Infinite loop
while true; do
    echo "Running..."
    sleep 1
done
```

**Until loop:**
```bash
COUNT=1
until [ $COUNT -gt 5 ]; do
    echo "Count: $COUNT"
    ((COUNT++))
done
```

**Loop control:**
```bash
# Break: exit loop
for i in {1..10}; do
    if [ $i -eq 5 ]; then
        break
    fi
    echo $i
done

# Continue: skip iteration
for i in {1..10}; do
    if [ $i -eq 5 ]; then
        continue
    fi
    echo $i
done
```

---

## 5. Functions

### Defining Functions

```bash
# Method 1
function greet() {
    echo "Hello, $1!"
}

# Method 2 (preferred)
greet() {
    echo "Hello, $1!"
}

# Call function
greet "World"
```

### Function Arguments

```bash
process_file() {
    local filename=$1
    local mode=$2
    
    echo "Processing $filename in $mode mode"
}

process_file "data.txt" "verbose"
```

### Return Values

```bash
# Return exit code (0-255)
is_root() {
    if [ "$EUID" -eq 0 ]; then
        return 0  # True
    else
        return 1  # False
    fi
}

# Use function
if is_root; then
    echo "Running as root"
fi

# Return string via echo
get_username() {
    echo "$USER"
}

USERNAME=$(get_username)
echo "User: $USERNAME"
```

### Local Variables

```bash
#!/bin/bash

GLOBAL_VAR="global"

my_function() {
    local LOCAL_VAR="local"
    GLOBAL_VAR="modified"
    
    echo "Inside function:"
    echo "  LOCAL: $LOCAL_VAR"
    echo "  GLOBAL: $GLOBAL_VAR"
}

my_function

echo "Outside function:"
echo "  LOCAL: $LOCAL_VAR"    # Empty (not accessible)
echo "  GLOBAL: $GLOBAL_VAR"  # "modified"
```

### Practical Function Examples

```bash
# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

if command_exists git; then
    echo "Git is installed"
fi

# Logging function
log() {
    local level=$1
    shift
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $*"
}

log INFO "Starting process"
log ERROR "Something went wrong"

# Backup function
backup_file() {
    local file=$1
    local backup="${file}.backup.$(date +%Y%m%d_%H%M%S)"
    
    if [ -f "$file" ]; then
        cp "$file" "$backup"
        echo "Backed up to: $backup"
    else
        echo "File not found: $file" >&2
        return 1
    fi
}

backup_file "/etc/hosts"
```

---

## 6. Text Processing

### grep - Pattern Matching

```bash
# Basic search
grep "pattern" file.txt

# Case-insensitive
grep -i "pattern" file.txt

# Recursive search
grep -r "pattern" /path/

# Show line numbers
grep -n "pattern" file.txt

# Count matches
grep -c "pattern" file.txt

# Invert match (lines NOT containing pattern)
grep -v "pattern" file.txt

# Regular expressions
grep -E "^[0-9]+$" file.txt     # Lines with only numbers
grep -E "error|warning" log.txt  # Multiple patterns
```

### sed - Stream Editor

```bash
# Substitute (first occurrence)
sed 's/old/new/' file.txt

# Substitute all occurrences on line
sed 's/old/new/g' file.txt

# In-place editing
sed -i 's/old/new/g' file.txt

# Delete lines
sed '/pattern/d' file.txt        # Delete matching lines
sed '5d' file.txt                # Delete line 5
sed '2,5d' file.txt              # Delete lines 2-5

# Print specific lines
sed -n '10,20p' file.txt         # Print lines 10-20
sed -n '/pattern/p' file.txt     # Print matching lines

# Multiple commands
sed -e 's/old1/new1/g' -e 's/old2/new2/g' file.txt

# Insert/append
sed '5i\New line' file.txt       # Insert before line 5
sed '5a\New line' file.txt       # Append after line 5
```

### awk - Text Processing Language

```bash
# Print columns
awk '{print $1}' file.txt        # First column
awk '{print $1, $3}' file.txt    # First and third columns
awk '{print $NF}' file.txt       # Last column

# Pattern matching
awk '/pattern/ {print $0}' file.txt

# Conditional
awk '$3 > 100 {print $1, $3}' file.txt

# Field separator
awk -F: '{print $1}' /etc/passwd  # Use : as separator

# BEGIN and END blocks
awk 'BEGIN {sum=0} {sum+=$1} END {print sum}' numbers.txt

# Built-in variables
awk '{print NR, NF, $0}' file.txt
# NR = line number
# NF = number of fields
# $0 = entire line

# Examples
# Sum column
awk '{sum+=$1} END {print sum}' numbers.txt

# Average
awk '{sum+=$1; count++} END {print sum/count}' numbers.txt

# Get usernames from /etc/passwd
awk -F: '{print $1}' /etc/passwd
```

### cut - Column Extraction

```bash
# Extract by character position
cut -c1-5 file.txt              # Characters 1-5

# Extract by field
cut -d: -f1 /etc/passwd         # First field, : delimiter
cut -d: -f1,3 /etc/passwd       # Fields 1 and 3
cut -d: -f1-3 /etc/passwd       # Fields 1 through 3
```

### sort - Sort Lines

```bash
# Basic sort
sort file.txt

# Numeric sort
sort -n numbers.txt

# Reverse sort
sort -r file.txt

# Sort by column
sort -t: -k3 -n /etc/passwd     # Sort by 3rd field numerically

# Unique lines
sort -u file.txt
```

### tr - Translate Characters

```bash
# Lowercase to uppercase
echo "hello" | tr '[:lower:]' '[:upper:]'

# Delete characters
echo "hello123" | tr -d '[:digit:]'    # Remove digits

# Squeeze repeats
echo "hello    world" | tr -s ' '       # Single spaces
```

---

## 7. Error Handling

### Exit Codes

```bash
#!/bin/bash

# Command success/failure
if command; then
    echo "Command succeeded"
else
    echo "Command failed"
    exit 1
fi

# Check last command
ls /nonexistent
if [ $? -ne 0 ]; then
    echo "ls command failed"
fi
```

### Set Options

```bash
#!/bin/bash

# Exit on error
set -e

# Exit on undefined variable
set -u

# Fail on pipe errors
set -o pipefail

# Combine all
set -euo pipefail

# Disable for specific command
set +e
command_that_may_fail
set -e
```

### Error Handling Patterns

```bash
#!/bin/bash

# Pattern 1: Check and exit
if [ ! -f "$FILE" ]; then
    echo "Error: File not found: $FILE" >&2
    exit 1
fi

# Pattern 2: Trap errors
cleanup() {
    echo "Cleaning up..."
    rm -f /tmp/tempfile
}

trap cleanup EXIT          # Run on script exit
trap cleanup ERR           # Run on error
trap 'echo "Interrupted"' INT TERM  # On Ctrl+C

# Pattern 3: Try-catch style
function try() {
    "$@" 2>/dev/null
    return $?
}

if try risky_command; then
    echo "Success"
else
    echo "Failed, but continuing..."
fi
```

### Logging

```bash
#!/bin/bash

LOG_FILE="/var/log/script.log"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" | tee -a "$LOG_FILE" >&2
}

log "Script started"
log_error "Something went wrong"
```

---

## 8. Scheduling and Automation

### Cron Jobs

**Cron syntax:**
```
* * * * * command
│ │ │ │ │
│ │ │ │ └─ Day of week (0-7, 0 and 7 are Sunday)
│ │ │ └─── Month (1-12)
│ │ └───── Day of month (1-31)
│ └─────── Hour (0-23)
└───────── Minute (0-59)
```

**Examples:**
```bash
# Every minute
* * * * * /path/to/script.sh

# Every hour at minute 30
30 * * * * /path/to/script.sh

# Every day at 3:30 AM
30 3 * * * /path/to/script.sh

# Every Monday at 9 AM
0 9 * * 1 /path/to/script.sh

# First day of month at midnight
0 0 1 * * /path/to/script.sh

# Every 5 minutes
*/5 * * * * /path/to/script.sh

# Monday through Friday at 6 PM
0 18 * * 1-5 /path/to/script.sh
```

**Managing crontab:**
```bash
# Edit your crontab
crontab -e

# List your crontab
crontab -l

# Remove your crontab
crontab -r

# Edit another user's crontab (as root)
sudo crontab -u username -e
```

**System-wide cron:**
```bash
# /etc/crontab (system-wide)
# /etc/cron.d/ (additional cron files)
# /etc/cron.daily/ (daily scripts)
# /etc/cron.weekly/ (weekly scripts)
# /etc/cron.monthly/ (monthly scripts)

# Example: place script in cron.daily
sudo cp script.sh /etc/cron.daily/
sudo chmod +x /etc/cron.daily/script.sh
```

### Systemd Timers

**Create timer unit:**
```bash
# /etc/systemd/system/backup.timer
[Unit]
Description=Daily Backup Timer

[Timer]
OnCalendar=daily
OnCalendar=03:00
Persistent=true

[Install]
WantedBy=timers.target
```

**Create service unit:**
```bash
# /etc/systemd/system/backup.service
[Unit]
Description=Backup Service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/backup.sh
```

**Enable and start:**
```bash
sudo systemctl daemon-reload
sudo systemctl enable backup.timer
sudo systemctl start backup.timer

# Check status
systemctl list-timers
```

### at - One-Time Scheduling

```bash
# Schedule command
echo "/path/to/script.sh" | at now + 1 hour
echo "/path/to/script.sh" | at 3:30 PM
echo "/path/to/script.sh" | at tomorrow

# Interactive mode
at now + 2 hours
at> /usr/local/bin/backup.sh
at> <Ctrl+D>

# List scheduled jobs
atq

# Remove job
atrm job_number
```

---

## 9. Debugging

### Enable Debugging

```bash
#!/bin/bash -x      # Debug mode in shebang

# Or within script
set -x              # Enable debugging
command
set +x              # Disable debugging

# Run script in debug mode
bash -x script.sh

# Verbose mode
set -v             # Print input lines
```

### Debugging Techniques

```bash
# Print variable values
echo "DEBUG: VAR=$VAR"
echo "DEBUG: FILE=$FILE" >&2

# Check if variable is set
echo "DEBUG: VAR=${VAR:-NOT SET}"

# Print function calls
Debug() {
    echo "[DEBUG] $*" >&2
}

Debug "Entering function X"
```

### ShellCheck

```bash
# Install shellcheck
sudo apt install shellcheck

# Check script
shellcheck script.sh

# Online: https://www.shellcheck.net
```

---

## 10. Best Practices

### General
✅ Use `#!/usr/bin/env bash` for portability  
✅ Quote variables: `"$VAR"` not `$VAR`  
✅ Use `[[` instead of `[` for tests  
✅ Use `$(command)` not `` `command` ``  
✅ Include error handling (`set -euo pipefail`)  
✅ Add comments and documentation

### Variables
✅ Use UPPERCASE for environment/global vars  
✅ Use lowercase for local variables  
✅ Use `readonly` for constants  
✅ Use `local` in functions  
✅ Check if variables are set: `${VAR:-default}`

### Functions
✅ Keep functions small and focused  
✅ Return exit codes properly  
✅ Use `local` for function variables  
✅ Document function purpose and parameters  
✅ One function = one responsibility

### Error Handling
✅ Check exit codes of critical commands  
✅ Use `trap` for cleanup  
✅ Provide meaningful error messages  
✅ Log errors to stderr: `>&2`  
✅ Exit with appropriate code (0=success, 1-255 =error)

### Security
✅ Validate user input  
✅ Don't store passwords in scripts  
✅ Be careful with `eval` and dynamic commands  
✅ Set restrictive permissions on scripts  
✅ Use absolute paths for commands

---

## Hands-On Labs

### Lab 1: System Information Script

Create a script that displays system information:

```bash
#!/usr/bin/env bash

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print section header
print_header() {
    echo -e "\n${GREEN}=== $1 ===${NC}\n"
}

# System info
print_header "System Information"
echo "Hostname: $(hostname)"
echo "Kernel: $(uname -r)"
echo "Uptime: $(uptime -p)"

# CPU info
print_header "CPU Information"
echo "Model: $(grep "model name" /proc/cpuinfo | head -1 | cut -d: -f2 | xargs)"
echo "Cores: $(nproc)"
echo "Load Average: $(uptime | awk -F'load average:' '{print $2}')"

# Memory info
print_header "Memory Information"
free -h | grep -E "^(Mem|Swap)"

# Disk info
print_header "Disk Usage"
df -h | grep -vE '^(tmpfs|udev|Filesystem)'

# Network info
print_header "Network Interfaces"
ip -br addr show

#Top processes
print_header "Top 5 CPU-consuming Processes"
ps aux --sort=-%cpu | head -6 | tail -5

print_header "Top 5 Memory-consuming Processes"
ps aux --sort=-%mem | head -6 | tail -5

# Save and run this script
```

---

### Lab 2: Backup Script

Create a comprehensive backup script:

```bash
#!/usr/bin/env bash

set -euo pipefail

# Configuration
BACKUP_SOURCE="/home/$USER/documents"
BACKUP_DEST="/tmp/backups"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="backup_${DATE}.tar.gz"
LOG_FILE="${BACKUP_DEST}/backup.log"
RETENTION_DAYS=7

# Create backup directory
mkdir -p "$BACKUP_DEST"

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

# Error handler
error_exit() {
    log "ERROR: $1"
    exit 1
}

# Cleanup old backups
cleanup_old_backups() {
    log "Cleaning up backups older than $RETENTION_DAYS days"
    find "$BACKUP_DEST" -name "backup_*.tar.gz" -mtime +$RETENTION_DAYS -delete
}

# Main backup function
perform_backup() {
    log "Starting backup of $BACKUP_SOURCE"
    
    if [ ! -d "$BACKUP_SOURCE" ]; then
        error_exit "Source directory does not exist: $BACKUP_SOURCE"
    fi
    
    tar -czf "${BACKUP_DEST}/${BACKUP_NAME}" -C "$(dirname "$BACKUP_SOURCE")" "$(basename "$BACKUP_SOURCE")" 2>&1 | tee -a "$LOG_FILE"
    
    if [ ${PIPESTATUS[0]} -eq 0 ]; then
        log "Backup completed successfully: $BACKUP_NAME"
        log "Size: $(du -h "${BACKUP_DEST}/${BACKUP_NAME}" | cut -f1)"
    else
        error_exit "Backup failed"
    fi
}

# Main execution
log "=== Backup Script Started ==="
perform_backup
cleanup_old_backups
log "=== Backup Script Completed ==="

# Test: mkdir -p ~/documents/test && echo "test" > ~/documents/test/file.txt
# Then run the script
```

---

### Lab 3: Log Analyzer

Create a script to analyze log files:

```bash
#!/usr/bin/env bash

set -euo pipefail

LOG_FILE="${1:-/var/log/syslog}"

if [ ! -f "$LOG_FILE" ]; then
    echo "Error: Log file not found: $LOG_FILE" >&2
    exit 1
fi

echo "=== Log Analysis for: $LOG_FILE ==="
echo

# Total lines
echo "Total lines: $(wc -l < "$LOG_FILE")"

# Error count
echo "Errors: $(grep -ci error "$LOG_FILE" || echo 0)"
echo "Warnings: $(grep -ci warning "$LOG_FILE" || echo 0)"

# Top 10 most common log entries
echo
echo "=== Top 10 Most Common Messages ==="
grep -oE '\[.*?\].*' "$LOG_FILE" 2>/dev/null | sort | uniq -c | sort -rn | head -10 || echo "No pattern found"

# Recent errors
echo
echo "=== Recent Errors (last 5) ==="
grep -i error "$LOG_FILE" | tail -5 || echo "No errors found"

# Usage: sudo ./log_analyzer.sh /var/log/syslog
```

---

### Lab 4: User Management Script

Create an interactive user management script:

```bash
#!/usr/bin/env bash

set -euo pipefail

# Must run as root
if [ "$EUID" -ne 0 ]; then
    echo "This script must be run as root" >&2
    exit 1
fi

# Menu function
show_menu() {
    echo
    echo "=== User Management ==="
    echo "1. Create user"
    echo "2. Delete user"
    echo "3. List users"
    echo "4. Change user password"
    echo "5. Exit"
    echo -n "Choose an option: "
}

# Create user
create_user() {
    read -p "Enter username: " username
    if id "$username" &>/dev/null; then
        echo "User $username already exists"
        return 1
    fi
    
    useradd -m -s /bin/bash "$username"
    passwd "$username"
    echo "User $username created successfully"
}

# Delete user
delete_user() {
    read -p "Enter username to delete: " username
    if ! id "$username" &>/dev/null; then
        echo "User $username does not exist"
        return 1
    fi
    
    read -p "Delete home directory? (y/n): " delete_home
    if [[ "$delete_home" == "y" ]]; then
        userdel -r "$username"
    else
        userdel "$username"
    fi
    echo "User $username deleted"
}

# List users
list_users() {
    echo "=== Regular Users (UID >= 1000) ==="
    awk -F: '$3 >= 1000 && $1 != "nobody" {print $1 " (UID: " $3 ")"}' /etc/passwd
}

# Change password
change_password() {
    read -p "Enter username: " username
    if ! id "$username" &>/dev/null; then
        echo "User $username does not exist"
        return 1
    fi
    
    passwd "$username"
}

# Main loop
while true; do
    show_menu
    read choice
    
    case $choice in
        1) create_user ;;
        2) delete_user ;;
        3) list_users ;;
        4) change_password ;;
        5) echo "Exiting..."; exit 0 ;;
        *) echo "Invalid option" ;;
    esac
done
```

---

### Lab 5: Server Health Monitor

Create a monitoring script:

```bash
#!/usr/bin/env bash

set -euo pipefail

# Thresholds
CPU_THRESHOLD=80
MEM_THRESHOLD=80
DISK_THRESHOLD=90

# Get metrics
get_cpu_usage() {
    top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1
}

get_mem_usage() {
    free | grep Mem | awk '{printf "%.0f", $3/$2 * 100.0}'
}

get_disk_usage() {
    df / | tail -1 | awk '{print $5}' | sed 's/%//'
}

# Check and alert
check_cpu() {
    usage=$(get_cpu_usage)
    if (( $(echo "$usage > $CPU_THRESHOLD" | bc -l) )); then
        echo "WARNING: CPU usage is ${usage}% (threshold: ${CPU_THRESHOLD}%)"
    else
        echo "OK: CPU usage is ${usage}%"
    fi
}

check_memory() {
    usage=$(get_mem_usage)
    if [ "$usage" -gt "$MEM_THRESHOLD" ]; then
        echo "WARNING: Memory usage is ${usage}% (threshold: ${MEM_THRESHOLD}%)"
    else
        echo "OK: Memory usage is ${usage}%"
    fi
}

check_disk() {
    usage=$(get_disk_usage)
    if [ "$usage" -gt "$DISK_THRESHOLD" ]; then
        echo "WARNING: Disk usage is ${usage}% (threshold: ${DISK_THRESHOLD}%)"
    else
        echo "OK: Disk usage is ${usage}%"
    fi
}

# Main
echo "=== Server Health Check at $(date) ==="
check_cpu
check_memory
check_disk

# Can be scheduled in cron: */5 * * * * /path/to/health_monitor.sh
```

---

## Knowledge Check

1. What is the shebang line and why is it important?
2. How do you access command-line arguments in a script?
3. What's the difference between `[ ]` and `[[ ]]`?
4. How do you define a function in bash?
5. What does `set -euo pipefail` do?
6. How do you read a file line by line?
7. What's the syntax for a cron job that runs every day at 2 AM?
8. How do you capture the output of a command into a variable?
9. What does `$?` represent?
10. How do you make a variable readonly?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. `#!/bin/bash` tells the system which interpreter to use to execute the script

2. `$1, $2, etc.` for individual args, `$@` for all args, `$#` for count

3. `[[ ]]` is bash-specific with more features (regex, pattern matching, no word splitting). `[ ]` is POSIX compatible but more limited

4. `function_name() { commands; }` or `function function_name { commands; }`

5. Exit on error (-e), exit on undefined variable (-u), fail on pipe errors (pipefail)

6. `while IFS= read -r line; do echo "$line"; done < file.txt`

7. `0 2 * * * command`

8. `VAR=$(command)` or `VAR=\`command\`` (backticks, deprecated)

9. Exit code of the last executed command (0 = success, non-zero = failure)

10. `readonly VAR="value"` or `declare -r VAR="value"`

</details>

---

## Advanced Challenges

1. **Process Monitor**: Create a script that monitors specific processes and restarts them if they die.

2. **Report Generator**: Build a script that generates HTML reports of system metrics with graphs.

3. **Automated Deployment**: Write a deployment script that backs up, pulls from git, and restarts services.

4. **Log Rotator**: Create a custom log rotation script with compression and retention policies.

5. **Configuration Manager**: Build a system that manages configuration files across multiple servers.

---

## Additional Resources

- `man bash` - Bash manual
- [Advanced Bash-Scripting Guide](https://tldp.org/LDP/abs/html/)
- [ShellCheck](https://www.shellcheck.net/) - Script analysis
- [Bash Guide](https://mywiki.wooledge.org/BashGuide)
- [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Write basic bash scripts with proper structure
- [ ] Use variables and command substitution
- [ ] Handle command-line arguments
- [ ] Implement if, case, and loop statements
- [ ] Create and use functions effectively
- [ ] Process text with grep, sed, and awk
- [ ] Implement proper error handling
- [ ] Schedule tasks with cron
- [ ] Debug shell scripts
- [ ] Follow bash scripting best practices

---

**Next Module**: [Module 09 - System Programming in C](../09-system-programming/README.md) ✅ Already Complete

Or jump to: [Module 11 - Kernel Internals](../11-kernel-internals/README.md)

---

*Last Updated: March 11, 2026*
