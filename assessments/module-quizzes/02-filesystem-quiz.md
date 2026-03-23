# Module 02: File System & Directory Structure - Quiz

**Time Limit**: 15 minutes  
**Passing Score**: 70% (14/20 correct)

---

## Section 1: File System Hierarchy (5 questions)

### Question 1
What is the purpose of the `/etc` directory?

A) User home directories  
B) System configuration files  
C) Temporary files  
D) Binary executables  

**Answer**: B

### Question 2
Where are user home directories typically located?

A) `/usr`  
B) `/home`  
C) `/root`  
D) `/var`  

**Answer**: B

### Question 3
Which directory contains system binaries essential for booting?

A) `/usr/bin`  
B) `/opt`  
C) `/bin` or `/usr/bin`  
D) `/sbin`  

**Answer**: D (or C for general binaries)

### Question 4
What type of files are stored in `/var/log`?

A) Variable data  
B) Log files  
C) Temporary files  
D) Configuration files  

**Answer**: B

### Question 5
The `/proc` filesystem contains:

A) Process and kernel information  
B) Permanent data storage  
C) User programs  
D) System backups  

**Answer**: A

---

## Section 2: File Types and Permissions (5 questions)

### Question 6
What does the first character in `drwxr-xr-x` indicate?

A) The file is executable  
B) It's a directory  
C) The file is readable  
D) It belongs to root  

**Answer**: B

### Question 7
In the permission string `rwxr-x---`, what permissions does the group have?

A) Read, write, execute  
B) Read and execute  
C) Read only  
D) No permissions  

**Answer**: B

### Question 8
What command shows detailed file information including permissions?

A) `ls`  
B) `ls -l`  
C) `file`  
D) `stat`  

**Answer**: B (or D)

### Question 9
Which of these are valid file types in Linux? (Select all that apply)

A) Regular file  
B) Directory  
C) Symbolic link  
D) Block device  
E) All of the above  

**Answer**: E

### Question 10
What does a symbolic link do?

A) Creates a copy of a file  
B) Points to another file or directory  
C) Compresses a file  
D) Encrypts a file  

**Answer**: B

---

## Section 3: Disk Usage and Mounting (5 questions)

### Question 11
Which command shows disk space usage by filesystem?

A) `du`  
B) `df`  
C) `disk`  
D) `space`  

**Answer**: B

### Question 12
What command shows the space used by a directory?

A) `df`  
B) `ls -s`  
C) `du`  
D) `size`  

**Answer**: C

### Question 13
Where is the filesystem mount information stored?

A) `/etc/fstab`  
B) `/etc/mount`  
C) `/proc/mounts`  
D) Both A and C  

**Answer**: D

### Question 14
What command mounts a filesystem?

A) `attach`  
B) `mount`  
C) `connect`  
D) `link`  

**Answer**: B

### Question 15
To mount `/dev/sdb1` to `/mnt/data`, you would use:

A) `mount /dev/sdb1 /mnt/data`  
B) `mount /mnt/data /dev/sdb1`  
C) `attach /dev/sdb1 /mnt/data`  
D) `link /dev/sdb1 /mnt/data`  

**Answer**: A

---

## Section 4: Finding Files (3 questions)

### Question 16
Which command finds files by name pattern?

A) `search`  
B) `find`  
C) `locate`  
D) Both B and C  

**Answer**: D

### Question 17
What is the difference between `find` and `locate`?

A) No difference  
B) `find` searches in real-time, `locate` uses a database  
C) `locate` is more accurate  
D) `find` only works for files, `locate` for directories  

**Answer**: B

### Question 18
To find all files modified in the last 7 days, you use:

A) `find . -mtime 7`  
B) `find . -mtime -7`  
C) `find . -modified 7`  
D) `locate -mtime 7`  

**Answer**: B

---

## Section 5: Inodes and Advanced Concepts (2 questions)

### Question 19
What is an inode?

A) A type of file  
B) A data structure containing file metadata  
C) A directory  
D) A user account  

**Answer**: B

### Question 20
How many inodes can a file have in a standard filesystem?

A) Unlimited  
B) One  
C) One per hard link  
D) 256  

**Answer**: B (the file has one inode, but can have multiple hard links pointing to it)

---

## Scoring Guide

- **18-20**: Excellent understanding of filesystem concepts
- **16-17**: Good knowledge, minor review needed
- **14-15**: Pass, review weak areas
- **Below 14**: Review Module 02 and retake

## Key Concepts to Review

- File System Hierarchy Standard (FHS)
- Permission representation and meaning
- Disk usage analysis tools
- Mounting and filesystem management
- Inode concepts and file metadata

---

**Next**: Module 03 Quiz or review Module 02 materials
