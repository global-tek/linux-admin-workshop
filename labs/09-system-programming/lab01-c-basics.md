# Lab 1: C Programming Basics for System Programming

## Objective
Learn fundamental C programming concepts needed for Linux system programming.

## Prerequisites
- GCC compiler installed (`sudo apt install build-essential`)
- Text editor (vim, nano, or VS Code)
- Basic command line knowledge

## Estimated Time
60 minutes

---

## Part 1: Hello World and Compilation

### Exercise 1.1: Your First C Program

```bash
# Create a workspace
mkdir -p ~/c-programming
cd ~/c-programming

# Create hello.c
cat > hello.c << 'EOF'
#include <stdio.h>

int main() {
    printf("Hello, World!\n");
    printf("Welcome to C programming!\n");
    return 0;
}
EOF

# View the source
cat hello.c
```

### Exercise 1.2: Compile and Run

```bash
# Compile the program
gcc hello.c -o hello

# Check the output file
ls -lh hello
file hello

# Run it
./hello
```

**Expected Output:**
```
Hello, World!
Welcome to C programming!
```

### Exercise 1.3: Understanding the Compilation Process

```bash
# Preprocessing only
gcc -E hello.c -o hello.i
head -20 hello.i  # See all the includes expanded

# Compilation to assembly
gcc -S hello.c -o hello.s
cat hello.s  # See assembly code

# Compilation to object file
gcc -c hello.c -o hello.o
file hello.o

# Linking to create executable
gcc hello.o -o hello

# All steps in one command
gcc hello.c -o hello
```

**Questions:**
1. What does the preprocessor do? _______________________
2. What is an object file? _______________________
3. What does the linker do? _______________________

---

## Part 2: Variables and Data Types

### Exercise 2.1: Basic Data Types

```bash
cat > datatypes.c << 'EOF'
#include <stdio.h>

int main() {
    // Integer types
    char c = 'A';
    short s = 32767;
    int i = 2147483647;
    long l = 9223372036854775807L;
    
    // Unsigned types
    unsigned int ui = 4294967295U;
    
    // Floating point
    float f = 3.14159f;
    double d = 3.14159265358979;
    
    // Print sizes
    printf("Size of char: %zu bytes\n", sizeof(char));
    printf("Size of short: %zu bytes\n", sizeof(short));
    printf("Size of int: %zu bytes\n", sizeof(int));
    printf("Size of long: %zu bytes\n", sizeof(long));
    printf("Size of float: %zu bytes\n", sizeof(float));
    printf("Size of double: %zu bytes\n", sizeof(double));
    
    printf("\n");
    
    // Print values
    printf("char: %c (as int: %d)\n", c, c);
    printf("short: %hd\n", s);
    printf("int: %d\n", i);
    printf("long: %ld\n", l);
    printf("unsigned int: %u\n", ui);
    printf("float: %f\n", f);
    printf("double: %lf\n", d);
    
    return 0;
}
EOF

gcc datatypes.c -o datatypes
./datatypes
```

### Exercise 2.2: Pointers

```bash
cat > pointers.c << 'EOF'
#include <stdio.h>

int main() {
    int x = 42;
    int *ptr = &x;  // Pointer to x
    
    printf("Value of x: %d\n", x);
    printf("Address of x: %p\n", (void*)&x);
    printf("Value of ptr: %p\n", (void*)ptr);
    printf("Value pointed to by ptr: %d\n", *ptr);
    
    // Modify through pointer
    *ptr = 100;
    printf("\nAfter *ptr = 100:\n");
    printf("Value of x: %d\n", x);
    printf("Value pointed to by ptr: %d\n", *ptr);
    
    // Pointer arithmetic
    int arr[] = {10, 20, 30, 40, 50};
    int *p = arr;
    
    printf("\nArray elements using pointer arithmetic:\n");
    for (int i = 0; i < 5; i++) {
        printf("arr[%d] = %d (address: %p)\n", i, *(p + i), (void*)(p + i));
    }
    
    return 0;
}
EOF

gcc pointers.c -o pointers
./pointers
```

---

## Part 3: Functions and Memory

### Exercise 3.1: Functions

```bash
cat > functions.c << 'EOF'
#include <stdio.h>

// Function prototypes
int add(int a, int b);
int factorial(int n);
void swap(int *a, int *b);
void print_array(int arr[], int size);

int main() {
    // Test add
    int sum = add(5, 3);
    printf("5 + 3 = %d\n", sum);
    
    // Test factorial
    printf("5! = %d\n", factorial(5));
    
    // Test swap
    int x = 10, y = 20;
    printf("\nBefore swap: x=%d, y=%d\n", x, y);
    swap(&x, &y);
    printf("After swap: x=%d, y=%d\n", x, y);
    
    // Test array printing
    int numbers[] = {1, 2, 3, 4, 5};
    printf("\nArray elements:\n");
    print_array(numbers, 5);
    
    return 0;
}

int add(int a, int b) {
    return a + b;
}

int factorial(int n) {
    if (n <= 1) return 1;
    return n * factorial(n - 1);
}

void swap(int *a, int *b) {
    int temp = *a;
    *a = *b;
    *b = temp;
}

void print_array(int arr[], int size) {
    for (int i = 0; i < size; i++) {
        printf("  arr[%d] = %d\n", i, arr[i]);
    }
}
EOF

gcc functions.c -o functions
./functions
```

### Exercise 3.2: Dynamic Memory Allocation

```bash
cat > memory.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main() {
    // Allocate memory for an integer
    int *num = (int*)malloc(sizeof(int));
    if (num == NULL) {
        fprintf(stderr, "Memory allocation failed\n");
        return 1;
    }
    *num = 42;
    printf("Allocated integer: %d\n", *num);
    free(num);
    
    // Allocate array
    int size = 5;
    int *arr = (int*)malloc(size * sizeof(int));
    if (arr == NULL) {
        fprintf(stderr, "Memory allocation failed\n");
        return 1;
    }
    
    // Initialize array
    for (int i = 0; i < size; i++) {
        arr[i] = i * 10;
    }
    
    printf("\nDynamically allocated array:\n");
    for (int i = 0; i < size; i++) {
        printf("arr[%d] = %d\n", i, arr[i]);
    }
    
    free(arr);
    
    // Allocate string
    char *str = (char*)malloc(20 * sizeof(char));
    if (str == NULL) {
        fprintf(stderr, "Memory allocation failed\n");
        return 1;
    }
    
    strcpy(str, "Hello, malloc!");
    printf("\nDynamic string: %s\n", str);
    free(str);
    
    // Using calloc (initializes to zero)
    int *zeros = (int*)calloc(5, sizeof(int));
    printf("\nCalloc initialized array:\n");
    for (int i = 0; i < 5; i++) {
        printf("zeros[%d] = %d\n", i, zeros[i]);
    }
    free(zeros);
    
    return 0;
}
EOF

gcc memory.c -o memory
./memory
```

---

## Part 4: Structures and File I/O

### Exercise 4.1: Structures

```bash
cat > structures.c << 'EOF'
#include <stdio.h>
#include <string.h>

struct Person {
    char name[50];
    int age;
    float height;
};

typedef struct {
    int x;
    int y;
} Point;

void print_person(struct Person p);
float distance(Point p1, Point p2);

int main() {
    // Create and initialize a person
    struct Person alice;
    strcpy(alice.name, "Alice");
    alice.age = 30;
    alice.height = 5.6;
    
    print_person(alice);
    
    // Using typedef
    Point p1 = {0, 0};
    Point p2 = {3, 4};
    
    printf("\nPoint 1: (%d, %d)\n", p1.x, p1.y);
    printf("Point 2: (%d, %d)\n", p2.x, p2.y);
    printf("Distance: %.2f\n", distance(p1, p2));
    
    // Array of structures
    struct Person people[3] = {
        {"Bob", 25, 5.9},
        {"Carol", 28, 5.5},
        {"Dave", 35, 6.1}
    };
    
    printf("\nList of people:\n");
    for (int i = 0; i < 3; i++) {
        print_person(people[i]);
    }
    
    return 0;
}

void print_person(struct Person p) {
    printf("Name: %s, Age: %d, Height: %.1f\n", p.name, p.age, p.height);
}

float distance(Point p1, Point p2) {
    int dx = p2.x - p1.x;
    int dy = p2.y - p1.y;
    return sqrt(dx*dx + dy*dy);
}
EOF

gcc structures.c -o structures -lm  # -lm links math library
./structures
```

### Exercise 4.2: File I/O

```bash
cat > fileio.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>

int main() {
    FILE *fp;
    char buffer[100];
    
    // Write to file
    fp = fopen("test.txt", "w");
    if (fp == NULL) {
        perror("Error opening file for writing");
        return 1;
    }
    
    fprintf(fp, "Line 1: Hello, World!\n");
    fprintf(fp, "Line 2: C programming\n");
    fprintf(fp, "Line 3: File I/O\n");
    fclose(fp);
    printf("Data written to test.txt\n");
    
    // Read from file
    fp = fopen("test.txt", "r");
    if (fp == NULL) {
        perror("Error opening file for reading");
        return 1;
    }
    
    printf("\nReading from test.txt:\n");
    while (fgets(buffer, sizeof(buffer), fp) != NULL) {
        printf("%s", buffer);
    }
    fclose(fp);
    
    // Append to file
    fp = fopen("test.txt", "a");
    if (fp == NULL) {
        perror("Error opening file for appending");
        return 1;
    }
    
    fprintf(fp, "Line 4: Appended line\n");
    fclose(fp);
    
    // Read again
    fp = fopen("test.txt", "r");
    printf("\nAfter appending:\n");
    while (fgets(buffer, sizeof(buffer), fp) != NULL) {
        printf("%s", buffer);
    }
    fclose(fp);
    
    return 0;
}
EOF

gcc fileio.c -o fileio
./fileio
cat test.txt
```

---

## Part 5: Error Handling

### Exercise 5.1: Error Checking

```bash
cat > errors.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <string.h>

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <filename>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    FILE *fp = fopen(argv[1], "r");
    if (fp == NULL) {
        fprintf(stderr, "Error opening file '%s': %s\n", 
                argv[1], strerror(errno));
        exit(EXIT_FAILURE);
    }
    
    printf("Successfully opened file: %s\n", argv[1]);
    
    char buffer[256];
    size_t bytes_read = fread(buffer, 1, sizeof(buffer) - 1, fp);
    if (ferror(fp)) {
        fprintf(stderr, "Error reading file: %s\n", strerror(errno));
        fclose(fp);
        exit(EXIT_FAILURE);
    }
    
    buffer[bytes_read] = '\0';
    printf("Read %zu bytes:\n", bytes_read);
    printf("%s\n", buffer);
    
    if (fclose(fp) != 0) {
        fprintf(stderr, "Error closing file: %s\n", strerror(errno));
        exit(EXIT_FAILURE);
    }
    
    return EXIT_SUCCESS;
}
EOF

gcc errors.c -o errors

# Test with existing file
./errors test.txt

# Test with non-existent file
./errors nonexistent.txt

# Test with no arguments
./errors
```

---

## Part 6: Compilation Flags and Debugging

### Exercise 6.1: Compiler Warnings

```bash
cat > warnings.c << 'EOF'
#include <stdio.h>

int main() {
    int x = 10;
    float y = 3.14;
    
    // This will cause a warning
    int z = x + y;
    
    printf("Result: %d\n", z);
    
    // Unused variable (warning)
    int unused = 42;
    
    return 0;
}
EOF

# Compile without warnings
gcc warnings.c -o warnings

# Compile with all warnings
gcc -Wall warnings.c -o warnings

# Compile with extra warnings
gcc -Wall -Wextra warnings.c -o warnings

# Treat warnings as errors
gcc -Wall -Werror warnings.c -o warnings
```

### Exercise 6.2: Debugging with GDB

```bash
cat > debug.c << 'EOF'
#include <stdio.h>

int factorial(int n) {
    if (n <= 1) return 1;
    return n * factorial(n - 1);
}

int main() {
    int num = 5;
    int result = factorial(num);
    printf("%d! = %d\n", num, result);
    
    int arr[5] = {1, 2, 3, 4, 5};
    int sum = 0;
    
    for (int i = 0; i < 5; i++) {
        sum += arr[i];
    }
    
    printf("Sum: %d\n", sum);
    
    return 0;
}
EOF

# Compile with debugging symbols
gcc -g debug.c -o debug

# Run in GDB
# gdb ./debug
# (gdb) break main
# (gdb) run
# (gdb) next
# (gdb) print num
# (gdb) continue
# (gdb) quit

# Run with valgrind (if installed)
# valgrind --leak-check=full ./debug
```

---

## Challenge Exercises

### Challenge 1: String Utilities

Write a program that implements these string functions:
- String length
- String copy
- String concatenation
- String comparison

**Without using <string.h> functions!**

<details>
<summary>Solution</summary>

```bash
cat > string_utils.c << 'EOF'
#include <stdio.h>

int my_strlen(const char *str) {
    int len = 0;
    while (str[len] != '\0') {
        len++;
    }
    return len;
}

void my_strcpy(char *dest, const char *src) {
    int i = 0;
    while ((dest[i] = src[i]) != '\0') {
        i++;
    }
}

void my_strcat(char *dest, const char *src) {
    int dest_len = my_strlen(dest);
    int i = 0;
    while ((dest[dest_len + i] = src[i]) != '\0') {
        i++;
    }
}

int my_strcmp(const char *s1, const char *s2) {
    int i = 0;
    while (s1[i] != '\0' && s2[i] != '\0') {
        if (s1[i] != s2[i]) {
            return s1[i] - s2[i];
        }
        i++;
    }
    return s1[i] - s2[i];
}

int main() {
    char str1[50] = "Hello";
    char str2[50];
    
    printf("Length of '%s': %d\n", str1, my_strlen(str1));
    
    my_strcpy(str2, str1);
    printf("Copied string: %s\n", str2);
    
    my_strcat(str1, " World");
    printf("Concatenated: %s\n", str1);
    
    int cmp = my_strcmp("abc", "abc");
    printf("Compare 'abc' and 'abc': %d\n", cmp);
    
    cmp = my_strcmp("abc", "abd");
    printf("Compare 'abc' and 'abd': %d\n", cmp);
    
    return 0;
}
EOF

gcc string_utils.c -o string_utils
./string_utils
```
</details>

### Challenge 2: Linked List

Implement a simple linked list with:
- Insert at beginning
- Insert at end
- Print list
- Free list

<details>
<summary>Solution</summary>

```bash
cat > linked_list.c << 'EOF'
#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    int data;
    struct Node *next;
} Node;

Node* create_node(int data) {
    Node *new_node = (Node*)malloc(sizeof(Node));
    if (new_node == NULL) {
        fprintf(stderr, "Memory allocation failed\n");
        exit(1);
    }
    new_node->data = data;
    new_node->next = NULL;
    return new_node;
}

void insert_beginning(Node **head, int data) {
    Node *new_node = create_node(data);
    new_node->next = *head;
    *head = new_node;
}

void insert_end(Node **head, int data) {
    Node *new_node = create_node(data);
    
    if (*head == NULL) {
        *head = new_node;
        return;
    }
    
    Node *current = *head;
    while (current->next != NULL) {
        current = current->next;
    }
    current->next = new_node;
}

void print_list(Node *head) {
    Node *current = head;
    printf("List: ");
    while (current != NULL) {
        printf("%d -> ", current->data);
        current = current->next;
    }
    printf("NULL\n");
}

void free_list(Node *head) {
    Node *current = head;
    while (current != NULL) {
        Node *temp = current;
        current = current->next;
        free(temp);
    }
}

int main() {
    Node *head = NULL;
    
    insert_end(&head, 10);
    insert_end(&head, 20);
    insert_end(&head, 30);
    print_list(head);
    
    insert_beginning(&head, 5);
    print_list(head);
    
    free_list(head);
    
    return 0;
}
EOF

gcc linked_list.c -o linked_list
./linked_list
```
</details>

### Challenge 3: Binary File I/O

Write a program that:
- Saves an array of integers to a binary file
- Reads it back and verifies the data

---

## Verification Checklist

- [ ] Successfully compiled and ran hello.c
- [ ] Understood compilation stages (preprocessing, assembly, object, linking)
- [ ] Worked with all basic data types
- [ ] Used pointers and pointer arithmetic
- [ ] Implemented functions with various parameter types
- [ ] Allocated and freed dynamic memory
- [ ] Created and used structures
- [ ] Performed file I/O operations
- [ ] Added proper error handling
- [ ] Compiled with warnings enabled
- [ ] Completed at least one challenge exercise

---

## Cleanup

```bash
cd ~
rm -rf c-programming

# Verify
ls -ld c-programming 2>/dev/null || echo "Cleanup successful"
```

---

## Next Steps

Proceed to **Lab 2: System Calls and Low-Level I/O** to learn how programs interact with the operating system.

---

**Congratulations! You've completed Lab 1: C Programming Basics!** 🎉
