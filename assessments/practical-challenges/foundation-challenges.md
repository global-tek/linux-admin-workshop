# Foundation Track - Practical Challenges
**Modules 01-04: Linux Basics through Package Management**

---

## Challenge 1: System Setup and User Management
**Time**: 45 minutes  
**Difficulty**: Foundation  
**Modules**: 01, 03

### Scenario
You've been hired as a junior Linux administrator. Your first task is to set up a development environment for a new team.

### Requirements

1. **User Management** (15 minutes)
   - Create users: `dev1`, `dev2`, `qa1`
   - Create groups: `developers`, `qa`
   - Add dev users to developers group
   - Add qa1 to qa group
   - Set secure passwords for all users

2. **Directory Structure** (15 minutes)
   - Create `/projects/alpha` directory
   - Create `/projects/beta` directory
   - Set `developers` group as owner of `/projects/alpha`
   - Set `qa` group as owner of `/projects/beta`
   - Ensure group members can read/write, others can only read

3. **Special Permissions** (15 minutes)
   - Set SGID on both project directories
   - Create a `/shared` directory with sticky bit
   - Verify permissions are correct

### Deliverables
- Screenshot of `ls -la /projects`
- Output of `getent passwd` showing new users
- Output of `groups dev1 dev2 qa1`
- Explanation of why SGID and sticky bit were used

### Success Criteria
- ✅ All users exist with correct group memberships
- ✅ Directory permissions are exactly as specified
- ✅ New files in /projects inherit group ownership
- ✅ Users can't delete each other's files in /shared

---

## Challenge 2: File System Navigation and Organization
**Time**: 30 minutes  
**Difficulty**: Foundation  
**Modules**: 01, 02

### Scenario
A previous administrator left the system in disarray. Clean up and organize the file system.

### Requirements

1. **Find and Organize** (15 minutes)
   - Find all `.log` files in `/var` older than 30 days
   - Create `/archive/logs/$(date +%Y%m)` directory
   - Move old logs to archive
   - Compress archived logs with gzip

2. **Disk Usage Analysis** (10 minutes)
   - Identify the 5 largest directories in `/home`
   - Create a report showing disk usage by directory
   - Identify files larger than 100MB in `/var`

3. **Cleanup** (5 minutes)
   - Remove empty directories in `/tmp`
   - Find and list duplicate files (same size and name)

### Deliverables
- Bash script that performs the cleanup
- Report file showing disk usage
- List of archived log files

### Success Criteria
- ✅ Old logs are compressed and archived
- ✅ Disk usage report is accurate
- ✅ Script can be run repeatedly without errors
- ✅ All empty directories removed

---

## Challenge 3: Package Management and Service Setup
**Time**: 60 minutes  
**Difficulty**: Foundation  
**Modules**: 04

### Scenario
Set up a basic web server and configure package management for a new server.

### Requirements

1. **Repository Configuration** (15 minutes)
   - Add EPEL repository (CentOS/RHEL) or universe/multiverse (Ubuntu)
   - Update package cache
   - List available packages from new repo

2. **Install and Configure Apache** (20 minutes)
   - Install Apache web server
   - Install PHP and required modules
   - Verify installation
   - Check service status

3. **Dependency Management** (15 minutes)
   - Use package manager to show Apache dependencies
   - Create a list of all installed packages
   - Identify which packages are no longer needed
   - Document the dependency tree for Apache

4. **Custom Installation** (10 minutes)
   - Download and compile a simple program from source
   - Create installation documentation
   - Verify the program works

### Deliverables
- Documentation of repository setup
- List of installed packages and dependencies
- Working web server accessible at http://localhost
- Compilation and installation notes

### Success Criteria
- ✅ Apache serves a test page
- ✅ PHP is working (test with phpinfo())
- ✅ All dependencies documented
- ✅ Source installation completed successfully

---

## Challenge 4: Comprehensive System Audit
**Time**: 45 minutes  
**Difficulty**: Foundation  
**Modules**: 01-04

### Scenario
Perform a comprehensive audit of a Linux system and create a detailed report.

### Requirements

1. **System Information** (10 minutes)
   - OS version and kernel version
   - CPU, memory, and disk information
   - Network configuration
   - Hostname and timezone

2. **User and Permission Audit** (15 minutes)
   - List all users and groups
   - Find all SUID/SGID files
   - Identify world-writable files
   - Check for users with empty passwords

3. **Package Audit** (10 minutes)
   - List all installed packages
   - Identify packages that need updates
   - Find packages not from official repos

4. **File System Audit** (10 minutes)
   - Show disk usage per partition
   - List mounted file systems
   - Find largest files (top 20)
   - Identify broken symbolic links

### Deliverables
- Complete audit report in Markdown format
- Recommendations for security improvements
- List of suspicious findings

### Success Criteria
- ✅ Report covers all required areas
- ✅ Data is accurate and complete
- ✅ Security issues identified
- ✅ Recommendations are actionable

---

## Challenge 5: Backup and Recovery
**Time**: 45 minutes  
**Difficulty**: Foundation  
**Modules**: 02, 04

### Scenario
Create a backup system for critical data with recovery procedures.

### Requirements

1. **Backup Strategy** (15 minutes)
   - Create backup script for `/home` and `/etc`
   - Implement incremental backups
   - Add compression
   - Include timestamp in backup filename

2. **Automation** (10 minutes)
   - Make script executable
   - Add error handling
   - Create log file for backup operations
   - Test backup script

3. **Recovery Procedure** (15 minutes)
   - Document recovery steps
   - Test restoring a single file
   - Test restoring an entire directory
   - Verify restored files are identical

4. **Validation** (5 minutes)
   - Create checksums for backup files
   - Verify backup integrity
   - Document verification process

### Deliverables
- Backup script with comments
- Recovery procedure document
- Test results showing successful backup/restore
- Checksum verification results

### Success Criteria
- ✅ Backup script runs without errors
- ✅ Backups are compressed and timestamped
- ✅ Recovery procedure works correctly
- ✅ Checksums verify backup integrity

---

## Grading Rubric

### Each Challenge Scored Out of 100

**Functionality (40 points)**
- Requirements met completely: 40
- Requirements mostly met: 30
- Some requirements met: 20
- Few requirements met: 10

**Code/Script Quality (25 points)**
- Clean, commented, idiomatic: 25
- Mostly clean with some issues: 19
- Works but messy: 13
- Poor quality: 7

**Documentation (20 points)**
- Complete and clear: 20
- Good but missing details: 15
- Basic documentation: 10
- Minimal documentation: 5

**Problem Solving (15 points)**
- Creative, efficient solutions: 15
- Good solutions: 11
- Basic solutions: 7
- Inefficient solutions: 3

### Overall Track Score

**Average all 5 challenges**:
- 90-100%: Excellent foundation skills
- 80-89%: Good foundation, ready to advance
- 70-79%: Pass, some areas need work
- Below 70%: Review foundation modules

---

**Completion**: Finish all 5 challenges before advancing to Intermediate Track
