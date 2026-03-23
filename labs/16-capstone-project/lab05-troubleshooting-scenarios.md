# Lab 05: Real-World Troubleshooting Scenarios

## Objectives
- Apply comprehensive troubleshooting methodology
- Diagnose complex multi-tier issues
- Perform root cause analysis
- Implement permanent fixes
- Document incident response
- Practice various failure scenarios

## Prerequisites
- Completed Lab 01-04
- All modules 01-15 knowledge
- Running multi-tier infrastructure

## Estimated Time
90 minutes

## Overview

Practice troubleshooting real-world scenarios:
- **Performance Issues**: CPU, memory, disk, network
- **Service Failures**: Application crashes, database issues
- **Security Incidents**: Intrusions, data breaches
- **Data Loss**: Recovery procedures
- **Network Problems**: Connectivity, DNS, routing
- **Integration Issues**: Service communication failures

## Part 1: Troubleshooting Methodology

### 1.1 Systematic Approach

```bash
cat > /opt/scripts/troubleshooting-framework.sh << 'EOF'
#!/bin/bash

echo "=== Troubleshooting Framework ==="

cat << 'FRAMEWORK'
1. IDENTIFY the Problem
   - What is the symptom?
   - When did it start?
   - What changed recently?
   - Which systems are affected?

2. GATHER Information
   - Check logs
   - Monitor metrics
   - Review recent changes
   - Test connectivity

3. FORM Hypothesis
   - What could cause this?
   - Most likely causes first
   - Consider dependencies

4. TEST Hypothesis
   - Isolate variables
   - Test one thing at a time
   - Document findings

5. IMPLEMENT Solution
   - Apply fix
   - Verify resolution
   - Document changes

6. PREVENT Recurrence
   - Root cause analysis
   - Implement monitoring
   - Update procedures

Tools Checklist:
□ System logs: journalctl, /var/log/*
□ Performance: top, htop, iotop, iftop
□ Network: ss, netstat, tcpdump, ping, traceroute
□ Disk: df, du, iostat, lsof
□ Process: ps, pstree, strace, lsof
□ Database: mysql/psql client, slow query log
□ Application: app logs, metrics, traces

FRAMEWORK

EOF

chmod +x /opt/scripts/troubleshooting-framework.sh
```

### 1.2 Diagnostic Script Collection

```bash
mkdir -p /opt/scripts/diagnostics

cat > /opt/scripts/diagnostics/system-snapshot.sh << 'EOF'
#!/bin/bash

OUTPUT_DIR="/var/log/diagnostics/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTPUT_DIR"

echo "Creating system diagnostic snapshot in $OUTPUT_DIR"

# System information
uname -a > "$OUTPUT_DIR/system-info.txt"
uptime >> "$OUTPUT_DIR/system-info.txt"
date >> "$OUTPUT_DIR/system-info.txt"

# CPU and load
top -bn1 > "$OUTPUT_DIR/top-snapshot.txt"
mpstat -P ALL 1 5 > "$OUTPUT_DIR/cpu-stats.txt"
ps auxf > "$OUTPUT_DIR/process-tree.txt"

# Memory
free -h > "$OUTPUT_DIR/memory.txt"
vmstat 1 5 > "$OUTPUT_DIR/vmstat.txt"
cat /proc/meminfo > "$OUTPUT_DIR/meminfo.txt"

# Disk
df -h > "$OUTPUT_DIR/disk-usage.txt"
du -sh /var/* > "$OUTPUT_DIR/var-usage.txt"
iostat -x 1 5 > "$OUTPUT_DIR/disk-io.txt"
lsof +L1 > "$OUTPUT_DIR/deleted-files.txt"

# Network
ss -tunapl > "$OUTPUT_DIR/network-connections.txt"
ip addr show > "$OUTPUT_DIR/ip-addresses.txt"
ip route show > "$OUTPUT_DIR/routing-table.txt"
iptables -L -n -v > "$OUTPUT_DIR/firewall-rules.txt"

# Services
systemctl list-units --state=failed > "$OUTPUT_DIR/failed-services.txt"
systemctl status nginx mysql redis > "$OUTPUT_DIR/service-status.txt"

# Logs (last 1000 lines)
journalctl -n 1000 > "$OUTPUT_DIR/journal.log"
tail -1000 /var/log/syslog > "$OUTPUT_DIR/syslog.log"
tail -1000 /var/log/nginx/error.log > "$OUTPUT_DIR/nginx-error.log"
tail -1000 /var/log/app/application.log > "$OUTPUT_DIR/app.log"

# Database
mysql -e "SHOW PROCESSLIST" > "$OUTPUT_DIR/mysql-processes.txt"
mysql -e "SHOW ENGINE INNODB STATUS\G" > "$OUTPUT_DIR/mysql-innodb.txt"

echo "Snapshot complete: $OUTPUT_DIR"
tar czf "$OUTPUT_DIR.tar.gz" -C "$(dirname $OUTPUT_DIR)" "$(basename $OUTPUT_DIR)"
echo "Archive created: $OUTPUT_DIR.tar.gz"

EOF

chmod +x /opt/scripts/diagnostics/system-snapshot.sh
```

## Part 2: Performance Troubleshooting

### Scenario 1: High CPU Usage

```bash
cat > /opt/scripts/scenarios/high-cpu.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: High CPU Usage Investigation ==="

cat << 'SCENARIO'
Symptom: Application response time degraded, CPU at 90%+

Investigation Steps:
SCENARIO

# 1. Identify top CPU consumers
echo "1. Top CPU Processes:"
ps aux --sort=-%cpu | head -10

# 2. Check load average
echo -e "\n2. System Load:"
uptime

# 3. Per-CPU utilization
echo -e "\n3. Per-CPU Stats:"
mpstat -P ALL 1 3

# 4. Identify problematic threads
echo -e "\n4. High CPU Threads:"
ps -eLf --sort=-%cpu | head -20

# 5. Check for runaway processes
echo -e "\n5. Process Tree:"
pstree -p | grep -A 5 -B 5 "$(ps aux --sort=-%cpu | awk 'NR==2{print $2}')"

# 6. System calls causing high CPU
echo -e "\n6. Investigating top process with strace:"
TOP_PID=$(ps aux --sort=-%cpu | awk 'NR==2{print $2}')
echo "Top PID: $TOP_PID"
timeout 10 strace -c -p $TOP_PID 2>&1 || echo "Process may have exited"

# 7. Check application logs
echo -e "\n7. Recent Application Errors:"
grep -i "error\|exception\|timeout" /var/log/app/application.log | tail -20

cat << 'DIAGNOSIS'

Common Causes and Solutions:

1. Infinite Loop in Code
   - Check application logs for repeated operations
   - Review recent code changes
   - Use profiling tools (py-spy for Python, perf for C)

2. Database Query Performance
   - Check slow query log
   - Look for missing indexes
   - Analyze query execution plans

3. External API Timeouts
   - Check for hung connections
   - Review API response times
   - Implement circuit breakers

4. Resource Exhaustion
   - Check for memory leaks causing GC pressure
   - Review connection pool settings
   - Check thread pool exhaustion

Fix Implementation:
DIAGNOSIS

# Example fix: Restart problematic service
cat << 'FIX'
# Immediate mitigation
systemctl restart app

# Permanent fix requires:
- Code review and optimization
- Database query optimization
- Connection pool tuning
- Add monitoring for early detection
FIX

EOF

chmod +x /opt/scripts/scenarios/high-cpu.sh
```

### Scenario 2: Memory Leak

```bash
cat > /opt/scripts/scenarios/memory-leak.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: Memory Leak Investigation ==="

cat << 'SCENARIO'
Symptom: Application memory usage growing continuously,
         Eventually crashes with OOM
SCENARIO

# 1. Current memory state
echo "1. Memory Overview:"
free -h
echo ""
cat /proc/meminfo | grep -E "MemTotal|MemFree|MemAvailable|Cached|Buffers"

# 2. Top memory consumers
echo -e "\n2. Top Memory Processes:"
ps aux --sort=-%mem | head -10

# 3. Memory growth over time
echo -e "\n3. Process Memory Trend:"
PID=$(pgrep -f "gunicorn")
if [ ! -z "$PID" ]; then
    for i in {1..5}; do
        ps -p $PID -o pid,vsz,rss,pmem,comm
        sleep 2
    done
fi

# 4. Check for memory maps
echo -e "\n4. Memory Map Analysis:"
if [ ! -z "$PID" ]; then
    pmap -x $PID | tail -20
fi

# 5. Check OOM killer logs
echo -e "\n5. OOM Killer Activity:"
journalctl -k | grep -i "killed process" | tail -10

# 6. Application-specific memory debugging
cat << 'DEBUG'

Memory Leak Detection:

For Python applications:
  pip install memory_profiler
  python -m memory_profiler app.py

  # Add to code:
  from memory_profiler import profile
  @profile
  def suspect_function():
      pass

For system-level:
  valgrind --leak-check=full --show-leak-kinds=all ./app

  # Or use heaptrack
  heaptrack ./app
  heaptrack_gui heaptrack.app.*.gz

Check for:
  - Unclosed file handles: lsof -p <PID>
  - Database connections not released
  - Cache without eviction policy
  - Event listeners not removed
  - Large objects in memory

DEBUG

# 7. Check file descriptors (often leak with memory)
echo -e "\n7. Open File Descriptors:"
if [ ! -z "$PID" ]; then
    ls -l /proc/$PID/fd | wc -l
    ls -l /proc/$PID/fd | tail -20
fi

cat << 'SOLUTION'

Solutions:

1. Immediate:
   - Restart affected service
   - Set memory limits (systemd MemoryMax)
   - Schedule periodic restarts

2. Code fixes:
   - Fix resource leaks
   - Implement proper cleanup
   - Use memory pooling
   - Add garbage collection tuning

3. Monitoring:
   - Alert on memory growth trends
   - Track file descriptor count
   - Monitor connection pools

Example systemd limit:
  [Service]
  MemoryMax=2G
  OOMPolicy=kill

SOLUTION

EOF

chmod +x /opt/scripts/scenarios/memory-leak.sh
```

## Part 3: Network Troubleshooting

### Scenario 3: Connection Timeouts

```bash
cat > /opt/scripts/scenarios/network-timeout.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: Network Connection Timeout Investigation ==="

# 1. Check basic connectivity
echo "1. Connectivity Tests:"
TARGET="${1:-db.example.com}"
PORT="${2:-3306}"

ping -c 3 $TARGET
echo ""

# 2. Check if port is open
echo "2. Port Check:"
timeout 5 telnet $TARGET $PORT 2>&1 || echo "Connection failed"
nc -zv $TARGET $PORT 2>&1

# 3. DNS resolution
echo -e "\n3. DNS Resolution:"
dig $TARGET
host $TARGET

# 4. Route tracing
echo -e "\n4. Network Path:"
traceroute -n -m 15 $TARGET 2>&1 | head -20

# 5. Check local firewall
echo -e "\n5. Local Firewall Rules:"
iptables -L -n | grep -E "$PORT|$TARGET"
# Or for nftables:
nft list ruleset | grep -E "$PORT|$TARGET"

# 6. Check active connections
echo -e "\n6. Active Connections:"
ss -ant | grep $PORT

# 7. Check connection states
echo -e "\n7. Connection States:"
ss -s

# 8. Check for connection tracking issues
echo -e "\n8. Connection Tracking:"
cat /proc/sys/net/netfilter/nf_conntrack_count
cat /proc/sys/net/netfilter/nf_conntrack_max

# 9. Application perspective
echo -e "\n9. Application Connection Errors:"
grep -i "timeout\|connection refused\|no route" /var/log/app/application.log | tail -20

cat << 'DIAGNOSIS'

Common Issues and Fixes:

1. Firewall Blocking:
   - Check iptables/nftables rules
   - Verify security groups (cloud)
   - Check SELinux port labels
   
   Fix:
   iptables -A OUTPUT -p tcp --dport 3306 -j ACCEPT
   # Or
   semanage port -a -t mysqld_port_t -p tcp 3306

2. DNS Issues:
   - Check /etc/resolv.conf
   - Test with IP directly
   - Check /etc/hosts
   
   Fix:
   echo "nameserver 8.8.8.8" >> /etc/resolv.conf

3. MTU Problems:
   - Path MTU discovery issues
   - Jumbo frames misconfiguration
   
   Diagnose:
   ping -M do -s 1472 $TARGET
   
   Fix:
   ip link set dev eth0 mtu 1500

4. Connection Tracking Table Full:
   Fix:
   echo 262144 > /proc/sys/net/netfilter/nf_conntrack_max
   
5. Too Many TIMEWAIT Connections:
   Check:
   ss -ant | grep TIME_WAIT | wc -l
   
   Fix:
   sysctl -w net.ipv4.tcp_tw_reuse=1

6. Application Connection Pool Exhausted:
   - Check pool settings
   - Look for connection leaks
   - Monitor pool metrics

DIAGNOSIS

EOF

chmod +x /opt/scripts/scenarios/network-timeout.sh
```

## Part 4: Database Troubleshooting

### Scenario 4: Slow Queries

```bash
cat > /opt/scripts/scenarios/slow-queries.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: Database Performance Investigation ==="

# 1. Current database load
echo "1. Active Queries:"
mysql << SQL
SHOW FULL PROCESSLIST;
SQL

# 2. Long-running queries
echo -e "\n2. Long-Running Queries (>5 seconds):"
mysql << 'SQL'
SELECT 
    id,
    user,
    host,
    db,
    command,
    time,
    state,
    LEFT(info, 100) as query
FROM information_schema.processlist
WHERE time > 5 AND command != 'Sleep'
ORDER BY time DESC;
SQL

# 3. Check slow query log
echo -e "\n3. Recent Slow Queries:"
tail -50 /var/log/mysql/slow.log

# 4. Table locks
echo -e "\n4. Table Locks:"
mysql << 'SQL'
SHOW OPEN TABLES WHERE In_use > 0;
SQL

# 5. InnoDB status
echo -e "\n5. InnoDB Status:"
mysql << 'SQL'
SHOW ENGINE INNODB STATUS\G
SQL

# 6. Missing indexes
echo -e "\n6. Check for Full Table Scans:"
mysql << 'SQL'
SELECT 
    table_schema,
    table_name,
    table_rows
FROM information_schema.tables
WHERE table_schema = 'appdb'
ORDER BY table_rows DESC;
SQL

# 7. Index usage statistics
mysql << 'SQL'
SELECT 
    table_schema,
    table_name,
    index_name,
    cardinality
FROM information_schema.statistics
WHERE table_schema = 'appdb'
ORDER BY cardinality;
SQL

cat << 'ANALYSIS'

Performance Analysis:

1. Identify Slow Queries:
   - Enable slow query log
   - Use pt-query-digest (Percona Toolkit)
   
   mysql> SET GLOBAL slow_query_log = 'ON';
   mysql> SET GLOBAL long_query_time = 1;
   
   # Analyze:
   pt-query-digest /var/log/mysql/slow.log

2. Optimize Queries:
   - Use EXPLAIN to analyze execution plan
   - Add appropriate indexes
   - Rewrite inefficient queries
   
   mysql> EXPLAIN SELECT * FROM users WHERE email = 'test@example.com';
   
   # Add index if missing:
   mysql> CREATE INDEX idx_email ON users(email);

3. Check for Lock Contention:
   - Look for lock waits in SHOW ENGINE INNODB STATUS
   - Reduce transaction size
   - Use optimistic locking where possible

4. Configuration Tuning:
   # /etc/mysql/my.cnf
   [mysqld]
   innodb_buffer_pool_size = 2G  # 70-80% of RAM
   innodb_log_file_size = 512M
   innodb_flush_method = O_DIRECT
   max_connections = 500
   query_cache_size = 0  # Disable if MySQL 5.7+

5. Connection Pool:
   - Check for connection exhaustion
   - Implement connection pooling in app
   - Set proper pool limits

ANALYSIS

# Example optimization
cat << 'FIX'
# Kill long-running query
mysql -e "KILL <query_id>;"

# Add missing index
mysql -e "
USE appdb;
ALTER TABLE audit_log ADD INDEX idx_created_user (created_at, user_id);
"

# Optimize table
mysql -e "OPTIMIZE TABLE appdb.users;"

FIX

EOF

chmod +x /opt/scripts/scenarios/slow-queries.sh
```

## Part 5: Application Failures

### Scenario 5: Service Crash

```bash
cat > /opt/scripts/scenarios/service-crash.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: Application Service Crash Investigation ==="

SERVICE="app"

# 1. Check service status
echo "1. Service Status:"
systemctl status $SERVICE

# 2. Recent crashes
echo -e "\n2. Recent Crash Events:"
journalctl -u $SERVICE -n 100 --no-pager | grep -i "crash\|segfault\|core\|fatal"

# 3. Exit codes
echo -e "\n3. Exit Codes:"
systemctl show $SERVICE -p ExecMainStatus -p Result

# 4. Resource limits
echo -e "\n4. Resource Limits:"
systemctl show $SERVICE | grep -E "Limit|Memory|CPU"

# 5. Core dumps
echo -e "\n5. Core Dumps:"
coredumpctl list | tail -10

# 6. Application logs
echo -e "\n6. Application Error Logs:"
tail -100 /var/log/app/error.log | grep -i "error\|exception\|fatal"

# 7. System logs around crash time
echo -e "\n7. System Events at Crash Time:"
CRASH_TIME=$(systemctl show $SERVICE -p ExecMainExitTimestamp --value)
if [ ! -z "$CRASH_TIME" ]; then
    journalctl --since "$CRASH_TIME" --until "+5min" | grep -i "error\|kill\|oom"
fi

# 8. Check for OOM killer
echo -e "\n8. OOM Killer Activity:"
dmesg | grep -i "out of memory\|kill" | tail -20

cat << 'DEBUG'

Crash Analysis Steps:

1. Core Dump Analysis:
   # Enable core dumps
   ulimit -c unlimited
   echo '/tmp/cores/core.%e.%p' > /proc/sys/kernel/core_pattern
   
   # Analyze with gdb
   gdb /opt/app/venv/bin/python /tmp/cores/core.app.12345
   (gdb) bt  # backtrace
   (gdb) info threads
   (gdb) thread apply all bt

2. Python Crash:
   # Check for:
   - Segmentation faults (C extension issues)
   - Unhandled exceptions
   - Signal handling
   
   # Debug:
   python -m pdb app.py
   
   # Or add to code:
   import sys, traceback
   sys.excepthook = lambda *args: traceback.print_exception(*args)

3. Dependency Issues:
   # Check for missing libraries
   ldd /opt/app/venv/bin/python
   
   # Check Python imports
   python -c "import app; print('OK')"

4. Environment Issues:
   # Check environment variables
   systemctl show-environment
   
   # Check working directory
   systemctl show $SERVICE -p WorkingDirectory

Common Causes:

1. OOM Killer:
   - Application using too much memory
   - Fix: Increase memory or optimize code

2. Segmentation Fault:
   - Usually in C extensions
   - Check dmesg for details
   - Update problematic library

3. Unhandled Exception:
   - Add proper error handling
   - Implement exception logging

4. Resource Limit:
   - Check ulimit settings
   - Adjust systemd limits

5. Dependency Version Conflict:
   - Pin dependency versions
   - Use virtual environments

DEBUG

# Recovery actions
cat << 'RECOVERY'

Recovery Actions:

1. Immediate:
   systemctl restart $SERVICE
   
2. Prevent restart loop:
   # Edit service file
   [Service]
   Restart=on-failure
   RestartSec=10s
   StartLimitBurst=3
   StartLimitIntervalSec=60s

3. Enable debugging:
   [Service]
   Environment="DEBUG=1"
   Environment="PYTHONTRACEMALLOC=1"

4. Add core dump collection:
   [Service]
   LimitCORE=infinity

5. Monitor for recurrence:
   - Set up alerting on crash
   - Implement health checks
   - Add detailed logging

RECOVERY

EOF

chmod +x /opt/scripts/scenarios/service-crash.sh
```

## Part 6: Security Incidents

### Scenario 6: Suspicious Activity

```bash
cat > /opt/scripts/scenarios/security-incident.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: Security Incident Investigation ==="

# 1. Failed login attempts
echo "1. Failed Login Attempts (last 24h):"
ausearch -ts recent -m USER_LOGIN -sv no 2>/dev/null | wc -l
grep "Failed password" /var/log/auth.log | tail -20

# 2. Successful logins
echo -e "\n2. Recent Successful Logins:"
last -n 20

# 3. Currently logged in users
echo -e "\n3. Active Users:"
who
w

# 4. Sudo usage
echo -e "\n4. Recent Sudo Commands:"
ausearch -ts today -k privileged 2>/dev/null | aureport -x

# 5. File modifications
echo -e "\n5. Recent File Changes in Sensitive Directories:"
ausearch -ts today -k nginx-config -k mysql-config 2>/dev/null

# 6. Network connections
echo -e "\n6. Established Connections:"
ss -tunap | grep ESTAB

# 7. Unusual processes
echo -e "\n7. Suspicious Processes:"
ps aux --sort=-%cpu | head -20 | grep -v "^root\|^www-data\|^mysql"

# 8. Modified binaries
echo -e "\n8. Recently Modified System Binaries:"
find /usr/bin /usr/sbin -type f -mtime -1 -ls

# 9. IDS alerts
echo -e "\n9. IDS Alerts:"
if [ -f /var/log/suricata/eve.json ]; then
    jq -r 'select(.event_type=="alert") | "\(.timestamp) - \(.alert.severity) - \(.alert.signature)"' \
        /var/log/suricata/eve.json | tail -20
fi

# 10. Web access anomalies
echo -e "\n10. Suspicious Web Requests:"
grep -E "(\.\.\/|union|select|script|eval)" /var/log/nginx/access.log | tail -20

cat << 'RESPONSE'

Incident Response Procedure:

1. IDENTIFY and CONTAIN:
   - Isolate affected systems
   - Block malicious IPs
   - Disable compromised accounts
   
   # Block IP
   iptables -A INPUT -s <malicious_ip> -j DROP
   
   # Disable user
   usermod -L username

2. INVESTIGATE:
   - Review all logs
   - Check for backdoors
   - Identify attack vector
   - Document timeline
   
   # Check for rootkits
   rkhunter --check
   chkrootkit
   
   # Find SUID files
   find / -perm -4000 -ls
   
   # Check cron jobs
   cat /etc/crontab
   ls -la /etc/cron.*

3. ERADICATE:
   - Remove malware
   - Close vulnerabilities
   - Update passwords
   - Apply patches
   
   # Reset passwords
   passwd username
   
   # Update system
   apt-get update && apt-get upgrade

4. RECOVER:
   - Restore from clean backup
   - Verify system integrity
   - Monitor for reinfection
   
   # Restore from backup
   tar xzf /backup/clean-system.tar.gz

5. LESSONS LEARNED:
   - Document incident
   - Improve defenses
   - Update procedures
   - Train team

Prevention:
   - Enable 2FA
   - Implement least privilege
   - Regular security audits
   - Intrusion detection
   - Security monitoring
   - Regular backups

RESPONSE

EOF

chmod +x /opt/scripts/scenarios/security-incident.sh
```

## Part 7: Disaster Recovery

### Scenario 7: Data Recovery

```bash
cat > /opt/scripts/scenarios/data-recovery.sh << 'EOF'
#!/bin/bash

echo "=== Scenario: Data Loss and Recovery ==="

cat << 'SCENARIO'
Symptom: Critical database table accidentally dropped
         or data corruption detected
SCENARIO

# Check backups
echo "1. Available Backups:"
ls -lh /data/backups/mysql/*.gz | tail -10

# Verify backup integrity
echo -e "\n2. Verify Latest Backup:"
LATEST_BACKUP=$(ls -t /data/backups/mysql/*.sql.gz | head -1)
echo "Latest backup: $LATEST_BACKUP"
gunzip -t "$LATEST_BACKUP" && echo "Backup integrity: OK" || echo "Backup corrupt!"

# Check binary logs for point-in-time recovery
echo -e "\n3. Available Binary Logs:"
ls -lh /var/log/mysql/mysql-bin.* | tail -10

cat << 'RECOVERY'

Recovery Procedures:

1. ASSESS Damage:
   - What data was lost?
   - When did it occur?
   - Do we have backups?
   - Are binary logs available?

2. PLAN Recovery:
   - Identify recovery point
   - Calculate downtime
   - Prepare rollback plan

3. RECOVER Data:

   a) Full backup restore:
   
   # Stop application
   systemctl stop app nginx
   
   # Restore database
   mysql -u root -p << SQL
   DROP DATABASE IF EXISTS appdb;
   CREATE DATABASE appdb;
   SQL
   
   gunzip < /data/backups/mysql/appdb-20240312.sql.gz | mysql -u root -p appdb
   
   b) Point-in-time recovery:
   
   # Restore base backup
   gunzip < /data/backups/mysql/full-backup-20240312.sql.gz | mysql -u root -p
   
   # Apply binary logs up to specific time
   mysqlbinlog --stop-datetime="2024-03-12 14:30:00" \
       /var/log/mysql/mysql-bin.000001 | mysql -u root -p
   
   c) Table-level recovery:
   
   # Extract specific table
   gunzip < backup.sql.gz | sed -n '/^-- Table structure for table `users`/,/^-- Table structure for table/p' | mysql appdb
   
   d) Recover from .ibd files (InnoDB):
   
   # Discard tablespace
   mysql> ALTER TABLE users DISCARD TABLESPACE;
   
   # Copy .ibd file
   cp /backup/users.ibd /var/lib/mysql/appdb/
   chown mysql:mysql /var/lib/mysql/appdb/users.ibd
   
   # Import tablespace
   mysql> ALTER TABLE users IMPORT TABLESPACE;

4. VERIFY Recovery:
   
   # Check record counts
   mysql -e "SELECT COUNT(*) FROM appdb.users;"
   
   # Verify data integrity
   mysql -e "SELECT * FROM appdb.users ORDER BY id DESC LIMIT 10;"
   
   # Check application
   systemctl start app nginx
   curl http://localhost/api/users

5. POST-Recovery:
   - Document incident
   - Update backup procedures
   - Test restore process
   - Implement safeguards

RECOVERY

# Simulate restore test
cat << 'TEST'

Backup Restore Test (Run Monthly):

#!/bin/bash
# restore-test.sh

TEST_DB="appdb_restore_test"

# Restore to temporary database
gunzip < /data/backups/mysql/latest.sql.gz > /tmp/restore-test.sql
mysql -e "CREATE DATABASE IF NOT EXISTS $TEST_DB;"
mysql $TEST_DB < /tmp/restore-test.sql

# Verify
COUNT=$(mysql -N -e "SELECT COUNT(*) FROM $TEST_DB.users;")
echo "Restored records: $COUNT"

# Cleanup
mysql -e "DROP DATABASE $TEST_DB;"
rm /tmp/restore-test.sql

# Document
echo "$(date): Backup restore test successful - $COUNT records" >> /var/log/backup/restore-tests.log

TEST

EOF

chmod +x /opt/scripts/scenarios/data-recovery.sh
```

## Challenge Exercises

### Challenge 1: Complete Incident

**Task:** Simulate and resolve a major outage:
1. Application completely down
2. Database replication broken
3. Disk full on multiple servers
4. Document full RCA
5. Implement preventions

### Challenge 2: Performance Crisis

**Task:** Diagnose andfix severe performance:
1. Response times >10 seconds
2. Multiple root causes
3. Quick mitigation needed
4. Permanent fix required
5. Load testing validation

### Challenge 3: Security Breach

**Task:** Handle simulated breach:
1. Detect intrusion
2. Containment procedure
3. Forensic analysis
4. System hardening
5. Incident report

## Verification Checklist

- [ ] Can diagnose high CPU/memory
- [ ] Network troubleshooting proficient
- [ ] Database optimization skills
- [ ] Service crash analysis
- [ ] Security incident response
- [ ] Data recovery procedures
- [ ] Full system diagnostics

## Quick Reference

```bash
# Diagnostics
/opt/scripts/diagnostics/system-snapshot.sh
/opt/scripts/troubleshooting-framework.sh

# Scenarios
/opt/scripts/scenarios/high-cpu.sh
/opt/scripts/scenarios/memory-leak.sh
/opt/scripts/scenarios/network-timeout.sh <host> <port>
/opt/scripts/scenarios/slow-queries.sh
/opt/scripts/scenarios/service-crash.sh
/opt/scripts/scenarios/security-incident.sh
/opt/scripts/scenarios/data-recovery.sh

# Essential Commands
ps auxf | less
journalctl -f
ss -tulpn
strace -p <PID>
tcpdump -i eth0 -n
mysql -e "SHOW PROCESSLIST"
```

## Resources

- [Linux Performance](http://www.brendangregg.com/linuxperf.html)
- [MySQL Troubleshooting](https://dev.mysql.com/doc/refman/8.0/en/optimization.html)
- [Nginx Debugging](https://nginx.org/en/docs/debugging_log.html)
- [System Administration Guide](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/configuring_and_managing_systems/index)

---

**Module 16 Completed! Workshop Complete!**

Congratulations on completing all 95 labs covering comprehensive Linux administration, from basics to advanced topics including kernel development, security, automation, and real-world troubleshooting!

## Next Steps

- Review and practice challenging areas
- Build your own projects integrating learned skills
- Contribute to open source projects
- Pursue advanced certifications (RHCE, LFCS, etc.)
- Share knowledge with the community

---

**Estimated Completion: 90 minutes**
