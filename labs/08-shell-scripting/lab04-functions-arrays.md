# Lab 04: Functions and Arrays

**Estimated Time:** 65 minutes

## Objective
In this lab, you will learn how to create and use functions to modularize your code, work with arrays to handle collections of data, and build more sophisticated shell scripts using these powerful features.

## Prerequisites
- Completion of Labs 01-03
- Understanding of variables and control flow  
- Familiarity with return codes

## Part 1: Functions Basics

### 1.1 Creating and Calling Functions

```bash
cat > func-basic.sh << 'EOF'
#!/bin/bash

# Define a simple function
greet() {
    echo "Hello, World!"
}

# Call the function
greet

# Function with parameters
greet_user() {
    echo "Hello, $1!"
}

greet_user "Alice"
greet_user "Bob"

# Function must be defined before calling
say_goodbye() {
    echo "Goodbye, $1!"
}

say_goodbye "Charlie"
EOF

chmod +x func-basic.sh
./func-basic.sh
```

**Question:** What happens if you call a function before defining it?

### 1.2 Function Parameters

```bash
cat > func-params.sh << 'EOF'
#!/bin/bash

# Function with multiple parameters
add_numbers() {
    local result=$(( $1 + $2 ))
    echo "The sum of $1 and $2 is: $result"
}

add_numbers 5 3
add_numbers 10 20

# Accessing all parameters
print_all() {
    echo "Number of parameters: $#"
    echo "All parameters: $@"
    echo "As single string: $*"
    
    echo "Individual parameters:"
    echo "  \$1 = $1"
    echo "  \$2 = $2"
    echo "  \$3 = $3"
}

print_all apple banana cherry

# Using shift in functions
process_args() {
    echo "Processing arguments..."
    while [ $# -gt 0 ]; do
        echo "  - $1"
        shift
    done
}

process_args red green blue yellow
EOF

chmod +x func-params.sh
./func-params.sh
```

### 1.3 Return Values

```bash
cat > func-return.sh << 'EOF'
#!/bin/bash

# Return with exit status (0-255)
is_even() {
    if [ $(( $1 % 2 )) -eq 0 ]; then
        return 0  # Success/true
    else
        return 1  # Failure/false
    fi
}

# Test the function
if is_even 10; then
    echo "10 is even"
fi

if ! is_even 7; then
    echo "7 is not even"
fi

# Return value larger than 255
check_number() {
    return $1  # Only works correctly for 0-255
}

check_number 5
echo "Return value: $?"

check_number 300  # Will wrap around (300 % 256 = 44)
echo "Return value: $?"

# Use echo for complex return values
multiply() {
    echo $(( $1 * $2 ))
}

result=$(multiply 6 7)
echo "6 * 7 = $result"
EOF

chmod +x func-return.sh
./func-return.sh
```

## Part 2: Local vs Global Variables

### 2.1 Variable Scope

```bash
cat > func-scope.sh << 'EOF'
#!/bin/bash

# Global variable
GLOBAL_VAR="I am global"

demo_scope() {
    # Without 'local', variables are global
    FUNC_VAR="I am global too"
    
    # Local variable (only exists in function)
    local LOCAL_VAR="I am local"
    
    echo "Inside function:"
    echo "  GLOBAL_VAR: $GLOBAL_VAR"
    echo "  FUNC_VAR: $FUNC_VAR"
    echo "  LOCAL_VAR: $LOCAL_VAR"
}

echo "Before function call:"
echo "  GLOBAL_VAR: $GLOBAL_VAR"
echo "  FUNC_VAR: $FUNC_VAR"
echo "  LOCAL_VAR: $LOCAL_VAR"

demo_scope

echo "After function call:"
echo "  GLOBAL_VAR: $GLOBAL_VAR"
echo "  FUNC_VAR: $FUNC_VAR"
echo "  LOCAL_VAR: $LOCAL_VAR"
EOF

chmod +x func-scope.sh
./func-scope.sh
```

### 2.2 Modifying Global Variables

```bash
cat > func-modify.sh << 'EOF'
#!/bin/bash

COUNTER=0

increment() {
    COUNTER=$(( COUNTER + 1 ))
}

decrement() {
    COUNTER=$(( COUNTER - 1 ))
}

echo "Initial counter: $COUNTER"

increment
echo "After increment: $COUNTER"

increment
increment
echo "After two more increments: $COUNTER"

decrement
echo "After decrement: $COUNTER"

# Better practice: use local and return/echo
safe_add() {
    local num1=$1
    local num2=$2
    local  result=$(( num1 + num2 ))
    echo $result
}

SUM=$(safe_add 10 20)
echo "Safe addition result: $SUM"
EOF

chmod +x func-modify.sh
./func-modify.sh
```

## Part 3: Arrays

### 3.1 Indexed Arrays

```bash
cat > arrays-basic.sh << 'EOF'
#!/bin/bash

# Create array
FRUITS=("apple" "banana" "cherry" "date")

# Access elements (0-indexed)
echo "First fruit: ${FRUITS[0]}"
echo "Second fruit: ${FRUITS[1]}"

# Get all elements
echo "All fruits: ${FRUITS[@]}"
echo "All fruits (alternative): ${FRUITS[*]}"

# Number of elements
echo "Number of fruits: ${#FRUITS[@]}"

# Add elements
FRUITS+=("elderberry")
FRUITS[5]="fig"

echo "After adding: ${FRUITS[@]}"
echo "Count: ${#FRUITS[@]}"

# Remove element (sets to empty, doesn't shift indices)
unset FRUITS[2]
echo "After removing index 2: ${FRUITS[@]}"
echo "Element at index 2: '${FRUITS[2]}'"

# Reassign element
FRUITS[0]="apricot"
echo "After reassignment: ${FRUITS[@]}"
EOF

chmod +x arrays-basic.sh
./arrays-basic.sh
```

### 3.2 Looping Through Arrays

```bash
cat > arrays-loop.sh << 'EOF'
#!/bin/bash

COLORS=("red" "green" "blue" "yellow" "purple")

# Loop through values
echo "Colors:"
for color in "${COLORS[@]}"; do
    echo "  - $color"
done

# Loop through indices
echo "Colors with indices:"
for i in "${!COLORS[@]}"; do
    echo "  [$i] = ${COLORS[$i]}"
done

# C-style loop
echo "Using C-style loop:"
for (( i=0; i<${#COLORS[@]}; i++ )); do
    echo "  Color $i: ${COLORS[$i]}"
done

# Array with spaces in elements
FILES=("file one.txt" "file two.txt" "file three.txt")

echo "Files (correctly handling spaces):"
for file in "${FILES[@]}"; do
    echo "  - '$file'"
done
EOF

chmod +x arrays-loop.sh
./arrays-loop.sh
```

### 3.3 Array Operations

```bash
cat > arrays-ops.sh << 'EOF'
#!/bin/bash

NUMBERS=(10 20 30 40 50)

echo "Original array: ${NUMBERS[@]}"

# Slice array (start:length)
echo "Slice [1:2]: ${NUMBERS[@]:1:2}"  # Elements at index 1 and 2
echo "From index 2: ${NUMBERS[@]:2}"   # From index 2 to end

# Copy array
COPY=("${NUMBERS[@]}")
echo "Copy: ${COPY[@]}"

# Concatenate arrays
LETTERS=("a" "b" "c")
COMBINED=("${NUMBERS[@]}" "${LETTERS[@]}")
echo "Combined: ${COMBINED[@]}"

# Sort array
UNSORTED=(50 10 30 20 40)
SORTED=($(for i in "${UNSORTED[@]}"; do echo $i; done | sort -n))
echo "Unsorted: ${UNSORTED[@]}"
echo "Sorted: ${SORTED[@]}"

# Reverse array
REVERSED=($(for (( i=${#NUMBERS[@]}-1; i>=0; i-- )); do
    echo "${NUMBERS[$i]}"
done))
echo "Reversed: ${REVERSED[@]}"

# Check if element exists
FRUITS=("apple" "banana" "cherry")
SEARCH="banana"

if [[ " ${FRUITS[@]} " =~ " ${SEARCH} " ]]; then
    echo "$SEARCH found in array"
else
    echo "$SEARCH not found in array"
fi
EOF

chmod +x arrays-ops.sh
./arrays-ops.sh
```

### 3.4 Associative Arrays (Bash 4+)

```bash
cat > assoc-arrays.sh << 'EOF'
#!/bin/bash

# Declare associative array
declare -A PERSON

# Assign values
PERSON[name]="Alice"
PERSON[age]=30
PERSON[city]="New York"
PERSON[occupation]="Engineer"

# Access values
echo "Name: ${PERSON[name]}"
echo "Age: ${PERSON[age]}"
echo "City: ${PERSON[city]}"

# Get all keys
echo "All keys: ${!PERSON[@]}"

# Get all values
echo "All values: ${PERSON[@]}"

# Loop through associative array
echo "Person details:"
for key in "${!PERSON[@]}"; do
    echo "  $key: ${PERSON[$key]}"
done

# Check if key exists
if [ -n "${PERSON[name]+isset}" ]; then
    echo "Key 'name' exists"
fi

# Another example: word count
declare -A WORD_COUNT
TEXT="the quick brown fox jumps over the lazy dog the quick fox"

for word in $TEXT; do
    ((WORD_COUNT[$word]++))
done

echo "Word frequency:"
for word in "${!WORD_COUNT[@]}"; do
    echo "  '$word': ${WORD_COUNT[$word]}"
done
EOF

chmod +x assoc-arrays.sh
./assoc-arrays.sh
```

## Part 4: Functions with Arrays

### 4.1 Passing Arrays to Functions

```bash
cat > func-arrays.sh << 'EOF'
#!/bin/bash

# Functions receive array elements, not array itself
print_array_wrong() {
    echo "Wrong way: $@"
}

# Correct way: pass as separate arguments and reconstruct
print_array() {
    local arr=("$@")
    echo "Array elements:"
    for item in "${arr[@]}"; do
        echo "  - $item"
    done
}

FRUITS=("apple" "banana" "cherry")

print_array_wrong "${FRUITS[@]}"
print_array "${FRUITS[@]}"

# Return array from function (using global array or echo)
create_array() {
    local result=("item1" "item2" "item3")
    echo "${result[@]}"
}

NEW_ARRAY=($(create_array))
echo "Created array: ${NEW_ARRAY[@]}"

# Modify array passed as reference (using nameref in Bash 4.3+)
add_element() {
    local -n arr_ref=$1  # Name reference
    local new_item=$2
    arr_ref+=("$new_item")
}

MY_ARRAY=("a" "b" "c")
echo "Before: ${MY_ARRAY[@]}"
add_element MY_ARRAY "d"
echo "After: ${MY_ARRAY[@]}"
EOF

chmod +x func-arrays.sh
./func-arrays.sh
```

### 4.2 Processing Arrays in Functions

```bash
cat > func-process.sh << 'EOF'
#!/bin/bash

# Find maximum value in array
find_max() {
    local arr=("$@")
    local max=${arr[0]}
    
    for num in "${arr[@]}"; do
        if [ $num -gt $max ]; then
            max=$num
        fi
    done
    
    echo $max
}

# Calculate average
calculate_average() {
    local arr=("$@")
    local sum=0
    local count=${#arr[@]}
    
    for num in "${arr[@]}"; do
        sum=$(( sum + num ))
    done
    
    echo $(( sum / count ))
}

# Test functions
NUMBERS=(15 32 8 45 23 67 12)

echo "Numbers: ${NUMBERS[@]}"
echo "Maximum: $(find_max "${NUMBERS[@]}")"
echo "Average: $(calculate_average "${NUMBERS[@]}")"

# Filter array
filter_greater_than() {
    local threshold=$1
    shift
    local arr=("$@")
    
    local filtered=()
    for num in "${arr[@]}"; do
        if [ $num -gt $threshold ]; then
            filtered+=("$num")
        fi
    done
    
    echo "${filtered[@]}"
}

FILTERED=($(filter_greater_than 25 "${NUMBERS[@]}"))
echo "Numbers > 25: ${FILTERED[@]}"
EOF

chmod +x func-process.sh
./func-process.sh
```

## Part 5: Advanced Function Techniques

### 5.1 Recursive Functions

```bash
cat > func-recursive.sh << 'EOF'
#!/bin/bash

# Factorial
factorial() {
    local n=$1
    
    if [ $n -le 1 ]; then
        echo 1
    else
        local prev=$(factorial $(( n - 1 )))
        echo $(( n * prev ))
    fi
}

echo "5! = $(factorial 5)"
echo "10! = $(factorial 10)"

# Fibonacci
fibonacci() {
    local n=$1
    
    if [ $n -le 1 ]; then
        echo $n
    else
        local a=$(fibonacci $(( n - 1 )))
        local b=$(fibonacci $(( n - 2 )))
        echo $(( a + b ))
    fi
}

echo "Fibonacci sequence (first 10):"
for i in {0..9}; do
    echo -n "$(fibonacci $i) "
done
echo ""

# Directory tree
list_directory() {
    local dir=$1
    local indent="$2"
    
    for item in "$dir"/*; do
        [ -e "$item" ] || continue
        echo "${indent}$(basename "$item")"
        
        if [ -d "$item" ]; then
            list_directory "$item" "$indent  "
        fi
    done
}

echo "Directory tree:"
mkdir -p /tmp/test-tree/{dir1/{sub1,sub2},dir2}
touch /tmp/test-tree/file1 /tmp/test-tree/dir1/file2
list_directory "/tmp/test-tree" ""
rm -rf /tmp/test-tree
EOF

chmod +x func-recursive.sh
./func-recursive.sh
```

### 5.2 Function Libraries

Create reusable function libraries:

```bash
# Create a library file
cat > string-lib.sh << 'EOF'
#!/bin/bash
# String utility functions library

# Convert to uppercase
to_upper() {
    echo "$1" | tr '[:lower:]' '[:upper:]'
}

# Convert to lowercase
to_lower() {
    echo "$1" | tr '[:upper:]' '[:lower:]'
}

# Reverse string
reverse_string() {
    echo "$1" | rev
}

# Count characters
count_chars() {
    echo ${#1}
}

# Trim whitespace
trim() {
    echo "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}
EOF

# Use the library
cat > use-lib.sh << 'EOF'
#!/bin/bash

# Source the library
source ./string-lib.sh

TEXT="  Hello World  "

echo "Original: '$TEXT'"
echo "Uppercase: $(to_upper "$TEXT")"
echo "Lowercase: $(to_lower "$TEXT")"
echo "Reversed: $(reverse_string "$TEXT")"
echo "Length: $(count_chars "$TEXT")"
echo "Trimmed: '$(trim "$TEXT")'"
EOF

chmod +x use-lib.sh
./use-lib.sh
```

## Challenge Exercises

### Challenge 1: Student Grade Manager

Create a grade management system using arrays and functions:

**Task:**
1. Store student names and grades in arrays
2. Function to add student
3. Function to calculate average
4. Function to find highest/lowest grade
5. Function to list all students

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# grade-manager.sh

declare -a STUDENTS
declare -a GRADES

add_student() {
    local name=$1
    local grade=$2
    
    if [ -z "$name" ] || [ -z "$grade" ]; then
        echo "Error: Name and grade required"
        return 1
    fi
    
    STUDENTS+=("$name")
    GRADES+=("$grade")
    echo "Added: $name (Grade: $grade)"
}

calculate_average() {
    local sum=0
    local count=${#GRADES[@]}
    
    if [ $count -eq 0 ]; then
        echo "0"
        return
    fi
    
    for grade in "${GRADES[@]}"; do
        sum=$(( sum + grade ))
    done
    
    echo $(( sum / count ))
}

find_highest() {
    local max=${GRADES[0]:-0}
    local index=0
    
    for i in "${!GRADES[@]}"; do
        if [ ${GRADES[$i]} -gt $max ]; then
            max=${GRADES[$i]}
            index=$i
        fi
    done
    
    echo "${STUDENTS[$index]}: $max"
}

find_lowest() {
    local min=${GRADES[0]:-100}
    local index=0
    
    for i in "${!GRADES[@]}"; do
        if [ ${GRADES[$i]} -lt $min ]; then
            min=${GRADES[$i]}
            index=$i
        fi
    done
    
    echo "${STUDENTS[$index]}: $min"
}

list_students() {
    echo "Student Grades:"
    echo "==============="
    for i in "${!STUDENTS[@]}"; do
        printf "%-20s %3d\n" "${STUDENTS[$i]}" "${GRADES[$i]}"
    done
}

# Main program
add_student "Alice Johnson" 95
add_student "Bob Smith" 87
add_student "Charlie Brown" 92
add_student "Diana Prince" 88
add_student "Eve Williams" 78

echo ""
list_students

echo ""
echo "Average Grade: $(calculate_average)"
echo "Highest: $(find_highest)"
echo "Lowest: $(find_lowest)"
```
</details>

### Challenge 2: Command-Line Calculator with History

Build a calculator that remembers operations:

**Task:**
1. Support +, -, *, / operations
2. Store operation history in array
3. Function to show history
4. Function to recall previous result
5. Clear history option

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# calculator-history.sh

declare -a HISTORY
LAST_RESULT=0

perform_operation() {
    local num1=$1
    local op=$2
    local num2=$3
    local result
    
    case "$op" in
        +)
            result=$(( num1 + num2 ))
            ;;
        -)
            result=$(( num1 - num2 ))
            ;;
        \*)
            result=$(( num1 * num2 ))
            ;;
        /)
            if [ $num2 -eq 0 ]; then
                echo "Error: Division by zero"
                return 1
            fi
            result=$(( num1 / num2 ))
            ;;
        *)
            echo "Error: Invalid operator"
            return 1
            ;;
    esac
    
    # Store in history
    HISTORY+=("$num1 $op $num2 = $result")
    LAST_RESULT=$result
    
    echo "$result"
}

show_history() {
    echo "Calculation History:"
    echo "==================="
    
    if [ ${#HISTORY[@]} -eq 0 ]; then
        echo "No history"
        return
    fi
    
    for i in "${!HISTORY[@]}"; do
        printf "%3d: %s\n" $((i+1)) "${HISTORY[$i]}"
    done
}

clear_history() {
    HISTORY=()
    LAST_RESULT=0
    echo "History cleared"
}

# Interactive menu
while true; do
    echo ""
    echo "=== Calculator ==="
    echo "1. Calculate"
    echo "2. Show history"
    echo "3. Show last result"
    echo "4. Clear history"
    echo "5. Exit"
    read -p "Choose option: " choice
    
    case "$choice" in
        1)
            read -p "Enter number 1: " n1
            read -p "Enter operator (+,-,*,/): " op
            read -p "Enter number 2: " n2
            perform_operation "$n1" "$op" "$n2"
            ;;
        2)
            show_history
            ;;
        3)
            echo "Last result: $LAST_RESULT"
            ;;
        4)
            clear_history
            ;;
        5)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            echo "Invalid option"
            ;;
    esac
done
```
</details>

### Challenge 3: Log Parser with Statistics

Parse log files and generate statistics:

**Task:**
1. Read log file into array
2. Function to count errors/warnings/info
3. Function to extract unique IPs
4. Function to show time distribution
5. Generate summary report

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# log-parser.sh

declare -a LOG_LINES
declare -A LEVEL_COUNT
declare -A IP_COUNT
declare -A HOUR_COUNT

read_log() {
    local file=$1
    
    if [ ! -f "$file" ]; then
        echo "Error: File not found"
        return 1
    fi
    
    mapfile -t LOG_LINES < "$file"
    echo "Loaded ${#LOG_LINES[@]} log entries"
}

count_levels() {
    for line in "${LOG_LINES[@]}"; do
        if [[ "$line" =~ ERROR ]]; then
            ((LEVEL_COUNT[ERROR]++))
        elif [[ "$line" =~ WARNING ]]; then
            ((LEVEL_COUNT[WARNING]++))
        elif [[ "$line" =~ INFO ]]; then
            ((LEVEL_COUNT[INFO]++))
        fi
    done
}

extract_ips() {
    for line in "${LOG_LINES[@]}"; do
        # Extract IP pattern (simplified)
        if [[ "$line" =~ ([0-9]{1,3}\.){3}[0-9]{1,3} ]]; then
            ((IP_COUNT[${BASH_REMATCH[0]}]++))
        fi
    done
}

analyze_time() {
    for line in "${LOG_LINES[@]}"; do
        # Extract hour (assuming format YYYY-MM-DD HH:MM:SS)
        if [[ "$line" =~ [0-9]{4}-[0-9]{2}-[0-9]{2}\ ([0-9]{2}): ]]; then
            local hour=${BASH_REMATCH[1]}
            ((HOUR_COUNT[$hour]++))
        fi
    done
}

generate_report() {
    echo "=============================="
    echo "    LOG ANALYSIS REPORT"
    echo "=============================="
    echo ""
    
    echo "Total Entries: ${#LOG_LINES[@]}"
    echo ""
    
    echo "Severity Levels:"
    for level in "${!LEVEL_COUNT[@]}"; do
        printf "  %-10s %d\n" "$level:" "${LEVEL_COUNT[$level]}"
    done
    echo ""
    
    echo "Top 5 IPs:"
    for ip in "${!IP_COUNT[@]}"; do
        echo "${IP_COUNT[$ip]} $ip"
    done | sort -rn | head -5 | awk '{printf "  %-15s %d\n", $2, $1}'
    echo ""
    
    echo "Activity by Hour:"
    for hour in $(echo "${!HOUR_COUNT[@]}" | tr ' ' '\n' | sort -n); do
        printf "  %02d:00  %s\n" "$hour" "$(printf '#%.0s' $(seq 1 ${HOUR_COUNT[$hour]}))"
    done
}

# Create sample log file
cat > /tmp/sample.log << 'LOG'
2024-01-15 10:00:00 192.168.1.100 INFO: Application started
2024-01-15 10:05:23 192.168.1.101 ERROR: Connection timeout
2024-01-15 10:10:45 192.168.1.100 WARNING: High memory usage
2024-01-15 11:15:12 192.168.1.102 ERROR: Database error
2024-01-15 11:20:33 192.168.1.100 INFO: Process completed
2024-01-15 12:25:01 192.168.1.101 ERROR: Connection timeout
2024-01-15 12:30:23 192.168.1.103 WARNING: Disk space low
2024-01-15 14:35:45 192.168.1.100 INFO: Backup started
2024-01-15 14:40:12 192.168.1.100 INFO: Backup completed
LOG

# Run analysis
read_log "/tmp/sample.log"
count_levels
extract_ips
analyze_time
generate_report

rm /tmp/sample.log
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Define and call functions
- [ ] Pass parameters to functions
- [ ] Return values from functions using return and echo
- [ ] Understand local vs global variable scope
- [ ] Create and manipulate indexed arrays
- [ ] Loop through arrays in multiple ways
- [ ] Perform array operations (slice, copy, concatenate)
- [ ] Use associative arrays (hash maps)
- [ ] Pass arrays to functions
- [ ] Create recursive functions
- [ ] Build reusable function libraries
- [ ] Combine functions and arrays for complex scripts

## Quick Reference

```bash
# Functions
function_name() { commands; }       # Define function
function_name arg1 arg2             # Call function
local var="value"                   # Local variable
return 0                            # Return exit status
echo "result"                       # Return value via echo

# Indexed Arrays
arr=(val1 val2 val3)               # Create array
${arr[0]}                           # Access element
${arr[@]}                           # All elements
${#arr[@]}                          # Array length
${!arr[@]}                          # All indices
arr+=(newval)                       # Append element
unset arr[2]                        # Remove element

# Associative Arrays
declare -A arr                      # Declare
arr[key]="value"                   # Assign
${arr[key]}                         # Access
${!arr[@]}                          # All keys
${arr[@]}                           # All values

# Arrays in functions
func "${arr[@]}"                    # Pass array
local arr=("$@")                    # Receive array
```

## Cleanup

```bash
# Remove all scripts
rm -f func-basic.sh func-params.sh func-return.sh
rm -f func-scope.sh func-modify.sh
rm -f arrays-basic.sh arrays-loop.sh arrays-ops.sh assoc-arrays.sh
rm -f func-arrays.sh func-process.sh func-recursive.sh
rm -f string-lib.sh use-lib.sh
rm -f grade-manager.sh calculator-history.sh log-parser.sh
```

## Additional Resources

- `man bash` - Section on Functions and Arrays
- Advanced Bash-Scripting Guide - Functions and Arrays chapters
- Bash array manipulation techniques
- Best practices for modular script design

---

**Next Lab:** [Lab 05: Advanced Scripting Techniques](lab05-advanced.md)
