# Lab 4: Pipes, Redirection, and Command Chaining

## Objective
Master the art of combining commands using pipes, redirections, and process substitution to build powerful command-line workflows.

## Prerequisites
- Completion of Labs 1-3
- Understanding of basic Linux commands

## Estimated Time
45 minutes

---

## Part 1: Understanding Standard Streams

### Exercise 1.1: The Three Standard Streams

```bash
# Setup environment
mkdir -p ~/workshop/lab04
cd ~/workshop/lab04

# Demonstration of stdin (0), stdout (1), stderr (2)
# Most commands read from stdin and write to stdout

# stdout example
echo "This goes to stdout"

# stderr example
ls nonexistent_file 2>&1

# Create a test command that outputs to both
cat > test_streams.sh << 'EOF'
#!/bin/bash
echo "This is stdout"
echo "This is stderr" >&2
EOF

chmod +x test_streams.sh
./test_streams.sh

# Redirect stdout only
./test_streams.sh > stdout.txt
cat stdout.txt

# You'll still see stderr on console
```

**Questions:**
1. What are the three standard streams? _______________________
2. Which stream is used for error messages? _______________________

---

## Part 2: Output Redirection

### Exercise 2.1: Basic Output Redirection

```bash
# Redirect stdout to file (overwrite)
echo "Hello, World!" > output.txt
cat output.txt

# Redirect stdout to file (append)
echo "Second line" >> output.txt
cat output.txt

# Redirect stderr to file
ls nonexistent_file 2> errors.txt
cat errors.txt

# Redirect both stdout and stderr to same file
ls -la /etc/passwd nonexistent_file > all_output.txt 2>&1
cat all_output.txt

# Modern syntax for redirecting both
ls -la /etc/passwd nonexistent_file &> combined.txt
cat combined.txt

# Discard output
ls -la / > /dev/null  # Silently discard stdout
ls nonexistent 2> /dev/null  # Silently discard stderr
ls -la / &> /dev/null  # Silently discard everything
```

### Exercise 2.2: Advanced Redirection

```bash
# Redirect to multiple files using tee
echo "Logged message" | tee log1.txt log2.txt log3.txt
cat log1.txt

# Append to multiple files
echo "Second message" | tee -a log1.txt log2.txt
cat log1.txt

# Redirect and view simultaneously
ls -la /etc | tee directory_list.txt | head -10

# Separate stdout and stderr
command_output() {
    echo "This is output"
    echo "This is error" >&2
}

command_output > stdout.log 2> stderr.log
cat stdout.log
cat stderr.log

# Swap stdout and stderr
command_output 3>&1 1>&2 2>&3 | cat > swapped.txt
```

---

## Part 3: Input Redirection

### Exercise 3.1: Reading from Files

```bash
# Create input file
cat > names.txt << 'EOF'
Alice
Bob
Charlie
David
Eve
EOF

# Use file as input
sort < names.txt

# Equivalent to
sort names.txt

# Combine input and output redirection
sort < names.txt > sorted_names.txt
cat sorted_names.txt

# Count lines from file
wc -l < names.txt
```

### Exercise 3.2: Here Documents and Here Strings

```bash
# Here document (multi-line input)
cat > welcome.txt << 'EOF'
Welcome to the Linux Workshop!
This is a multi-line message
created using a here document.
EOF

cat welcome.txt

# Here document with variable expansion
name="Alice"
cat > greeting.txt << EOF
Hello, $name!
Your home directory is: $HOME
Today is: $(date +%Y-%m-%d)
EOF

cat greeting.txt

# Here string (single line input)
grep "Alice" <<< "Alice Bob Charlie"

# Use here string with commands
tr 'a-z' 'A-Z' <<< "convert to uppercase"

# Calculate with bc
bc <<< "scale=2; 10/3"
```

---

## Part 4: Pipes

### Exercise 4.1: Basic Piping

```bash
# Simple pipe
ls -l | head -5

# Chain multiple commands
ls -la /etc | grep "conf" | wc -l

# Process output step by step
cat /etc/passwd | cut -d':' -f1 | sort | head -10

# Combine multiple filters
ps aux | grep "bash" | awk '{print $2, $11}'

# Count unique items
cat /etc/passwd | cut -d':' -f7 | sort | uniq | wc -l
```

### Exercise 4.2: Complex Pipelines

```bash
# Create sample data
cat > sales.txt << 'EOF'
2026-01-15,North,Widget,150
2026-01-15,South,Gadget,200
2026-01-16,North,Widget,175
2026-01-16,South,Widget,180
2026-01-17,North,Gadget,220
2026-01-17,South,Gadget,190
EOF

# Find total sales by region
cat sales.txt | cut -d',' -f2,4 | awk -F',' '{region[$1]+=$2} END {for (r in region) print r, region[r]}'

# Find average sale amount
cat sales.txt | cut -d',' -f4 | awk '{sum+=$1; count++} END {print "Average:", sum/count}'

# Group by product
cat sales.txt | cut -d',' -f3,4 | sort | awk -F',' '{product[$1]+=$2} END {for (p in product) print p, product[p]}'

# Find top selling day
cat sales.txt | cut -d',' -f1,4 | awk -F',' '{date[$1]+=$2} END {for (d in date) print d, date[d]}' | sort -t' ' -k2 -rn | head -1
```

### Exercise 4.3: Pipelines with Error Handling

```bash
# Only pipe stdout, stderr stays on console
ls -la /etc /nonexistent 2>&1 | grep "^d" | head -5

# Pipe stdout, redirect stderr to file
ls -la /etc /nonexistent 2> errors.log | grep "^d" | head -5

# Pipe both stdout and stderr
ls -la /etc /nonexistent 2>&1 | head -10

# Use pipefail to catch errors in pipeline
set -o pipefail
false | echo "This will succeed"
echo $?  # Shows error code from false

set +o pipefail  # Disable pipefail
```

---

## Part 5: Command Chaining

### Exercise 5.1: Sequential Execution

```bash
# Run commands sequentially (unconditional)
echo "First" ; echo "Second" ; echo "Third"

# Run on one line
date ; whoami ; pwd

# Multiline with semicolons
echo "Starting..." ; \
sleep 2 ; \
echo "Done!"
```

### Exercise 5.2: Conditional Execution

```bash
# AND operator (&&) - run second command only if first succeeds
mkdir testdir && cd testdir && echo "Success!" > file.txt

# Shows the directory was created and file was written
pwd
cat file.txt
cd ..

# If first command fails, stop
mkdir testdir && echo "This won't run because testdir exists"

# OR operator (||) - run second command only if first fails
ls nonexistent 2>/dev/null || echo "File not found!"

# Check if file exists, create if not
ls important.txt 2>/dev/null || echo "Creating file..." && touch important.txt

# Combining AND and OR
mkdir newdir && echo "Created" || echo "Failed to create"

rm -rf newdir
mkdir newdir && cd newdir && touch file.txt || echo "Something failed"
cd ..
```

### Exercise 5.3: Practical Command Chains

```bash
# Backup before modifying
cp config.txt config.txt.backup && sed -i 's/old/new/g' config.txt || echo "Backup failed!"

# Create directory, change to it, and create files
mkdir -p project/src && cd project/src && touch main.c utils.c

pwd
ls
cd ../..

# Clean up and recreate
rm -rf temp && mkdir temp && cd temp && \
  echo "File 1" > file1.txt && \
  echo "File 2" > file2.txt && \
  ls -l

cd ..

# Conditional workflow
test -f /etc/passwd && echo "System file exists" || echo "System file missing!"
```

---

## Part 6: Process Substitution

### Exercise 6.1: Introduction to Process Substitution

```bash
# Compare output of two commands
diff <(ls /bin) <(ls /usr/bin) | head -10

# Sort does not support comparing two files directly, but we can use process substitution
diff <(sort names.txt) <(echo -e "Alice\nBob\nCharlie")

# Use command output as file input
grep "Alice" <(cat names.txt)

# Multiple process substitutions
paste <(echo -e "1\n2\n3") <(echo -e "A\nB\nC")
```

### Exercise 6.2: Advanced Process Substitution

```bash
# Create test data
cat > file1.txt << 'EOF'
apple
banana
cherry
EOF

cat > file2.txt << 'EOF'
banana
cherry
date
EOF

# Find common lines
comm -12 <(sort file1.txt) <(sort file2.txt)

# Find lines only in file1
comm -23 <(sort file1.txt) <(sort file2.txt)

# Compare command outputs
diff <(ls -la /etc | head -5) <(ls -la /home | head -5)

# Multiple inputs to a command
cat <(echo "Header") <(cat sales.txt) <(echo "Footer")
```

---

## Part 7: Practical Workflows

### Exercise 7.1: Log Analysis Pipeline

```bash
# Create sample log
cat > app.log << 'EOF'
2026-03-11 10:00:00 INFO Server started
2026-03-11 10:00:15 INFO User login: alice
2026-03-11 10:01:00 WARN Low memory: 85%
2026-03-11 10:01:30 ERROR Database connection failed
2026-03-11 10:02:00 INFO Retry attempt 1
2026-03-11 10:02:05 ERROR Database connection failed
2026-03-11 10:03:00 INFO Database connected
2026-03-11 10:03:15 INFO User login: bob
2026-03-11 10:04:00 WARN High CPU: 90%
2026-03-11 10:05:00 ERROR Disk full
EOF

# Count errors
grep "ERROR" app.log | wc -l

# Find unique error messages
grep "ERROR" app.log | awk '{$1=$2=$3=""; print $0}' | sort -u

# Create error summary
echo "Error Summary:" > error_report.txt
echo "=============" >> error_report.txt
grep "ERROR" app.log | awk '{$1=$2=$3=""; print $0}' | sort | uniq -c | sort -rn >> error_report.txt
cat error_report.txt

# Find time range of errors
grep "ERROR" app.log | awk '{print $1, $2}' | sort | awk 'NR==1{first=$0} END{print "First error:", first, "\nLast error:", $0}'
```

### Exercise 7.2: Data Processing Pipeline

```bash
# Create CSV data
cat > products.csv << 'EOF'
ProductID,Name,Category,Price,Stock
1,Laptop,Electronics,999.99,50
2,Mouse,Accessories,29.99,200
3,Keyboard,Accessories,79.99,150
4,Monitor,Electronics,299.99,75
5,Webcam,Accessories,89.99,100
6,Headphones,Accessories,149.99,120
7,Tablet,Electronics,499.99,60
EOF

# Find products under $100
tail -n +2 products.csv | awk -F',' '$4 < 100 {print $2, "- $" $4}' | sort

# Calculate total inventory value
tail -n +2 products.csv | awk -F',' '{sum+=$4*$5} END {printf "Total Inventory Value: $%.2f\n", sum}'

# Group by category
echo "Products by Category:"
tail -n +2 products.csv | cut -d',' -f2,3 | sort -t',' -k2 | \
  awk -F',' '{category[$2]=category[$2] $1 ", "} END {for (c in category) print c":", substr(category[c], 1, length(category[c])-2)}'

# Export Electronics to separate file
echo "ProductID,Name,Category,Price,Stock" > electronics.csv
grep "Electronics" products.csv >> electronics.csv
cat electronics.csv
```

### Exercise 7.3: System Monitoring oneliner

```bash
# CPU and Memory usage
ps aux | awk '{cpu+=$3; mem+=$4} END {printf "CPU: %.2f%% | Memory: %.2f%%\n", cpu, mem}'

# Disk usage summary
df -h | grep "^/dev" | awk '{print $1, $5}' | sort -t'%' -k2 -rn

# Top 5 processes by memory
ps aux | sort -k4 -rn | head -6 | awk '{printf "%-20s %5s%%\n", $11, $4}'

# Network connections
ss -tuln | grep "LISTEN" | wc -l

# Combined system report
{
  echo "=== System Report ==="
  echo "Date: $(date)"
  echo "Uptime: $(uptime -p)"
  echo ""
  echo "Top Memory Processes:"
  ps aux | sort -k4 -rn | head -5 | awk '{printf "  %-20s %5s%%\n", $11, $4}'
  echo ""
  echo "Disk Usage:"
  df -h / | tail -1 | awk '{print "  Root: " $3 " used of " $2 " (" $5 ")"}'
} | tee system_report.txt
```

---

## Challenge Exercises

### Challenge 1: Build a Processing Pipeline

Process /etc/passwd to create a report showing:
- Total number of users
- Users with /bin/bash shell
- Users with UID < 1000 (system users)
- Users with UID >= 1000 (regular users)

<details>
<summary>Solution</summary>

```bash
{
  echo "=== User Account Report ==="
  echo "Total Users: $(wc -l < /etc/passwd)"
  echo "Bash Users: $(grep -c '/bin/bash$' /etc/passwd)"
  echo "System Users (UID<1000): $(awk -F: '$3<1000' /etc/passwd | wc -l)"
  echo "Regular Users (UID>=1000): $(awk -F: '$3>=1000 && $3!=65534' /etc/passwd | wc -l)"
  echo ""
  echo "Regular User List:"
  awk -F: '$3>=1000 && $3!=65534 {printf "  %-15s (UID: %s)\n", $1, $3}' /etc/passwd | sort
} | tee user_report.txt
```
</details>

### Challenge 2: Error Log Analyzer

Create a one-liner that:
1. Finds all ERROR lines in app.log
2. Extracts just the error message
3. Counts occurrences
4. Sorts by frequency
5. Saves to error_summary.txt

<details>
<summary>Solution</summary>

```bash
grep "ERROR" app.log | sed 's/^[^ ]* [^ ]* ERROR //' | sort | uniq -c | sort -rn | tee error_summary.txt
```
</details>

### Challenge 3: Data Transformation

Convert products.csv to a fixed-width format with aligned columns.

<details>
<summary>Solution</summary>

```bash
cat products.csv | awk -F',' '{printf "%-10s %-15s %-15s %10s %10s\n", $1, $2, $3, $4, $5}' | tee formatted_products.txt
```
</details>

---

## Verification Checklist

- [ ] Understand the three standard streams
- [ ] Redirected stdout, stderr, and both
- [ ] Used input redirection and here documents
- [ ] Created command pipelines
- [ ] Chained commands with &&, ||, and ;
- [ ] Used process substitution
- [ ] Built practical data processing workflows
- [ ] Created system monitoring one-liners
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# Redirection
command > file              # Redirect stdout (overwrite)
command >> file             # Redirect stdout (append)
command 2> file             # Redirect stderr
command &> file             # Redirect both stdout and stderr
command < file              # Redirect stdin
command | tee file          # Redirect and display

# Here documents
cat << EOF
multi-line
input
EOF

# Here strings
command <<< "single line input"

# Pipes
command1 | command2         # Pipe stdout of cmd1 to stdin of cmd2

# Command chaining
cmd1 ; cmd2                 # Run sequentially
cmd1 && cmd2                # Run cmd2 only if cmd1 succeeds
cmd1 || cmd2                # Run cmd2 only if cmd1 fails

# Process substitution
diff <(cmd1) <(cmd2)        # Use command output as file
```

---

## Cleanup

```bash
cd ~
rm -rf workshop/lab04

# Verify
ls workshop/ 2>/dev/null || echo "Lab 04 cleanup complete"
```

---

## Next Steps

Proceed to **Lab 5: Command Line Scavenger Hunt** for a fun challenge combining all your skills!

---

**Congratulations! You've completed Lab 4: Pipes, Redirection, and Command Chaining!** ⚡
