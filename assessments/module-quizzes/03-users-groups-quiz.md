# Module 03: User & Group Management - Quiz

**Time Limit**: 15 minutes  
**Passing Score**: 70% (14/20 correct)

---

## Section 1: User Management Basics (5 questions)

### Question 1
What command creates a new user?

A) `newuser`  
B) `useradd`  
C) `adduser`  
D) Both B and C  

**Answer**: D

### Question 2
Where are user account details stored?

A) `/etc/passwd`  
B) `/etc/shadow`  
C) `/etc/users`  
D) `/var/users`  

**Answer**: A

### Question 3
What file contains encrypted passwords?

A) `/etc/passwd`  
B) `/etc/shadow`  
C) `/etc/secure`  
D) `/etc/passwords`  

**Answer**: B

### Question 4
How do you delete a user and their home directory?

A) `userdel username`  
B) `userdel -r username`  
C) `deluser username`  
D) `rmuser username`  

**Answer**: B

### Question 5
What command modifies user account properties?

A) `userchange`  
B) `moduser`  
C) `usermod`  
D) `chuser`  

**Answer**: C

---

## Section 2: Group Management (4 questions)

### Question 6
Where are group definitions stored?

A) `/etc/groups`  
B) `/etc/group`  
C) `/etc/passwd`  
D) `/var/group`  

**Answer**: B

### Question 7
How do you add a user to a supplementary group?

A) `usermod -G groupname username`  
B) `usermod -aG groupname username`  
C) `groupadd username groupname`  
D) `addgroup username groupname`  

**Answer**: B

### Question 8
What command creates a new group?

A) `newgroup`  
B) `addgroup`  
C) `groupadd`  
D) Both B and C  

**Answer**: D

### Question 9
How do you list all groups a user belongs to?

A) `groups username`  
B) `id username`  
C) `usergroups username`  
D) Both A and B  

**Answer**: D

---

## Section 3: Permissions and Special Permissions (5 questions)

### Question 10
What does the SUID bit do?

A) Allows super user access  
B) Runs program as file owner  
C) Sets user ID  
D) System user ID  

**Answer**: B

### Question 11
How do you set SUID on a file?

A) `chmod u+s filename`  
B) `chmod 4755 filename`  
C) Both A and B  
D) `setuid filename`  

**Answer**: C

### Question 12
What does SGID do on a directory?

A) Nothing special  
B) Makes directory secure  
C) New files inherit group ownership  
D) Sets group ID  

**Answer**: C

### Question 13
What is the sticky bit used for?

A) Makes files stick  
B) Prevents deletion by non-owners in shared directory  
C) Keeps files in memory  
D) Creates sticky files  

**Answer**: B

### Question 14
How do you set the sticky bit?

A) `chmod +t directory`  
B) `chmod 1755 directory`  
C) Both A and B  
D) `setsticky directory`  

**Answer**: C

---

## Section 4: Sudo and Privilege Escalation (3 questions)

### Question 15
Where is sudo configured?

A) `/etc/sudo.conf`  
B) `/etc/sudoers`  
C) `/etc/sudo/config`  
D) `/var/sudo`  

**Answer**: B

### Question 16
What command should you use to edit /etc/sudoers?

A) `vi /etc/sudoers`  
B) `nano /etc/sudoers`  
C) `visudo`  
D) `sudoedit`  

**Answer**: C

### Question 17
What does `%wheel ALL=(ALL) ALL` mean in sudoers?

A) Wheel group can run any command as any user  
B) All users can use sudo  
C) Wheel can access all files  
D) Administrative access only  

**Answer**: A

---

## Section 5: Password Management (3 questions)

### Question 18
What command changes a user's password?

A) `password`  
B) `passwd`  
C) `chpass`  
D) `setpass`  

**Answer**: B

### Question 19
How do you set password expiration policies?

A) `chage`  
B) `passwd -e`  
C) `usermod -e`  
D) All of the above  

**Answer**: A

### Question 20
What command shows password aging information?

A) `passwd -S username`  
B) `chage -l username`  
C) Both A and B  
D) `age username`  

**Answer**: C

---

## Scoring Guide

- **18-20 (90-100%)**: Excellent user management knowledge
- **16-17 (80-89%)**: Good understanding
- **14-15 (70-79%)**: Pass, review special permissions
- **Below 14**: Review Module 03 thoroughly

## Areas to Review

- **User commands**: useradd, usermod, userdel, passwd
- **Group commands**: groupadd, groupmod, usermod -aG
- **Special permissions**: SUID (4), SGID (2), Sticky Bit (1)
- **Sudo**: Configuration with visudo, sudoers syntax
- **Password policies**: chage, password expiration

---

**Next Steps**: Practice with real user/group management before Module 04
