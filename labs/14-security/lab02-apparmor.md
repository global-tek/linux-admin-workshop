# Lab 02: AppArmor

## Objectives
- Understand AppArmor architecture
- Create AppArmor profiles
- Configure enforcement modes
- Debug AppArmor denials
- Secure applications with AppArmor

## Prerequisites
- Root/sudo access
- Ubuntu/Debian system (AppArmor default)

## Estimated Time
75 minutes

## Part 1: AppArmor Basics

### 1.1 Understanding AppArmor

```bash
# Create lab directory
mkdir -p ~/apparmor-lab
cd ~/apparmor-lab

# Check AppArmor status
cat > check-apparmor.sh << 'EOF'
#!/bin/bash

echo "=== AppArmor Status ==="

if command -v aa-status &> /dev/null; then
    sudo aa-status
    
    echo -e "\n=== AppArmor Module Loaded ==="
    lsmod | grep apparmor
    
    echo -e "\n=== AppArmor Enabled ==="
    cat /sys/module/apparmor/parameters/enabled
    
    echo -e "\n=== Profile Locations ==="
    ls -l /etc/apparmor.d/ | head -15
else
    echo "AppArmor tools not installed"
    echo "Install: sudo apt-get install apparmor-utils apparmor-profiles"
fi

EOF

chmod +x check-apparmor.sh
./check-apparmor.sh
```

### 1.2 AppArmor Modes

```bash
cat > apparmor-modes.sh << 'EOF'
#!/bin/bash

cat << 'INFO'
=== AppArmor Profile Modes ===

1. Enforce Mode
   - Profile rules areactively enforced
   - Violations are logged and blocked
   - Production mode

2. Complain Mode
   - Profile rules are not enforced
   - Violations are logged but allowed
   - Testing/development mode

3. Disabled
   - Profile is completely disabled
   - No logging or enforcement

Commands:
  aa-status                    - Show all profiles status
  aa-enforce /path/to/profile  - Set to enforce mode
  aa-complain /path/to/profile - Set to complain mode
  aa-disable /path/to/profile  - Disable profile

INFO

EOF

chmod +x apparmor-modes.sh
./apparmor-modes.sh
```

## Part 2: Creating AppArmor Profiles

### 2.1 Simple Profile

```bash
# Create test application
cat > testapp.sh << 'EOF'
#!/bin/bash
echo "Test Application Starting"
echo "Reading /etc/hostname..."
cat /etc/hostname
echo "Writing to /tmp/test.txt..."
echo "Test data" > /tmp/testapp.txt
echo "Application complete"
EOF

chmod +x testapp.sh

# Create profile
cat > create-profile.sh << 'EOF'
#!/bin/bash

echo "=== Creating AppArmor Profile for testapp.sh ==="

# Profile location
PROFILE_DIR="/etc/apparmor.d"
PROFILE_NAME="home.${USER}.apparmor-lab.testapp.sh"
PROFILE_PATH="$PROFILE_DIR/$PROFILE_NAME"

cat > testapp.profile << 'PROFILE'
#include <tunables/global>

/home/*/apparmor-lab/testapp.sh {
  #include <abstractions/base>
  #include <abstractions/bash>

  # Allow the script itself
  /home/*/apparmor-lab/testapp.sh r,

  # Allow bash execution
  /bin/bash ix,
  /usr/bin/bash ix,

  # Allow reading /etc/hostname
  /etc/hostname r,

  # Allow writing to /tmp
  /tmp/testapp.txt w,

  # Deny everything else
}
PROFILE

cat testapp.profile

echo -e "\nTo install profile:"
echo "  sudo cp testapp.profile $PROFILE_PATH"
echo "  sudo apparmor_parser -r $PROFILE_PATH"

EOF

chmod +x create-profile.sh
./create-profile.sh
```

### 2.2 Using aa-genprof

```bash
cat > use-genprof.sh << 'EOF'
#!/bin/bash

cat << 'DEMO'
=== Auto-generating Profile with aa-genprof ===

aa-genprof helps create profiles interactively:

1. Start profile generation:
   sudo aa-genprof /path/to/application

2. In another terminal, run the application:
   /path/to/application

3. aa-genprof will detect file access and ask:
   (A)llow, (D)eny, (I)gnore, (G)lob, etc.

4. Save profile when done

5. Test in complain mode first:
   sudo aa-complain /path/to/application

Example workflow:
  Terminal 1: sudo aa-genprof ~/apparmor-lab/testapp.sh
  Terminal 2: ~/apparmor-lab/testapp.sh
  Terminal 1: Follow prompts, save profile

DEMO

EOF

chmod +x use-genprof.sh
./use-genprof.sh
```

## Part 3: Profile Syntax

### 3.1 Understanding Profile Rules

```bash
cat > profile-syntax.sh << 'EOF'
#!/bin/bash

cat > profile-examples.txt << 'SYNTAX'
=== AppArmor Profile Syntax ===

1. File Access Permissions:
   /path/to/file r,              # Read
   /path/to/file w,              # Write
   /path/to/file x,              # Execute
   /path/to/file rw,             # Read and write
   /path/to/file rwx,            # Full access
   /path/to/file k,              # Lock
   /path/to/file l,              # Link

2. Globbing:
   /path/*                       # One level
   /path/**                      # Recursive
   /path/file.[0-9]             # Number
   /path/file.{txt,log}         # Alternatives

3. Execute Modes:
   /bin/app ix,                  # Inherit profile
   /bin/app px,                  # Use app's own profile
   /bin/app Px,                  # Use profile, scrub env
   /bin/app ux,                  # Unconfined
   /bin/app Ux,                  # Unconfined, scrub env
   /bin/app cx,                  # Child profile

4. Capabilities:
   capability net_admin,         # Network admin
   capability sys_admin,         # System admin
   capability dac_override,      # Override DAC

5. Network:
   network inet tcp,             # IPv4 TCP
   network inet6 udp,            # IPv6 UDP
   network unix stream,          # Unix socket

6. Includes:
   #include <abstractions/base>
   #include <abstractions/apache2-common>
   #include <abstractions/bash>

SYNTAX

cat profile-examples.txt

EOF

chmod +x profile-syntax.sh
./profile-syntax.sh
```

### 3.2 Complete Profile Example

```bash
cat > complete-profile-example.sh << 'EOF'
#!/bin/bash

cat > example-complete.profile << 'PROFILE'
#include <tunables/global>

# Web Application Profile
/usr/local/bin/webapp {
  #include <abstractions/base>
  #include <abstractions/nameservice>
  #include <abstractions/openssl>

  # Application executable
  /usr/local/bin/webapp mr,

  # Configuration files
  /etc/webapp/** r,

  # Data directory
  /var/lib/webapp/** rw,

  # Log files
  /var/log/webapp/*.log w,

  # Temp files
  /tmp/webapp-* rw,

  # Network access
  network inet stream,
  network inet6 stream,

  # Capabilities
  capability setuid,
  capability setgid,
  capability net_bind_service,

  # Execute helpers
  /bin/bash ix,
  /usr/bin/python3.* px,

  # Child profile for helper
  ^helper {
    #include <abstractions/base>
    /usr/local/bin/helper mr,
    /var/lib/webapp/data/* r,
  }

  # Deny rules
  deny /etc/shadow r,
  deny /root/** rw,
}
PROFILE

echo "=== Complete AppArmor Profile Example ==="
cat example-complete.profile

EOF

chmod +x complete-profile-example.sh
./complete-profile-example.sh
```

## Part 4: Testing and Debugging

### 4.1 Monitoring Denials

```bash
cat > monitor-denials.sh << 'EOF'
#!/bin/bash

echo "=== Monitoring AppArmor Denials ==="

echo "1. Watch audit log for denials:"
echo "  sudo tail -f /var/log/audit/audit.log | grep apparmor"

echo -e "\n2. Watch syslog:"
echo "  sudo tail -f /var/log/syslog | grep apparmor"

echo -e "\n3. Use aa-notify:"
if command -v aa-notify &> /dev/null; then
    echo "  aa-notify -s 1 -v"
else
    echo "  aa-notify not available"
fi

echo -e "\n4. Recent denials (last 50 lines):"
sudo journalctl -xe | grep -i apparmor | tail -20 || \
    sudo grep apparmor /var/log/syslog | tail -20 2>/dev/null || \
    echo "No recent denials or logs not accessible"

EOF

chmod +x monitor-denials.sh
./monitor-denials.sh
```

### 4.2 Using aa-logprof

```bash
cat > use-logprof.sh << 'EOF'
#!/bin/bash

cat << 'GUIDE'
=== Using aa-logprof to Update Profiles ===

aa-logprof reads log files and helps update profiles:

Workflow:
1. Run application in complain mode
   sudo aa-complain /path/to/profile

2. Use the application (all features)

3. Run aa-logprof
   sudo aa-logprof

4. Review each denial:
   - (A)llow to add to profile
   - (D)eny to explicitly deny
   - (I)gnore this time
   - (N)ew rule with different path

5. Save updated profile

6. Switch to enforce mode
   sudo aa-enforce /path/to/profile

7. Test application

Example:
  sudo aa-complain /usr/bin/ping
  ping -c 1 google.com
  sudo aa-logprof
  # Follow prompts
  sudo aa-enforce /usr/bin/ping

GUIDE

EOF

chmod +x use-logprof.sh
./use-logprof.sh
```

## Part 5: Practical Applications

### 5.1 Securing Web Server

```bash
cat > apparmor-nginx.sh << 'EOF'
#!/bin/bash

echo "=== AppArmor for Nginx ==="

echo "1. Check if nginx profile exists:"
ls -l /etc/apparmor.d/usr.sbin.nginx 2>/dev/null || echo "Default profile not found"

echo -e "\n2. Create custom nginx profile:"
cat > nginx-custom.profile << 'PROFILE'
#include <tunables/global>

/usr/sbin/nginx {
  #include <abstractions/base>
  #include <abstractions/nameservice>
  #include <abstractions/openssl>
  #include <abstractions/ssl_certs>

  capability dac_override,
  capability setgid,
  capability setuid,
  capability net_bind_service,

  /usr/sbin/nginx mr,
  /etc/nginx/** r,
  /var/log/nginx/* w,
  /var/cache/nginx/** rw,
  /run/nginx.pid rw,
  
  /var/www/html/** r,
  
  network inet stream,
  network inet6 stream,
}
PROFILE

cat nginx-custom.profile

echo -e "\n3. Install and activate:"
echo "  sudo cp nginx-custom.profile /etc/apparmor.d/usr.sbin.nginx"
echo "  sudo apparmor_parser -r /etc/apparmor.d/usr.sbin.nginx"
echo "  sudo systemctl reload nginx"

EOF

chmod +x apparmor-nginx.sh
./apparmor-nginx.sh
```

### 5.2 Securing Custom Script

```bash
cat > secure-custom-script.sh << 'EOF'
#!/bin/bash

echo "=== Securing Custom Backup Script ==="

# Create backup script
cat > backup.sh << 'BACKUP'
#!/bin/bash
tar czf /backup/data-$(date +%Y%m%d).tar.gz /var/data
echo "Backup complete"
BACKUP

chmod +x backup.sh

# Create profile
cat > backup.profile << 'PROFILE'
#include <tunables/global>

/home/*/apparmor-lab/backup.sh {
  #include <abstractions/base>
  #include <abstractions/bash>

  /home/*/apparmor-lab/backup.sh r,
  /bin/bash ix,
  /usr/bin/bash ix,

  # Allow tar
  /bin/tar ix,

  # Read source data
  /var/data/** r,

  # Write backup
  /backup/*.tar.gz w,

  # Allow date command
  /bin/date ix,

  # Deny sensitive areas
  deny /etc/shadow r,
  deny /root/** rw,
}
PROFILE

echo "Backup script created"
echo "Profile created: backup.profile"

EOF

chmod +x secure-custom-script.sh
./secure-custom-script.sh
```

## Challenge Exercises

### Challenge 1: Database Server Profile

Create AppArmor profile for database:

**Task:**
1. Create profile for MySQL/PostgreSQL
2. Allow access to data directory
3. Allow socket communication
4. Test and refine

<details>
<summary>Solution</summary>

```bash
# /etc/apparmor.d/usr.sbin.mysqld
#include <tunables/global>

/usr/sbin/mysqld {
  #include <abstractions/base>
  #include <abstractions/nameservice>
  #include <abstractions/mysql>

  capability dac_override,
  capability setgid,
  capability setuid,

  /usr/sbin/mysqld mr,
  /etc/mysql/** r,
  /var/lib/mysql/** rwk,
  /var/log/mysql/* w,
  /run/mysqld/* rw,

  network inet stream,
  network unix stream,
}
```
</details>

### Challenge 2: Container Security

Profile for containerized app:

**Task:**
1. Create profile for container runtime
2. Restrict file system access
3. Control network access
4. Test isolation

<details>
<summary>Solution</summary>

```bash
/usr/bin/mycontainer {
  #include <abstractions/base>

  # Container runtime
  /usr/bin/mycontainer mr,

  # Container root
  /var/lib/containers/** rw,

  # Network (minimal)
  network inet stream,

  # Capabilities
  capability sys_admin,
  capability net_admin,

  # Deny host access
  deny /etc/shadow r,
  deny /home/** rw,
}
```
</details>

### Challenge 3: Application Hardening

Harden complex application:

**Task:**
1. Analyze application needs
2. Create minimal profile
3. Use complain mode for testing
4. Refine with aa-logprof
5. Deploy in enforce mode

<details>
<summary>Solution</summary>

```bash
# Start in complain mode
sudo aa-autodep /usr/bin/myapp
sudo aa-complain /usr/bin/myapp

# Run application through all use cases
/usr/bin/myapp --test-all-features

# Update profile from logs
sudo aa-logprof

# Enable enforcement
sudo aa-enforce /usr/bin/myapp

# Monitor for issues
sudo aa-notify -v
```
</details>

## Verification Checklist

- [ ] Check AppArmor status
- [ ] Create basic profile
- [ ] Test in complain mode
- [ ] Analyze denials
- [ ] Refine profile with aa-logprof
- [ ] Deploy in enforce mode

## Quick Reference

```bash
# Status
sudo aa-status
sudo aa-enabled

# Profile Management
sudo aa-enforce /path/to/profile
sudo aa-complain /path/to/profile
sudo aa-disable /path/to/profile

# Profile Development
sudo aa-genprof /usr/bin/app
sudo aa-logprof
sudo aa-autodep /usr/bin/app

# Loading Profiles
sudo apparmor_parser -r /etc/apparmor.d/profile
sudo systemctl reload apparmor

# Debugging
sudo aa-notify -v
tail -f /var/log/syslog | grep apparmor
```

## Cleanup

```bash
cd ~/apparmor-lab
rm -f *.sh *.profile *.txt testapp.txt /tmp/testapp.txt
```

## Additional Resources

- AppArmor Wiki: https://gitlab.com/apparmor/apparmor/-/wikis/home
- Ubuntu AppArmor: https://ubuntu.com/server/docs/security-apparmor
- `man apparmor`
- `man apparmor.d`

---

**Next Lab:** [Lab 03: Encryption](lab03-encryption.md)
