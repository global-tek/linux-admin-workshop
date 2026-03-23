# Lab 02: System Calls and File Operations

**Estimated Time:** 70 minutes

## Objective
In this lab, you will learn how to use Linux system calls to interact with the kernel, perform low-level file operations, and understand the difference between system calls and library functions.

## Prerequisites
- Completion of Lab 01 (C Basics)
- Understanding of file descriptors
- GCC compiler installed
- Access to man pages (`man 2` sections)

## Part 1: Introduction to System Calls

### 1.1 Understanding System Calls

System calls are the interface between user space and kernel space.

```c
// syscall-intro.c
#include <stdio.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <errno.h>

int main() {
    // System call to get process ID
    pid_t pid = getpid();
    printf("Process ID: %d\n", pid);
    
    // System call to get parent process ID
    pid_t ppid = getppid();
    printf("Parent Process ID: %d\n", ppid);
    
    // System call to get user ID
    uid_t uid = getuid();
    printf("User ID: %d\n", uid);
    
    // Direct system call using syscall()
    pid_t pid2 = syscall(SYS_getpid);
    printf("PID via syscall(): %d\n", pid2);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o syscall-intro syscall-intro.c
./syscall-intro
```

**Question:** What's the difference between a system call and library function?

### 1.2 Error Handling with errno

```c
// errno-demo.c
#include <stdio.h>
#include <errno.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>

int main() {
    // Try to open non-existent file
    int fd = open("/nonexistent/file.txt", O_RDONLY);
    
    if (fd == -1) {
        printf("Error number: %d\n", errno);
        printf("Error message: %s\n", strerror(errno));
        perror("open");  // Prints error with custom prefix
    }
    
    // Try to open directory as file (should fail)
    fd = open("/etc", O_WRONLY);
    
    if (fd == -1) {
        perror("Trying to open directory for writing");
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o errno-demo errno-demo.c
./errno-demo
```

## Part 2: Low-Level File Operations

### 2.1 open(), read(), write(), close()

```c
// file-ops.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
#include <errno.h>

#define BUFFER_SIZE 1024

int main() {
    int fd;
    ssize_t bytes_read, bytes_written;
    char buffer[BUFFER_SIZE];
    
    // Create/open file for writing
    fd = open("test-file.txt", O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd == -1) {
        perror("open for writing");
        exit(EXIT_FAILURE);
    }
    
    // Write data
    const char *text = "Hello from system calls!\n";
    bytes_written = write(fd, text, strlen(text));
    
    if (bytes_written == -1) {
        perror("write");
        close(fd);
        exit(EXIT_FAILURE);
    }
    
    printf("Wrote %zd bytes\n", bytes_written);
    
    // Close file
    if (close(fd) == -1) {
        perror("close");
        exit(EXIT_FAILURE);
    }
    
    // Open file for reading
    fd = open("test-file.txt", O_RDONLY);
    if (fd == -1) {
        perror("open for reading");
        exit(EXIT_FAILURE);
    }
    
    // Read data
    bytes_read = read(fd, buffer, BUFFER_SIZE - 1);
    if (bytes_read == -1) {
        perror("read");
        close(fd);
        exit(EXIT_FAILURE);
    }
    
    buffer[bytes_read] = '\0';  // Null-terminate
    printf("Read %zd bytes: %s", bytes_read, buffer);
    
    close(fd);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o file-ops file-ops.c
./file-ops
cat test-file.txt
```

### 2.2 lseek() - File Positioning

```c
// lseek-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>

int main() {
    int fd;
    char buffer[20];
    off_t offset;
    
    // Create test file
    fd = open("seek-test.txt", O_RDWR | O_CREAT | O_TRUNC, 0644);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    // Write some data
    write(fd, "0123456789ABCDEFGHIJ", 20);
    
    // Seek to beginning
    offset = lseek(fd, 0, SEEK_SET);
    printf("Current position: %ld\n", offset);
    
    // Read first 5 bytes
    read(fd, buffer, 5);
    buffer[5] = '\0';
    printf("First 5 bytes: %s\n", buffer);
    
    // Seek to position 10
    offset = lseek(fd, 10, SEEK_SET);
    read(fd, buffer, 5);
    buffer[5] = '\0';
    printf("Bytes 10-14: %s\n", buffer);
    
    // Seek relative to current position
    lseek(fd, -10, SEEK_CUR);  // Go back 10 bytes
    read(fd, buffer, 5);
    buffer[5] = '\0';
    printf("After seeking back: %s\n", buffer);
    
    // Seek to end
    offset = lseek(fd, 0, SEEK_END);
    printf("File size: %ld bytes\n", offset);
    
    // Create hole in file (sparse file)
    lseek(fd, 100, SEEK_END);
    write(fd, "X", 1);
    
    offset = lseek(fd, 0, SEEK_END);
    printf("File size after hole: %ld bytes\n", offset);
    
    close(fd);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o lseek-demo lseek-demo.c
./lseek-demo
ls -lh seek-test.txt  # Note the file size
du -h seek-test.txt   # Note disk usage (sparse file)
```

### 2.3 dup() and dup2() - File Descriptor Duplication

```c
// dup-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>

int main() {
    int fd, new_fd;
    
    // Open a file
    fd = open("output.txt", O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    printf("Original FD: %d\n", fd);
    
    // Duplicate file descriptor
    new_fd = dup(fd);
    printf("Duplicated FD: %d\n", new_fd);
    
    // Both FDs point to same file
    write(fd, "Hello ", 6);
    write(new_fd, "World\n", 6);
    
    // Redirect stdout to file using dup2
    int saved_stdout = dup(STDOUT_FILENO);  // Save stdout
    
    if (dup2(fd, STDOUT_FILENO) == -1) {
        perror("dup2");
        exit(EXIT_FAILURE);
    }
    
    // This goes to file, not terminal
    printf("This is redirected to file\n");
    
    // Restore stdout
    dup2(saved_stdout, STDOUT_FILENO);
    close(saved_stdout);
    
    // This goes to terminal
    printf("This is back to terminal\n");
    
    close(fd);
    close(new_fd);
    
    // Show file contents
    system("cat output.txt");
    
    return 0;
}
```

Compile and run:
```bash
gcc -o dup-demo dup-demo.c
./dup-demo
```

## Part 3: File Metadata and stat()

### 3.1 stat(), fstat(), lstat()

```c
// stat-demo.c
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <time.h>
#include <pwd.h>
#include <grp.h>
#include <unistd.h>

void print_file_info(const char *path) {
    struct stat sb;
    
    if (stat(path, &sb) == -1) {
        perror("stat");
        return;
    }
    
    printf("File: %s\n", path);
    printf("  Size: %ld bytes\n", sb.st_size);
    printf("  Blocks: %ld\n", sb.st_blocks);
    printf("  Block size: %ld\n", sb.st_blksize);
    printf("  Inode: %ld\n", sb.st_ino);
    printf("  Links: %ld\n", sb.st_nlink);
    
    // File type
    printf("  Type: ");
    if (S_ISREG(sb.st_mode))  printf("Regular file\n");
    else if (S_ISDIR(sb.st_mode))  printf("Directory\n");
    else if (S_ISLNK(sb.st_mode))  printf("Symbolic link\n");
    else if (S_ISCHR(sb.st_mode))  printf("Character device\n");
    else if (S_ISBLK(sb.st_mode))  printf("Block device\n");
    else if (S_ISFIFO(sb.st_mode)) printf("FIFO/pipe\n");
    else if (S_ISSOCK(sb.st_mode)) printf("Socket\n");
    else printf("Unknown\n");
    
    // Permissions
    printf("  Permissions: %o\n", sb.st_mode & 0777);
    printf("  Owner UID: %d", sb.st_uid);
    struct passwd *pw = getpwuid(sb.st_uid);
    if (pw) printf(" (%s)", pw->pw_name);
    printf("\n");
    
    printf("  Group GID: %d", sb.st_gid);
    struct group *gr = getgrgid(sb.st_gid);
    if (gr) printf(" (%s)", gr->gr_name);
    printf("\n");
    
    // Times
    printf("  Access time: %s", ctime(&sb.st_atime));
    printf("  Modify time: %s", ctime(&sb.st_mtime));
    printf("  Change time: %s", ctime(&sb.st_ctime));
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <file>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    print_file_info(argv[1]);
    
    return 0;
}
```

Compile and run:
```bash
gcc -o stat-demo stat-demo.c
./stat-demo /etc/passwd
./stat-demo /bin/ls
```

### 3.2 File Permissions - chmod() and access()

```c
// permissions.c
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>

int main() {
    const char *filename = "test-perms.txt";
    int fd;
    
    // Create file
    fd = open(filename, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd == -1) {
        perror("open");
        exit(EXIT_FAILURE);
    }
    
    write(fd, "Test file for permissions\n", 26);
    close(fd);
    
    printf("Initial permissions: ");
    system("ls -l test-perms.txt");
    
    // Change permissions to 600 (rw-------)
    if (chmod(filename, S_IRUSR | S_IWUSR) == -1) {
        perror("chmod");
        exit(EXIT_FAILURE);
    }
    
    printf("After chmod 600: ");
    system("ls -l test-perms.txt");
    
    // Check access
    if (access(filename, R_OK) == 0) {
        printf("File is readable\n");
    }
    
    if (access(filename, W_OK) == 0) {
        printf("File is writable\n");
    }
    
    if (access(filename, X_OK) == -1) {
        printf("File is NOT executable\n");
    }
    
    // Make executable
    chmod(filename, S_IRUSR | S_IWUSR | S_IXUSR);
    
    printf("After adding execute: ");
    system("ls -l test-perms.txt");
    
    return 0;
}
```

Compile and run:
```bash
gcc -o permissions permissions.c
./permissions
```

## Part 4: Directory Operations

### 4.1 mkdir(), rmdir(), chdir()

```c
// dir-ops.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/stat.h>
#include <fcntl.h>

int main() {
    char cwd[1024];
    
    // Get current directory
    if (getcwd(cwd, sizeof(cwd)) != NULL) {
        printf("Current directory: %s\n", cwd);
    }
    
    // Create directory
    if (mkdir("test-dir", 0755) == -1) {
        perror("mkdir");
    } else {
        printf("Created directory: test-dir\n");
    }
    
    // Change to directory
    if (chdir("test-dir") == -1) {
        perror("chdir");
        exit(EXIT_FAILURE);
    }
    
    getcwd(cwd, sizeof(cwd));
    printf("Changed to: %s\n", cwd);
    
    // Create file in current directory
    int fd = open("file-in-dir.txt", O_WRONLY | O_CREAT, 0644);
    write(fd, "Hello\n", 6);
    close(fd);
    
    printf("Created file\n");
    system("ls -l");
    
    // Go back
    chdir("..");
    getcwd(cwd, sizeof(cwd));
    printf("Back to: %s\n", cwd);
    
    // Remove directory (must be empty or will fail)
    // First remove the file
    if (unlink("test-dir/file-in-dir.txt") == 0) {
        printf("Removed file\n");
    }
    
    // Now remove directory
    if (rmdir("test-dir") == 0) {
        printf("Removed directory\n");
    }
    
    return 0;
}
```

Compile and run:
```bash
gcc -o dir-ops dir-ops.c
./dir-ops
```

### 4.2 Reading Directories - opendir(), readdir()

```c
// read-dir.c
#include <stdio.h>
#include <stdlib.h>
#include <dirent.h>
#include <sys/stat.h>
#include <string.h>

void list_directory(const char *path) {
    DIR *dir;
    struct dirent *entry;
    struct stat sb;
    char fullpath[1024];
    
    dir = opendir(path);
    if (dir == NULL) {
        perror("opendir");
        return;
    }
    
    printf("Contents of %s:\n", path);
    printf("%-30s %10s %s\n", "Name", "Size", "Type");
    printf("%s\n", "-----------------------------------------------------------");
    
    while ((entry = readdir(dir)) != NULL) {
        // Build full path
        snprintf(fullpath, sizeof(fullpath), "%s/%s", path, entry->d_name);
        
        // Get file info
        if (stat(fullpath, &sb) == -1) {
            continue;
        }
        
        // Determine type
        char type = '?';
        if (S_ISREG(sb.st_mode))  type = 'f';
        else if (S_ISDIR(sb.st_mode))  type = 'd';
        else if (S_ISLNK(sb.st_mode))  type = 'l';
        
        printf("%-30s %10ld %c\n", entry->d_name, sb.st_size, type);
    }
    
    closedir(dir);
}

int main(int argc, char *argv[]) {
    const char *path = (argc > 1) ? argv[1] : ".";
    list_directory(path);
    return 0;
}
```

Compile and run:
```bash
gcc -o read-dir read-dir.c
./read-dir /etc
./read-dir .
```

## Part 5: Process-Related System Calls

### 5.1 fork() and exec()

```c
// fork-exec.c
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>

int main() {
    pid_t pid;
    int status;
    
    printf("Parent PID: %d\n", getpid());
    
    pid = fork();
    
    if (pid == -1) {
        perror("fork");
        exit(EXIT_FAILURE);
    } else if (pid == 0) {
        // Child process
        printf("Child PID: %d\n", getpid());
        printf("Child's parent PID: %d\n", getppid());
        
        // Execute ls command
        printf("Child executing 'ls -l'\n");
        execlp("ls", "ls", "-l", NULL);
        
        // If exec returns, it failed
        perror("execlp");
        exit(EXIT_FAILURE);
    } else {
        // Parent process
        printf("Parent created child with PID: %d\n", pid);
        printf("Parent waiting for child...\n");
        
        // Wait for child to complete
        waitpid(pid, &status, 0);
        
        if (WIFEXITED(status)) {
            printf("Child exited with status: %d\n", WEXITSTATUS(status));
        }
    }
    
    printf("Parent terminating\n");
    
    return 0;
}
```

Compile and run:
```bash
gcc -o fork-exec fork-exec.c
./fork-exec
```

## Challenge Exercises

### Challenge 1: File Copy Using System Calls

Implement `cp` command using only system calls:

**Task:**
1. Open source file for reading
2. Create destination file
3. Copy data in chunks
4. Preserve permissions
5. Handle errors

<details>
<summary>Solution</summary>

```c
// file-copy.c
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include <errno.h>

#define BUFFER_SIZE 4096

int main(int argc, char *argv[]) {
    int src_fd, dest_fd;
    ssize_t bytes_read, bytes_written;
    char buffer[BUFFER_SIZE];
    struct stat src_stat;
    
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <source> <destination>\n", argv[0]);
        exit(EXIT_FAILURE);
    }
    
    // Open source file
    src_fd = open(argv[1], O_RDONLY);
    if (src_fd == -1) {
        perror("Error opening source file");
        exit(EXIT_FAILURE);
    }
    
    // Get source file permissions
    if (fstat(src_fd, &src_stat) == -1) {
        perror("fstat");
        close(src_fd);
        exit(EXIT_FAILURE);
    }
    
    // Create destination file with same permissions
    dest_fd = open(argv[2], O_WRONLY | O_CREAT | O_TRUNC, src_stat.st_mode);
    if (dest_fd == -1) {
        perror("Error creating destination file");
        close(src_fd);
        exit(EXIT_FAILURE);
    }
    
    // Copy data
    while ((bytes_read = read(src_fd, buffer, BUFFER_SIZE)) > 0) {
        bytes_written = write(dest_fd, buffer, bytes_read);
        
        if (bytes_written != bytes_read) {
            perror("Error writing to destination");
            close(src_fd);
            close(dest_fd);
            exit(EXIT_FAILURE);
        }
    }
    
    if (bytes_read == -1) {
        perror("Error reading from source");
        close(src_fd);
        close(dest_fd);
        exit(EXIT_FAILURE);
    }
    
    // Close files
    close(src_fd);
    close(dest_fd);
    
    printf("File copied successfully\n");
    
    return 0;
}
```

Test:
```bash
gcc -o file-copy file-copy.c
echo "Test content" > source.txt
./file-copy source.txt destination.txt
cat destination.txt
```
</details>

### Challenge 2: Directory Tree Walker

Recursively walk directory tree using system calls:

**Task:**
1. Use opendir/readdir
2. Recursively traverse subdirectories
3. Count files and directories
4. Calculate total size
5. Display tree structure

<details>
<summary>Solution</summary>

```c
// tree-walker.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>
#include <unistd.h>

typedef struct {
    long total_files;
    long total_dirs;
    off_t total_size;
} Stats;

void walk_directory(const char *path, int depth, Stats *stats) {
    DIR *dir;
    struct dirent *entry;
    struct stat sb;
    char fullpath[1024];
    
    dir = opendir(path);
    if (dir == NULL) {
        return;  // Skip inaccessible directories
    }
    
    while ((entry = readdir(dir)) != NULL) {
        // Skip . and ..
        if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
            continue;
        }
        
        // Build full path
        snprintf(fullpath, sizeof(fullpath), "%s/%s", path, entry->d_name);
        
        // Get file info
        if (lstat(fullpath, &sb) == -1) {
            continue;
        }
        
        // Print with indentation
        for (int i = 0; i < depth; i++) {
            printf("  ");
        }
        
        if (S_ISDIR(sb.st_mode)) {
            printf("📁 %s/\n", entry->d_name);
            stats->total_dirs++;
            walk_directory(fullpath, depth + 1, stats);
        } else {
            printf("📄 %s (%ld bytes)\n", entry->d_name, sb.st_size);
            stats->total_files++;
            stats->total_size += sb.st_size;
        }
    }
    
    closedir(dir);
}

int main(int argc, char *argv[]) {
    const char *path = (argc > 1) ? argv[1] : ".";
    Stats stats = {0, 0, 0};
    
    printf("Directory tree of: %s\n", path);
    printf("========================\n");
    
    walk_directory(path, 0, &stats);
    
    printf("\n========================\n");
    printf("Total files: %ld\n", stats.total_files);
    printf("Total directories: %ld\n", stats.total_dirs);
    printf("Total size: %ld bytes\n", stats.total_size);
    
    return 0;
}
```

Test:
```bash
gcc -o tree-walker tree-walker.c
./tree-walker /etc
```
</details>

### Challenge 3: Simple Shell

Create a simple shell using fork/exec:

**Task:**
1. Read commands in loop
2. Parse command and arguments
3. Fork and execute commands
4. Handle built-in commands (cd, exit)
5. Report child exit status

<details>
<summary>Solution</summary>

```c
// simple-shell.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

#define MAX_ARGS 64
#define MAX_LINE 1024

void parse_command(char *line, char **argv) {
    int i = 0;
    char *token = strtok(line, " \t\n");
    
    while (token != NULL && i < MAX_ARGS - 1) {
        argv[i++] = token;
        token = strtok(NULL, " \t\n");
    }
    
    argv[i] = NULL;
}

int main() {
    char line[MAX_LINE];
    char *argv[MAX_ARGS];
    pid_t pid;
    int status;
    
    printf("Simple Shell (type 'exit' to quit)\n");
    
    while (1) {
        printf("$ ");
        fflush(stdout);
        
        // Read command
        if (fgets(line, sizeof(line), stdin) == NULL) {
            break;
        }
        
        // Remove newline
        line[strcspn(line, "\n")] = 0;
        
        // Skip empty lines
        if (strlen(line) == 0) {
            continue;
        }
        
        // Parse command
        parse_command(line, argv);
        
        if (argv[0] == NULL) {
            continue;
        }
        
        // Built-in commands
        if (strcmp(argv[0], "exit") == 0) {
            break;
        }
        
        if (strcmp(argv[0], "cd") == 0) {
            if (argv[1] == NULL) {
                fprintf(stderr, "cd: missing argument\n");
            } else {
                if (chdir(argv[1]) == -1) {
                    perror("cd");
                }
            }
            continue;
        }
        
        // Fork and execute
        pid = fork();
        
        if (pid == -1) {
            perror("fork");
        } else if (pid == 0) {
            // Child process
            execvp(argv[0], argv);
            perror("execvp");
            exit(EXIT_FAILURE);
        } else {
            // Parent process - wait for child
            waitpid(pid, &status, 0);
            
            if (WIFEXITED(status) && WEXITSTATUS(status) != 0) {
                fprintf(stderr, "Command exited with status %d\n", WEXITSTATUS(status));
            }
        }
    }
    
    printf("Goodbye!\n");
    
    return 0;
}
```

Test:
```bash
gcc -o simple-shell simple-shell.c
./simple-shell
# Try these commands in the shell:
# ls -l
# pwd
# cd /tmp
# pwd
# exit
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Use open(), read(), write(), close() for file I/O
- [ ] Handle errors using errno and perror()
- [ ] Use lseek() for file positioning
- [ ] Duplicate file descriptors with dup/dup2
- [ ] Get file metadata with stat/fstat
- [ ] Modify file permissions with chmod()
- [ ] Create and remove directories
- [ ] Read directory contents
- [ ] Fork processes and exec new programs
- [ ] Wait for child processes
- [ ] Understand difference between system calls and library functions

## Quick Reference

```c
// File operations
int open(const char *path, int flags, mode_t mode);
ssize_t read(int fd, void *buf, size_t count);
ssize_t write(int fd, const void *buf, size_t count);
int close(int fd);
off_t lseek(int fd, off_t offset, int whence);

// File info
int stat(const char *path, struct stat *buf);
int fstat(int fd, struct stat *buf);
int chmod(const char *path, mode_t mode);
int access(const char *path, int mode);

// Directories
int mkdir(const char *path, mode_t mode);
int rmdir(const char *path);
DIR *opendir(const char *name);
struct dirent *readdir(DIR *dirp);
int closedir(DIR *dirp);

// Processes
pid_t fork(void);
int exec*(const char *path, ...);
pid_t wait(int *status);
pid_t waitpid(pid_t pid, int *status, int options);
```

## Cleanup

```bash
rm -f syscall-intro errno-demo file-ops lseek-demo dup-demo
rm -f stat-demo permissions dir-ops read-dir fork-exec
rm -f file-copy tree-walker simple-shell
rm -f test-file.txt seek-test.txt output.txt test-perms.txt
rm -f source.txt destination.txt
```

## Additional Resources

- `man 2 syscalls` - List of all system calls
- `man 2 open`, `man 2 read`, `man 2 write` - File I/O
- `man 2 stat` - File metadata
- `man 2 fork`, `man 2 exec` - Process creation
- "The Linux Programming Interface" by Michael Kerrisk

---

**Next Lab:** [Lab 03: Inter-Process Communication](lab03-ipc.md)
