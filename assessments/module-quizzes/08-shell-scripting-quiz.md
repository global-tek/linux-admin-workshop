# Module 08: Shell Scripting & Automation - Quiz

**Time Limit**: 20 minutes  
**Passing Score**: 70% (21/30 correct)

---

## Section 1: Script Basics (6 questions)

### Question 1
What is the correct shebang for a bash script?

A) `#bash`  
B) `#!/bin/bash`  
C) `#!bash`  
D) `<bash>`  

**Answer**: B

### Question 2
How do you make a script executable?

A) `chmod +x script.sh`  
B) `exec script.sh`  
C) `run script.sh`  
D) `enable script.sh`  

**Answer**: A

### Question 3
What does `$?` represent in a bash script?

A) The current process ID  
B) The exit status of the last command  
C) The number of arguments  
D) The script name  

**Answer**: B

### Question 4
How do you access the first command-line argument in a script?

A) `$0`  
B) `$1`  
C) `arg1`  
D) `$first`  

**Answer**: B

### Question 5
What does `$#` represent?

A) The script name  
B) The last argument  
C) The number of arguments passed  
D) A comment  

**Answer**: C

### Question 6
How do you assign a variable in bash?

A) `var = value`  
B) `var=value`  
C) `set var value`  
D) `let var=value`  

**Answer**: B

---

## Section 2: Conditionals and Logic (6 questions)

### Question 7
What is the correct syntax for an if statement?

A) `if [ condition ]; then ... fi`  
B) `if (condition) { ... }`  
C) `if condition: ... endif`  
D) `if {condition} ... end`  

**Answer**: A

### Question 8
How do you check if a file exists?

A) `if [ -f filename ]`  
B) `if exists filename`  
C) `if file filename`  
D) `if [ filename ]`  

**Answer**: A

### Question 9
What does `-z` test in a conditional?

A) If a file exists  
B) If a string is empty  
C) If a number is zero  
D) If a directory exists  

**Answer**: B

### Question 10
Which operator tests if two numbers are equal?

A) `==`  
B) `-eq`  
C) `=`  
D) `equals`  

**Answer**: B

### Question 11
How do you perform a logical AND in bash?

A) `&&`  
B) `AND`  
C) `&`  
D) `-and`  

**Answer**: A

### Question 12
What is the correct case statement syntax ending?

A) `endcase`  
B) `esac`  
C) `done`  
D) `fi`  

**Answer**: B

---

## Section 3: Loops (6 questions)

### Question 13
Which loop is best for iterating over a list of items?

A) `while`  
B) `until`  
C) `for`  
D) `repeat`  

**Answer**: C

### Question 14
How do you create an infinite loop?

A) `while true; do ... done`  
B) `loop forever`  
C) `for (;;)`  
D) Both A and C  

**Answer**: D

### Question 15
What command breaks out of a loop?

A) `exit`  
B) `break`  
C) `stop`  
D) `quit`  

**Answer**: B

### Question 16
What does `continue` do in a loop?

A) Exits the script  
B) Skips to the next iteration  
C) Breaks the loop  
D) Repeats the current iteration  

**Answer**: B

### Question 17
How do you loop from 1 to 10?

A) `for i in {1..10}`  
B) `for (i=1; i<=10; i++)`  
C) `for i in $(seq 1 10)`  
D) All of the above  

**Answer**: D

### Question 18
What ends a while loop?

A) `fi`  
B) `done`  
C) `esac`  
D) `end`  

**Answer**: B

---

## Section 4: Functions (5 questions)

### Question 19
How do you define a function in bash?

A) `function name() { ... }`  
B) `name() { ... }`  
C) `def name { ... }`  
D) Both A and B  

**Answer**: D

### Question 20
How do you access function arguments?

A) `$1, $2, $3, etc.`  
B) `arg1, arg2, arg3`  
C) `@args`  
D) `argv[1], argv[2]`  

**Answer**: A

### Question 21
How do you return a value from a function?

A) `return value`  
B) `echo value` (and capture it)  
C) `return=value`  
D) `output value`  

**Answer**: B (return only returns exit status 0-255)

### Question 22
What does `local` do in a function?

A) Makes a variable global  
B) Makes a variable local to the function  
C) Exports a variable  
D) Deletes a variable  

**Answer**: B

### Question 23
How do you call a function named `process`?

A) `call process`  
B) `run process`  
C) `process`  
D) `execute process`  

**Answer**: C

---

## Section 5: Advanced Scripting (7 questions)

### Question 24
What does `set -e` do in a script?

A) Enables debugging  
B) Exits on any error  
C) Enables error logging  
D) Sets environment variables  

**Answer**: B

### Question 25
How do you redirect stderr to a file?

A) `command 2> error.log`  
B) `command error> error.log`  
C) `command stderr> error.log`  
D) `command > error.log`  

**Answer**: A

### Question 26
What does `command1 | command2` do?

A) Runs command1, then command2  
B) Pipes output of command1 to command2  
C) Runs both commands in parallel  
D) Creates an OR condition  

**Answer**: B

### Question 27
How do you capture command output in a variable?

A) `var = $(command)`  
B) `var=$(command)`  
C) `var=`command``  
D) Both B and C  

**Answer**: D

### Question 28
What does `trap` command do?

A) Catches and handles signals  
B) Creates a trap for errors  
C) Debugs a script  
D) Stops script execution  

**Answer**: A

### Question 29
How do you parse command-line options?

A) `getopts`  
B) `getopt`  
C) Manual parsing with case  
D) All of the above  

**Answer**: D

### Question 30
What is the purpose of `set -x`?

A) Sets extended mode  
B) Enables debug tracing  
C) Sets execute permission  
D) Enables strict mode  

**Answer**: B

---

## Scoring Guide

- **27-30 (90-100%)**: Excellent scripting knowledge
- **24-26 (80-89%)**: Good understanding
- **21-23 (70-79%)**: Pass, practice more
- **Below 21**: Review Module 08 thoroughly

## Areas to Review

- **Script structure**: Shebang, variables, arguments
- **Conditionals**: if/then/else, test operators
- **Loops**: for, while, until, break, continue
- **Functions**: Definition, arguments, return values
- **Advanced**: Pipes, redirection, signals, debugging

---

**Next Steps**: Practice writing real scripts before Module 09
