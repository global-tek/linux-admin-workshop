# Lab 5: Command Line Scavenger Hunt

## Objective
Apply all your Linux command-line skills in a fun, practical scavenger hunt that tests your ability to find information, manipulate data, and solve puzzles.

## Prerequisites
- Completion of Labs 1-4
- Confidence with navigation, text processing, and pipe lines

## Estimated Time
60-90 minutes

## 🎯 Challenge Format

Each challenge has:
- **Task**: What you need to accomplish
- **Hints**: Clues to help you (try solving without hints first!)
- **Points**: Difficulty rating (⭐ = easy, ⭐⭐⭐⭐⭐ = hard)
- **Solution**: Hidden answer (check after attempting)

Keep track of your answers in a file:
```bash
mkdir -p ~/workshop/scavenger_hunt
cd ~/workshop/scavenger_hunt
touch answers.txt
```

---

## 🔍 Part 1: System Information Hunt (20 points)

### Challenge 1.1: Who Am I? (⭐)

**Task**: Find your username and user ID.

**Answer format**:
```
Username: _______
User ID: _______
```

<details>
<summary>Hint</summary>

Commands: `whoami`, `id`
</details>

<details>
<summary>Solution</summary>

```bash
echo "Username: $(whoami)"
echo "User ID: $(id -u)"
```
</details>

---

### Challenge 1.2: System Identity (⭐⭐)

**Task**: Find the following system information:
- Hostname
- Kernel version
- Operating system name

<details>
<summary>Hint</summary>

Commands: `hostname`, `uname -r`, `cat /etc/os-release`
</details>

<details>
<summary>Solution</summary>

```bash
echo "Hostname: $(hostname)"
echo "Kernel: $(uname -r)"
echo "OS: $(grep PRETTY_NAME /etc/os-release | cut -d'"' -f2)"
```
</details>

---

### Challenge 1.3: Hardware Detective (⭐⭐)

**Task**: Determine:
- Number of CPU cores
- Total RAM (in GB)
- Current disk usage percentage for root partition

<details>
<summary>Hint</summary>

Commands: `nproc`, `free -h`, `df -h /`
</details>

<details>
<summary>Solution</summary>

```bash
echo "CPU Cores: $(nproc)"
echo "RAM: $(free -h | grep Mem | awk '{print $2}')"
echo "Disk Usage: $(df -h / | tail -1 | awk '{print $5}')"
```
</details>

---

### Challenge 1.4: Uptime Mystery (⭐⭐)

**Task**: How long has the system been running? Format your answer in days, hours, and minutes.

<details>
<summary>Hint</summary>

Command: `uptime -p`
</details>

<details>
<summary>Solution</summary>

```bash
uptime -p
```
</details>

---

## 🔍 Part 2: File System Exploration (25 points)

### Challenge 2.1: Hidden Treasure (⭐⭐)

**Task**: How many hidden files (starting with .) are in your home directory? (Non-recursive, current directory only)

<details>
<summary>Hint</summary>

Hidden files start with a dot. Use `ls -a` and count.
</details>

<details>
<summary>Solution</summary>

```bash
ls -a ~ | grep '^\.' | wc -l
```
</details>

---

### Challenge 2.2: File Counter (⭐⭐)

**Task**: Count how many files (not directories) are in /etc.

<details>
<summary>Hint</summary>

Use `find` with `-type f` or `ls -l` with filtering.
</details>

<details>
<summary>Solution</summary>

```bash
find /etc -maxdepth 1 -type f 2>/dev/null | wc -l
# Or
ls -l /etc 2>/dev/null | grep '^-' | wc -l
```
</details>

---

### Challenge 2.3: Size Matters (⭐⭐⭐)

**Task**: Find the 5 largest files in /usr/bin. List them with their sizes.

<details>
<summary>Hint</summary>

Commands: `ls -lhS`, `du`, or `find -printf`
</details>

<details>
<summary>Solution</summary>

```bash
ls -lhS /usr/bin | head -6 | tail -5
# Or more precise:
find /usr/bin -type f -exec ls -lh {} \; 2>/dev/null | sort -k5 -hr | head -5
```
</details>

---

### Challenge 2.4: Extension Hunt (⭐⭐⭐)

**Task**: In /usr/share/doc, find how many .txt files exist (recursively).

<details>
<summary>Hint</summary>

Use `find` with `-name` pattern.
</details>

<details>
<summary>Solution</summary>

```bash
find /usr/share/doc -name "*.txt" 2>/dev/null | wc -l
```
</details>

---

### Challenge 2.5: Permission Puzzle (⭐⭐⭐⭐)

**Task**: Find all SUID files (files with setuid bit) in /usr/bin. How many are there?

<details>
<summary>Hint</summary>

SUID files have permission mode 4000. Use `find -perm`.
</details>

<details>
<summary>Solution</summary>

```bash
find /usr/bin -perm -4000 -type f 2>/dev/null | wc -l
# To see them:
find /usr/bin -perm -4000 -type f 2>/dev/null -ls
```
</details>

---

## 🔍 Part 3: Process Investigation (20 points)

### Challenge 3.1: Process Count (⭐)

**Task**: How many processes are currently running on your system?

<details>
<summary>Hint</summary>

Command: `ps aux` or `ps -e`
</details>

<details>
<summary>Solution</summary>

```bash
ps aux | wc -l
# Or (without header):
ps aux | tail -n +2 | wc -l
```
</details>

---

### Challenge 3.2: Shell Detective (⭐⭐)

**Task**: How many bash processes are running? List their PIDs.

<details>
<summary>Hint</summary>

Commands: `ps aux | grep bash` or `pgrep bash`
</details>

<details>
<summary>Solution</summary>

```bash
echo "Count: $(pgrep bash | wc -l)"
echo "PIDs: $(pgrep bash | tr '\n' ' ')"
```
</details>

---

### Challenge 3.3: Memory Hog (⭐⭐⭐)

**Task**: What is the process using the most memory? Provide its name and PID.

<details>
<summary>Hint</summary>

Sort `ps aux` output by memory column (column 4).
</details>

<details>
<summary>Solution</summary>

```bash
ps aux | sort -k4 -rn | head -2 | tail -1 | awk '{print "Process: " $11 ", PID: " $2 ", Memory: " $4 "%"}'
```
</details>

---

### Challenge 3.4: Parent Process (⭐⭐⭐⭐)

**Task**: What is the parent process ID (PPID) of your current shell?

<details>
<summary>Hint</summary>

Your current shell's PID is `$$`. Use `ps` to find its parent.
</details>

<details>
<summary>Solution</summary>

```bash
echo "My PID: $$"
echo "Parent PID: $PPID"
# Or
ps -o ppid= -p $$
```
</details>

---

## 🔍 Part 4: User Account Analysis (20 points)

### Challenge 4.1: User Census (⭐)

**Task**: How many user accounts exist on the system?

<details>
<summary>Hint</summary>

Check `/etc/passwd` file.
</details>

<details>
<summary>Solution</summary>

```bash
wc -l < /etc/passwd
```
</details>

---

### Challenge 4.2: Shell Survey (⭐⭐)

**Task**: List all unique shells used by users on the system and count how many users use each shell.

<details>
<summary>Hint</summary>

Field 7 in `/etc/passwd` contains the shell. Use `cut`, `sort`, and `uniq -c`.
</details>

<details>
<summary>Solution</summary>

```bash
cut -d: -f7 /etc/passwd | sort | uniq -c | sort -rn
```
</details>

---

### Challenge 4.3: Bash Brigade (⭐⭐)

**Task**: List the usernames of all users who use `/bin/bash` as their shell.

<details>
<summary>Hint</summary>

Filter `/etc/passwd` for lines ending with `/bin/bash`.
</details>

<details>
<summary>Solution</summary>

```bash
grep '/bin/bash$' /etc/passwd | cut -d: -f1
```
</details>

---

### Challenge 4.4: UID Investigation (⭐⭐⭐)

**Task**: How many regular users (UID >= 1000 and UID != 65534) exist?

<details>
<summary>Hint</summary>

Field 3 in `/etc/passwd` is the UID. Use `awk` to filter.
</details>

<details>
<summary>Solution</summary>

```bash
awk -F: '$3 >= 1000 && $3 != 65534' /etc/passwd | wc -l
# List them:
awk -F: '$3 >= 1000 && $3 != 65534 {print $1 " (UID: " $3 ")"}' /etc/passwd
```
</details>

---

## 🔍 Part 5: Text Processing Challenges (25 points)

### Challenge 5.1: Word Frequency (⭐⭐⭐)

**Task**: Create a file with the following text, then find the 3 most common words:

```bash
cat > story.txt << 'EOF'
The quick brown fox jumps over the lazy dog.
The dog was sleeping under the tree.
The fox was quick and clever.
The brown fox ran away from the dog.
EOF
```

<details>
<summary>Hint</summary>

Convert to lowercase, split words, sort, count with `uniq -c`, sort by frequency.
</details>

<details>
<summary>Solution</summary>

```bash
cat story.txt | tr 'A-Z' 'a-z' | tr -s ' ' '\n' | sort | uniq -c | sort -rn | head -3
```
</details>

---

### Challenge 5.2: Line Length Detective (⭐⭐⭐)

**Task**: In /etc/passwd, find the user with the longest username. What is it and how many characters long?

<details>
<summary>Hint</summary>

Extract first field, measure length with `wc -c` or `awk 'length()'`.
</details>

<details>
<summary>Solution</summary>

```bash
cut -d: -f1 /etc/passwd | awk '{ print length, $0 }' | sort -rn | head -1
```
</details>

---

### Challenge 5.3: Number Crunching (⭐⭐⭐⭐)

**Task**: Create this file and calculate the sum and average:

```bash
cat > numbers.txt << 'EOF'
45
23
67
89
12
34
56
78
90
11
EOF
```

<details>
<summary>Hint</summary>

Use `awk` to sum and calculate average.
</details>

<details>
<summary>Solution</summary>

```bash
awk '{sum+=$1; count++} END {print "Sum:", sum; print "Average:", sum/count}' numbers.txt
```
</details>

---

### Challenge 5.4: CSV Magic (⭐⭐⭐⭐)

**Task**: Create this CSV file and find the person with the highest score:

```bash
cat > scores.csv << 'EOF'
Name,Age,Score
Alice,25,87
Bob,30,92
Charlie,23,79
David,28,95
Eve,26,88
EOF
```

<details>
<summary>Hint</summary>

Skip header, sort by column 3 numerically, get last line.
</details>

<details>
<summary>Solution</summary>

```bash
tail -n +2 scores.csv | sort -t',' -k3 -rn | head -1 | awk -F',' '{print $1 " with score: " $3}'
```
</details>

---

## 🔍 Part 6: Advanced Challenges (30 points)

### Challenge 6.1: Command History Analysis (⭐⭐⭐⭐)

**Task**: Find your 5 most frequently used commands from your command history.

<details>
<summary>Hint</summary>

Use `history` command, extract command names, count occurrences.
</details>

<details>
<summary>Solution</summary>

```bash
history | awk '{print $2}' | sort | uniq -c | sort -rn | head -5
```
</details>

---

### Challenge 6.2: Network Investigation (⭐⭐⭐⭐)

**Task**: How many ESTABLISHED TCP connections does your system have?

<details>
<summary>Hint</summary>

Commands: `netstat -ant` or `ss -ant`
</details>

<details>
<summary>Solution</summary>

```bash
ss -ant | grep ESTAB | wc -l
# Or
netstat -ant 2>/dev/null | grep ESTABLISHED | wc -l
```
</details>

---

### Challenge 6.3: Log Analysis (⭐⭐⭐⭐⭐)

**Task**: Create this log file and answer: What hour had the most ERROR entries?

```bash
cat > application.log << 'EOF'
2026-03-11 08:15:00 INFO Application started
2026-03-11 08:16:23 ERROR Connection timeout
2026-03-11 09:30:12 ERROR Database unavailable
2026-03-11 09:45:33 INFO User login
2026-03-11 10:12:44 ERROR File not found
2026-03-11 10:18:55 ERROR Permission denied
2026-03-11 10:25:10 ERROR Connection timeout
2026-03-11 11:30:00 INFO Backup completed
2026-03-11 14:15:30 ERROR Disk full
EOF
```

<details>
<summary>Hint</summary>

Extract hour from ERROR lines, count occurrences per hour.
</details>

<details>
<summary>Solution</summary>

```bash
grep ERROR application.log | awk '{print $2}' | cut -d':' -f1 | sort | uniq -c | sort -rn | head -1
```
</details>

---

### Challenge 6.4: One-Liner Wonder (⭐⭐⭐⭐⭐)

**Task**: Create a one-liner that generates a system report including:
- Hostname
- Current date and time
- Uptime
- Number of logged-in users
- Load average
- Total disk usage of root partition

<details>
<summary>Hint</summary>

Combine multiple commands with semicolons or in a subshell `{ }`.
</details>

<details>
<summary>Solution</summary>

```bash
{ echo "=== System Report ==="; echo "Hostname: $(hostname)"; echo "Date: $(date)"; echo "Uptime: $(uptime -p)"; echo "Users: $(who | wc -l)"; echo "Load: $(uptime | awk -F'load average:' '{print $2}')"; echo "Disk: $(df -h / | tail -1 | awk '{print $5}')"; } | tee system_report.txt
```
</details>

---

## 🏆 Bonus Challenges (Extra Credit!)

### Bonus 1: Palindrome Finder (⭐⭐⭐⭐⭐)

**Task**: Create a script that checks if a word is a palindrome (reads the same forwards and backwards).

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
word=${1,,}  # Convert to lowercase
reversed=$(echo "$word" | rev)
if [ "$word" = "$reversed" ]; then
    echo "$word is a palindrome!"
else
    echo "$word is not a palindrome."
fi

# Test with:
# ./palindrome.sh racecar
# ./palindrome.sh hello
```
</details>

---

### Bonus 2: File Tree Generator (⭐⭐⭐⭐⭐)

**Task**: Create a one-liner that mimics the `tree` command for the current directory (one level deep).

<details>
<summary>Solution</summary>

```bash
ls -R | grep ":$" | sed -e 's/:$//' -e 's/[^-][^\/]*\//--/g' -e 's/^/   /' -e 's/-/|/'
# Or simpler version:
find . -maxdepth 2 -print | sed -e 's;[^/]*/;|____;g;s;____|; |;g'
```
</details>

---

## 📊 Scoring

Track your points:
- Part 1: ____/20
- Part 2: ____/25
- Part 3: ____/20
- Part 4: ____/20
- Part 5: ____/25
- Part 6: ____/30
- **Total**: ____/140
- Bonus: ____

**Achievement Levels**:
- 🥉 Bronze (50-80): Great start!
- 🥈 Silver (81-110): Strong skills!
- 🥇 Gold (111-140): Command line master!
- 💎 Diamond (140+ with bonuses): Linux ninja!

---

## Verification Script

Create this script to verify you've completed all challenges:

```bash
cat > verify_hunt.sh << 'EOF'
#!/bin/bash

echo "=== Scavenger Hunt Verification ==="

checks=0
total=0

# Check if answer file exists
((total++))
if [ -f answers.txt ]; then
    echo "✓ Answer file created"
    ((checks++))
else
    echo "✗ Answer file missing"
fi

# Check if story.txt exists
((total++))
if [ -f story.txt ]; then
    echo "✓ Story file created"
    ((checks++))
else
    echo "✗ Story file missing"
fi

# Check if numbers.txt exists
((total++))
if [ -f numbers.txt ]; then
    echo "✓ Numbers file created"
    ((checks++))
else
    echo "✗ Numbers file missing"
fi

# Check if scores.csv exists
((total++))
if [ -f scores.csv ]; then
    echo "✓ Scores CSV created"
    ((checks++))
else
    echo "✗ Scores CSV missing"
fi

# Check if application.log exists
((total++))
if [ -f application.log ]; then
    echo "✓ Application log created"
    ((checks++))
else
    echo "✗ Application log missing"
fi

# Check if system report exists
((total++))
if [ -f system_report.txt ]; then
    echo "✓ System report generated"
    ((checks++))
else
    echo "✗ System report missing"
fi

echo ""
echo "Completed: $checks/$total"

if [ $checks -eq $total ]; then
    echo "🎉 All challenges completed!"
else
    echo "Keep working on the remaining challenges!"
fi
EOF

chmod +x verify_hunt.sh
./verify_hunt.sh
```

---

## Cleanup

```bash
cd ~
rm -rf workshop/scavenger_hunt

# Verify
ls workshop/ 2>/dev/null || echo "Scavenger hunt cleanup complete"
```

---

## 🎓 Completion Certificate

If you completed all or most challenges, congratulations! You now have:
- ✅ Solid understanding of Linux commands
- ✅ Text processing expertise
- ✅ Pipeline building skills
- ✅ System investigation abilities
- ✅ Problem-solving with command-line tools

---

## Next Steps

You've completed Module 01! Proceed to **Module 02: File System & Directory Structure** to deepen your Linux knowledge.

---

**Congratulations on completing the Command Line Scavenger Hunt!** 🎉🏆
