# Linux File Permissions Cheatsheet

## Permission Types

| Permission | Symbol | Octal | Description |
|------------|--------|-------|-------------|
| Read | r | 4 | View file contents or list directory |
| Write | w | 2 | Modify file or directory contents |
| Execute | x | 1 | Run file or access directory |

## Permission Groups

| Group | Description |
|-------|-------------|
| User (u) | Owner of the file |
| Group (g) | Group that owns the file |
| Other (o) | Everyone else |
| All (a) | User, group, and other |

## Octal Notation

| Octal | Binary | Permissions | Description |
|-------|--------|-------------|-------------|
| 0 | 000 | --- | No permissions |
| 1 | 001 | --x | Execute only |
| 2 | 010 | -w- | Write only |
| 3 | 011 | -wx | Write and execute |
| 4 | 100 | r-- | Read only |
| 5 | 101 | r-x | Read and execute |
| 6 | 110 | rw- | Read and write |
| 7 | 111 | rwx | All permissions |

## Common Permission Combinations

| Octal | Symbolic | Use Case |
|-------|----------|----------|
| 644 | rw-r--r-- | Regular files (user can edit, others read) |
| 755 | rwxr-xr-x | Executable files, directories |
| 700 | rwx------ | Private files/directories |
| 777 | rwxrwxrwx | World-writable (avoid unless necessary) |
| 600 | rw------- | Private files (SSH keys) |
| 640 | rw-r----- | Group-readable files |

## chmod Commands

### Symbolic Mode
```bash
chmod u+x file          # Add execute for user
chmod g-w file          # Remove write for group
chmod o=r file          # Set other to read only
chmod a+x file          # Add execute for all
chmod u+rwx,g+rx,o+r file  # Multiple changes
```

### Octal Mode
```bash
chmod 644 file          # rw-r--r--
chmod 755 file          # rwxr-xr-x
chmod 600 file          # rw-------
chmod 777 file          # rwxrwxrwx
```

### Recursive
```bash
chmod -R 755 directory  # Apply to directory and all contents
```

## Special Permissions

| Permission | Octal | Symbolic | Description |
|------------|-------|----------|-------------|
| SUID | 4000 | u+s | Run as file owner |
| SGID | 2000 | g+s | Run as group owner / inherit group |
| Sticky | 1000 | +t | Only owner can delete |

### SUID (Set User ID)
```bash
chmod 4755 file         # rwsr-xr-x
chmod u+s file          # Add SUID
```
**Example**: `/usr/bin/passwd` (runs as root)

### SGID (Set Group ID)
```bash
chmod 2755 directory    # rwxr-sr-x
chmod g+s directory     # Add SGID
```
**On Files**: Runs as group owner  
**On Directories**: New files inherit directory group

### Sticky Bit
```bash
chmod 1777 directory    # rwxrwxrwt
chmod +t directory      # Add sticky bit
```
**Example**: `/tmp` (users can only delete own files)

### Combined Special Permissions
```bash
chmod 6755 file         # SUID + SGID: rwsr-sr-x
chmod 7777 directory    # All special + rwx: rwsrwsrwt
```

## chown & chgrp Commands

```bash
chown user file              # Change owner
chown user:group file        # Change owner and group
chown -R user:group dir      # Recursive

chgrp group file             # Change group
chgrp -R group dir           # Recursive
```

## umask

| umask | Files Created | Dirs Created |
|-------|---------------|--------------|
| 0022 | 644 (rw-r--r--) | 755 (rwxr-xr-x) |
| 0002 | 664 (rw-rw-r--) | 775 (rwxrwxr-x) |
| 0077 | 600 (rw-------) | 700 (rwx------) |

```bash
umask           # Show current umask
umask 022       # Set umask (files=644, dirs=755)
umask 002       # Set umask (files=664, dirs=775)
```

## Access Control Lists (ACL)

```bash
getfacl file                    # View ACL
setfacl -m u:user:rwx file     # Add user permissions
setfacl -m g:group:rx file     # Add group permissions
setfacl -x u:user file         # Remove user ACL
setfacl -b file                # Remove all ACL
setfacl -R -m u:user:rwx dir   # Recursive
```

## Viewing Permissions

```bash
ls -l file                  # Long listing
ls -la directory            # Including hidden files
stat file                   # Detailed file information
find / -perm 4000          # Find SUID files
find / -perm 2000          # Find SGID files
find / -perm 1000          # Find sticky bit files
find / -perm 777           # World-writable files
```

## Quick Reference

### Read Permission Strings
```
-rwxr-xr-x  = Regular file, 755
drwxr-xr-x  = Directory, 755
lrwxrwxrwx  = Symbolic link
-rwsr-xr-x  = SUID set (s in user execute)
-rwxr-sr-x  = SGID set (s in group execute)
drwxrwxrwt  = Sticky bit (t in other execute)
```

### File Type Indicators
- `-` = Regular file
- `d` = Directory
- `l` = Symbolic link
- `c` = Character device
- `b` = Block device
- `p` = Named pipe (FIFO)
- `s` = Socket

## Best Practices

1. **Never use 777** unless absolutely necessary
2. **Use 644 for regular files** (rw-r--r--)
3. **Use 755 for directories and executables** (rwxr-xr-x)
4. **Use 600 for sensitive files** (rw-------)
5. **Use 700 for private directories** (rwx------)
6. **Check SUID/SGID files regularly** for security
7. **Use ACLs for fine-grained control**
8. **Set appropriate umask** in shell profile

## Common Security Issues

```bash
# Find world-writable files (security risk)
find / -type f -perm -002 2>/dev/null

# Find world-writable directories
find / -type d -perm -002 2>/dev/null

# Find files with no owner
find / -nouser 2>/dev/null

# Find SUID files (potential privilege escalation)
find / -perm -4000 -type f 2>/dev/null

# Find SGID files
find / -perm -2000 -type f 2>/dev/null
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Permission denied | Check with `ls -l`, use `chmod` or `chown` |
| Cannot execute script | `chmod +x script.sh` |
| Cannot delete in /tmp | Check sticky bit, only owner can delete |
| Program won't run as root | Check if SUID is set and needed |
| New files wrong group | Use SGID on directory |

---

**Remember**: When in doubt, use `ls -l` to check current permissions!
