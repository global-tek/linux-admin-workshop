# Lab 3: Text Processing and Pattern Matching

## Objective
Master text manipulation, searching, and filtering using grep, wildcards, and text viewing tools.

## Prerequisites
- Completion of Lab 1 and Lab 2
- Basic file operations knowledge

## Estimated Time
50 minutes

---

## Part 1: Viewing File Contents

### Exercise 1.1: Different Ways to View Files

```bash
# Setup test environment
mkdir -p ~/workshop/lab03
cd ~/workshop/lab03

# Create a test file with multiple lines
cat > fruits.txt << 'EOF'
apple
banana
cherry
date
elderberry
fig
grape
honeydew
kiwi
lemon
mango
nectarine
orange
papaya
quince
raspberry
strawberry
tangerine
watermelon
EOF

# View entire file
cat fruits.txt

# View with line numbers
cat -n fruits.txt

# View with line numbers (non-blank lines only)
cat -b fruits.txt

# View first 5 lines
head -5 fruits.txt

# View last 5 lines
tail -5 fruits.txt

# View lines 5-10
head -10 fruits.txt | tail -6
```

### Exercise 1.2: Page Through Files

```bash
# Create a longer file
seq 1 100 > numbers.txt

# View page by page with less
less numbers.txt
# Press: space (next page), b (previous page), / (search), q (quit)

# View with more (simpler than less)
more numbers.txt

# Follow a file in real-time (useful for logs)
# Open another terminal and run: echo "new line" >> numbers.txt
tail -f numbers.txt
# Press Ctrl+C to stop
```

**Questions:**
1. What's  the difference between cat and less? _______________________
2. When would you use tail -f? _______________________

---

## Part 2: Pattern Matching with Wildcards

### Exercise 2.1: Glob Patterns

```bash
# Create test files
touch test1.txt test2.txt test3.txt
touch data1.csv data2.csv data3.csv
touch report_jan.doc report_feb.doc report_mar.doc
touch image1.jpg image2.png image3.gif

# Match all .txt files
ls *.txt

# Match files starting with 'test'
ls test*

# Match files ending with .csv
ls *.csv

# Match single character
ls test?.txt

# Match character range
ls test[1-2].txt

# Match specific characters
ls test[13].txt

# Negate character class
ls test[!2].txt

# Match files with multiple patterns
ls *.{txt,csv}
```

### Exercise 2.2: Advanced Wildcards

```bash
# Create more test files
touch file_a.txt file_b.txt file_1.txt file_2.txt

# Match only files with letters
ls file_[a-z].txt

# Match only files with numbers
ls file_[0-9].txt

# Match files starting with d or r
ls [dr]*.{txt,csv,doc}

# Combine patterns
ls {test,data}*.{txt,csv}

# Extended globbing (if supported)
shopt -s extglob  # Enable extended globbing in bash

# Match anything except .txt files
ls !(*.txt)

# Match multiple patterns
ls @(test|data)*.@(txt|csv)
```

---

## Part 3: Searching with grep

### Exercise 3.1: Basic grep Usage

```bash
# Create a sample text file
cat > sample.txt << 'EOF'
The quick brown fox jumps over the lazy dog.
UNIX was created in 1969.
Linux was created in 1991.
Apple is a fruit.
apple is lowercase.
An apple a day keeps the doctor away.
Banana split is delicious.
EOF

# Search for a word
grep "apple" sample.txt

# Case-insensitive search
grep -i "apple" sample.txt

# Show line numbers
grep -n "apple" sample.txt

# Invert match (lines NOT containing pattern)
grep -v "apple" sample.txt

# Count matching lines
grep -c "apple" sample.txt

# Show only the matching part
grep -o "apple" sample.txt
```

### Exercise 3.2: grep with Regular Expressions

```bash
# Match lines starting with 'A'
grep "^A" sample.txt

# Match lines ending with 'dog.'
grep "dog\.$" sample.txt

# Match lines with numbers
grep "[0-9]" sample.txt

# Match lines with years
grep "[0-9]\{4\}" sample.txt

# Match lines with 'is' as a whole word
grep "\bis\b" sample.txt

# Extended regex (using -E)
grep -E "apple|banana" sample.txt

# Match phone numbers pattern
echo -e "Call 555-1234\nCall 555-HELP\nCall 5551234" | grep -E "[0-9]{3}-[0-9]{4}"
```

### Exercise 3.3: grep with Multiple Files

```bash
# Create multiple files
cat > file1.txt << 'EOF'
error: connection failed
warning: low disk space
info: backup complete
EOF

cat > file2.txt << 'EOF'
error: file not found
info: system started
error: timeout occurred
EOF

cat > file3.txt << 'EOF'
info: service running
warning: high memory usage
info: log rotated
EOF

# Search in multiple files
grep "error" file*.txt

# Show filename and match
grep -H "error" file*.txt

# Show only filenames with matches
grep -l "error" file*.txt

# Show filenames without matches
grep -L "error" file*.txt

# Recursive search in directory
mkdir subdir
cp file1.txt subdir/
grep -r "error" .

# Search with context
grep -A 1 "error" file2.txt  # 1 line after
grep -B 1 "error" file2.txt  # 1 line before
grep -C 1 "error" file2.txt  # 1 line before and after
```

---

## Part 4: Filtering and Column Extraction

### Exercise 4.1: Using cut

```bash
# Create a CSV file
cat > employees.csv << 'EOF'
John,Doe,Engineering,75000
Jane,Smith,Marketing,65000
Bob,Johnson,Sales,60000
Alice,Williams,Engineering,80000
Charlie,Brown,HR,55000
EOF

# Extract first column (first name)
cut -d',' -f1 employees.csv

# Extract multiple columns
cut -d',' -f1,3 employees.csv

# Extract range of columns
cut -d',' -f2-4 employees.csv

# Extract characters
echo "Hello World" | cut -c1-5

# Extract from /etc/passwd
cut -d':' -f1,7 /etc/passwd | head -5
```

### Exercise 4.2: Using awk

```bash
# Print specific columns
awk -F',' '{print $1, $3}' employees.csv

# Print with custom separator
awk -F',' '{print $1 " works in " $3}' employees.csv

# Filter rows
awk -F',' '$4 > 60000' employees.csv

# Calculate sum
awk -F',' '{sum += $4} END {print "Total salary:", sum}' employees.csv

# Calculate average
awk -F',' '{sum += $4; count++} END {print "Average:", sum/count}' employees.csv

# Print with condition
awk -F',' '$3 == "Engineering" {print $1, $2}' employees.csv

# Add header
awk -F',' 'BEGIN {print "Name\tDepartment"} {print $1"\t"$3}' employees.csv
```

### Exercise 4.3: Using sort and uniq

```bash
# Create sample data
cat > numbers.txt << 'EOF'
5
2
8
2
1
5
3
8
1
EOF

# Sort numerically
sort -n numbers.txt

# Sort in reverse
sort -rn numbers.txt

# Remove duplicates (requires sorted input)
sort numbers.txt | uniq

# Count occurrences
sort numbers.txt | uniq -c

# Show only duplicates
sort numbers.txt | uniq -d

# Sort employees by salary
sort -t',' -k4 -n employees.csv

# Sort by department, then name
sort -t',' -k3,3 -k1,1 employees.csv
```

---

## Part 5: Text Transformation

### Exercise 5.1: Using tr (translate)

```bash
# Convert lowercase to uppercase
echo "hello world" | tr 'a-z' 'A-Z'

# Convert uppercase to lowercase
echo "HELLO WORLD" | tr 'A-Z' 'a-z'

# Delete characters
echo "Hello123World456" | tr -d '0-9'

# Squeeze repeating characters
echo "Hello    World" | tr -s ' '

# Replace spaces with underscores
echo "hello world test" | tr ' ' '_'

# Delete newlines
cat fruits.txt | tr -d '\n'
echo ""

# ROT13 encoding
echo "Hello World" | tr 'A-Za-z' 'N-ZA-Mn-za-m'
```

### Exercise 5.2: Using sed (stream editor)

```bash
# Substitute first occurrence
echo "hello hello world" | sed 's/hello/hi/'

# Substitute all occurrences
echo "hello hello world" | sed 's/hello/hi/g'

# Delete lines matching pattern
sed '/^$/d' fruits.txt  # Delete empty lines

# Delete specific line
sed '3d' fruits.txt  # Delete line 3

# Print specific line
sed -n '5p' fruits.txt  # Print line 5 only

# Print range of lines
sed -n '5,10p' fruits.txt

# Replace in file (in-place)
cp employees.csv employees_backup.csv
sed -i 's/Engineering/Tech/g' employees_backup.csv
cat employees_backup.csv

# Multiple operations
sed -e 's/Engineering/Tech/g' -e 's/Marketing/Sales/g' employees.csv
```

---

## Part 6: Combining Tools

### Exercise 6.1: Practical Pipelines

```bash
# Find most common words in a file
cat > story.txt << 'EOF'
The quick brown fox jumps over the lazy dog.
The dog was really lazy.
The fox was quick and brown.
EOF

# Word frequency analysis
cat story.txt | tr 'A-Z' 'a-z' | tr -s ' ' '\n' | sort | uniq -c | sort -rn

# Find top 5 largest files in /etc
du -ah /etc 2>/dev/null | sort -rh | head -5

# Count file types in current directory
ls -1 | grep -o '\.[^.]*$' | sort | uniq -c | sort -rn

# Extract email addresses (simple pattern)
cat > emails.txt << 'EOF'
Contact john@example.com for info
Email: jane.doe@company.org
Reach out to bob_smith@test.co.uk
EOF

grep -oE '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' emails.txt
```

### Exercise 6.2: Log Analysis

```bash
# Create a sample log file
cat > access.log << 'EOF'
192.168.1.100 - - [10/Mar/2026:10:15:32] "GET /index.html" 200
192.168.1.101 - - [10/Mar/2026:10:16:45] "GET /about.html" 200
192.168.1.100 - - [10/Mar/2026:10:17:12] "POST /login" 401
192.168.1.102 - - [10/Mar/2026:10:18:33] "GET /index.html" 200
192.168.1.100 - - [10/Mar/2026:10:19:21] "POST /login" 200
192.168.1.103 - - [10/Mar/2026:10:20:15] "GET /admin" 403
192.168.1.102 - - [10/Mar/2026:10:21:42] "GET /products" 200
EOF

# Count requests per IP
awk '{print $1}' access.log | sort | uniq -c | sort -rn

# Count HTTP status codes
awk '{print $NF}' access.log | sort | uniq -c

# Find failed requests (4xx, 5xx)
awk '$NF ~ /^[45]/ {print}' access.log

# Extract unique URLs
grep -oE '"[A-Z]+ /[^"]*"' access.log | cut -d' ' -f2 | sort -u

# Find top requested pages
grep -oE 'GET /[^"]*' access.log | awk '{print $2}' | sort | uniq -c | sort -rn
```

---

## Challenge Exercises

### Challenge 1: CSV Data Processing

Given employees.csv, write a one-liner to:
1. Find employees in Engineering
2. Extract their names (first and last)
3. Sort alphabetically
4. Format as "LastName, FirstName"

<details>
<summary>Solution</summary>

```bash
grep "Engineering" employees.csv | cut -d',' -f1,2 | sort -t',' -k2,2 | awk -F',' '{print $2 ", " $1}'
```
</details>

### Challenge 2: Password File Analysis

Analyze /etc/passwd to:
1. Count how many users use /bin/bash as their shell
2. List all unique shells used
3. Find users with UID greater than 1000

<details>
<summary>Solution</summary>

```bash
# Count bash users
grep -c "/bin/bash$" /etc/passwd

# List unique shells
cut -d':' -f7 /etc/passwd | sort -u

# Find users with UID > 1000
awk -F':' '$3 > 1000 {print $1, $3}' /etc/passwd
```
</details>

### Challenge 3: Text Report Generator

Create a script that processes access.log and generates a report showing:
- Total requests
- Unique IPs
- Most requested page
- Error rate (%)

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

LOG="access.log"

echo "=== Access Log Report ==="
echo ""

# Total requests
total=$(wc -l < "$LOG")
echo "Total Requests: $total"

# Unique IPs
unique_ips=$(awk '{print $1}' "$LOG" | sort -u | wc -l)
echo "Unique IPs: $unique_ips"

# Most requested page
echo -n "Most Requested: "
grep -oE 'GET /[^"]*' "$LOG" | awk '{print $2}' | sort | uniq -c | sort -rn | head -1 | awk '{print $2 " (" $1 " times)"}'

# Error rate
errors=$(awk '$NF ~ /^[45]/' "$LOG" | wc -l)
error_rate=$(awk "BEGIN {printf \"%.2f\", ($errors/$total)*100}")
echo "Error Rate: $error_rate%"
```
</details>

---

## Verification Checklist

- [ ] Viewed files with cat, head, tail, and less
- [ ] Used wildcards to match file patterns
- [ ] Searched text with grep (basic and regex)
- [ ] Extracted columns with cut and awk
- [ ] Sorted and removed duplicates with sort/uniq
- [ ] Transformed text with tr and sed
- [ ] Combined multiple tools in pipelines
- [ ] Analyzed log files
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# Viewing
cat file                      # Display entire file
head -n 10 file              # First 10 lines
tail -n 10 file              # Last 10 lines
less file                    # Page through file

# Searching
grep "pattern" file          # Search for pattern
grep -i "pattern" file       # Case-insensitive
grep -r "pattern" dir        # Recursive search
grep -v "pattern" file       # Invert match

# Filtering
cut -d',' -f1 file          # Extract first column
awk '{print $1}' file       # Print first field
sort file                    # Sort lines
uniq file                    # Remove adjacent duplicates

# Transforming
tr 'a-z' 'A-Z'              # Translate characters
sed 's/old/new/g'           # Replace text
```

---

## Cleanup

```bash
cd ~
rm -rf workshop/lab03

# Verify
ls workshop/ 2>/dev/null || echo "Lab 03 cleanup complete"
```

---

## Next Steps

Proceed to **Lab 4: Pipes, Redirection, and Process Substitution** to master command chaining.

---

**Congratulations! You've completed Lab 3: Text Processing and Pattern Matching!** 🔍
