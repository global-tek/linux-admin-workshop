# Mid-Term Assessment
**Modules 01-08: Foundation & Intermediate Tracks**

**Time Limit**: 120 minutes  
**Passing Score**: 75% (75/100 points)  
**Format**: Mixed (Multiple Choice, Short Answer, Practical)

---

## Part 1: Multiple Choice (40 points, 40 questions @ 1 point each)

### Linux Basics & File Systems (10 questions)

1. What command displays the current working directory?
   A) `cwd`  B) `pwd`  C) `cd`  D) `dir`

2. Which directory contains system configuration files?
   A) `/home`  B) `/var`  C) `/etc`  D) `/opt`

3. What permission string represents rwxr-xr-x?
   A) 755  B) 644  C) 777  D) 655

4. How do you recursively copy a directory?
   A) `cp -r`  B) `copy -r`  C) `cp -a`  D) Both A and C

5. What does inode store?
   A) File name  B) File metadata  C) File contents  D) Directory listing

6. Which command finds files by name?
   A) `locate`  B) `find`  C) `search`  D) Both A and B

7. What does `df -h` show?
   A) Disk files  B) Disk format  C) Disk free space  D) Disk filter

8. How do you change file ownership?
   A) `chmod`  B) `chown`  C) `chgrp`  D) `setowner`

9. What is the sticky bit used for?
   A) Make files sticky  B) Prevent deletion by non-owners  C) Make files executable  D) Cache files

10. Which file system supports journaling?
    A) FAT32  B) ext4  C) NTFS  D) Both B and C

### User Management & Permissions (8 questions)

11. Command to add a new user?
    A) `adduser`  B) `useradd`  C) `newuser`  D) Both A and B

12. Where are user passwords stored?
    A) `/etc/passwd`  B) `/etc/shadow`  C) `/etc/users`  D) `/var/passwd`

13. What does SUID do?
    A) Lets users run as root  B) Runs program as file owner  C) Special user ID  D) Super user ID

14. How to add user to a group?
    A) `usermod -aG groupname username`  B) `groupadd username groupname`  
    C) `addgroup username groupname`  D) `useradd -g`

15. What command shows current user?
    A) `user`  B) `whoami`  C) `who`  D) `id`

16. Primary group is defined in which file?
    A) `/etc/passwd`  B) `/etc/group`  C) `/etc/shadow`  D) `/etc/login.defs`

17. How to set password expiry?
    A) `chage`  B) `passwd -e`  C) `usermod -e`  D) All of the above

18. What permissions does 4755 represent?
    A) SUID + rwxr-xr-x  B) SGID + rwxr-xr-x  C) Sticky + rwxr-xr-x  D) Normal 755

### Package Management (6 questions)

19. What does `apt update` do?
    A) Upgrades packages  B) Updates package lists  C) Updates system  D) Updates kernel

20. Command to search for a package?
    A) `apt search`  B) `yum search`  C) `dnf search`  D) All of the above

21. How to install from source?
    A) `./configure && make && make install`  B) `compile && install`  
    C) `make && install`  D) `install source`

22. What resolves dependencies automatically?
    A) rpm  B) dpkg  C) apt  D) tar

23. Where are Debian packages stored locally?
    A) `/var/cache/apt/archives/`  B) `/var/lib/dpkg/`  
    C) `/usr/share/packages/`  D) `/opt/packages/`

24. How to remove package and dependencies?
    A) `apt remove`  B) `apt purge`  C) `apt autoremove`  D) B and C

### Process Management (8 questions)

25. What signal does `kill` send by default?
    A) SIGKILL (9)  B) SIGTERM (15)  C) SIGHUP (1)  D) SIGSTOP (19)

26. How to view process tree?
    A) `pstree`  B) `ps -ef`  C) `top`  D) `htop`

27. What does nice value do?
    A) Makes process nice  B) Sets priority  C) Sleeps process  D) Rename process

28. Command to run process in background?
    A) Add `&` at end  B) `bg`  C) `nohup`  D) All of the above

29. What is PID 1?
    A) First process  B) Init/systemd  C) Kernel  D) Shell

30. How to kill all processes by name?
    A) `kill -9 name`  B) `killall name`  C) `pkill name`  D) Both B and C

31. What does `top` command show?
    A) Top files  B) Running processes  C) Top directories  D) System top

32. How to view zombie processes?
    A) `ps aux | grep Z`  B) `top` and look for Z state  
    C) `ps -ely | grep Z`  D) All of the above

### Memory Management (4 questions)

33. What command shows memory usage?
    A) `free`  B) `vmstat`  C) `top`  D) All of the above

34. What is swap space?
    A) Memory swap  B) Disk used as RAM  C) RAM used as disk  D) Cache memory

35. How to clear page cache?
    A) `sync; echo 3 > /proc/sys/vm/drop_caches`  B) `clear cache`  
    C) `free -c`  D) `cache --clear`

36. What does OOM killer do?
    A) Kills out-of-memory processes  B) Optimizes memory  
    C) Manages memory  D) Clears memory

### Networking (4 questions)

37. Command to show IP address?
    A) `ifconfig`  B) `ip addr show`  C) `ip a`  D) All of the above

38. What file configures hostname?
    A) `/etc/hostname`  B) `/etc/hosts`  C) `/etc/network`  D) `/etc/sysconfig/network`

39. How to test connectivity?
    A) `ping`  B) `telnet`  C) `nc`  D) All of the above

40. Default DNS config file?
    A) `/etc/dns.conf`  B) `/etc/resolv.conf`  C) `/etc/network/dns`  D) `/etc/hosts`

---

## Part 2: Short Answer (30 points, 10 questions @ 3 points each)

Answer concisely but completely. 2-4 sentences each.

1. **Explain the difference between hard links and symbolic links. When would you use each?**

2. **What is the purpose of the /proc file system? Give three examples of useful files in /proc.**

3. **Describe the Linux boot process from power-on to login prompt.**

4. **Explain how sudo works and why it's more secure than using the root account directly.**

5. **What is the difference between TCP and UDP? Give an example use case for each.**

6. **Explain what happens when you run 'command1 | command2'. How does the kernel facilitate this?**

7. **Describe three methods to make a script run automatically at system startup.**

8. **What is a process's nice value and how does it affect process scheduling?**

9. **Explain the difference between virtual memory and physical memory. Why is virtual memory important?**

10. **Describe how you would troubleshoot a service that fails to start. List the steps in order.**

---

## Part 3: Practical Tasks (30 points, 3 tasks)

### Task 1: System Configuration (10 points)

Create a script `setup-server.sh` that:
- Creates 3 users (user1, user2, user3)
- Creates a developers group
- Adds all users to developers group
- Creates /projects directory with proper permissions
- Sets up SSH key authentication for user1
- Configures sudo access for developers group

**Deliverable**: Working script + test output

### Task 2: Monitoring and Alerting (10 points)

Create `system-monitor.sh` that:
- Checks disk usage on all mounted filesystems
- Alerts (echo to stderr) if any partition >85% full
- Monitors top 5 CPU-consuming processes
- Checks if critical services are running (ssh, network)
- Logs all results to /var/log/monitor.log with timestamp
- Returns proper exit codes

**Deliverable**: Script + sample log output

### Task 3: Network Configuration (10 points)

Document and execute:
- Configure a static IP address (10.0.0.50/24)
- Set default gateway to 10.0.0.1
- Configure DNS servers (8.8.8.8, 8.8.4.4)
- Enable IP forwarding
- Add firewall rule to allow SSH from 10.0.0.0/24
- Make all changes persistent across reboots

**Deliverable**: Configuration files + command history + verification output

---

## Scoring Guide

### Overall Score Calculation
- Part 1 (Multiple Choice): 40 points
- Part 2 (Short Answer): 30 points
- Part 3 (Practical): 30 points
- **Total**: 100 points

### Grade Ranges
- **90-100%**: Excellent - Deep understanding of concepts
- **80-89%**: Very Good - Strong foundation, minor gaps
- **75-79%**: Good - Passing, ready for advanced topics
- **65-74%**: Fair - Review weak areas before continuing
- **Below 65%**: Needs Improvement - Review modules 01-08

---

## Answer Submission

1. Create directory `/assessments/midterm-submission/`
2. Save answers:
   - `part1-answers.txt` (Format: 1.B, 2.A, etc.)
   - `part2-answers.md` (Markdown with numbered answers)
   - `part3/` directory with scripts and output files

3. Submit via:
   ```bash
   tar -czf midterm-lastname-firstname.tar.gz /assessments/midterm-submission/
   ```

---

## Time Management Suggestions

- Part 1 (MC): 40 minutes (1 min/question)
- Part 2 (SA): 40 minutes (4 min/question)
- Part 3 (Practical): 40 minutes (13-14 min/task)

**Total**: 120 minutes

---

## Resources Allowed

- Man pages
- Your own notes from modules 01-08
- System documentation in /usr/share/doc/
- `--help` flags for commands

**NOT Allowed**:
- Internet access
- Communication with others
- Pre-written scripts (must write during exam)

---

## Next Steps

- **Pass (75%+)**: Continue to Advanced Track (Modules 09-12)
- **Fail (<75%)**: Review weak areas, retake after study
- **90%+**: Consider challenging out of some intermediate labs

**Good luck! This assessment validates your foundation in Linux system administration.**
