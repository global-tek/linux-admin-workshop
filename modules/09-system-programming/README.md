# Module 09: System Programming in C

**Duration**: 2 weeks | **Difficulty**: Advanced | **Track**: Advanced

## 📋 Module Overview

Master system-level programming in C on Linux. Learn about system calls, POSIX compliance, low-level I/O, and how Unix/Linux systems were built. This module bridges understanding between user applications and kernel operation.

##🎯 Learning Objectives

By completing this module, you will:

- Understand C as the foundation of Unix/Linux
- Write system-level programs using system calls
- Understand POSIX and SUS standards
- Differentiate between API and ABI
- Perform low-level file I/O
- Handle errors properly in system programming
- Understand C's minimalist philosophy
- Master pointer arithmetic and memory management

## 📚 Topics Covered

### 1. Why C for System Programming?

**Historical Context**:
- Unix (1969) - Written in assembly initially
- C language developed (1972) by Dennis Ritchie
- Unix rewritten in C (1973)
- Linux kernel (1991) - Written in C
- Most operating systems use C

**Languages Written in C**:
- Perl, Python, Ruby interpreters
- Java Virtual Machine (JVM)
- JavaScript engines (V8)
- Database systems (MySQL, PostgreSQL)
- TCP/IP network stacks

**Why C?**
- **Close to hardware**: Direct memory access, pointers
- **Minimal runtime**: No garbage collection, minimal overhead
- **Portable**: Compilers available for all architectures
- **Efficient**: Compiles to fast machine code
- **Control**: Programmer controls everything
- **Small**: Language spec is small and learnable

### 2. Setting Up C Development Environment

```bash
# Install GCC compiler
sudo apt install build-essential

# Install debugging tools
sudo apt install gdb valgrind

# Install C development tools
sudo apt install manpages-dev manpages-posix-dev

# Verify installation
gcc --version      # Should show 9.x or higher
make --version
gdb --version
```

**Recommended IDEs**:
- **CLion** by JetBrains (paid, professional)
- **VS Code** with C/C++ extension (free)
- **Vim** or **Emacs** (for purists)
- **Code::Blocks** (free, beginner-friendly)

### 3. Your First C Program

```c
// hello.c
#include <stdio.h>

int main(void) {
    printf("Hello, World!\n");
    return 0;
}
```

**Compile and Run**:
```bash
# Basic compilation
gcc hello.c
./a.out

# Specify output name
gcc -o hello hello.c
./hello

# With warnings (recommended)
gcc -Wall -Wextra -o hello hello.c

# With debugging symbols
gcc -g -o hello hello.c

# ANSI C standard (strict)
gcc -ansi -pedantic -o hello hello.c

# C99 standard
gcc -std=c99 -o hello hello.c

# C11 standard
gcc -std=c11 -o hello hello.c
```

**Understanding the Program**:
```c
#include <stdio.h>     // Preprocessor directive: include standard I/O header
                       // Contains printf() declaration

int main(void) {       // Main function - program entry point
                       // 'int' return type
                       // 'void' means no parameters
    
    printf("Hello, World!\n");  // Function call to printf()
                                // \n is newline character
    
    return 0;          // Return success status to shell
                       // 0 = success, non-zero = error
}
```

### 4. C Language Essentials

#### Basic Data Types

```c
#include <stdio.h>

int main(void) {
    // Integer types
    int age = 25;              // 32-bit signed (-2B to +2B)
    short small = 100;         // 16-bit signed (-32K to +32K)
    long big = 1000000;        // 32 or 64-bit signed
    long long huge = 9223372036854775807; // 64-bit signed
    
    // Unsigned variants
    unsigned int count = 4000000000;  // 0 to 4.2B
    
    // Floating point
    float pi = 3.14f;          // 32-bit floating point
    double precise_pi = 3.141592653589793; // 64-bit
    
    // Character
    char letter = 'A';         // 8-bit (ASCII value 65)
    
    // Boolean (C99+)
    _Bool flag = 1;            // 0 or 1
    
    // Print sizes
    printf("int: %zu bytes\n", sizeof(int));
    printf("char: %zu bytes\n", sizeof(char));
    printf("double: %zu bytes\n", sizeof(double));
    printf("pointer: %zu bytes\n", sizeof(void*));
    
    return 0;
}
```

#### Variables and Constants

```c
// Global variable (avoided in good code)
int global_var = 100;

int main(void) {
    // Local (automatic) variable
    int local = 50;
    
    // Static local variable (persists between calls)
    static int persistent = 0;
    persistent++;
    
    // Constant
    const int MAX_SIZE = 100;
    
    // Macro constant (preprocessor)
    #define BUFFER_SIZE 1024
    
    return 0;
}
```

### 5. Control Flow

#### Conditionals
```c
int x = 10;

// If-else
if (x > 0) {
    printf("Positive\n");
} else if (x < 0) {
    printf("Negative\n");
} else {
    printf("Zero\n");
}

// Ternary operator
int abs_x = (x >= 0) ? x : -x;

// Switch
switch (x) {
    case 1:
        printf("One\n");
        break;
    case 2:
        printf("Two\n");
        break;
    default:
        printf("Other\n");
        break;
}
```

#### Loops
```c
// While loop
int i = 0;
while (i < 10) {
    printf("%d\n", i);
    i++;
}

// Do-while (always executes at least once)
int j = 0;
do {
    printf("%d\n", j);
    j++;
} while (j < 10);

// For loop
for (int k = 0; k < 10; k++) {
    printf("%d\n", k);
}

// Infinite loop
while (1) {  // or for(;;)
    // Do something
    if (condition) break;
}
```

### 6. Pointers and Memory

#### Pointer Basics
```c
int value = 42;
int *ptr = &value;    // ptr stores address of value

printf("Value: %d\n", value);        // 42
printf("Address: %p\n", (void*)&value);  // Memory address
printf("Pointer: %p\n", (void*)ptr);     // Same address
printf("Dereferenced: %d\n", *ptr);      // 42

// Modify through pointer
*ptr = 100;
printf("New value: %d\n", value);    // 100
```

#### Pointer Arithmetic
```c
int arr[] = {10, 20, 30, 40, 50};
int *p = arr;  // Points to first element

printf("%d\n", *p);       // 10
printf("%d\n", *(p+1));   // 20
printf("%d\n", *(p+2));   // 30

// Pointer increments by size of type
p++;  // Now points to arr[1]
printf("%d\n", *p);       // 20
```

#### Dynamic Memory Allocation
```c
#include <stdlib.h>

// Allocate memory
int *arr = malloc(10 * sizeof(int));
if (arr == NULL) {
    perror("malloc failed");
    return 1;
}

// Use the memory
for (int i = 0; i < 10; i++) {
    arr[i] = i * i;
}

// MUST free when done!
free(arr);
arr = NULL;  // Good practice

// Calloc (allocates and zeroes)
int *zeros = calloc(10, sizeof(int));

// Realloc (resize)
zeros = realloc(zeros, 20 * sizeof(int));

free(zeros);
```

### 7. System Calls

**System Call**: Controlled entry from user space into kernel space.

#### Common System Calls:
- **File I/O**: `open()`, `read()`, `write()`, `close()`
- **Process**: `fork()`, `exec()`, `wait()`, `exit()`
- **Memory**: `brk()`, `mmap()`
- **Signals**: `signal()`, `kill()`

#### Example: Low-Level File I/O

```c
#include <fcntl.h>     // open()
#include <unistd.h>    // read(), write(), close()
#include <stdio.h>

int main(void) {
    // Open file (system call)
    int fd = open("test.txt", O_RDONLY);
    if (fd == -1) {
        perror("open");
        return 1;
    }
    
    // Read from file
    char buffer[100];
    ssize_t bytes_read = read(fd, buffer, sizeof(buffer) - 1);
    if (bytes_read == -1) {
        perror("read");
        close(fd);
        return 1;
    }
    
    buffer[bytes_read] = '\0';  // Null terminate
    
    // Write to stdout (file descriptor 1)
    write(STDOUT_FILENO, buffer, bytes_read);
    
    // Close file
    close(fd);
    
    return 0;
}
```

**Standard File Descriptors**:
- `0` = stdin (standard input)
- `1` = stdout (standard output)
- `2` = stderr (standard error)

### 8. Error Handling

```c
#include <errno.h>
#include <string.h>

int fd = open("nonexistent.txt", O_RDONLY);
if (fd == -1) {
    // errno is automatically set by failed system call
    fprintf(stderr, "Error opening file: %s\n", strerror(errno));
    
    // Or use perror (prints to stderr)
    perror("open");
    
    return 1;
}
```

### 9. POSIX and Standards

**POSIX** (Portable Operating System Interface): Standard for Unix compatibility

**SUS** (Single UNIX Specification): Superset of POSIX

**Linux Aim**: POSIX compliance (not certified, but compatible)

**Benefits**:
- Code portability across Unix-like systems
- Consistent APIs
- Standard behavior

```c
// POSIX feature test macro
#define _POSIX_C_SOURCE 200809L

#include <stdio.h>

int main(void) {
    // Use POSIX features
    return 0;
}
```

### 10. API vs ABI

#### API (Application Programming Interface)
- **Source-level compatibility**
- Function signatures, constants, types
- Recompile for different platforms

#### ABI (Application Binary Interface)
- **Binary-level compatibility**
- Calling conventions, register usage, byte order
- No recompilation needed
- Architecture-specific

**Example**:
- Same C API works on x86, ARM, PowerPC
- Different ABIs require different compiled binaries

## 🔧 Hands-On Labs

### Lab 1: Temperature Converter

```c
// temp_converter.c
#include <stdio.h>

int main(void) {
    float fahr, celsius;
    int lower = 0;     // Lower limit
    int upper = 300;   // Upper limit
    int step = 20;     // Step size
    
    fahr = lower;
    
    printf("Fahrenheit  Celsius\n");
    printf("---------------------\n");
    
    while (fahr <= upper) {
        celsius = (5.0/9.0) * (fahr - 32.0);
        printf("%4.0f        %6.1f\n", fahr, celsius);
        fahr = fahr + step;
    }
    
    return 0;
}
```

```bash
gcc -o temp temp_converter.c
./temp
```

### Lab 2: Character I/O

```c
// copy.c - Copy stdin to stdout
#include <stdio.h>

int main(void) {
    int c;
    
    while ((c = getchar()) != EOF) {
        putchar(c);
    }
    
    return 0;
}
```

```bash
gcc -o copy copy.c
echo "Hello" | ./copy
./copy < input.txt > output.txt
```

### Lab 3: System Call File Copy

```c
// syscopy.c
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>

#define BUFFER_SIZE 4096

int main(int argc, char *argv[]) {
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <source> <dest>\n", argv[0]);
        return 1;
    }
    
    int src = open(argv[1], O_RDONLY);
    if (src == -1) {
        perror("open source");
        return 1;
    }
    
    int dest = open(argv[2], O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (dest == -1) {
        perror("open dest");
        close(src);
        return 1;
    }
    
    char buffer[BUFFER_SIZE];
    ssize_t bytes;
    
    while ((bytes = read(src, buffer, BUFFER_SIZE)) > 0) {
        if (write(dest, buffer, bytes) != bytes) {
            perror("write");
            close(src);
            close(dest);
            return 1;
        }
    }
    
    if (bytes == -1) {
        perror("read");
    }
    
    close(src);
    close(dest);
    
    return 0;
}
```

### Lab 4: Command Line Arguments

```c
// args.c
#include <stdio.h>

int main(int argc, char *argv[]) {
    printf("Number of arguments: %d\n", argc);
    
    for (int i = 0; i < argc; i++) {
        printf("argv[%d] = %s\n", i, argv[i]);
    }
    
    return 0;
}
```

```bash
gcc -o args args.c
./args hello world 123
```

### Lab 5: Simple grep Implementation

```c
// minigrep.c
#include <stdio.h>
#include <string.h>

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <pattern>\n", argv[0]);
        return 1;
    }
    
    char *pattern = argv[1];
    char line[1024];
    
    while (fgets(line, sizeof(line), stdin) != NULL) {
        if (strstr(line, pattern) != NULL) {
            printf("%s", line);
        }
    }
    
    return 0;
}
```

```bash
gcc -o minigrep minigrep.c
cat /etc/passwd | ./minigrep root
```

## ✅ Knowledge Check

1. Why is C called a "portable assembly language"?
2. What's the difference between `getchar()` and `read()`?
3. Why use `5.0/9.0` instead of `5/9` for float division?
4. What's the difference between `malloc()` and `calloc()`?
5. What does `perror()` do?
6. Why must we check for `NULL` after `malloc()`?
7. What's the purpose of `errno`?
8. What are the three standard file descriptors?
9. What's the difference between API and ABI?
10. Why is manual memory management in C both powerful and dangerous?

## 🚀 Advanced Challenges

1. **Build Your Own wc**: Implement `wc` (word count) command
2. **Signal Handler**: Write a program that handles SIGINT (Ctrl+C)
3. **Custom Shell**: Create a simple command shell
4. **Memory Pool**: Implement a memory pool allocator
5. **Binary File Parser**: Write a program to parse ELF binary format

## 📖 Additional Resources

- *The C Programming Language* by Kernighan & Ritchie (K&R) - The Bible
- *C Programming: A Modern Approach* by K.N. King
- [Beej's Guide to C Programming](https://beej.us/guide/bgc/)
- [C Standard Library Reference](https://en.cppreference.com/w/c)

## 📋 Module Checklist

- [ ] Understand C's role in Unix/Linux
- [ ] Set up C development environment
- [ ] Master C data types and control flow
- [ ] Understand pointers and memory
- [ ] Use system calls for I/O
- [ ] Handle errors properly
- [ ] Differentiate API vs ABI
- [ ] Complete all labs
- [ ] Pass knowledge check

---

**Next Module**: [10: Network Stack Deep Dive](../10-network-stack/README.md)

**Previous Module**: [08: Shell Scripting](../08-shell-scripting/README.md)
