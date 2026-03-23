# Lab 1: Your First Shell Scripts

## Objective
Write and execute basic bash scripts, understanding script structure and execution.

## Prerequisites
- Completion of Module 01 (Linux Basics)
- Text editor familiarity (vim, nano, or gedit)

## Estimated Time
45 minutes

---

## Part 1: Hello World Script

### Exercise 1.1: Create Your First Script

```bash
# Create a scripts directory
mkdir -p ~/scripts
cd ~/scripts

# Create your first script
cat > hello.sh << 'EOF'
#!/bin/bash

# My first bash script
echo "Hello, World!"
echo "Today is $(date)"
echo "Current user: $USER"
echo "Home directory: $HOME"
EOF

# View the script
cat hello.sh
```

### Exercise 1.2: Make It Executable

```bash
# Check current permissions
ls -l hello.sh

# Make it executable
chmod +x hello.sh

# Check permissions again
ls -l hello.sh

# Run the script
./hello.sh
```

**Expected Output:**
```
Hello, World!
Today is Tue Mar 11 10:30:45 PST 2026
Current user: yourname
Home directory: /home/yourname
```

**Questions:**
1. What does `#!/bin/bash` do? _______________________
2. Why do we need `chmod +x`? _______________________
3. Why `./` before the script name? _______________________

---

## Part 2: Variables and Input

### Exercise 2.1: Using Variables

```bash
cat > variables.sh << 'EOF'
#!/bin/bash

# Variable assignment (no spaces around =)
name="Alice"
age=25
city="San Francisco"

# Using variables
echo "Name: $name"
echo "Age: $age"
echo "City: $city"

# Command substitution
current_date=$(date +%Y-%m-%d)
file_count=$(ls | wc -l)

echo "Date: $current_date"
echo "Files in directory: $file_count"

# Arithmetic
total=$((10 + 20))
result=$((5 * 6))

echo "Total: $total"
echo "Result: $result"
EOF

chmod +x variables.sh
./variables.sh
```

### Exercise 2.2: User Input

```bash
cat > input.sh << 'EOF'
#!/bin/bash

# Read user input
echo "What is your name?"
read name

echo "How old are you?"
read age

echo "What city do you live in?"
read city

# Display results
echo ""
echo "=== Your Information ==="
echo "Name: $name"
echo "Age: $age"
echo "City: $city"
EOF

chmod +x input.sh
./input.sh
```

**Task:** Modify the script to:
- Ask for favorite color
- Display all information in a formatted box

---

## Part 3: Conditionals

### Exercise 3.1: If Statements

```bash
cat > check_age.sh << 'EOF'
#!/bin/bash

echo "Enter your age:"
read age

if [ $age -lt 18 ]; then
    echo "You are a minor."
elif [ $age -lt 65 ]; then
    echo "You are an adult."
else
    echo "You are a senior."
fi
EOF

chmod +x check_age.sh
./check_age.sh
```

### Exercise 3.2: File Checks

```bash
cat > file_check.sh << 'EOF'
#!/bin/bash

filename=$1

if [ -z "$filename" ]; then
    echo "Usage: $0 <filename>"
    exit 1
fi

if [ -e "$filename" ]; then
    echo "File exists!"
    
    if [ -f "$filename" ]; then
        echo "It's a regular file"
    elif [ -d "$filename" ]; then
        echo "It's a directory"
    fi
    
    if [ -r "$filename" ]; then
        echo "File is readable"
    fi
    
    if [ -w "$filename" ]; then
        echo "File is writable"
    fi
    
    if [ -x "$filename" ]; then
        echo "File is executable"
    fi
else
    echo "File does not exist!"
fi
EOF

chmod +x file_check.sh

# Test it
./file_check.sh /etc/passwd
./file_check.sh nonexistent.txt
```

---

## Part 4: Loops

### Exercise 4.1: For Loops

```bash
cat > for_loop.sh << 'EOF'
#!/bin/bash

# Loop over a list
echo "Fruits:"
for fruit in apple banana orange grape; do
    echo "  - $fruit"
done

echo ""
echo "Numbers 1-5:"
for i in {1..5}; do
    echo "Number: $i"
done

echo ""
echo "Even numbers 0-10:"
for i in {0..10..2}; do
    echo $i
done

echo ""
echo "Files in current directory:"
for file in *; do
    if [ -f "$file" ]; then
        echo "  File: $file"
    fi
done
EOF

chmod +x for_loop.sh
./for_loop.sh
```

### Exercise 4.2: While Loops

```bash
cat > while_loop.sh << 'EOF'
#!/bin/bash

# Count to 5
counter=1
while [ $counter -le 5 ]; do
    echo "Count: $counter"
    ((counter++))
done

echo ""

# Read file line by line
echo "Contents of /etc/os-release:"
while IFS= read -r line; do
    echo "  $line"
done < /etc/os-release
EOF

chmod +x while_loop.sh
./while_loop.sh
```

---

## Part 5: Functions

### Exercise 5.1: Basic Functions

```bash
cat > functions.sh << 'EOF'
#!/bin/bash

# Function to greet user
greet() {
    local name=$1
    echo "Hello, $name! Welcome to bash scripting."
}

# Function to add two numbers
add() {
    local num1=$1
    local num2=$2
    local sum=$((num1 + num2))
    echo $sum
}

# Function to check if file exists
file_exists() {
    if [ -f "$1" ]; then
        return 0
    else
        return 1
    fi
}

# Use the functions
greet "Alice"
greet "Bob"

result=$(add 10 20)
echo "10 + 20 = $result"

if file_exists "/etc/passwd"; then
    echo "/etc/passwd exists"
fi

if file_exists "nonexistent.txt"; then
    echo "File exists"
else
    echo "File does not exist"
fi
EOF

chmod +x functions.sh
./functions.sh
```

---

## Part 6: Practical Scripts

### Exercise 6.1: System Information Script

```bash
cat > sysinfo.sh << 'EOF'
#!/bin/bash

echo "================================"
echo "   System Information Report"
echo "================================"
echo ""

echo "Hostname: $(hostname)"
echo "OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'=' -f2 | tr -d '"')"
echo "Kernel: $(uname -r)"
echo "Uptime: $(uptime -p)"
echo ""

echo "CPU Info:"
echo "  Model: $(lscpu | grep 'Model name' | cut -d':' -f2 | xargs)"
echo "  Cores: $(nproc)"
echo ""

echo "Memory:"
free -h | grep Mem | awk '{print "  Total: " $2 "\n  Used: " $3 "\n  Free: " $4}'
echo ""

echo "Disk Usage:"
df -h / | awk 'NR==2 {print "  Total: " $2 "\n  Used: " $3 "\n  Available: " $4 "\n  Use%: " $5}'
echo ""

echo "Current User: $USER"
echo "Shell: $SHELL"
echo "Current Directory: $PWD"
echo ""

echo "Network Interfaces:"
ip -br addr | grep UP
echo ""

echo "================================"
echo "Report generated: $(date)"
echo "================================"
EOF

chmod +x sysinfo.sh
./sysinfo.sh
```

### Exercise 6.2: Backup Script

```bash
cat > backup.sh << 'EOF'
#!/bin/bash

# Configuration
SOURCE_DIR="$HOME/documents"
BACKUP_DIR="$HOME/backups"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="backup_$DATE.tar.gz"

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

# Check if source directory exists
if [ ! -d "$SOURCE_DIR" ]; then
    echo "Error: Source directory $SOURCE_DIR does not exist"
    exit 1
fi

echo "Starting backup..."
echo "Source: $SOURCE_DIR"
echo "Destination: $BACKUP_DIR/$BACKUP_FILE"

# Create backup
tar -czf "$BACKUP_DIR/$BACKUP_FILE" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")" 2>/dev/null

if [ $? -eq 0 ]; then
    echo "Backup successful!"
    echo "Backup file: $BACKUP_FILE"
    echo "Size: $(du -h "$BACKUP_DIR/$BACKUP_FILE" | cut -f1)"
else
    echo "Backup failed!"
    exit 1
fi

# Keep only last 5 backups
echo "Cleaning old backups..."
cd "$BACKUP_DIR"
ls -t backup_*.tar.gz | tail -n +6 | xargs -r rm
echo "Kept last 5 backups"

echo "Backup complete!"
EOF

chmod +x backup.sh

# Test it (create test directory first)
mkdir -p ~/documents
echo "test file" > ~/documents/test.txt
./backup.sh
```

### Exercise 6.3: File Organizer

```bash
cat > organize_files.sh << 'EOF'
#!/bin/bash

# Organize files by extension

TARGET_DIR="${1:-.}"  # Use argument or current directory

if [ ! -d "$TARGET_DIR" ]; then
    echo "Error: $TARGET_DIR is not a directory"
    exit 1
fi

cd "$TARGET_DIR" || exit 1

echo "Organizing files in: $TARGET_DIR"

# Create directories for different file types
mkdir -p Documents Images Videos Audio Archives Code

# Move files based on extension
for file in *; do
    if [ -f "$file" ]; then
        case "${file##*.}" in
            txt|doc|docx|pdf|odt)
                mv "$file" Documents/
                echo "Moved $file to Documents/"
                ;;
            jpg|jpeg|png|gif|bmp|svg)
                mv "$file" Images/
                echo "Moved $file to Images/"
                ;;
            mp4|avi|mkv|mov|flv)
                mv "$file" Videos/
                echo "Moved $file to Videos/"
                ;;
            mp3|wav|flac|aac)
                mv "$file" Audio/
                echo "Moved $file to Audio/"
                ;;
            zip|tar|gz|bz2|rar|7z)
                mv "$file" Archives/
                echo "Moved $file to Archives/"
                ;;
            py|sh|c|cpp|java|js|html|css)
                mv "$file" Code/
                echo "Moved $file to Code/"
                ;;
        esac
    fi
done

echo "Organization complete!"
EOF

chmod +x organize_files.sh

# Test with sample files
mkdir -p ~/test_organize
cd ~/test_organize
touch test.txt photo.jpg video.mp4 song.mp3 script.sh archive.zip
../scripts/organize_files.sh .
ls -R
```

---

## Challenge Exercises

### Challenge 1: Calculator Script

Create a script that:
- Takes two numbers and an operation (+, -, *, /)
- Performs the calculation
- Displays the result

Example usage:
```bash
./calc.sh 10 + 5
# Output: 10 + 5 = 15
```

<details>
<summary>Solution</summary>

```bash
cat > calc.sh << 'EOF'
#!/bin/bash

if [ $# -ne 3 ]; then
    echo "Usage: $0 <num1> <operator> <num2>"
    echo "Operators: + - * /"
    exit 1
fi

num1=$1
op=$2
num2=$3

case $op in
    +)
        result=$((num1 + num2))
        ;;
    -)
        result=$((num1 - num2))
        ;;
    \*)
        result=$((num1 * num2))
        ;;
    /)
        if [ $num2 -eq 0 ]; then
            echo "Error: Division by zero"
            exit 1
        fi
        result=$((num1 / num2))
        ;;
    *)
        echo "Error: Invalid operator"
        exit 1
        ;;
esac

echo "$num1 $op $num2 = $result"
EOF

chmod +x calc.sh
```
</details>

### Challenge 2: User Menu

Create an interactive menu script with options:
1. Show system info
2. List files
3. Show disk usage
4. Exit

<details>
<summary>Solution</summary>

```bash
cat > menu.sh << 'EOF'
#!/bin/bash

while true; do
    echo ""
    echo "=== Main Menu ==="
    echo "1. Show system info"
    echo "2. List files"
    echo "3. Show disk usage"
    echo "4. Exit"
    echo ""
    read -p "Choose an option [1-4]: " choice
    
    case $choice in
        1)
            echo "Hostname: $(hostname)"
            echo "Uptime: $(uptime -p)"
            ;;
        2)
            ls -lh
            ;;
        3)
            df -h
            ;;
        4)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            echo "Invalid option"
            ;;
    esac
done
EOF

chmod +x menu.sh
```
</details>

### Challenge 3: Log Monitor

Create a script that:
- Monitors a log file for new entries
- Highlights errors in red
- Saves errors to a separate file

---

## Best Practices Checklist

- [ ] Always use `#!/bin/bash` shebang
- [ ] Quote variables: `"$var"` not `$var`
- [ ] Check if commands succeeded with `$?`
- [ ] Use meaningful variable names
- [ ] Add comments explaining complex logic
- [ ] Validate user input
- [ ] Handle errors appropriately
- [ ] Use `local` for function variables
- [ ] Test scripts before deployment

---

## Debugging Tips

```bash
# Run script with debugging
bash -x script.sh

# Add debugging to script
#!/bin/bash
set -x  # Enable debugging
# ... your code ...
set +x  # Disable debugging

# Check for syntax errors
bash -n script.sh

# Use shellcheck (if available)
shellcheck script.sh
```

---

## Cleanup

```bash
# Remove test files
rm -rf ~/scripts ~/test_organize ~/backups ~/documents

# Verify
ls ~ | grep -E "scripts|test_organize|backups"
# Should return nothing
```

---

## Next Steps

Proceed to **Lab 2: Text Processing with sed, awk, and grep** for advanced text manipulation.

---

**Congratulations! You've completed Lab 1: Your First Shell Scripts!** 🎉
