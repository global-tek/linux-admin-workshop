# Bash Scripting Cheatsheet

## Script Basics

### Shebang and Basics

```bash
#!/bin/bash
# This is a comment

# Make script executable
chmod +x script.sh

# Run script
./script.sh
bash script.sh
source script.sh              # Run in current shell
. script.sh                   # Same as source
```

### Variables

```bash
# Define variable (no spaces around =)
name="John"
age=30
readonly PI=3.14159          # Constant

# Use variable
echo $name
echo ${name}                 # Preferred
echo "Hello, $name"

# Command substitution
current_date=$(date)
files=`ls`                   # Old style

# Arithmetic
result=$((5 + 3))
result=$((5 * 3))
result=$((10 / 3))           # Integer division
result=$((10 % 3))           # Modulo

# Increment/Decrement
((i++))
((i--))
((i += 5))
```

### Special Variables

| Variable | Description |
|----------|-------------|
| `$0` | Script name |
| `$1, $2, ...` | Positional parameters |
| `$#` | Number of arguments |
| `$@` | All arguments (as separate) |
| `$*` | All arguments (as single string) |
| `$?` | Exit status of last command |
| `$$` | Current process ID |
| `$!` | PID of last background command |

```bash
#!/bin/bash
echo "Script: $0"
echo "First arg: $1"
echo "All args: $@"
echo "Number of args: $#"
```

## Conditionals

### If Statement

```bash
# Basic if
if [ condition ]; then
    commands
fi

# If-else
if [ condition ]; then
    commands
else
    commands
fi

# If-elif-else
if [ condition1 ]; then
    commands
elif [ condition2 ]; then
    commands
else
    commands
fi

# Modern syntax [[  ]]
if [[ condition ]]; then
    commands
fi
```

### Test Operators

#### String Comparison

```bash
if [ "$a" = "$b" ]; then        # Equal
if [ "$a" != "$b" ]; then       # Not equal
if [ -z "$str" ]; then          # Empty string
if [ -n "$str" ]; then          # Not empty string
if [[ "$str" =~ regex ]]; then  # Regex match
```

#### Numeric Comparison

```bash
if [ $a -eq $b ]; then          # Equal
if [ $a -ne $b ]; then          # Not equal
if [ $a -gt $b ]; then          # Greater than
if [ $a -ge $b ]; then          # Greater or equal
if [ $a -lt $b ]; then          # Less than
if [ $a -le $b ]; then          # Less or equal
```

#### File Tests

```bash
if [ -e file ]; then            # Exists
if [ -f file ]; then            # Is regular file
if [ -d dir ]; then             # Is directory
if [ -r file ]; then            # Readable
if [ -w file ]; then            # Writable
if [ -x file ]; then            # Executable
if [ -s file ]; then            # Not empty
if [ -L file ]; then            # Is symbolic link
if [ file1 -nt file2 ]; then   # file1 newer than file2
if [ file1 -ot file2 ]; then   # file1 older than file2
```

#### Logical Operators

```bash
if [ cond1 ] && [ cond2 ]; then     # AND (separate tests)
if [ cond1 -a cond2 ]; then         # AND (single test)
if [ cond1 ] || [ cond2 ]; then     # OR (separate tests)
if [ cond1 -o cond2 ]; then         # OR (single test)
if [ ! cond ]; then                 # NOT

# Modern [[ ]] syntax
if [[ cond1 && cond2 ]]; then       # AND
if [[ cond1 || cond2 ]]; then       # OR
if [[ ! cond ]]; then               # NOT
```

### Case Statement

```bash
case $variable in
    pattern1)
        commands
        ;;
    pattern2|pattern3)
        commands
        ;;
    *)
        default commands
        ;;
esac

# Example
case $1 in
    start)
        echo "Starting..."
        ;;
    stop)
        echo "Stopping..."
        ;;
    restart)
        echo "Restarting..."
        ;;
    *)
        echo "Usage: $0 {start|stop|restart}"
        exit 1
        ;;
esac
```

## Loops

### For Loop

```bash
# Iterate over list
for item in item1 item2 item3; do
    echo $item
done

# Iterate over range
for i in {1..10}; do
    echo $i
done

for i in {0..100..10}; do       # Step by 10
    echo $i
done

# C-style for loop
for ((i=1; i<=10; i++)); do
    echo $i
done

# Iterate over files
for file in *.txt; do
    echo "Processing $file"
done

# Iterate over command output
for user in $(cat users.txt); do
    echo "User: $user"
done
```

### While Loop

```bash
while [ condition ]; do
    commands
done

# Example
counter=1
while [ $counter -le 10 ]; do
    echo $counter
    ((counter++))
done

# Read file line by line
while IFS= read -r line; do
    echo "$line"
done < file.txt

# Infinite loop
while true; do
    commands
    sleep 1
done
```

### Until Loop

```bash
until [ condition ]; do
    commands
done

# Example
counter=1
until [ $counter -gt 10 ]; do
    echo $counter
    ((counter++))
done
```

### Loop Control

```bash
break           # Exit loop
continue        # Skip to next iteration

# Example
for i in {1..10}; do
    if [ $i -eq 5 ]; then
        continue    # Skip 5
    fi
    if [ $i -eq 8 ]; then
        break       # Stop at 8
    fi
    echo $i
done
```

## Functions

### Define Function

```bash
# Method 1
function_name() {
    commands
}

# Method 2
function function_name {
    commands
}

# With parameters
greet() {
    echo "Hello, $1!"
}

# Return value (0-255)
add() {
    return $(($1 + $2))
}

# Return via echo (better for non-numeric)
get_name() {
    echo "John Doe"
}

# Use function
greet "Alice"
result=$(get_name)

# Local variables
my_function() {
    local var="Local"
    global_var="Global"
}
```

## Input/Output

### Read Input

```bash
# Read user input
read -p "Enter name: " name
echo "Hello, $name"

# Read without echo (passwords)
read -sp "Password: " password

# Read with timeout
read -t 5 -p "Quick! " answer

# Read single character
read -n 1 -p "Continue? (y/n) " answer
```

### Output

```bash
# Echo
echo "Hello, World!"
echo -n "No newline"
echo -e "Line1\nLine2"          # Interpret escape sequences

# Printf (formatted output)
printf "Name: %s, Age: %d\n" $name $age
printf "%-10s %-5d\n" "John" 30
```

### Redirection

```bash
# Output redirection
command > file              # Overwrite
command >> file             # Append
command 2> file             # Redirect stderr
command 2>&1                # Redirect stderr to stdout
command &> file             # Redirect both stdout and stderr
command > /dev/null 2>&1    # Discard all output

# Input redirection
command < file              # Input from file
command << EOF              # Here document
line 1
line 2
EOF

# Pipe
command1 | command2         # Pipe stdout
command1 2>&1 | command2    # Pipe stdout and stderr
```

## Arrays

```bash
# Define array
arr=("item1" "item2" "item3")
arr[0]="item1"

# Access elements
echo ${arr[0]}              # First element
echo ${arr[@]}              # All elements
echo ${arr[*]}              # All elements (as string)
echo ${#arr[@]}             # Array length

# Iterate over array
for item in "${arr[@]}"; do
    echo $item
done

# Add element
arr+=("item4")

# Associative array (Bash 4+)
declare -A assoc_arr
assoc_arr[key1]="value1"
assoc_arr[key2]="value2"
echo ${assoc_arr[key1]}
```

## String Operations

```bash
string="Hello, World!"

# Length
${#string}                  # 13

# Substring
${string:7}                 # "World!"
${string:0:5}               # "Hello"
${string: -6}               # "World!" (from end)

# Replace
${string/World/Universe}    # Replace first
${string//o/0}              # Replace all
${string/o/}                # Delete first 'o'

# Case conversion
${string^^}                 # UPPERCASE
${string,,}                 # lowercase
${string^}                  # Capitalize first
${string,}                  # Lowercase first

# Default values  
${var:-default}             # Use default if unset
${var:=default}             # Set and use default if unset
${var:+alternative}         # Use alternative if set

# Remove pattern
${string#pattern}           # Remove shortest match from beginning
${string##pattern}          # Remove longest match from beginning
${string%pattern}           # Remove shortest match from end
${string%%pattern}          # Remove longest match from end

# Example: Get filename without extension
filename="/path/to/file.txt"
${filename%.txt}            # "/path/to/file"
${filename##*/}             # "file.txt"
```

## Error Handling

```bash
# Exit on error
set -e                      # Exit on any error
set -u                      # Exit on undefined variable
set -o pipefail             # Exit on pipe errors
set -x                      # Debug mode (print commands)

# Combined
set -euxo pipefail

# Trap errors
trap 'error_handler $? $LINENO' ERR

error_handler() {
    echo "Error $1 occurred on line $2"
    exit $1
}

# Trap signals
trap 'cleanup' EXIT
trap 'echo "Interrupted"' INT TERM

cleanup() {
    echo "Cleaning up..."
    rm -f temp_file
}

# Check command success
if command; then
    echo "Success"
else
    echo "Failed"
    exit 1
fi

# Or
command || { echo "Failed"; exit 1; }
command && echo "Success"
```

## Practical Examples

### Argument Parsing

```bash
#!/bin/bash

usage() {
    echo "Usage: $0 [-h] [-v] [-f file] arg1"
    exit 1
}

verbose=0
file=""

while getopts "hvf:" opt; do
    case $opt in
        h)
            usage
            ;;
        v)
            verbose=1
            ;;
        f)
            file=$OPTARG
            ;;
        \?)
            usage
            ;;
    esac
done

shift $((OPTIND-1))

if [ $# -eq 0 ]; then
    usage
fi

arg1=$1
```

### Progress Bar

```bash
progress_bar() {
    local current=$1
    local total=$2
    local width=50
    local percent=$((current * 100 / total))
    local completed=$((width * current / total))
    
    printf "\r["
    printf "%${completed}s" | tr ' ' '='
    printf "%$((width-completed))s" | tr ' ' '-'
    printf "] %3d%%" $percent
}

for i in {1..100}; do
    progress_bar $i 100
    sleep 0.05
done
echo
```

### Logging Function

```bash
#!/bin/bash

LOG_FILE="/var/log/script.log"
LOG_LEVEL="INFO"

log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

log INFO "Script started"
log ERROR "An error occurred"
log DEBUG "Debug information"
```

### Parallel Processing

```bash
#!/bin/bash

process_file() {
    local file=$1
    # Process file
    echo "Processing $file"
    sleep 1
}

export -f process_file

# Process files in parallel (max 4 at a time)
find . -name "*.txt" | xargs -n 1 -P 4 -I {} bash -c 'process_file "$@"' _ {}
```

## Best Practices

1. **Always quote variables**: `"$var"` not `$var`
2. **Use `[[ ]]` over `[ ]`** for conditions
3. **Check if file exists** before operations
4. **Use meaningful variable names**
5. **Add comments** for complex logic
6. **Check exit codes**: use `$?` or `&&`/`||`
7. **Use `local` for function variables**
8. **Validate input** and arguments
9. **Handle errors** with traps
10. **Use `shellcheck`** to lint scripts

## Common Pitfalls

```bash
# WRONG - unquoted variables
if [ $var = "value" ]; then

# RIGHT
if [ "$var" = "value" ]; then

# WRONG - word splitting
for file in $(ls *.txt); do

# RIGHT
for file in *.txt; do

# WRONG - not checking errors
cp source dest
rm source

# RIGHT
cp source dest || exit 1
rm source || { echo "Failed to remove"; exit 1; }
```

---

**Remember**: Test your scripts thoroughly and use `shellcheck` for static analysis!
