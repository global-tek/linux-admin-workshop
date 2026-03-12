# Module 03: Users, Groups, and Permissions

## Overview

Linux is a multi-user operating system with sophisticated user and permission management. This module covers user accounts, groups, file permissions, special permissions, Access Control Lists (ACLs), and privilege escalation with sudo.

**Time to Complete**: 4-6 hours  
**Difficulty**: Beginner to Intermediate  
**Prerequisites**: Module 01 (Linux Basics), Module 02 (Filesystem)

---

## Learning Objectives

By the end of this module, you will be able to:

- Create and manage user accounts and groups
- Understand and modify file permissions (read, write, execute)
- Work with special permissions (setuid, setgid, sticky bit)
- Use Access Control Lists (ACLs) for granular permissions
- Configure and use sudo for privilege escalation
- Understand the difference between root and regular users
- Manage password policies and user authentication
- Troubleshoot permission-related issues

---

## Table of Contents

1. [Understanding Linux Users](#1-understanding-linux-users)
2. [User Account Files](#2-user-account-files)
3. [Managing Users and Groups](#3-managing-users-and-groups)
4. [File Permissions Basics](#4-file-permissions-basics)
5. [Special Permissions](#5-special-permissions)
6. [Default Permissions and umask](#6-default-permissions-and-umask)
7. [Access Control Lists (ACLs)](#7-access-control-lists-acls)
8. [Sudo and Privilege Escalation](#8-sudo-and-privilege-escalation)
9. [Password Management](#9-password-management)
10. [Best Practices](#10-best-practices)

---

## 1. Understanding Linux Users

### Types of Users

Linux has three types of user accounts:

**1. Root (Superuser)**
- UID: 0
- Unlimited privileges
- Can access/modify any file
- Home directory: `/root`
- Shell prompt: `#`

**2. System Users**
- UID: 1-999 (typically)
- Used by services and daemons
- Usually no login shell
- Examples: `www-data`, `mysql`, `sshd`

**3. Regular Users**
- UID: 1000+ (typically)
- Normal human users
- Limited privileges
- Home directory: `/home/username`
- Shell prompt: `$`

### User Identification

Every user has multiple identifiers:

```bash
# View your user information
id

# Example output:
# uid=1000(alice) gid=1000(alice) groups=1000(alice),27(sudo),999(docker)
```

**Components:**
- **UID** (User ID): Numeric identifier for the user
- **GID** (Group ID): Primary group numeric identifier
- **Username**: Human-readable name
- **Groups**: List of supplementary groups

### View Current User Info

```bash
# Who am I?
whoami

# Detailed user info
id

# Current login name
logname

# All logged-in users
who

# More detailed login info
w

# Last logins
last
```

---

## 2. User Account Files

Linux stores user account information in several files:

### `/etc/passwd` - User Account Information

**Format:** `username:x:UID:GID:GECOS:home:shell`

```bash
cat /etc/passwd | grep -E "^(root|alice|www-data)"
```

**Example entry:**
```
alice:x:1000:1000:Alice Johnson,,,:/home/alice:/bin/bash
```

**Fields explained:**
1. **Username**: `alice`
2. **Password**: `x` (stored in `/etc/shadow`)
3. **UID**: `1000`
4. **GID**: `1000` (primary group)
5. **GECOS**: Comment field (full name, phone, etc.)
6. **Home Directory**: `/home/alice`
7. **Shell**: `/bin/bash`

**View your entry:**
```bash
grep "^$USER:" /etc/passwd
```

---

### `/etc/shadow` - Encrypted Passwords

**Readable only by root** - stores encrypted passwords and password policies.

**Format:** `username:encrypted_password:last_change:min:max:warn:inactive:expire:`

```bash
sudo cat /etc/shadow | grep "^$USER:"
```

**Example entry:**
```
alice:$6$rounds=5000$salt$hash...:19046:0:99999:7:::
```

**Fields explained:**
1. **Username**: `alice`
2. **Encrypted Password**: `$6$...` (SHA-512 hash)
3. **Last Changed**: Days since epoch (Jan 1, 1970)
4. **Minimum Days**: Before password can be changed
5. **Maximum Days**: Before password must be changed
6. **Warning Days**: Before expiration to warn user
7. **Inactive Days**: After expiration before account disabled
8. **Expiration Date**: Absolute account expiration

**Password field formats:**
- `$6$...` - SHA-512 encrypted password
- `!` or `*` - Account locked (no password login)
- Empty - No password required (dangerous!)

---

### `/etc/group` - Group Information

**Format:** `groupname:password:GID:member_list`

```bash
cat /etc/group | grep -E "^(sudo|docker|alice)"
```

**Example:**
```
sudo:x:27:alice,bob
docker:x:999:alice
```

**Fields:**
1. **Group Name**: `sudo`
2. **Password**: Usually `x` (rarely used)
3. **GID**: `27`
4. **Members**: Comma-separated list

### `/etc/gshadow` - Group Passwords

Stores group passwords and administrators (rarely used):

```bash
sudo cat /etc/gshadow | head -5
```

---

## 3. Managing Users and Groups

### Creating Users

**Using `useradd` (low-level):**
```bash
# Create basic user
sudo useradd john

# Create with home directory
sudo useradd -m john

# Create with specific shell
sudo useradd -m -s /bin/bash john

# Create with specific UID
sudo useradd -m -u 1500 john

# Create with comment
sudo useradd -m -c "John Doe, Developer" john

# Create with specific home directory
sudo useradd -m -d /custom/home/john john
```

**Using `adduser` (high-level, interactive - Debian/Ubuntu):**
```bash
sudo adduser john
# Prompts for password and additional info
```

**All-in-one user creation:**
```bash
sudo useradd -m -s /bin/bash -c "John Doe" -G sudo,docker john
sudo passwd john
```

### Modifying Users

```bash
# Change username
sudo usermod -l newname oldname

# Change home directory
sudo usermod -d /new/home -m username

# Change shell
sudo usermod -s /bin/zsh username

# Lock account
sudo usermod -L username

# Unlock account
sudo usermod -U username

# Add to supplementary group
sudo usermod -aG groupname username

# Set expiration date
sudo usermod -e 2026-12-31 username
```

### Deleting Users

```bash
# Delete user (keep home directory)
sudo userdel username

# Delete user and home directory
sudo userdel -r username

# Force delete (even if logged in)
sudo userdel -f username
```

### Creating Groups

```bash
# Create group
sudo groupadd developers

# Create with specific GID
sudo groupadd -g 5000 developers

# Create system group
sudo groupadd -r systemgroup
```

### Modifying Groups

```bash
# Rename group
sudo groupmod -n newname oldname

# Change GID
sudo groupmod -g 6000 developers

# Add user to group
sudo usermod -aG groupname username

# Or use gpasswd
sudo gpasswd -a username groupname

# Remove user from group
sudo gpasswd -d username groupname
```

### Deleting Groups

```bash
sudo groupdel groupname
```

### Viewing Group Membership

```bash
# Groups for current user
groups

# Groups for specific user
groups username

# All members of a group
getent group groupname

# Detailed group info
id username
```

---

## 4. File Permissions Basics

Every file and directory has three sets of permissions for three categories of users.

### Permission Categories

1. **Owner (u)**: The user who owns the file
2. **Group (g)**: The group that owns the file
3. **Others (o)**: Everyone else

### Permission Types

1. **Read (r)**: 
   - Files: View contents
   - Directories: List contents
   - Value: 4

2. **Write (w)**:
   - Files: Modify contents
   - Directories: Create/delete files within
   - Value: 2

3. **Execute (x)**:
   - Files: Run as program
   - Directories: Enter (cd into) and access files
   - Value: 1

### Viewing Permissions

```bash
ls -l file.txt
# -rw-r--r-- 1 alice alice 1234 Mar 11 10:00 file.txt
# ↑         ↑     ↑     ↑
# Type/Perms Links Owner Group
```

**Breaking down `-rw-r--r--`:**
```
- rw- r-- r--
│ │   │   │
│ │   │   └── Others: read only
│ │   └────── Group: read only
│ └────────── Owner: read + write
└──────────── File type (- = regular file)
```

**File type indicators:**
- `-` = Regular file
- `d` = Directory
- `l` = Symbolic link
- `c` = Character device
- `b` = Block device
- `p` = Named pipe
- `s` = Socket

### Numeric (Octal) Representation

Permissions can be represented as three octal digits:

| Permission | Binary | Octal |
|------------|--------|-------|
| `---` | 000 | 0 |
| `--x` | 001 | 1 |
| `-w-` | 010 | 2 |
| `-wx` | 011 | 3 |
| `r--` | 100 | 4 |
| `r-x` | 101 | 5 |
| `rw-` | 110 | 6 |
| `rwx` | 111 | 7 |

**Examples:**
- `rwxr-xr-x` = 755 (owner: all, group: r+x, others: r+x)
- `rw-r--r--` = 644 (owner: r+w, group: r, others: r)
- `rw-------` = 600 (owner: r+w, others: nothing)
- `rwxrwxrwx` = 777 (everyone: all permissions - dangerous!)

### Changing Permissions with `chmod`

**Symbolic mode:**
```bash
# Add execute for owner
chmod u+x file.sh

# Remove write for group
chmod g-w file.txt

# Set exact permissions for others
chmod o=r file.txt

# Add read for all
chmod a+r file.txt

# Multiple changes
chmod u+x,g-w,o-r file.txt

# Recursive
chmod -R u+rwX directory/
# Note: Capital X adds execute only to directories and already-executable files
```

**Numeric mode:**
```bash
# Set permissions to rw-r--r--
chmod 644 file.txt

# Set permissions to rwxr-xr-x
chmod 755 script.sh

# Owner all, group read, others none
chmod 740 sensitive.txt

# Recursive
chmod -R 755 directory/
```

**Common permission patterns:**
- `755` - Standard directories and executables
- `644` - Standard files (readable by all, writable by owner)
- `600` - Private files (only owner can read/write)
- `700` - Private directories/executables (only owner access)
- `666` - World-writable files (usually bad idea)
- `777` - World-writable/executable (dangerous!)

### Changing Ownership with `chown`

```bash
# Change owner
sudo chown alice file.txt

# Change owner and group
sudo chown alice:developers file.txt

# Change only group
sudo chown :developers file.txt

# Recursive
sudo chown -R alice:developers directory/

# Change using UID:GID
sudo chown 1000:1000 file.txt
```

### Changing Group with `chgrp`

```bash
# Change group
sudo chgrp developers file.txt

# Recursive
sudo chgrp -R developers directory/
```

---

## 5. Special Permissions

Beyond standard read/write/execute, Linux has three special permission bits:

### SetUID (Set User ID) - 4000

**For executable files**: Run with permissions of file owner, not executor.

```bash
# Example: passwd command
ls -l /usr/bin/passwd
# -rwsr-xr-x 1 root root ... /usr/bin/passwd
#    ↑
#    s = setuid bit
```

**Why needed**: Regular users need to modify `/etc/shadow` (owned by root) when changing passwords.

**Set setuid:**
```bash
sudo chmod u+s file
# Or numeric:
sudo chmod 4755 file
```

**Security risk**: Setuid programs run with elevated privileges - carefully audit!

### SetGID (Set Group ID) - 2000

**For executable files**: Run with permissions of file's group.

**For directories**: New files inherit directory's group (not creator's primary group).

```bash
# Example: shared project directory
sudo mkdir /shared/project
sudo chgrp developers /shared/project
sudo chmod g+s /shared/project
# Now all files created inside inherit 'developers' group
```

**Set setgid:**
```bash
sudo chmod g+s directory
# Or numeric:
sudo chmod 2775 directory
```

### Sticky Bit - 1000

**For directories**: Only file owner (or root) can delete files, even with write permissions.

**Example**: `/tmp` directory
```bash
ls -ld /tmp
# drwxrwxrwt ... /tmp
#         ↑
#         t = sticky bit
```

**Set sticky bit:**
```bash
sudo chmod +t directory
# Or numeric:
sudo chmod 1777 directory
```

**Use case**: Shared directories where everyone can write, but shouldn't delete others' files.

### Combining Special Permissions

```bash
# Setuid + standard permissions
chmod 4755 file    # -rwsr-xr-x

# Setgid + standard permissions
chmod 2775 dir     # drwxrwsr-x

# Sticky bit + standard permissions
chmod 1777 dir     # drwxrwxrwt

# All special bits
chmod 7777 file    # -rwsrwsrwt (very unusual!)
```

### Viewing Special Permissions

```bash
# Look for 's', 'S', 't', or 'T'
ls -l /usr/bin/passwd    # setuid: -rwsr-xr-x
ls -ld /tmp              # sticky: drwxrwxrwt
ls -ld /shared           # setgid: drwxrwsr-x
```

**Uppercase vs lowercase:**
- `s` = setuid/setgid **with** execute permission
- `S` = setuid/setgid **without** execute permission (unusual)
- `t` = sticky bit **with** execute permission
- `T` = sticky bit **without** execute permission

---

## 6. Default Permissions and umask

### Understanding umask

The **umask** (user file-creation mask) determines default permissions for newly created files and directories.

**How it works:**
- Default maximum permissions: `666` for files, `777` for directories
- umask is **subtracted** from maximum
- Result is the default permission

**Example with umask 0022:**
```
Files:       666 - 022 = 644 (rw-r--r--)
Directories: 777 - 022 = 755 (rwxr-xr-x)
```

### View Current umask

```bash
# Numeric form
umask
# Output: 0022

# Symbolic form
umask -S
# Output: u=rwx,g=rx,o=rx
```

### Set umask

```bash
# Set umask for current session
umask 0027
# Files: 666 - 027 = 640 (rw-r-----)
# Dirs:  777 - 027 = 750 (rwxr-x---)

# Set umask permanently (add to ~/.bashrc)
echo "umask 0027" >> ~/.bashrc
```

### Common umask Values

| umask | File Perms | Dir Perms | Description |
|-------|------------|-----------|-------------|
| 0022 | 644 | 755 | Default - group/others read |
| 0002 | 664 | 775 | Group writable |
| 0027 | 640 | 750 | Private group access |
| 0077 | 600 | 700 | Fully private |
| 0000 | 666 | 777 | No restrictions (bad!) |

### Testing umask

```bash
# Set test umask
umask 0027

# Create file and directory
touch testfile
mkdir testdir

# Check permissions
ls -l testfile    # -rw-r-----
ls -ld testdir    # drwxr-x---
```

---

## 7. Access Control Lists (ACLs)

ACLs provide **fine-grained permissions** beyond the traditional owner/group/others model.

### Why Use ACLs?

Traditional permissions have limitations:
- Only one owner and one group
- Can't give specific permissions to multiple users/groups

**ACLs solve this** by allowing per-user and per-group permissions.

### Check ACL Support

```bash
# Check if filesystem supports ACLs
tune2fs -l /dev/sda1 | grep acl

# Or check mount options
mount | grep acl
```

### Viewing ACLs

```bash
# View file ACLs
getfacl file.txt

# Example output:
# file: file.txt
# owner: alice
# group: developers
# user::rw-
# user:bob:r--
# group::r--
# mask::r--
# other::---
```

**Files with ACLs** show a `+` in `ls -l`:
```bash
ls -l file.txt
# -rw-r-----+ 1 alice developers ...
#           ↑
#    ACL present
```

### Setting ACLs

**Grant permissions to specific user:**
```bash
# Give bob read permission
setfacl -m u:bob:r file.txt

# Give alice read+write
setfacl -m u:alice:rw file.txt

# Give bob execute
setfacl -m u:bob:x script.sh
```

**Grant permissions to specific group:**
```bash
# Give 'developers' read+write
setfacl -m g:developers:rw file.txt

# Give 'admins' full access
setfacl -m g:admins:rwx directory/
```

**Set default ACLs for directories:**
```bash
# New files in directory inherit these ACLs
setfacl -d -m u:bob:rw directory/

# Or multiple defaults
setfacl -d -m u:bob:rw,g:developers:r directory/
```

**Recursive ACLs:**
```bash
setfacl -R -m u:bob:r directory/
```

### Removing ACLs

```bash
# Remove specific ACL entry
setfacl -x u:bob file.txt

# Remove all ACLs
setfacl -b file.txt

# Remove default ACLs
setfacl -k directory/
```

### ACL Mask

The **mask** defines the maximum effective permissions for named users/groups:

```bash
# Set mask
setfacl -m m::r file.txt
# Now even if user has 'rwx', mask limits to 'r'

# Recalculate mask automatically
setfacl -m u:bob:rw file.txt  # Mask auto-adjusts
```

### Copying ACLs

```bash
# Copy ACLs from one file to another
getfacl file1.txt | setfacl --set-file=- file2.txt
```

### Practical ACL Example

```bash
# Scenario: shared project directory
sudo mkdir /project
sudo chown alice:developers /project

# Alice has full access, developers can read
sudo chmod 750 /project

# Give bob (not in developers) read access via ACL
sudo setfacl -m u:bob:rx /project

# Make new files inherit bob's access
sudo setfacl -d -m u:bob:rx /project

# Verify
getfacl /project
```

---

## 8. Sudo and Privilege Escalation

### Understanding sudo

**sudo** (Substitute User DO) allows permitted users to execute commands as root or another user.

**Benefits over logging in as root:**
- Accountability (logs who ran what)
- Limited privilege escalation
- Configurable permissions
- Time-limited access

### Basic sudo Usage

```bash
# Run command as root
sudo command

# Run as specific user
sudo -u username command

# Run as specific group
sudo -g groupname command

# Open root shell
sudo -i          # Login shell
sudo -s          # Non-login shell

# Edit file safely
sudoedit /etc/file.conf
```

### The sudoers File

Configuration is in `/etc/sudoers` - **NEVER edit directly!**

```bash
# Use visudo (validates syntax)
sudo visudo
```

**Basic syntax:**
```
user    host=(runas) command
```

**Examples:**
```bash
# Allow alice to run any command
alice ALL=(ALL:ALL) ALL

# Allow 'sudo' group members (Ubuntu default)
%sudo ALL=(ALL:ALL) ALL

# Allow bob to restart apache without password
bob ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart apache2

# Allow developers to run npm as any user
%developers ALL=(ALL) /usr/bin/npm
```

### sudoers Components Explained

```
alice ALL=(ALL:ALL) ALL
  ↑    ↑    ↑  ↑    ↑
  │    │    │  │    └── Commands allowed
  │    │    │  └─────── Groups allowed to run as
  │    │    └────────── Users allowed to run as
  │    └─────────────── Hosts this applies to
  └──────────────────── User or %group
```

### Common sudoers Patterns

```bash
# No password for specific commands
alice ALL=(ALL) NOPASSWD: /usr/sbin/reboot, /usr/sbin/shutdown

# User can run specific commands as specific user
bob ALL=(www-data) /usr/bin/npm, /usr/bin/node

# Command aliases for convenience
Cmnd_Alias WEBADMIN = /usr/sbin/apache2ctl, /usr/sbin/nginx
%webadmins ALL=(ALL) WEBADMIN

# Restrict commands
alice ALL=(ALL) !/usr/bin/passwd root
# alice can't change root password
```

### Sudo Security

```bash
# View sudo log
sudo tail /var/log/auth.log | grep sudo

# List sudo privileges for current user
sudo -l

# Validate sudoers file
sudo visudo -c

# Kill sudo session (revoke cached credentials)
sudo -k
```

### Sudo Tips and Tricks

```bash
# Run previous command with sudo
sudo !!

# Keep environment variables
sudo -E command

# Run command in specific directory
sudo -u user -D /path/to/dir command

# Preserve HOME directory
sudo -H command

# Sudo timeout (default 15 minutes)
# Configure in sudoers:
Defaults timestamp_timeout=5  # 5 minutes
```

---

## 9. Password Management

### Setting/Changing Passwords

```bash
# Change your own password
passwd

# Change another user's password (as root)
sudo passwd username

# Set password from command line (scripting)
echo "username:newpassword" | sudo chpasswd

# Force user to change password on next login
sudo passwd -e username
```

### Password Policies

```bash
# View password aging info
sudo chage -l username

# Set maximum password age (days)
sudo chage -M 90 username

# Set minimum password age
sudo chage -m 7 username

# Set warning period
sudo chage -W 14 username

# Set inactivity period
sudo chage -I 30 username

# Set account expiration date
sudo chage -E 2026-12-31 username

# Disable password expiration
sudo chage -M -1 username
```

### Locking/Unlocking Accounts

```bash
# Lock account (disable password)
sudo passwd -l username
sudo usermod -L username

# Unlock account
sudo passwd -u username
sudo usermod -U username

# Check if locked
sudo passwd -S username
# Output: username L ... (L = locked)
```

### Password Quality Requirements

Install PAM password quality module:
```bash
sudo apt install libpam-pwquality
```

Configure in `/etc/security/pwquality.conf`:
```bash
minlen = 12        # Minimum length
dcredit = -1       # Require at least 1 digit
ucredit = -1       # Require at least 1 uppercase
lcredit = -1       # Require at least 1 lowercase
ocredit = -1       # Require at least 1 special char
```

---

## 10. Best Practices

### User Management
✅ Use unique UIDs for each user  
✅ Disable root SSH login (`PermitRootLogin no`)  
✅ Use SSH keys instead of passwords  
✅ Remove unused user accounts  
✅ Regularly audit user access  
✅ Use descriptive GECOS fields

### Group Management
✅ Use groups to manage permissions collectively  
✅ Follow principle of least privilege  
✅ Document group purposes  
✅ Remove users from groups they no longer need  
✅ Use setgid on shared directories

### Permissions
✅ Never use `777` permissions  
✅ Minimize use of world-writable directories  
✅ Audit setuid/setgid binaries regularly  
✅ Use ACLs for complex permission requirements  
✅ Set appropriate umask (0022 or 0027)  
✅ Use `chmod -R` carefully (especially execute bits)

### Sudo
✅ Use sudo instead of root login  
✅ Grant minimal necessary permissions  
✅ Use command aliases for clarity  
✅ Regularly review `/etc/sudoers`  
✅ Always use `visudo` to edit sudoers  
✅ Enable sudo logging

### Passwords
✅ Enforce strong password policies  
✅ Set password expiration appropriately  
✅ Force password change on first login  
✅ Use PAM for password quality  
✅ Never store passwords in plain text  
✅ Consider using SSH keys instead

---

## Hands-On Labs

### Lab 1: User and Group Management

**Objective**: Create users,groups, and manage memberships.

```bash
# 1. Create groups
sudo groupadd developers
sudo groupadd designers
sudo groupadd managers

# 2. Create users
sudo useradd -m -s /bin/bash -c "Alice Developer" -G developers alice
sudo useradd -m -s /bin/bash -c "Bob Designer" -G designers bob
sudo useradd -m -s /bin/bash -c "Charlie Manager" -G managers charlie

# 3. Set passwords
echo "alice:password123" | sudo chpasswd
echo "bob:password123" | sudo chpasswd
echo "charlie:password123" | sudo chpasswd

# 4. Add alice to designers group too
sudo usermod -aG designers alice

# 5. Verify group memberships
groups alice
groups bob
id alice

# 6. View user entries
grep -E "^(alice|bob|charlie):" /etc/passwd

# 7. List all developers
getent group developers

# 8. Create shared directory for developers
sudo mkdir /shared/dev
sudo chgrp developers /shared/dev
sudo chmod 770 /shared/dev

# Cleanup
sudo userdel -r alice bob charlie
sudo groupdel developers designers managers
```

---

### Lab 2: File Permissions Mastery

**Objective**: Practice changing permissions in various ways.

```bash
# Setup
mkdir ~/permission-lab
cd ~/permission-lab

# 1. Create test files
touch file1.txt file2.txt script.sh
mkdir dir1 dir2

# 2. View default permissions
ls -l

# 3. Set permissions using symbolic mode
chmod u+x script.sh              # Add execute for owner
chmod g+w file1.txt              # Add write for group
chmod o-r file2.txt              # Remove read for others
chmod a+x dir1                   # Add execute for all

# 4. Set permissions using numeric mode
chmod 600 file1.txt              # Owner only
chmod 644 file2.txt              # Standard file
chmod 755 script.sh              # Executable
chmod 700 dir1                   # Private directory

# 5. Verify permissions
ls -l

# 6. Test permission effects
echo "secret" > file1.txt
cat file1.txt                    # Works (you're owner)

# 7. Practice with permission calculator
# What numeric value is rw-r-xr--?
# Answer: 4+2=6, 4+1=5, 4=4 → 654

# 8. Remove all permissions and add back
chmod 000 file2.txt
ls -l file2.txt                  # ----------
cat file2.txt                    # Permission denied!
chmod 644 file2.txt
cat file2.txt                    # Works again

# Cleanup
cd ~ && rm -rf permission-lab
```

---

### Lab 3: Special Permissions

**Objective**: Understand setuid, setgid, and sticky bit.

```bash
# 1. Find setuid binaries on system
find /usr/bin -perm -4000 -type f 2>/dev/null
# Look for /usr/bin/passwd, /usr/bin/sudo, etc.

# 2. Create test directory
mkdir ~/special-perms
cd ~/special-perms

# 3. Test setgid on directory
mkdir shared_project
sudo chgrp developers shared_project
sudo chmod g+s shared_project
ls -ld shared_project            # drwxr-sr-x
# New files inherit 'developers' group

# 4. Test sticky bit
mkdir open_temp
chmod 1777 open_temp
ls -ld open_temp                 # drwxrwxrwt
# Everyone can write, but can't delete others' files

# 5. Create setuid program (educational only!)
cat > test.c << 'EOF'
#include <stdio.h>
#include <unistd.h>
int main() {
    printf("Real UID: %d\n", getuid());
    printf("Effective UID: %d\n", geteuid());
    return 0;
}
EOF

gcc test.c -o test
./test
# Shows UID and effective UID are same

sudo chown root:root test
sudo chmod u+s test              # Set setuid bit
ls -l test                       # -rwsr-xr-x
./test
# Now effective UID is 0 (root)!

# 6. Security check
# Find all setuid files (potential security risks)
sudo find / -perm -4000 -type f -ls 2>/dev/null

# Cleanup
cd ~ && rm -rf special-perms
```

---

### Lab 4: Access Control Lists

**Objective**: Use ACLs for fine-grained permissions.

```bash
# 1. Create test environment
mkdir ~/acl-lab
cd ~/acl-lab
touch document.txt
echo "Confidential data" > document.txt

# 2. Set basic permissions (only owner can read)
chmod 600 document.txt
ls -l document.txt               # -rw-------

# 3. Give specific user read access via ACL
setfacl -m u:www-data:r document.txt
ls -l document.txt               # -rw-------+ (note the +)

# 4. View ACLs
getfacl document.txt

# 5. Add more ACL entries
setfacl -m u:nobody:r document.txt
setfacl -m g:developers:rw document.txt

# 6. Create directory with default ACLs
mkdir project
setfacl -d -m u:www-data:rx project/
setfacl -d -m g:developers:rwx project/

# 7. Test default ACLs
touch project/newfile.txt
getfacl project/newfile.txt      # Inherits ACLs!

# 8. Remove specific ACL
setfacl -x u:nobody document.txt
getfacl document.txt

# 9. Remove all ACLs
setfacl -b document.txt
ls -l document.txt               # + is gone

# 10. Backup and restore ACLs
setfacl -m u:www-data:r document.txt
getfacl document.txt > acl_backup.txt
setfacl -b document.txt          # Remove ACLs
setfacl --set-file=acl_backup.txt document.txt
# ACLs restored!

# Cleanup
cd ~ && rm -rf acl-lab
```

---

### Lab 5: Sudo Configuration

**Objective**: Practice sudo configuration safely.

```bash
# 1. Check current sudo privileges
sudo -l

# 2. View sudoers file (read-only)
sudo cat /etc/sudoers | grep -v "^#" | grep -v "^$"

# 3. Check which groups have sudo access
grep "^%.*ALL" /etc/sudoers /etc/sudoers.d/* 2>/dev/null

# 4. Create custom sudoers entry (Ubuntu/Debian)
# First, create test user
sudo useradd -m testuser

# Create sudoers drop-in file
sudo tee /etc/sudoers.d/testuser << 'EOF'
# Allow testuser to restart apache without password
testuser ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart apache2
# Allow testuser to view logs
testuser ALL=(ALL) NOPASSWD: /usr/bin/journalctl
EOF

# 5. Validate syntax
sudo visudo -c -f /etc/sudoers.d/testuser

# 6. Test as testuser (if you have apache2)
# sudo -u testuser sudo systemctl restart apache2

# 7. View sudo logs
sudo grep sudo /var/log/auth.log | tail

# 8. Create command alias example
sudo tee /etc/sudoers.d/webadmin << 'EOF'
# Command aliases
Cmnd_Alias APACHE = /usr/bin/systemctl restart apache2, \
                    /usr/bin/systemctl reload apache2, \
                    /usr/bin/systemctl status apache2

# Allow www-admins group to manage Apache
%www-admins ALL=(ALL) APACHE
EOF

sudo visudo -c -f /etc/sudoers.d/webadmin

# Cleanup
sudo rm /etc/sudoers.d/testuser /etc/sudoers.d/webadmin
sudo userdel -r testuser 2>/dev/null
```

---

## Knowledge Check

Test your understanding:

1. What is the difference between UID 0, UIDs 1-999, and UIDs 1000+?
2. Which file stores encrypted user passwords?
3. What permission allows a file to run with the owner's privileges?
4. What does the sticky bit do on a directory?
5. If umask is 0027, what are the default permissions for new files?
6. How do you add a user to a supplementary group without removing existing groups?
7. What's the difference between `sudo -i` and `sudo -s`?
8. Why should you never edit `/etc/sudoers` directly?
9. What does the `+` symbol in `ls -l` output indicate?
10. How do you view all members of a group?

**Answers:**
<details>
<summary>Click to reveal</summary>

1. - UID 0: root/superuser
   - UIDs 1-999: system accounts for services
   - UIDs 1000+: regular user accounts

2. `/etc/shadow` (only readable by root)

3. setuid (set user ID) bit - represented by `s` in owner execute position

4. Only the file owner or root can delete files in that directory, even with write permissions

5. Files: 666-027=640 (rw-r-----), Directories: 777-027=750 (rwxr-x---)

6. `sudo usermod -aG groupname username` (the `-a` means append)

7. - `sudo -i`: Login shell (runs login scripts, sets HOME, simulates full login)
   - `sudo -s`: Non-login shell (keeps current environment)

8. Direct editing can introduce syntax errors that lock you out. `visudo` validates syntax before saving.

9. The file has ACLs (Access Control Lists) set

10. `getent group groupname` or `grep "^groupname:" /etc/group`

</details>

---

## Advanced Challenges

1. **Security Audit**: Write a script that finds all setuid/setgid binaries and world-writable directories on your system.

2. **ACL Inheritance**: Create a directory structure where subdirectories automatically inherit specific ACLs for different user groups.

3. **Sudo Policy**: Design a sudoers configuration for a web hosting company with developers, operators, and security teams with appropriate access levels.

4. **Permission Calculator**: Write a script that converts between symbolic and numeric permission representations.

5. **User Quota**: Implement disk quotas for users and test enforcement (requires quota tools).

---

## Additional Resources

- `man useradd` - User creation
- `man chmod` - Change permissions
- `man sudoers` - Sudo configuration
- `man acl` - Access Control Lists
- `man pam` - Pluggable Authentication Modules
- [Understanding Linux File Permissions](https://www.linux.com/training-tutorials/understanding-linux-file-permissions/)
- [Sudo Manual](https://www.sudo.ws/docs/man/)

---

## Module Checklist

Before moving to the next module, ensure you can:

- [ ] Create and manage user accounts
- [ ] Create and manage groups
- [ ] Add users to groups
- [ ] Understand and modify file permissions (symbolic and numeric)
- [ ] Work with special permissions (setuid, setgid, sticky)
- [ ] Calculate and set appropriate umask values
- [ ] Create and manage ACLs for complex scenarios
- [ ] Configure sudo access safely using visudo
- [ ] Manage password policies and aging
- [ ] Troubleshoot permission denied errors
- [ ] Audit system for security (setuid binaries, world-writable files)

---

**Next Module**: [Module 04 - Package Management](../04-package-management/README.md)

---

*Last Updated: March 11, 2026*
