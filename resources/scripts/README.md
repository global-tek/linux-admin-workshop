# Utility Scripts

This directory contains useful utility scripts for system administration tasks.

## Available Scripts

### 1. system-health-check.sh

Comprehensive system health monitoring script that checks:
- CPU usage
- Memory usage
- Disk space
- System load
- Critical services
- Network connectivity
- Security (failed logins, permissions)
- Pending updates

**Usage:**
```bash
# Basic check
./system-health-check.sh

# Verbose output
./system-health-check.sh -v

# Save to file
./system-health-check.sh -o /var/log/health-check.log

# Both verbose and save
./system-health-check.sh -v -o report.txt
```

**Scheduling:**
```bash
# Add to cron for daily checks
0 9 * * * /path/to/system-health-check.sh -o /var/log/daily-health.log
```

---

### 2. backup.sh

Automated backup script with compression, rotation, and verification.

**Features:**
- Configurable backup sources and destinations
- Multiple compression formats (gzip, bzip2, xz)
- Automatic rotation based on retention policy
- Checksum verification
- Email notifications
- Detailed logging

**Usage:**
```bash
# Run with default configuration
./backup.sh

# Use custom configuration file
./backup.sh -c /etc/custom-backup.conf

# List existing backups
./backup.sh --list

# Verify specific backup
./backup.sh --verify /backup/system-backup_20240312_100000.tar.gz
```

**Configuration:**
Create `/etc/backup.conf`:
```bash
BACKUP_SOURCES=("/etc" "/home" "/var/www")
BACKUP_DEST="/mnt/backup"
BACKUP_NAME="production-backup"
RETENTION_DAYS=14
COMPRESSION="gzip"
NOTIFICATION_EMAIL="admin@example.com"
```

**Scheduling:**
```bash
# Daily backup at 2 AM
0 2 * * * /path/to/backup.sh -c /etc/backup.conf

# Weekly full backup
0 3 * * 0 /path/to/backup.sh -c /etc/weekly-backup.conf
```

---

## Installation

1. **Copy scripts to system directory:**
   ```bash
   sudo cp *.sh /usr/local/bin/
   sudo chmod +x /usr/local/bin/*.sh
   ```

2. **Create log directory:**
   ```bash
   sudo mkdir -p /var/log/scripts
   ```

3. **Set up logrotate:**
   ```bash
   sudo tee /etc/logrotate.d/scripts <<EOF
   /var/log/scripts/*.log {
       weekly
       rotate 4
       compress
       delaycompress
       missingok
       notifempty
   }
   EOF
   ```

## Best Practices

1. **Test scripts in development first** before production
2. **Review logs regularly** for errors or warnings
3. **Set up monitoring** for script failures
4. **Keep backups offsite** or on separate storage
5. **Verify backup integrity** regularly
6. **Document custom configurations**
7. **Use version control** for script modifications
8. **Set proper permissions** (scripts should be owned by root if they access sensitive data)

## Security Considerations

- Scripts that access sensitive data should be readable only by root:
  ```bash
  sudo chown root:root /usr/local/bin/*.sh
  sudo chmod 750 /usr/local/bin/*.sh
  ```

- Configuration files with credentials should be protected:
  ```bash
  sudo chmod 600 /etc/backup.conf
  ```

- Always validate and sanitize input in scripts
- Use absolute paths for commands
- Enable strict mode: `set -euo pipefail`

## Troubleshooting

### Script Permission Denied
```bash
chmod +x script.sh
```

### Script Not Found
```bash
# Add directory to PATH or use full path
export PATH=$PATH:/usr/local/bin
```

### Backup Fails with Disk Space Error
```bash
# Check available space
df -h /backup

# Clean old backups manually
./backup.sh --list
rm old_backups
```

### Health Check Shows False Warnings
- Adjust thresholds in script configuration section
- Check if services have alternative names on your system

## Contributing

When adding new scripts:
1. Include header with description, usage, author
2. Add proper error handling
3. Include logging functionality
4. Document configuration options
5. Update this README
6. Test thoroughly before committing

---

For more information, see the Linux Admin Workshop documentation.
