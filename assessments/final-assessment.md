# Final Assessment - Linux System Administration
**Modules 01-16: Complete Workshop Evaluation**

**Time Limit**: 180 minutes (3 hours)  
**Passing Score**: 80% (160/200 points)  
**Certification Eligible**: 90%+ (180/200 points)

---

## Part 1: Comprehensive Multiple Choice (60 points)
**60 questions @ 1 point each | Time: 50 minutes**

### Foundation Concepts (15 questions)

1. Which directory is the root of the filesystem?
   A) `/root`  B) `/`  C) `/home`  D) `/sys`

2. What permission bits does `chmod 2755` set?
   A) SUID + rwxr-xr-x  B) SGID + rwxr-xr-x  C) Sticky + rwxr-xr-x  D) Just 755

3. Command to find all files modified in last 7 days?
   A) `find / -mtime -7`  B) `find / -mtime 7`  C) `find / -ctime -7`  D) `locate -m 7`

4. What does `ln -s target link` create?
   A) Hard link  B) Symbolic link  C) Copy  D) Shortcut

5. Package manager for Red Hat systems?
   A) apt  B) yum/dnf  C) zypper  D) pacman

6. How to view last 20 lines of a log file?
   A) `head -20`  B) `tail -20`  C) `cat -20`  D) `less -20`

7. What signal cannot be caught or ignored?
   A) SIGTERM  B) SIGKILL  C) SIGHUP  D) SIGINT

8. Default shell for most Linux systems?
   A) sh  B) bash  C) zsh  D) fish

9. What does `ps aux` show?
   A) Process list  B) Disk usage  C) User activities  D) System logs

10. Memory used by kernel and never swapped?
    A) Cached  B) Buffers  C) Slab  D) All of the above

11. Which layer contains TCP/UDP?
    A) Network  B) Transport  C) Application  D) Data Link

12. What does `source script.sh` do?
    A) Shows source  B) Compiles script  C) Runs in current shell  D) Creates source

13. Command to show open files by process?
    A) `lsof`  B) `ls -o`  C) `openfiles`  D) `fuser`

14. What is cron used for?
    A) System logs  B) Task scheduling  C) Process monitoring  D) Network timing

15. Location of systemd unit files?
    A) `/etc/init.d/`  B) `/lib/systemd/system/`  C) `/systemd/`  D) `/etc/services/`

### Intermediate Concepts (15 questions)

16. What is a zombie process?
    A) Dead process  B) Child process not reaped  C) Sleeping process  D) Background process

17. Virtual memory mapping file for a process?
    A) `/proc/[pid]/maps`  B) `/proc/[pid]/mem`  C) `/proc/[pid]/vm`  D) `/proc/vmstat`

18. Command to monitor real-time network connections?
    A) `netstat -c`  B) `ss -t`  C) `watch ss -ta`  D) `iftop`

19. What does `set -e` do in bash?
    A) Enable editing  B) Exit on error  C) Enable echo  D) Export variables

20. How to redirect both stdout and stderr?
    A) `&>`  B) `2>&1`  C) `1>&2`  D) Both A and B

21. What is ionice used for?
    A) Network I/O  B) Disk I/O priority  C) Nice values  D) CPU priority

22. Command to show network route for destination?
    A) `ip route get`  B) `traceroute`  C) `route -n`  D) `netstat -r`

23. What does `exec` do in a script?
    A) Execute command  B) Replace shell with command  C) Run in background  D) Export command

24. How to view ARP cache?
    A) `arp -a`  B) `ip neigh`  C) Both A and B  D) `arpcache`

25. Systemd target for multi-user CLI?
    A) `runlevel3.target`  B) `multi-user.target`  C) `cli.target`  D) `text.target`

26. What does `vmstat 1 10` show?
    A) Virtual memory stats every 1s for 10 iterations  B) 10 VMs status  
    C) Memory for 10 processes  D) VM statistics

27. How to make variable available to child processes?
    A) `export VAR=value`  B) `set VAR=value`  C) `VAR=value; export`  D) Both A and C

28. What is `/dev/null` used for?
    A) Null device  B) Discard output  C) Empty device  D) All of the above

29. Command to show process tree with PIDs?
    A) `pstree -p`  B) `ps -ef`  C) `top -p`  D) `htop`

30. What does `strace` do?
    A) Stack trace  B) Trace system calls  C) String trace  D) State trace

### Advanced Concepts (15 questions)

31. What is a socket in networking?
    A) Physical port  B) Communication endpoint  C) Cable connection  D) Network protocol

32. Primary C system call to create process?
    A) `create()`  B) `fork()`  C) `spawn()`  D) `exec()`

33. What does `mmap()` do?
    A) Memory map  B) Map file to memory  C) Memory allocator  D) Memory manager

34. Kernel space vs user space separation provides?
    A) Performance  B) Security and stability  C) Memory savings  D) Networking

35. What is a network namespace?
    A) DNS zone  B) Isolated network stack  C) Subnet  D) VLAN

36. Command to load kernel module?
    A) `modprobe`  B) `insmod`  C) `lsmod`  D) Both A and B

37. What does `perf` tool do?
    A) Performance tuning  B) Performance profiling  C) Perfect execution  D) Periodic execution

38. TCP three-way handshake?
    A) SYN, ACK, FIN  B) SYN, SYN-ACK, ACK  C) INIT, READY, OK  D) START, ACK, END

39. What is a futex?
    A) Future execution  B) Fast userspace mutex  C) File mutex  D) Function exit

40. How to view kernel ring buffer?
    A) `dmesg`  B) `kmesg`  C) `kernlog`  D) `ringbuf`

41. What is the page size on most Linux systems?
    A) 1KB  B) 4KB  C) 8KB  D) 16KB

42. Purpose of `/sys` filesystem?
    A) System files  B) Kernel/device interface  C) Syscalls  D) System logs

43. What does `eBPF` allow?
    A) Extended firewall  B) Kernel programmability  C) Fast networking  D) Error handling

44. How to create network bridge?
    A) `brctl addbr`  B) `ip link add type bridge`  C) Both A and B  D) `bridge create`

45. What is TLB?
    A) Translation Lookaside Buffer  B) Table Load Balancer  C) Thread Local Buffer  D) TCP Load Balancer

### Expert Concepts (15 questions)

46. What is a character device?
    A) Text device  B) Unbuffered device  C) Keyboard  D) Terminal

47. Major and minor device numbers identify?
    A) Device driver and instance  B) Device size  C) Device type  D) Device priority

48. What does `ioctl()` do?
    A) I/O control operations  B) I/O counter  C) Input/output control  D) Interrupt control

49. SELinux operates in which modes?
    A) Enforcing, Permissive, Disabled  B) On, Off  C) Strict, Moderate  D) High, Low

50. What is a security context in SELinux?
    A) Security level  B) user:role:type:level  C) Permission set  D) Context menu

51. Command to view SELinux denials?
    A) `ausearch -m avc`  B) `audit2why`  C) `sealert`  D) All of the above

52. What is AppArmor?
    A) Application manager  B) Mandatory access control  C) App store  D) Application firewall

53. What does `git rebase` do?
    A) Reset base  B) Reapply commits on different base  C) Rename base  D) Remove base

54. Git merge vs rebase difference?
    A) Merge preserves history  B) Rebase creates linear history  
    C) Merge creates merge commit  D) All of the above

55. What is a Git hook?
    A) Git connection  B) Script triggered by Git events  C) Branch hook  D) Commit hook

56. Purpose of `.gitignore`?
    A) Ignore files  B) Specify untracked files  C) Prevent commits  D) Both A and B

57. What does `git cherry-pick` do?
    A) Pick best commits  B) Apply specific commit to current branch  
    C) Select files  D) Choose branch

58. Firewall rules in order?
    A) First match wins  B) Last match wins  C) Most specific wins  D) Random

59. What is a kernel module?
    A) Kernel part  B) Loadable kernel code  C) Module system  D) Kernel mode

60. Purpose of device tree?
    A) Directory tree  B) Hardware description  C) Device driver  D) File tree

---

## Part 2: Advanced Short Answer (40 points)
**10 questions @ 4 points each | Time: 45 minutes**

Provide detailed answers (4-6 sentences). Show understanding of concepts and practical application.

### Question 1 (4 points)
Explain the complete journey of a packet from your application (e.g., web browser) through the network stack to the wire. Include all layers and key components.

### Question 2 (4 points)
Describe what happens when you execute `fork()` in C. Include details about memory, file descriptors, and process IDs. How does `exec()` differ?

### Question 3 (4 points)
Explain how virtual memory provides isolation between processes. Include page tables, MMU, and the role of the kernel.

### Question 4 (4 points)
Compare and contrast kernel threads, user threads, and processes. When would you use each?

### Question 5 (4 points)
Describe the Linux boot sequence in detail from BIOS/UEFI to user login. Include bootloader, kernel initialization, and init system.

### Question 6 (4 points)
Explain how SELinux provides security beyond traditional Unix permissions. Include type enforcement and security contexts.

### Question 7 (4 points)
What is the difference between blocking and non-blocking I/O? How does `epoll` improve on `select` and `poll`?

### Question 8 (4 points)
Describe how the kernel handles a page fault. Include valid vs invalid faults and the role of swap.

### Question 9 (4 points)
Explain network namespaces and how they're used in container technologies like Docker. Include routing and interface isolation.

### Question 10 (4 points)
Describe the Git internal object model (blobs, trees, commits, refs). How does Git track changes efficiently?

---

## Part 3: Practical System Administration (60 points)
**6 tasks | Time: 60 minutes**

### Task 1: Multi-User Environment Setup (10 points)

Create a complete multi-user development environment:

```bash
# Required script: setup-dev-env.sh
# 1. Create users: dev1, dev2, qa1, qa2, admin1
# 2. Create groups: developers, qa, admins
# 3. Configure sudo: admins=full, developers=service restart only
# 4. Setup shared directories with proper permissions
# 5. Configure umask for developers (002)
# 6. Setup SSH key auth for all users
# 7. Configure password policies (90 day expiry)
```

**Deliverables**: Script + verification output

### Task 2: System Monitoring and Alerting (10 points)

Create comprehensive monitoring solution:

```bash
# Required: monitor-system.sh
# 1. Monitor CPU, memory, disk, network
# 2. Alert if: CPU >80%, Memory >90%, Disk >85%, Load >4.0
# 3. Check critical services (ssh, web, db)
# 4. Log to /var/log/monitor/ with rotation
# 5. Email alerts on critical conditions
# 6. Create HTML dashboard
``` 

**Deliverables**: Script + sample alerts + dashboard screenshot

### Task 3: Network Service Deployment (10 points)

Deploy and secure web application:

1. Install and configure Nginx
2. Setup SSL/TLS with Let's Encrypt
3. Configure reverse proxy to backend (port 3000)
4. Implement rate limiting
5. Setup firewall rules (allow 80, 443, 22 only)
6. Configure log rotation
7. Enable monitoring

**Deliverables**: Config files + security test results

### Task 4: Performance Analysis and Tuning (10 points)

Analyze and optimize system performance:

1. Establish performance baseline (CPU, memory, I/O, network)
2. Use `perf` to profile provided application
3. Identify bottlenecks
4. Tune kernel parameters for performance
5. Optimize application configuration
6. Re-measure and compare

**Deliverables**: Before/after reports + tuning configuration

### Task 5: Disaster Recovery System (10 points)

Implement backup and recovery:

```bash
# Required: backup-system.sh and restore-system.sh
# Backup:
# 1. Full backup of /home, /etc, /var/www
# 2. Incremental daily backups
# 3. Compression and encryption
# 4. Remote storage sync
# 5. Verification and checksums
# 
# Restore:
# 1. Restore from specific backup
# 2. Verify integrity  
# 3. Test restoration procedure
```

**Deliverables**: Both scripts + test restoration report

### Task 6: Security Hardening (10 points)

Implement comprehensive security:

1. Configure SELinux/AppArmor in enforcing mode
2. Setup fail2ban for SSH
3. Implement least-privilege sudo access
4. Configure firewall with default deny
5. Enable audit logging
6. Harden SSH configuration
7. Setup intrusion detection
8. Create security compliance report

**Deliverables**: Configuration files + compliance report

---

## Part 4: Capstone Integration Project (40 points)
**1 comprehensive project | Time: 25 minutes planning + documentation**

### Project: Complete Infrastructure Deployment

Deploy a production-ready three-tier web application with full observability, security, and automation.

### Requirements

#### 1. Infrastructure (10 points)
- Web tier: Nginx load balancer + 2 web servers
- App tier: Application server cluster
- Data tier: Database with replication
- All tiers isolated via network namespaces/VLANs

#### 2. Automation (10 points)
- Ansible playbooks for complete deployment
- Configuration management
- Service orchestration
- Automated testing and validation

#### 3. Monitoring and Observability (10 points)
- Prometheus for metrics
- Grafana dashboards
- ELK stack for log aggregation
- Alert manager configuration
- Custom monitors for application health

#### 4. Security (10 points)
- SELinux/AppArmor enforcement
- Network segmentation and firewalls
- SSL/TLS everywhere
- Secrets management
- Audit logging and SIEM integration
- Security scanner integration

### Deliverables

1. **Architecture Diagram**: Complete system design
2. **Deployment Automation**: Ansible playbooks and scripts
3. **Configuration Files**: All service configurations
4. **Monitoring Setup**: Prometheus, Grafana configs
5. **Security Documentation**: Compliance report
6. **Testing Report**: Validation results
7. **Runbook**: Operations procedures

### Scoring Rubric

**Infrastructure (10 points)**
- Correct architecture: 4
- Proper isolation: 3
- HA configuration: 3

**Automation (10 points)**
- Complete automation: 5
- Idempotent playbooks: 3
- Error handling: 2

**Monitoring (10 points)**
- Complete metrics: 4
- Useful dashboards: 3
- Proper alerting: 3

**Security (10 points)**
- Defense in depth: 4
- Compliance: 3
- Documentation: 3

---

## Final Scoring

### Total Points: 200

**Part 1**: Multiple Choice - 60 points  
**Part 2**: Short Answer - 40 points  
**Part 3**: Practical Tasks - 60 points  
**Part 4**: Capstone Project - 40 points

### Grade Ranges

- **180-200 (90-100%)**: **CERTIFICATION ELIGIBLE** - Expert Linux Administrator
- **170-179 (85-89%)**: Excellent - Strong systems administrator
- **160-169 (80-84%)**: Very Good - Competent administrator
- **140-159 (70-79%)**: Good - Passing, some gaps remain
- **Below 140**: Needs improvement - Review and retake

---

## Certification

### Achieving 90%+ (180 points) earns:
**Certified Linux System Administrator - Professional Level**

This certification demonstrates:
- Comprehensive Linux system administration skills
- Advanced troubleshooting and problem-solving
- Production system deployment capabilities
- Security and compliance expertise
- Automation and DevOps proficiency

---

## Submission Instructions

1. Create submission directory:
   ```bash
   mkdir -p /assessments/final-submission/{part1,part2,part3,part4}
   ```

2. Save all work:
   - Part 1: `part1/answers.txt` (numbered answers)
   - Part 2: `part2/answers.md` (detailed responses)
   - Part 3: `part3/task1/` through `part3/task6/` (scripts, configs, outputs)
   - Part 4: `part4/` (all deliverables)

3. Package submission:
   ```bash
   cd /assessments
   tar -czf final-exam-lastname-firstname-$(date +%Y%m%d).tar.gz final-submission/
   md5sum final-exam-*.tar.gz > checksum.txt
   ```

---

## Time Management

- Part 1: 50 minutes (50 seconds/question)
- Part 2: 45 minutes (4.5 minutes/question)
- Part 3: 60 minutes (10 minutes/task)
- Part 4: 25 minutes (planning and documentation)

**Total**: 180 minutes (3 hours)

---

## Allowed Resources

✅ Allowed:
- Man pages (`man command`)
- System documentation
- Your notes from all modules
- `--help` command flags
- `/usr/share/doc/` contents

❌ Not Allowed:
- Internet access
- Communication with others
- Pre-existing scripts/code
- Reference to external documentation

---

## Good Luck!

This comprehensive assessment validates your complete mastery of Linux system administration from basics through advanced topics. Success demonstrates readiness for professional Linux administration roles.

**Remember**: Take your time, read questions carefully, and demonstrate your understanding through clear, complete answers.
