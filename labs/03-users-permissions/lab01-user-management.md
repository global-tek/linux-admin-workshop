# Lab 1: User and Group Management

## Objective
Master creating, modifying, and managing user accounts and groups in Linux.

## Prerequisites
- Completion of Module 01-02
- Understanding of file permissions basics
- Sudo access to system

## Estimated Time
60 minutes

---

## Part 1: Understanding User Accounts

### Exercise 1.1: Examining User Information

```bash
# Who am I?
whoami
id

# Detailed user information
id -un  # Username
id -u   # User ID
id -gn  # Primary group name
id -g   # Primary group ID
id -Gn  # All groups (names)
id -G   # All groups (IDs)

# View user database
cat /etc/passwd | head -10

# Understand passwd format: username:x:UID:GID:comment:home:shell
cat /etc/passwd | grep "^$USER:"

# View group database
cat /etc/group | head -10

# View shadow file (requires sudo)
sudo cat /etc/shadow | head -5

# Count users
wc -l /etc/passwd
```

**Questions:**
1. What is your UID? _______________________
2. How many fields are in /etc/passwd? _______________________
3. What does 'x' mean in the password field? _______________________

### Exercise 1.2: System vs Regular Users

```bash
# List system users (UID < 1000)
awk -F: '$3 < 1000 {print $1, "(" $3 ")"}' /etc/passwd | head -20

# List regular users (UID >= 1000, excluding nobody)
awk -F: '$3 >= 1000 && $3 != 65534 {print $1, "(" $3 ")"}' /etc/passwd

# Count system vs regular users
echo "System users: $(awk -F: '$3 < 1000' /etc/passwd | wc -l)"
echo "Regular users: $(awk -F: '$3 >= 1000 && $3 != 65534' /etc/passwd | wc -l)"

# View users with login shells
grep -E '/bin/(bash|zsh|sh)$' /etc/passwd

# View users with no login (nologin/false)
grep -E '/(nologin|false)$' /etc/passwd | head -10
```

---

## Part 2: Creating User Accounts

### Exercise 2.1: Basic User Creation

```bash
# Create a simple user (requires sudo)
sudo useradd testuser1

# Verify user was created
grep testuser1 /etc/passwd
id testuser1

# Check home directory
ls -ld /home/testuser1 2>/dev/null || echo "Home directory not created"

# Create user with home directory
sudo useradd -m testuser2

# Verify home directory
ls -ld /home/testuser2

# Set password
sudo passwd testuser2
# Enter password twice

# Try to login (optional)
# sudo -i -u testuser2
```

### Exercise 2.2: Advanced User Creation

```bash
# Create user with specific options
sudo useradd -m \
  -c "Jane Doe" \
  -s /bin/bash \
  -G sudo,users \
  -e 2026-12-31 \
  jdoe

# Verify all attributes
id jdoe
grep jdoe /etc/passwd
sudo chage -l jdoe

# View home directory contents
sudo ls -la /home/jdoe

# Create user with custom UID and GID
sudo useradd -m -u 2000 -g users customuser

# Verify
id customuser

# Create user with no login
sudo useradd -m -s /usr/sbin/nologin serviceuser

# Verify
grep serviceuser /etc/passwd
```

### Exercise 2.3: User Creation with adduser

```bash
# adduser is more interactive (Debian/Ubuntu)
sudo adduser testuser3
# Follow prompts...

# Verify
id testuser3
ls -la /home/testuser3
```

---

## Part 3: Modifying User Accounts

### Exercise 3.1: Changing User Attributes

```bash
# Modify user comment
sudo usermod -c "Test User 1 - Updated" testuser1
grep testuser1 /etc/passwd

# Change shell
sudo usermod -s /bin/zsh testuser2
grep testuser2 /etc/passwd

# Change home directory
sudo usermod -d /home/testuser2_new testuser2
grep testuser2 /etc/passwd

# Move home directory (with contents)
sudo usermod -d /home/testuser2_new -m testuser2
ls -ld /home/testuser2_new

# Change username
sudo usermod -l renameduser testuser1
grep renamed /etc/passwd

# Lock user account
sudo usermod -L testuser2
sudo passwd -S testuser2  # Shows locked status

# Unlock user account
sudo usermod -U testuser2
sudo passwd -S testuser2
```

### Exercise 3.2: Password Management

```bash
# Set password
sudo passwd testuser3

# Check password status
sudo passwd -S testuser3

# Expire password (force change on next login)
sudo passwd -e testuser3
sudo passwd -S testuser3

# Set password expiry
sudo chage -M 90 testuser3  # Max 90 days
sudo chage -m 1 testuser3   # Min 1 day
sudo chage -W 7 testuser3   # Warn 7 days before

# View password aging info
sudo chage -l testuser3

# Set account expiration date
sudo chage -E 2026-12-31 testuser3
sudo chage -l testuser3 | grep "Account expires"

# Remove account expiration
sudo chage -E -1 testuser3
```

---

## Part 4: Managing Groups

### Exercise 4.1: Creating and Modifying Groups

```bash
# Create a group
sudo groupadd developers

# Verify
grep developers /etc/group
getent group developers

# Create group with specific GID
sudo groupadd -g 3000 admins
getent group admins

# Modify group name
sudo groupmod -n devteam developers
getent group devteam

# Modify group GID
sudo groupmod -g 3001 devteam
getent group devteam
```

### Exercise 4.2: Adding Users to Groups

```bash
# Add user to group (supplementary)
sudo usermod -a -G devteam testuser2
id testuser2

# Add user to multiple groups
sudo usermod -a -G devteam,admins testuser3
id testuser3

# Set user's primary group
sudo usermod -g devteam testuser2
id testuser2

# Add user directly with gpasswd
sudo gpasswd -a jdoe devteam
id jdoe

# Remove user from group
sudo gpasswd -d jdoe devteam
id jdoe

# List all members of a group
getent group devteam
grep devteam /etc/group
```

---

## Part 5: Deleting Users and Groups

### Exercise 5.1: Removing Users

```bash
# Delete user (keep home directory)
sudo userdel testuser1
grep testuser1 /etc/passwd || echo "User deleted"
ls -ld /home/testuser1 2>/dev/null

# Delete user and home directory
sudo userdel -r testuser2
ls -ld /home/testuser2 2>/dev/null || echo "Home directory removed"

# Force delete user (even if logged in)
# BE CAREFUL with -f option!
# sudo userdel -f username

# Check for user's processes before deletion
ps -u testuser3
# If none, safe to delete

# Find files owned by user (before deletion)
sudo find / -user testuser3 -ls 2>/dev/null | head -20

# Delete user and reassign files
sudo userdel testuser3
# Files now owned by the UID (orphaned)
```

### Exercise 5.2: Removing Groups

```bash
# Delete a group
sudo groupdel devteam
getent group devteam || echo "Group deleted"

# Cannot delete primary group of existing user
sudo groupdel admins 2>&1

# Delete group after checking members
getent group admins
# If no critical members:
sudo groupdel admins
```

---

## Part 6: Sudo Configuration

### Exercise 6.1: Granting Sudo Access

```bash
# Add user to sudo group
sudo usermod -a -G sudo jdoe

# Verify
id jdoe | grep sudo

# Test sudo access (as jdoe)
# sudo -u jdoe sudo whoami

# Check sudoers file (read-only!)
sudo cat /etc/sudoers | head -20

# Use visudo to edit safely
# sudo visudo
```

### Exercise 6.2: Custom Sudo Rules

```bash
# Create sudoers drop-in file
sudo tee /etc/sudoers.d/custom_rules > /dev/null << 'EOF'
# Allow jdoe to run specific commands without password
jdoe ALL=(ALL) NOPASSWD: /bin/systemctl status
jdoe ALL=(ALL) NOPASSWD: /usr/bin/docker

# Allow admins group to run all commands
%admins ALL=(ALL:ALL) ALL
EOF

# Verify syntax
sudo visudo -c -f /etc/sudoers.d/custom_rules

# Test
# sudo -u jdoe sudo systemctl status nginx
```

---

## Part 7: User Login Monitoring

### Exercise 7.1: Checking User Activity

```bash
# Show currently logged in users
who
w

# Show last logins
last | head -20

# Show last login per user
lastlog | grep -v "Never"

# Show failed login attempts
sudo lastb | head -20

# Check specific user's last login
last $USER | head -5

# View login history from wtmp
sudo dump-utmp /var/log/wtmp | head -20 2>/dev/null || last -f /var/log/wtmp | head -20
```

### Exercise 7.2: User Accounting

```bash
# Check who is logged in right now
users
who -q

# See user's processes
ps -u $USER

# See all users' processes
ps aux | awk '{print $1}' | sort | uniq -c | sort -rn

# View user sessions
loginctl list-users
loginctl user-status $USER
```

---

## Challenge Exercises

### Challenge 1: Bulk User Creation

Create 5 users (user01-user05) with home directories and set their passwords.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

for i in {01..05}; do
    username="user$i"
    
    # Create user with home directory
    sudo useradd -m -s /bin/bash -c "Test User $i" $username
    
    # Set password (same as username for demo)
    echo "$username:password$i" | sudo chpasswd
    
    echo "Created user: $username"
done

# Verify
tail -5 /etc/passwd
```
</details>

### Challenge 2: User Audit Script

Write a script that produces a report showing:
- Total users
- Users with /bin/bash
- Users in sudo group
- Users with expired passwords

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

cat > user_audit.sh << 'EOF'
#!/bin/bash

echo "=== User Audit Report ==="
echo "Date: $(date)"
echo ""

echo "Total Users: $(wc -l < /etc/passwd)"
echo "System Users (UID<1000): $(awk -F: '$3<1000' /etc/passwd | wc -l)"
echo "Regular Users (UID>=1000): $(awk -F: '$3>=1000 && $3!=65534' /etc/passwd | wc -l)"
echo ""

echo "Users with /bin/bash:"
grep '/bin/bash$' /etc/passwd | cut -d: -f1 | tr '\n' ' '
echo -e "\n"

echo "Users in sudo group:"
getent group sudo | cut -d: -f4 | tr ',' '\n'
echo ""

echo "Recently logged in users (last 5):"
last -5 | head -5
echo ""

echo "Failed login attempts (last 5):"
sudo lastb -5 2>/dev/null | head -5 || echo "No failed login data available"

EOF

chmod +x user_audit.sh
./user_audit.sh
```
</details>

### Challenge 3: Group Membership Manager

Create a script that shows all groups a user belongs to and allows adding/removing.

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

cat > group_manager.sh << 'EOF'
#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <username> [add|remove] [groupname]"
    exit 1
fi

username=$1
action=$2
groupname=$3

echo "=== Group Membership for $username ==="
id $username 2>/dev/null || { echo "User not found"; exit 1; }
echo ""

if [ "$action" == "add" ] && [ -n "$groupname" ]; then
    sudo usermod -a -G $groupname $username
    echo "Added $username to $groupname"
    id $username
elif [ "$action" == "remove" ] && [ -n "$groupname" ]; then
    sudo gpasswd -d $username $groupname
    echo "Removed $username from $groupname"
    id $username
else
    echo "Current groups:"
    id -Gn $username
fi
EOF

chmod +x group_manager.sh
./group_manager.sh $USER
```
</details>

---

## Verification Checklist

- [ ] Examined /etc/passwd and /etc/group files
- [ ] Created users with useradd and adduser
- [ ] Modified user attributes with usermod
- [ ] Managed passwords with passwd and chage
- [ ] Created and modified groups
- [ ] Added users to groups
- [ ] Deleted users and groups properly
- [ ] Configured sudo access
- [ ] Monitored user login activity
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# User Management
useradd -m username          # Create user with home dir
usermod -a -G group user     # Add user to group
passwd username              # Set password
userdel -r username          # Delete user and home
chage -l username            # View password aging

# Group Management
groupadd groupname           # Create group
groupmod -n new old          # Rename group
gpasswd -a user group        # Add user to group
gpasswd -d user group        # Remove user from group
groupdel groupname           # Delete group

# Information
id username                  # User ID info
groups username              # User's groups
getent passwd username       # Get user info
getent group groupname       # Get group info
who                          # Logged in users
last                         # Login history
```

---

## Cleanup

```bash
# Remove test users
for user in renameduser jdoe customuser serviceuser user{01..05}; do
    sudo userdel -r $user 2>/dev/null
done

# Remove test groups
for group in devteam admins; do
    sudo groupdel $group 2>/dev/null
done

# Remove custom sudoers file
sudo rm -f /etc/sudoers.d/custom_rules

echo "User management lab cleanup complete"
```

---

## Next Steps

Proceed to **Lab 2: File Permissions and Ownership** to learn about controlling access to files and directories.

---

**Congratulations! You've completed Lab 1: User and Group Management!** 👥
