# Intermediate Track - Practical Challenges
**Modules 05-08: Process Management through Shell Scripting**

---

## Challenge 1: Process Management and Monitoring
**Time**: 60 minutes  
**Difficulty**: Intermediate  
**Modules**: 05, 08

### Scenario
Create a comprehensive process monitoring and management system for a production server.

### Requirements

1. **Process Monitor Script** (25 minutes)
   ```bash
   # Create monitor.sh that:
   # - Monitors specific processes (apache2, mysql, sshd)
   # - Checks CPU and memory usage
   # - Alerts if process is not running
   # - Alerts if CPU > 80% or Memory > 90%
   # - Logs all checks with timestamps
   ```

2. **Automatic Restart** (20 minutes)
   - If monitored process dies, restart it
   - Log restart events
   - Send alert after 3 failed restart attempts
   - Implement exponential backoff

3. **Resource Control** (15 minutes)
   - Create systemd service for your monitor
   - Set CPU and memory limits using cgroups
   - Configure process priority (nice/ionice)
   - Test resource limits are enforced

### Deliverables
- `monitor.sh` script with full functionality
- Systemd service unit file
- Test results showing auto-restart works
- Log file showing monitoring history

### Success Criteria
- ✅ Monitor detects process failures within 10 seconds
- ✅ Auto-restart works correctly
- ✅ Resource limits are enforced
- ✅ Alerts are logged properly

---

## Challenge 2: Memory Analysis and Optimization
**Time**: 60 minutes  
**Difficulty**: Intermediate  
**Modules**: 06

### Scenario
A server is experiencing memory pressure. Analyze and optimize memory usage.

### Requirements

1. **Memory Analysis** (20 minutes)
   - Analyze current memory usage (free, available, cached)
   - Identify top 10 memory-consuming processes
   - Check swap usage and patterns
   - Analyze memory leaks in a provided program

2. **Create Memory Monitor** (25 minutes)
   - Script to track memory usage over time
   - Graph memory usage (gnuplot or similar)
   - Alert when available memory < 10%
   - Log memory statistics every minute

3. **Optimization** (15 minutes)
   - Tune vm.swappiness
   - Configure transparent huge pages
   - Adjust cache pressure settings
   - Document all changes and their effects

### Deliverables
- Memory analysis report
- Monitoring script
- Before/after optimization comparison
- Configuration change documentation

### Success Criteria
- ✅ Accurate memory analysis
- ✅ Monitor tracks usage correctly
- ✅ Optimizations show measurable improvement
- ✅ All changes documented

---

## Challenge 3: Network Service Deployment
**Time**: 90 minutes  
**Difficulty**: Intermediate  
**Modules**: 07, 08

### Scenario
Deploy a multi-service application with proper networking configuration.

### Requirements

1. **Network Configuration** (25 minutes)
   - Configure static IP address
   - Set up multiple network interfaces
   - Configure routing between networks
   - Set up DNS resolution

2. **Service Deployment** (35 minutes)
   - Install and configure Nginx
   - Set up reverse proxy to backend services
   - Configure SSL/TLS (self-signed cert)
   - Set up firewall rules (iptables/firewalld)

3. **Network Monitoring** (20 minutes)
   - Create script to monitor network connections
   - Track bandwidth usage per service
   - Log connection attempts
   - Alert on suspicious activity (port scans)

4. **Troubleshooting** (10 minutes)
   - Document how to diagnose connection issues
   - Create troubleshooting checklist
   - Test failover scenarios

### Deliverables
- Network configuration files
- Nginx configuration
- Firewall rules script
- Monitoring and alerting script
- Troubleshooting documentation

### Success Criteria
- ✅ Services accessible via configured network
- ✅ SSL/TLS works correctly
- ✅ Firewall blocks unauthorized access
- ✅ Monitoring detects issues

---

## Challenge 4: Advanced Shell Scripting Automation
**Time**: 90 minutes  
**Difficulty**: Intermediate  
**Modules**: 08

### Scenario
Create a comprehensive system administration automation suite.

### Requirements

1. **User Provisioning Script** (30 minutes)
   ```bash
   # user-provision.sh
   # - Read users from CSV file
   # - Create users with home directories
   # - Set up SSH keys
   # - Configure sudo access based on role
   # - Send welcome email with credentials
   # - Log all actions
   ```

2. **System Health Check** (30 minutes)
   ```bash
   # health-check.sh
   # - Check disk space (alert if >80%)
   # - Verify critical services running
   # - Test network connectivity
   # - Check system load
   # - Validate backup status
   # - Generate HTML report
   ```

3. **Log Rotation and Cleanup** (20 minutes)
   ```bash
   # log-manager.sh
   # - Rotate logs older than 7 days
   # - Compress rotated logs
   # - Delete logs older than 30 days
   # - Send summary report
   # - Handle errors gracefully
   ```

4. **Integration** (10 minutes)
   - Create master script that runs all scripts
   - Implement proper error handling
   - Add email notifications
   - Schedule via cron

### Deliverables
- All three scripts fully functional
- Master orchestration script
- Cron configuration
- Test results for each script
- User documentation

### Success Criteria
- ✅ Scripts handle all edge cases
- ✅ Error handling is robust
- ✅ All scripts are idempotent
- ✅ Documentation is complete

---

## Challenge 5: Performance Tuning and Optimization
**Time**: 75 minutes  
**Difficulty**: Intermediate  
**Modules**: 05, 06, 07

### Scenario
A web application is performing poorly. Analyze and optimize system performance.

### Requirements

1. **Performance Baseline** (20 minutes)
   - Measure current CPU usage patterns
   - Profile memory usage
   - Analyze I/O wait times
   - Network latency measurements
   - Establish baseline metrics

2. **Bottleneck Identification** (25 minutes)
   - Use `perf` to profile application
   - Identify CPU hotspots
   - Find memory bottlenecks
   - Analyze disk I/O patterns
   - Network bottleneck analysis

3. **Optimization** (25 minutes)
   - Tune kernel parameters for performance
   - Optimize process scheduling
   - Configure I/O scheduler
   - Tune network stack parameters
   - Implement caching where appropriate

4. **Validation** (5 minutes)
   - Re-run performance tests
   - Compare before/after metrics
   - Verify improvements
   - Document changes

### Deliverables
- Baseline performance report
- Bottleneck analysis document
- Optimization configuration files
- Before/after comparison
- Performance tuning guide

### Success Criteria
- ✅ Bottlenecks accurately identified
- ✅ Measurable performance improvement (>20%)
- ✅ No negative side effects
- ✅ Changes are documented and repeatable

---

## Challenge 6: Debugging and Troubleshooting
**Time**: 60 minutes  
**Difficulty**: Intermediate  
**Modules**: 05, 08

### Scenario
Multiple systems are experiencing problems. Use your skills to diagnose and fix them.

### Problem 1: High Load Mystery (20 minutes)
- System load is 5.0 but top shows low CPU usage
- Identify the actual problem
- Fix the issue
- Explain what happened

### Problem 2: Network Connectivity (15 minutes)
- Cannot reach external services
- Local network works fine
- DNS resolution is slow
- Find and fix all issues

### Problem 3: Service Won't Start (15 minutes)
- Apache fails to start
- No clear error message
- Port 80 appears free
- Diagnose and resolve

### Problem 4: Script Debugging (10 minutes)
- Provided script has multiple bugs
- Fix all bugs
- Improve error handling
- Add proper logging

### Deliverables
- Detailed troubleshooting notes for each problem
- Root cause analysis
- Solutions implemented
- Prevention strategies

### Success Criteria
- ✅ All problems correctly diagnosed
- ✅ Root causes identified
- ✅ Solutions work correctly
- ✅ Prevention strategies are sound

---

## Grading Rubric

### Each Challenge Scored Out of 100

**Technical Implementation (50 points)**
- Fully functional, robust: 50
- Works well, minor issues: 40
- Partially functional: 30
- Minimal functionality: 20

**Problem Solving (20 points)**
- Excellent approach, efficient: 20
- Good approach: 15
- Basic approach: 10
- Poor methodology: 5

**Code Quality (15 points)**
- Professional quality: 15
- Good quality: 11
- Acceptable: 7
- Poor quality: 3

**Documentation (15 points)**
- Comprehensive, clear: 15
- Good documentation: 11
- Basic documentation: 7
- Minimal: 3

### Overall Track Score

**Average all 6 challenges**:
- 90-100%: Expert intermediate skills
- 80-89%: Strong skills, ready for advanced
- 70-79%: Pass, practice more
- Below 70%: Review intermediate modules

---

**Completion**: Finish all 6 challenges before advancing to Advanced Track
