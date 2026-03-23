# Lab 02: Variables, Input, and Command Substitution

**Estimated Time:** 60 minutes

## Objective
In this lab, you will learn how to work with variables, handle user input, perform command substitution, and understand different types of variable expansion in Bash scripts.

## Prerequisites
- Completion of Lab 01 (First Shell Scripts)
- Basic understanding of shell commands
- Text editor (vim, nano, or other)

## Part 1: Shell Variables

### 1.1 Creating and Using Variables

```bash
# Create a simple script to demonstrate variables
cat > variables-demo.sh << 'EOF'
#!/bin/bash

# Define variables (no spaces around =)
NAME="Alice"
AGE=25
CITY="New York"

# Use variables with $ prefix
echo "Name: $NAME"
echo "Age: $AGE"
echo "City: $CITY"

# Curly braces for clarity (optional but recommended)
echo "Hello, ${NAME}!"
echo "You are ${AGE} years old"
EOF

chmod +x variables-demo.sh
./variables-demo.sh
```

**Question:** What happens if you add spaces around the `=` sign in a variable assignment?

### 1.2 Variable Naming Rules

```bash
cat > variable-rules.sh << 'EOF'
#!/bin/bash

# Valid variable names
valid_name="Good"
ValidName="Also good"
VALID_NAME_123="Still good"
_private_var="Good practice for private vars"

# Invalid variable names (uncomment to see errors)
# 123invalid="Bad - starts with number"
# my-var="Bad - contains hyphen"
# my var="Bad - contains space"

echo "Valid variables work fine"
echo $valid_name
echo $ValidName

# Variables are case-sensitive
Name="Alice"
name="Bob"
echo "Name=$Name, name=$name"
EOF

chmod +x variable-rules.sh
./variable-rules.sh
```

### 1.3 Reading Variables

Create interactive scripts:

```bash
cat > read-input.sh << 'EOF'
#!/bin/bash

# Basic read
echo -n "Enter your name: "
read name
echo "Hello, $name!"

# Read multiple values
echo "Enter first name and last name:"
read first last
echo "Welcome, $first $last"

# Read into array
echo "Enter three colors:"
read -a colors
echo "Colors: ${colors[0]}, ${colors[1]}, ${colors[2]}"

# Read with prompt
read -p "Enter your age: " age
echo "You are $age years old"

# Read password (hidden)
read -sp "Enter password: " password
echo ""  # New line after hidden input
echo "Password length: ${#password}"
EOF

chmod +x read-input.sh
./read-input.sh
```

**Question:** How would you validate that the user actually entered something?

## Part 2: Special Variables

### 2.1 Positional Parameters

Parameters passed to a script:

```bash
cat > params.sh << 'EOF'
#!/bin/bash

echo "Script name: $0"
echo "First argument: $1"
echo "Second argument: $2"
echo "Third argument: $3"

echo "All arguments: $@"
echo "All arguments (as string): $*"
echo "Number of arguments: $#"

echo "Process ID: $$"
echo "Last background PID: $!"
echo "Exit status of last command: $?"
EOF

chmod +x params.sh
./params.sh apple banana cherry grape
```

### 2.2 Working with Arguments

```bash
cat > arg-handler.sh << 'EOF'
#!/bin/bash

# Check if arguments were provided
if [ $# -eq 0 ]; then
    echo "Usage: $0 <name> <age> [city]"
    exit 1
fi

# Access arguments
NAME=$1
AGE=$2
CITY=${3:-"Unknown"}  # Default value if not provided

echo "Name: $NAME"
echo "Age: $AGE"
echo "City: $CITY"

# Shift arguments
echo "Before shift: $@"
shift
echo "After shift: $@"
shift
echo "After second shift: $@"
EOF

chmod +x arg-handler.sh
./arg-handler.sh "Alice Smith" 30 "Boston"
```

### 2.3 Exit Status

```bash
cat > exit-status.sh << 'EOF'
#!/bin/bash

# Exit status of successful command
ls /etc > /dev/null
echo "ls exit status: $?"

# Exit status of failed command
ls /nonexistent 2> /dev/null
echo "ls failed exit status: $?"

# Set custom exit status
function divide() {
    if [ $2 -eq 0 ]; then
        echo "Error: Division by zero"
        return 1
    fi
    echo $(( $1 / $2 ))
    return 0
}

divide 10 2
echo "Exit status: $?"

divide 10 0
echo "Exit status: $?"
EOF

chmod +x exit-status.sh
./exit-status.sh
```

## Part 3: Command Substitution

### 3.1 Basic Command Substitution

Capture command output in variables:

```bash
cat > command-sub.sh << 'EOF'
#!/bin/bash

# Modern syntax with $()
CURRENT_DATE=$(date)
CURRENT_USER=$(whoami)
CURRENT_DIR=$(pwd)
FILE_COUNT=$(ls -1 | wc -l)

echo "Date: $CURRENT_DATE"
echo "User: $CURRENT_USER"
echo "Directory: $CURRENT_DIR"
echo "Files in directory: $FILE_COUNT"

# Backticks (older syntax, discouraged)
hostname=`hostname`
echo "Hostname: $hostname"

# Nested command substitution (only works with $())
DISK_USAGE=$(df -h $(pwd) | tail -1 | awk '{print $5}')
echo "Disk usage of current dir: $DISK_USAGE"
EOF

chmod +x command-sub.sh
./command-sub.sh
```

**Question:** Why is `$()` preferred over backticks?

### 3.2 Using Command Substitution in Scripts

```bash
cat > backup-script.sh << 'EOF'
#!/bin/bash

# Create timestamped backup
BACKUP_DIR="$HOME/backups"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_FILE="backup-${TIMESTAMP}.tar.gz"

mkdir -p "$BACKUP_DIR"

# Count files before backup
FILE_COUNT=$(find . -type f | wc -l)
echo "Backing up $FILE_COUNT files..."

# Create backup (simulated - not actually creating  archive)
echo "Creating $BACKUP_DIR/$BACKUP_FILE"
# tar czf "$BACKUP_DIR/$BACKUP_FILE" .

# Calculate size (simulated)
# SIZE=$(du -sh "$BACKUP_DIR/$BACKUP_FILE" | cut -f1)
echo "Backup complete!"
EOF

chmod +x backup-script.sh
./backup-script.sh
```

### 3.3 Process Substitution

Advanced technique for treating command output as a file:

```bash
cat > process-sub.sh << 'EOF'
#!/bin/bash

# Compare output of two commands
echo "Comparing running processes..."

# Save current processes
ps aux > /tmp/processes-before.txt

# Do something (start a process)
sleep 10 &

# Compare using process substitution
diff <(cat /tmp/processes-before.txt) <(ps aux)

# Another example: comparing two directories
echo "Comparing directory listings:"
diff <(ls /bin | sort) <(ls /usr/bin | sort) | head -20

# Clean up
rm /tmp/processes-before.txt
EOF

chmod +x process-sub.sh
./process-sub.sh
```

## Part 4: Variable Expansion

### 4.1 Parameter Expansion

```bash
cat > param-expansion.sh << 'EOF'
#!/bin/bash

NAME="Alice"
EMPTY=""

# Basic expansion
echo "Name: ${NAME}"

# Default values
echo "Empty with default: ${EMPTY:-DefaultValue}"
echo "Empty is still: '${EMPTY}'"

# Assign default if empty
echo "${EMPTY:=AssignedDefault}"
echo "Empty is now: '${EMPTY}'"

# Use alternative value if set
MESSAGE=${NAME:+Name is set}
echo "$MESSAGE"

# Error if empty
# AGE=${AGE:?Age must be set}  # Uncomment to see error

# String length
echo "Length of NAME: ${#NAME}"

# Remove from beginning (shortest match)
FILE="document.txt.bak"
echo "Remove .bak: ${FILE%.bak}"

# Remove from beginning (longest match)
PATH_VAR="/usr/local/bin/script"
echo "Get filename: ${PATH_VAR##*/}"
echo "Get directory: ${PATH_VAR%/*}"

# Remove from end
echo "Remove path: ${PATH_VAR#*/}"

# Substring extraction
TEXT="Hello World"
echo "Substring: ${TEXT:0:5}"  # From position 0, length 5
echo "Substring: ${TEXT:6}"    # From position 6 to end
EOF

chmod +x param-expansion.sh
./param-expansion.sh
```

### 4.2 String Replacement

```bash
cat > string-replace.sh << 'EOF'
#!/bin/bash

TEXT="The quick brown fox jumps over the lazy dog"

# Replace first occurrence
echo "${TEXT/fox/cat}"

# Replace all occurrences
REPEATED="foo bar foo baz foo"
echo "Original: $REPEATED"
echo "Replace first: ${REPEATED/foo/FOO}"
echo "Replace all: ${REPEATED//foo/FOO}"

# Remove substring
echo "Remove 'quick ': ${TEXT/quick /}"

# Change case (Bash 4+)
echo "Uppercase: ${TEXT^^}"
echo "Lowercase: ${TEXT,,}"
echo "First letter uppercase: ${TEXT^}"
echo "First letter of each word: ${TEXT^^[aeiou]}"
EOF

chmod +x string-replace.sh
./string-replace.sh
```

### 4.3 Practical Examples

```bash
cat > file-renamer.sh << 'EOF'
#!/bin/bash

# Rename .txt files to .md
for file in *.txt; do
    # Check if file exists (in case no .txt files)
    [ -e "$file" ] || continue
    
    # Get new name
    newname="${file%.txt}.md"
    
    echo "Would rename: $file -> $newname"
    # Uncomment to actually rename:
    # mv "$file" "$newname"
done

# Extract filename without extension
FULLPATH="/home/user/documents/report.pdf"
FILENAME="${FULLPATH##*/}"        # report.pdf
BASENAME="${FILENAME%.*}"         # report
EXTENSION="${FILENAME##*.}"       # pdf

echo "Full path: $FULLPATH"
echo "Filename: $FILENAME"
echo "Base name: $BASENAME"
echo "Extension: $EXTENSION"
EOF

chmod +x file-renamer.sh
# Create some test files
touch test1.txt test2.txt test3.txt
./file-renamer.sh
rm -f test*.txt
```

## Part 5: Environment Variables

### 5.1 Understanding the Environment

```bash
cat > environment.sh << 'EOF'
#!/bin/bash

# Show common environment variables
echo "User: $USER"
echo "Home: $HOME"
echo "Shell: $SHELL"
echo "Path: $PATH"
echo "PWD: $PWD"
echo "Hostname: $HOSTNAME"
echo "Terminal: $TERM"

# Show all environment variables
echo ""
echo "=== All Environment Variables ==="
env | sort | head -20

# Check if variable is set
if [ -z "$MY_VAR" ]; then
    echo "MY_VAR is not set"
else
    echo "MY_VAR is: $MY_VAR"
fi
EOF

chmod +x environment.sh
./environment.sh
```

### 5.2 Set and Export Variables

```bash
cat > export-demo.sh << 'EOF'
#!/bin/bash

# Local variable (not available to child processes)
LOCAL_VAR="I am local"

# Exported variable (available to child processes)
export EXPORTED_VAR="I am exported"

# Run a child script
cat > child-script.sh << 'CHILD'
#!/bin/bash
echo "In child script:"
echo "LOCAL_VAR: $LOCAL_VAR"
echo "EXPORTED_VAR: $EXPORTED_VAR"
CHILD

chmod +x child-script.sh
./child-script.sh

# Export existing variable
VAR="value"
export VAR

# Export and assign in one line
export ANOTHER_VAR="another value"

# Unset variable
unset VAR

rm child-script.sh
EOF

chmod +x export-demo.sh
./export-demo.sh
```

### 5.3 Modifying PATH

```bash
cat > path-demo.sh << 'EOF'
#!/bin/bash

echo "Current PATH: $PATH"

# Add directory to PATH
export PATH="$PATH:$HOME/my-scripts"

echo "Updated PATH: $PATH"

# Add to beginning (higher priority)
export PATH="$HOME/my-scripts:$PATH"

# Create a test script in custom location
mkdir -p "$HOME/my-scripts"
cat > "$HOME/my-scripts/hello" << 'HELLO'
#!/bin/bash
echo "Hello from custom script!"
HELLO

chmod +x "$HOME/my-scripts/hello"

# Now can run without full path
which hello
hello

# Cleanup
rm -rf "$HOME/my-scripts"
EOF

chmod +x path-demo.sh
./path-demo.sh
```

## Part 6: Quoting and Escaping

### 6.1 Understanding Quotes

```bash
cat > quotes.sh << 'EOF'
#!/bin/bash

NAME="Alice"
COUNT=5

# Double quotes: allow variable expansion
echo "Hello, $NAME! Count: $COUNT"

# Single quotes: literal string (no expansion)
echo 'Hello, $NAME! Count: $COUNT'

# No quotes: word splitting occurs
FILES="file1 file2 file3"
echo Without quotes: $FILES
echo "With quotes: $FILES"

# Command substitution in double quotes
echo "Current date: $(date)"
echo 'Current date: $(date)'

# Escaping special characters
echo "Price: \$19.99"
echo "Newline:\nTab:\t"
echo -e "With -e flag Newline:\nTab:\t"
EOF

chmod +x quotes.sh
./quotes.sh
```

### 6.2 Word Splitting

```bash
cat > word-splitting.sh << 'EOF'
#!/bin/bash

# Demonstrate word splitting danger
FILES="file one.txt file two.txt file three.txt"

# Wrong: word splitting occurs
echo "Without quotes:"
for file in $FILES; do
    echo "  - $file"
done

# Correct: preserve spaces
echo "With quotes:"
for file in "$FILES"; do
    echo "  - $file"
done

# Working with arrays
ARRAY=("file one.txt" "file two.txt" "file three.txt")
echo "Array elements:"
for file in "${ARRAY[@]}"; do
    echo "  - $file"
done
EOF

chmod +x word-splitting.sh
./word-splitting.sh
```

## Challenge Exercises

### Challenge 1: System Information Reporter

Create a script that collects and displays system information:

**Task:**
1. Get hostname, username, uptime
2. Calculate memory usage percentage
3. Show disk usage of home directory
4. Count running processes
5. Format output nicely

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# sys-info.sh

echo "======================================"
echo "    SYSTEM INFORMATION REPORT"
echo "======================================"
echo ""

# Basic info
echo "Hostname: $(hostname)"
echo "Username: $(whoami)"
echo "Uptime: $(uptime -p)"
echo "Kernel: $(uname -r)"
echo ""

# Memory info
TOTAL_MEM=$(free -m | awk '/^Mem:/ {print $2}')
USED_MEM=$(free -m | awk '/^Mem:/ {print $3}')
MEM_PERCENT=$(( USED_MEM * 100 / TOTAL_MEM ))

echo "Memory Usage: ${USED_MEM}MB / ${TOTAL_MEM}MB (${MEM_PERCENT}%)"
echo ""

# Disk info
DISK_USAGE=$(df -h "$HOME" | tail -1 | awk '{print $5}')
DISK_AVAIL=$(df -h "$HOME" | tail -1 | awk '{print $4}')
echo "Home Disk Usage: $DISK_USAGE (Available: $DISK_AVAIL)"
echo ""

# Process info
PROC_COUNT=$(ps aux | wc -l)
PROC_USER=$(ps -u "$USER" | wc -l)
echo "Total Processes: $PROC_COUNT"
echo "Your Processes: $PROC_USER"
echo ""

# Top CPU processes
echo "Top 5 CPU Processes:"
ps aux --sort=-%cpu | head -6 | tail -5 | awk '{printf "  %s: %.1f%%\n", $11, $3}'
echo ""

echo "======================================"
echo "Report generated: $(date)"
echo "======================================"
```
</details>

### Challenge 2: Interactive Calculator

Build a calculator that handles user input:

**Task:**
1. Read two numbers and an operator
2. Perform calculation
3. Handle errors (division by zero, invalid input)
4. Allow repeated calculations
5. Format output with 2 decimal places

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# calculator.sh

while true; do
    echo ""
    echo "=== Simple Calculator ==="
    
    # Get first number
    read -p "Enter first number (or 'q' to quit): " num1
    [ "$num1" = "q" ] && break
    
    # Validate first number
    if ! [[ "$num1" =~ ^-?[0-9]+\.?[0-9]*$ ]]; then
        echo "Error: Invalid number"
        continue
    fi
    
    # Get operator
    read -p "Enter operator (+, -, *, /): " op
    
    # Validate operator
    if ! [[ "$op" =~ ^[\+\-\*/]$ ]]; then
        echo "Error: Invalid operator"
        continue
    fi
    
    # Get second number
    read -p "Enter second number: " num2
    
    # Validate second number
    if ! [[ "$num2" =~ ^-?[0-9]+\.?[0-9]*$ ]]; then
        echo "Error: Invalid number"
        continue
    fi
    
    # Perform calculation
    case "$op" in
        +)
            result=$(echo "$num1 + $num2" | bc)
            ;;
        -)
            result=$(echo "$num1 - $num2" | bc)
            ;;
        \*)
            result=$(echo "$num1 * $num2" | bc)
            ;;
        /)
            if [ "$num2" = "0" ] || [ "$num2" = "0.0" ]; then
                echo "Error: Division by zero"
                continue
            fi
            result=$(echo "scale=2; $num1 / $num2" | bc)
            ;;
    esac
    
    echo "Result: $num1 $op $num2 = $result"
done

echo "Goodbye!"
```
</details>

### Challenge 3: Log File Analyzer

Create a script that analyzes log files:

**Task:**
1. Accept log file as argument
2. Count total lines, error lines, warning lines
3. Extract date range
4. Show top 10 most common errors
5. Generate summary report

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# log-analyzer.sh

# Check arguments
if [ $# -eq 0 ]; then
    echo "Usage: $0 <logfile>"
    exit 1
fi

LOGFILE="$1"

# Check if file exists
if [ ! -f "$LOGFILE" ]; then
    echo "Error: File '$LOGFILE' not found"
    exit 1
fi

# Get filename without path
FILENAME="${LOGFILE##*/}"

echo "========================================"
echo "    LOG FILE ANALYSIS: $FILENAME"
echo "========================================"
echo ""

# Total lines
TOTAL_LINES=$(wc -l < "$LOGFILE")
echo "Total Lines: $TOTAL_LINES"

# Count errors and warnings
ERROR_COUNT=$(grep -ci "error" "$LOGFILE" || echo "0")
WARNING_COUNT=$(grep -ci "warning" "$LOGFILE" || echo "0")
echo "Errors: $ERROR_COUNT"
echo "Warnings: $WARNING_COUNT"
echo ""

# Date range (assuming format includes date)
FIRST_DATE=$(head -1 "$LOGFILE" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)
LAST_DATE=$(tail -1 "$LOGFILE" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | tail -1)

if [ -n "$FIRST_DATE" ] && [ -n "$LAST_DATE" ]; then
    echo "Date Range: $FIRST_DATE to $LAST_DATE"
    echo ""
fi

# Top error messages
if [ "$ERROR_COUNT" -gt 0 ]; then
    echo "Top 10 Error Messages:"
    grep -i "error" "$LOGFILE" | \
        sed 's/^.*\(error.*\)$/\1/I' | \
        sort | uniq -c | sort -rn | head -10 | \
        awk '{$1=$1; print "  " $0}'
fi

echo ""
echo "========================================"
echo "Analysis complete: $(date)"
echo "========================================"
```

Sample usage:
```bash
# Create a sample log file
cat > sample.log << 'LOG'
2024-01-01 10:00:00 INFO: Application started
2024-01-01 10:05:23 ERROR: Connection timeout
2024-01-01 10:10:45 WARNING: High memory usage
2024-01-01 10:15:12 ERROR: Connection timeout
2024-01-01 10:20:33 ERROR: Database error
2024-01-01 10:25:01 INFO: Process completed
2024-01-01 10:30:23 ERROR: Connection timeout
LOG

chmod +x log-analyzer.sh
./log-analyzer.sh sample.log
rm sample.log
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create and use variables in scripts
- [ ] Read user input with `read` command
- [ ] Access positional parameters ($1, $2, etc.)
- [ ] Use special variables ($#, $@, $?, $$)
- [ ] Perform command substitution with $()
- [ ] Use parameter expansion for defaults and string manipulation
- [ ] Work with environment variables
- [ ] Export variables to child processes
- [ ] Understand the difference between single and double quotes
- [ ] Handle word splitting correctly
- [ ] Extract substrings and replace text in variables
- [ ] Create interactive scripts that validate input

## Quick Reference

```bash
# Variables
NAME="value"                    # Create variable
echo "$NAME"                    # Use variable
echo "${NAME}"                  # Use variable (safer)

# Reading input
read var                        # Read into variable
read -p "Prompt: " var         # Read with prompt
read -sp "Password: " var      # Read hidden

# Positional parameters
$0, $1, $2                     # Script name and arguments
$#                             # Number of arguments
$@                             # All arguments (array)
$*                             # All arguments (string)
$$                             # Current PID
$?                             # Last exit status

# Command substitution
VAR=$(command)                 # Capture command output
VAR=`command`                  # Old syntax (discouraged)

# Parameter expansion
${VAR:-default}                # Use default if unset
${VAR:=default}                # Assign default if unset
${#VAR}                        # Length of variable
${VAR%pattern}                 # Remove from end
${VAR#pattern}                 # Remove from beginning
${VAR/old/new}                 # Replace first occurrence
${VAR//old/new}                # Replace all occurrences
${VAR:position:length}         #Substring extraction

# Environment
export VAR="value"             # Export variable
unset VAR                      # Remove variable
env                            # Show all variables
```

## Cleanup

```bash
# Remove all scripts created
rm -f variables-demo.sh variable-rules.sh read-input.sh
rm -f params.sh arg-handler.sh exit-status.sh
rm -f command-sub.sh backup-script.sh process-sub.sh
rm -f param-expansion.sh string-replace.sh file-renamer.sh
rm -f environment.sh export-demo.sh path-demo.sh
rm -f quotes.sh word-splitting.sh
rm -f sys-info.sh calculator.sh log-analyzer.sh

# Remove any test files or directories
rm -rf ~/backups
```

## Additional Resources

- `man bash` - Section on EXPANSION
- [Bash Parameter Expansion Guide](https://www.gnu.org/software/bash/manual/bash.html#Shell-Parameter-Expansion)
- Advanced Bash-Scripting Guide - Variables chapter
- Understanding quoting and escaping in shell scripts

---

**Next Lab:** [Lab 03: Control Flow and Conditionals](lab03-control-flow.md)
