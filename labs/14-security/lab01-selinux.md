# Lab 01: SELinux Fundamentals

## Objectives
- Understand SELinux architecture
- Configure SELinux modes and policies
- Create SELinux contexts
- Write custom SELinux policies
- Troubleshoot SELinux denials

## Prerequisites
- Root/sudo access
- Basic understanding of Linux permissions

## Estimated Time
80 minutes

## Part 1: SELinux Basics

### 1.1 Understanding SELinux

```bash
# Create lab directory
mkdir -p ~/selinux-lab
cd ~/selinux-lab

# Check SELinux status
cat > check-selinux.sh << 'EOF'
#!/bin/bash

echo "=== SELinux Status ==="

if command -v getenforce &> /dev/null; then
    echo "Current mode: $(getenforce)"
    echo "Config file mode: $(grep ^SELINUX= /etc/selinux/config)"
    
    echo -e "\n=== SELinux Policy ==="
    sestatus
    
    echo -e "\n=== SELinux Booleans (sample) ==="
    getsebool -a | head -10
    
    echo -e "\n=== Current Context ==="
    id -Z
    
    echo -e "\n=== Process Contexts (sample) ==="
    ps -eZ | head -10
else
    echo "SELinux tools not installed"
    echo "Install: sudo apt-get install selinux-utils selinux-basics"
    echo "  or: sudo yum install selinux-policy selinux-policy-targeted"
fi

EOF

chmod +x check-selinux.sh
./check-selinux.sh
```

### 1.2 SELinux Modes

```bash
cat > selinux-modes.sh << 'EOF'
#!/bin/bash

cat << 'INFO'
=== SELinux Operating Modes ===

1. Enforcing
   - SELinux policy is enforced
   - Denials are logged and blocked
   - Production mode

2. Permissive
   - SELinux policy is not enforced
   - Denials are logged but allowed
   - Testing/troubleshooting mode

3. Disabled
   - SELinux is completely disabled
   - Requires reboot to change

Commands:
  getenforce              - Show current mode
  setenforce 0            - Set permissive (temporary)
  setenforce 1            - Set enforcing (temporary)
  
  Edit /etc/selinux/config for permanent change:
    SELINUX=enforcing
    SELINUX=permissive
    SELINUX=disabled

INFO

echo "Current mode: $(getenforce 2>/dev/null || echo 'SELinux not available')"

EOF

chmod +x selinux-modes.sh
./selinux-modes.sh
```

## Part 2: SELinux Contexts

### 2.1 Understanding Contexts

```bash
cat > explore-contexts.sh << 'EOF'
#!/bin/bash

echo "=== SELinux Contexts ==="

echo "1. File contexts:"
ls -Z /etc/passwd /etc/shadow /tmp 2>/dev/null

echo -e "\n2. Process contexts:"
ps -eZ | grep -E "systemd|sshd|httpd" | head -5

echo -e "\n3. User context:"
id -Z 2>/dev/null

echo -e "\n4. Port contexts:"
semanage port -l 2>/dev/null | grep -E "ssh|http" | head -5

cat << 'EXPLAIN'

Context Format: user:role:type:level
  - user: SELinux user
  - role: SELinux role
  - type: SELinux type (most important for Type Enforcement)
  - level: MLS/MCS level (optional)

Example: system_u:object_r:etc_t:s0

EXPLAIN

EOF

chmod +x explore-contexts.sh
./explore-contexts.sh
```

### 2.2 Changing Contexts

```bash
cat > change-contexts.sh << 'EOF'
#!/bin/bash

echo "=== Changing SELinux Contexts ==="

# Create test directory and files
mkdir -p test_selinux
cd test_selinux

echo "Test content" > file1.txt
echo "Test content" > file2.txt

echo "1. Original contexts:"
ls -Z

echo -e "\n2. Change type to httpd_sys_content_t:"
chcon -t httpd_sys_content_t file1.txt
ls -Z file1.txt

echo -e "\n3. Restore default context:"
restorecon -v file1.txt
ls -Z file1.txt

echo -e "\n4. Change entire context:"
chcon -u system_u -r object_r -t tmp_t file2.txt
ls -Z file2.txt

echo -e "\n5. Restore again:"
restorecon -v file2.txt

cd ..

EOF

chmod +x change-contexts.sh
./change-contexts.sh
```

## Part 3: SELinux Policy Management

### 3.1 Booleans

```bash
cat > manage-booleans.sh << 'EOF'
#!/bin/bash

echo "=== SELinux Booleans ==="

echo "1. List all booleans (first 15):"
getsebool -a 2>/dev/null | head -15

echo -e "\n2. Check specific boolean:"
getsebool httpd_can_network_connect 2>/dev/null || echo "Boolean not found"

echo -e "\n3. Example: Allow httpd network connections"
echo "  Temporary: setsebool httpd_can_network_connect on"
echo "  Permanent: setsebool -P httpd_can_network_connect on"

echo -e "\n4. Example: Check FTP booleans"
getsebool -a 2>/dev/null | grep ftp | head -5

cat << 'INFO'

Common Booleans:
  httpd_can_network_connect - Allow httpd network access
  httpd_enable_cgi          - Allow httpd CGI scripts
  httpd_read_user_content   - Allow httpd read user content
  ftpd_full_access          - Allow FTP full access

INFO

EOF

chmod +x manage-booleans.sh
./manage-booleans.sh
```

### 3.2 Port Labels

```bash
cat > manage-ports.sh << 'EOF'
#!/bin/bash

echo "=== SELinux Port  Labels ==="

echo "1. List HTTP ports:"
semanage port -l 2>/dev/null | grep http_port_t || echo "semanage not available"

echo -e "\n2. List SSH ports:"
semanage port -l 2>/dev/null | grep ssh_port_t || echo "semanage not available"

cat << 'EXAMPLE'

Example: Add custom port for HTTP
  semanage port -a -t http_port_t -p tcp 8080

Example: Remove port
  semanage port -d -t http_port_t -p tcp 8080

Example: Modify port
  semanage port -m -t http_port_t -p tcp 8080

EXAMPLE

EOF

chmod +x manage-ports.sh
./manage-ports.sh
```

## Part 4: Troubleshooting SELinux

### 4.1 Analyzing Denials

```bash
cat > check-denials.sh << 'EOF'
#!/bin/bash

echo "=== SELinux Denial Analysis ==="

echo "1. Recent SELinux denials (audit log):"
sudo ausearch -m avc -ts recent 2>/dev/null | tail -20 || echo "No recent denials or auditd not running"

echo -e "\n2. Check with sealert (if available):"
if command -v sealert &> /dev/null; then
    sudo sealert -a /var/log/audit/audit.log 2>/dev/null | tail -30
else
    echo "sealert not installed (install setroubleshoot)"
fi

echo -e "\n3. Generate test denial (creates file in wrong context):"
sudo mkdir -p /var/www/html/test 2>/dev/null
echo "test" | sudo tee /var/www/html/test/test.html
sudo chcon -t var_t /var/www/html/test/test.html
echo "Try to access with httpd - should be denied if enforcing"

EOF

chmod +x check-denials.sh
./check-denials.sh
```

### 4.2 Audit2allow for Custom Policies

```bash
cat > create-policy.sh << 'EOF'
#!/bin/bash

echo "=== Creating Custom SELinux Policy ==="

cat << 'EXPLAIN'
audit2allow creates policy modules from denials:

1. Find denial in audit log
2. Generate policy: audit2allow -a -M mypolicy
3. Install policy: semodule -i mypolicy.pp

Example workflow:

EXPLAIN

# Example denial simulation
cat > example_denial.txt << 'DENIAL'
type=AVC msg=audit(1234567890.123:456): avc: denied { read } for pid=1234 \
comm="httpd" name="test.html" dev="sda1" ino=12345 \
scontext=system_u:system_r:httpd_t:s0 \
tcontext=system_u:object_r:var_t:s0 tclass=file
DENIAL

echo "Example denial:"
cat example_denial.txt

echo -e "\n  Generate policy:"
echo "  cat example_denial.txt | audit2allow -M mypolicy"

echo -e "\nExample policy module:"
cat example_denial.txt | audit2allow -m -M example_policy 2>/dev/null || echo "audit2allow not available"

EOF

chmod +x create-policy.sh
./create-policy.sh
```

## Part 5: SELinux for Applications

### 5.1 Configuring Apache with SELinux

```bash
cat > selinux-apache.sh << 'EOF'
#!/bin/bash

echo "=== SELinux for Apache ==="

echo "1. Set correct context for web content:"
echo "  sudo semanage fcontext -a -t httpd_sys_content_t '/web(/.*)?'"
echo "  sudo restorecon -Rv /web"

echo -e "\n2. Allow httpd network access:"
echo "  sudo setsebool -P httpd_can_network_connect 1"

echo -e "\n3. Allow httpd to connect to database:"
echo "  sudo setsebool -P httpd_can_network_connect_db 1"

echo -e "\n4. Custom port for httpd:"
echo "  sudo semanage port -a -t http_port_t -p tcp 8080"

echo -e "\n5. Check httpd booleans:"
getsebool -a 2>/dev/null | grep httpd | head -10 || echo "SELinux not available"

EOF

chmod +x selinux-apache.sh
./selinux-apache.sh
```

### 5.2 SELinux for Custom Application

```bash
cat > selinux-custom-app.sh << 'EOF'
#!/bin/bash

echo "=== SELinux for Custom Application ==="

# Create example application
cat > myapp.sh << 'APP'
#!/bin/bash
echo "My custom application"
echo "Data" > /var/myapp/data.txt
APP

chmod +x myapp.sh

cat << 'STEPS'
Steps to configure SELinux for custom app:

1. Create new domain/type:
   - Create policy file (.te)
   - Define domain transitions
   - Define file contexts

2. Set file contexts:
   semanage fcontext -a -t myapp_exec_t '/usr/local/bin/myapp'
   semanage fcontext -a -t myapp_data_t '/var/myapp(/.*)?'
   restorecon -Rv /usr/local/bin/myapp /var/myapp

3. Test in permissive mode:
   setenforce 0
   # Run application
   # Check for denials: ausearch -m avc -ts recent

4. Generate policy from denials:
   ausearch -m avc -ts recent | audit2allow -M myapp_policy
   semodule -i myapp_policy.pp

5. Enable enforcing:
   setenforce 1

STEPS

EOF

chmod +x selinux-custom-app.sh
./selinux-custom-app.sh
```

## Challenge Exercises

### Challenge 1: Web Application Context

Configure SELinux for web application:

**Task:**
1. Create /var/www/myapp directory
2. Set appropriate context
3. Allow httpd to access it
4. Test with Apache

<details>
<summary>Solution</summary>

```bash
sudo mkdir -p /var/www/myapp
echo "<h1>Test</h1>" | sudo tee /var/www/myapp/index.html

# Set context
sudo semanage fcontext -a -t httpd_sys_content_t '/var/www/myapp(/.*)?'
sudo restorecon -Rv /var/www/myapp

# Verify
ls -Z /var/www/myapp
```
</details>

### Challenge 2: Custom Service Policy

Create policy for custom service:

**Task:**
1. Write simple service script
2. Create SELinux policy
3. Install and test policy
4. Verify no denials

<details>
<summary>Solution</summary>

```bash
# Create policy
audit2allow -a -M myservice

# Policy file (myservice.te):
module myservice 1.0;

require {
    type unconfined_t;
}

allow unconfined_t self:process { execmem };

# Install
sudo semodule -i myservice.pp

# Verify
sudo semodule -l | grep myservice
```
</details>

### Challenge 3: Troubleshooting Scenario

Diagnose and fix SELinux issues:

**Task:**
1. Simulate denial
2. Find in audit log
3. Generate fix
4. Apply and verify

<details>
<summary>Solution</summary>

```bash
# Simulate
sudo touch /var/www/html/test.txt
sudo chcon -t var_t /var/www/html/test.txt

# Find denial
sudo ausearch -m avc -ts recent

# Generate policy
sudo ausearch -m avc -ts recent | audit2allow -M httpd_fix

# Or restore correct context
sudo restorecon /var/www/html/test.txt
```
</details>

## Verification Checklist

- [ ] Check SELinux status and mode
- [ ] View and modify contexts
- [ ] Manage SELinux booleans
- [ ] Configure port labels
- [ ] Analyze audit log denials
- [ ] Create custom policies

## Quick Reference

```bash
# Status
getenforce
sestatus
setenforce [0|1]

# Contexts
ls -Z
ps -Z
id -Z
chcon -t TYPE file
restorecon -Rv /path

# Booleans
getsebool -a
getsebool BOOLEAN
setsebool [-P] BOOLEAN on|off

# Ports
semanage port -l
semanage port -a -t TYPE -p PROTO PORT

# Troubleshooting
ausearch -m avc -ts recent
audit2allow -a
sealert -a /var/log/audit/audit.log

# Policy
semodule -l
semodule -i MODULE.pp
semodule -r MODULE
```

## Cleanup

```bash
cd ~/selinux-lab
rm -rf test_selinux
# Restore any changed contexts
sudo restorecon -Rv /var/www/html 2>/dev/null
```

## Additional Resources

- SELinux Project: https://selinuxproject.org/
- Red Hat SELinux Guide
- `man selinux`
- `man semanage`

---

**Next Lab:** [Lab 02: AppArmor](lab02-apparmor.md)
