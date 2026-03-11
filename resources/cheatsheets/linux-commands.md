# Linux Administration Commands Cheatsheet

Quick reference for essential Linux system administration commands covered in this workshop.

## 📁 File System Operations

### Navigation
```bash
pwd                          # Print working directory
cd /path/to/directory       # Change directory
cd ~                        # Go to home directory
cd -                        # Go to previous directory
cd ..                       # Go up one level
ls                          # List files
ls -la                      # List all with details
ls -lh                      # Human-readable sizes
ls -ltr                     # Sort by time, reverse
```

### File Operations
```bash
touch file.txt              # Create empty file
cat file.txt                # Display file contents
less file.txt               # View file (paginated)
head -n 20 file.txt        # First 20 lines
tail -n 20 file.txt        # Last 20 lines
tail -f /var/log/syslog    # Follow file updates
cp source dest              # Copy file
cp -r dir1 dir2            # Copy directory recursively
mv old new                  # Move/rename
rm file.txt                 # Remove file
rm -rf directory/           # Remove directory (careful!)
mkdir directory             # Create directory
mkdir -p path/to/dir       # Create with parents
rmdir directory             # Remove empty directory
```

### File Permissions
```bash
chmod 755 file              # rwxr-xr-x
chmod +x script.sh          # Add execute permission
chmod -w file              # Remove write permission
chown user:group file      # Change owner
chown -R user:group dir/   # Recursive change
ls -l                      # View permissions
umask                      # View default permissions
```

### Finding Files
```bash
find /path -name "*.txt"   # Find by name
find ~ -type f -size +10M  # Files larger than 10MB
find /var -mtime -7        # Modified in last 7 days
locate filename            # Fast locate (uses database)
updatedb                   # Update locate database
which command              # Find command location
whereis command            # Locate binary, source, man page
```

## 🔍 Search and Text Processing

### Searching
```bash
grep "pattern" file         # Search in file
grep -i "pattern" file      # Case-insensitive
grep -r "pattern" dir/      # Recursive search
grep -n "pattern" file      # Show line numbers
grep -v "pattern" file      # Invert match
grep -E "regex" file        # Extended regex
grep -l "pattern" *.txt     # Files containing pattern
```

### Text Processing
```bash
wc -l file                  # Count lines
wc -w file                  # Count words
wc -c file                  # Count characters
sort file                   # Sort lines
sort -r file                # Reverse sort
sort -n file                # Numerical sort
uniq file                   # Remove adjacent duplicates
sort file | uniq            # Remove all duplicates
cut -d',' -f1 file.csv     # Extract column
sed 's/old/new/g' file     # Replace text
awk '{print $1}' file      # Print first column
tr 'a-z' 'A-Z' < file      # Translate characters
```

## 💾 Disk and Filesystem

### Disk Usage
```bash
df -h                       # Disk space usage (human-readable)
df -i                       # Inode usage
du -sh directory            # Directory size
du -h --max-depth=1        # Subdirectory sizes
lsblk                       # List block devices
blkid                       # Display block device attributes
fdisk -l                    # List disk partitions
```

### Mounting
```bash
mount                       # Show mounted filesystems
mount /dev/sdb1 /mnt       # Mount device
umount /mnt                 # Unmount filesystem
mount -a                    # Mount all in /etc/fstab
cat /etc/fstab             # View mount configuration
```

## 👥 User and Group Management

### Users
```bash
whoami                      # Current user
id                          # User and group IDs
id username                 # Info about user
useradd username            # Create user
useradd -m -s /bin/bash user # Create with home and shell
passwd username             # Set password
usermod -aG group user     # Add user to group
userdel username            # Delete user
userdel -r username        # Delete user and home
```

### Groups
```bash
groups                      # Show current user groups
groups username             # Show user groups
groupadd groupname         # Create group
groupdel groupname         # Delete group
newgrp groupname           # Switch primary group
```

### Viewing Users
```bash
cat /etc/passwd            # All users
cat /etc/group             # All groups
w                          # Who is logged in
who                        # Show logged in users
last                       # Login history
```

## 🔄 Process Management

### Viewing Processes
```bash
ps                          # Current shell processes
ps aux                      # All processes (BSD style)
ps -ef                      # All processes (Unix style)
ps -ef | grep nginx        # Find specific process
pstree                      # Process tree
top                         # Interactive process viewer
htop                        # Better top (install first)
pidof nginx                 # Find PID of program
pgrep nginx                 # Grep for processes
```

### Managing Processes
```bash
kill PID                    # Terminate process (SIGTERM)
kill -9 PID                 # Force kill (SIGKILL)
killall process_name       # Kill all instances
pkill process_name         # Kill by name
nice -n 10 command         # Start with low priority
renice -n 5 -p PID         # Change running process priority
nohup command &            # Run immune to hangups
command &                   # Run in background
jobs                        # List background jobs
fg %1                       # Bring job to foreground
bg %1                       # Resume job in background
Ctrl+Z                      # Suspend current process
Ctrl+C                      # Kill current process
```

## 🌐 Networking

### Network Configuration
```bash
ip addr                     # Show IP addresses
ip addr show eth0          # Show specific interface
ip link                     # Show network interfaces
ip route                    # Show routing table
ip -s link                  # Interface statistics
ifconfig                    # Legacy interface config
ifconfig eth0 up           # Enable interface
hostname                    # Show hostname
hostname -I                 # Show all IP addresses
```

### Network Testing
```bash
ping google.com            # Test connectivity
ping -c 4 google.com       # Ping 4 times
traceroute google.com      # Trace route to host
mtr google.com             # Network diagnostic tool
dig google.com             # DNS lookup
nslookup google.com        # DNS lookup (legacy)
host google.com            # DNS lookup
curl http://example.com    # Fetch URL
wget http://example.com    # Download file
telnet host port           # Test port connectivity
nc -zv host port           # Check if port is open
```

### Network Connections
```bash
netstat -tuln              # Listening ports
netstat -tun               # Active connections
ss -tuln                   # Socket statistics (modern)
ss -tp                     # TCP connections with process
lsof -i :80                # What's using port 80
iptables -L                # List firewall rules
ufw status                 # Uncomplicated Firewall status
```

## 📦 Package Management (Ubuntu/Debian)

### APT Commands
```bash
apt update                  # Update package list
apt upgrade                 # Upgrade all packages
apt full-upgrade           # Upgrade with dependencies
apt install package        # Install package
apt remove package         # Remove package
apt purge package          # Remove with config files
apt autoremove             # Remove unused dependencies
apt search keyword         # Search for package
apt show package           # Show package info
apt list --installed       # List installed packages
```

### DPKG Commands
```bash
dpkg -i package.deb        # Install .deb file
dpkg -r package            # Remove package
dpkg -l                    # List installed packages
dpkg -L package            # List files from package
dpkg -s package            # Package status
```

## 🖥️ System Information

### System Overview
```bash
uname -a                    # All system info
uname -r                    # Kernel version
lsb_release -a             # Distribution info
cat /etc/os-release        # OS information
hostname                    # System hostname
uptime                      # System uptime
date                        # Current date/time
timedatectl                # Time and date settings
```

### Hardware Information
```bash
lscpu                       # CPU information
cat /proc/cpuinfo          # Detailed CPU info
lsmem                       # Memory information
free -h                     # RAM usage
cat /proc/meminfo          # Detailed memory info
lshw                        # Hardware configuration
lshw -short                # Hardware summary
lspci                       # PCI devices
lsusb                       # USB devices
dmidecode                   # DMI/SMBIOS info
```

## 🔧 Service Management (systemd)

### Service Control
```bash
systemctl start service     # Start service
systemctl stop service      # Stop service
systemctl restart service   # Restart service
systemctl reload service    # Reload config
systemctl status service    # Service status
systemctl enable service    # Enable at boot
systemctl disable service   # Disable at boot
systemctl is-active service # Check if running
systemctl is-enabled service # Check if enabled
```

### System Control
```bash
systemctl reboot            # Reboot system
systemctl poweroff          # Power off
systemctl suspend           # Suspend system
systemctl hibernate         # Hibernate system
```

### Journal Logs
```bash
journalctl                  # View all logs
journalctl -u service       # Logs for service
journalctl -f               # Follow logs
journalctl -b               # Since last boot
journalctl --since "1 hour ago"
journalctl --until "2023-01-01"
journalctl -p err           # Error priority only
```

## 📊 Monitoring and Performance

### Real-time Monitoring
```bash
top                         # Process monitor
htop                        # Better process monitor
atop                        # Advanced monitor
vmstat 1                    # Virtual memory stats
iostat 1                    # I/O statistics
sar -u 1 10                # CPU usage (10 samples)
mpstat -P ALL 1            # Per-CPU statistics
```

### I/O and Disk
```bash
iotop                       # I/O per process
iftop                       # Network bandwidth (per connection)
nethogs                     # Network bandwidth (per process)
```

### Performance Analysis
```bash
uptime                      # Load averages
w                           # Load and users
lsof                        # List open files
lsof -p PID                # Files opened by process
strace command             # Trace system calls
perf top                   # Performance profiler
```

## 🔐 Security and Permissions

### Firewall (UFW)
```bash
ufw status                  # Check status
ufw enable                  # Enable firewall
ufw disable                 # Disable firewall
ufw allow 80/tcp           # Allow port
ufw deny 80/tcp            # Deny port
ufw delete allow 80/tcp    # Remove rule
ufw status numbered        # Numbered rules
```

### SSH
```bash
ssh user@host              # Connect to remote host
ssh -p 2222 user@host      # Custom port
ssh-keygen                 # Generate SSH keys
ssh-copy-id user@host      # Copy SSH key
scp file user@host:/path   # Secure copy
rsync -avz src/ dest/      # Sync directories
```

### File Integrity
```bash
md5sum file                # MD5 checksum
sha256sum file             # SHA-256 checksum
sha512sum file             # SHA-512 checksum
```

## 🗜️ Archive and Compression

### Tar Archives
```bash
tar -czf archive.tar.gz dir/    # Create compressed archive
tar -xzf archive.tar.gz         # Extract compressed archive
tar -tzf archive.tar.gz         # List archive contents
tar -xzf archive.tar.gz -C /tmp # Extract to directory
tar -cjf archive.tar.bz2 dir/   # BZip2 compression
```

### Compression
```bash
gzip file                   # Compress file
gunzip file.gz             # Decompress file
bzip2 file                 # BZip2 compress
bunzip2 file.bz2           # BZip2 decompress
xz file                    # XZ compress
unxz file.xz               # XZ decompress
zip -r archive.zip dir/    # Create zip
unzip archive.zip          # Extract zip
```

## 📝 Vi/Vim Editor Basics

### Modes
```
ESC         # Normal mode
i           # Insert mode
:           # Command mode
v           # Visual mode
```

### Basic Commands
```
:w          # Save
:q          # Quit
:wq         # Save and quit
:q!         # Quit without saving
dd          # Delete line
yy          # Copy line
p           # Paste
u           # Undo
Ctrl+R      # Redo
/pattern    # Search
n           # Next search result
:%s/old/new/g  # Replace all
```

## 🔄 Pipes and Redirection

### Redirection
```bash
command > file              # Redirect stdout to file (overwrite)
command >> file             # Redirect stdout to file (append)
command 2> file             # Redirect stderr to file
command &> file             # Redirect both stdout and stderr
command < file              # Redirect file to stdin
command > /dev/null         # Discard output
```

### Pipes
```bash
command1 | command2         # Pipe output
ps aux | grep nginx         # Find process
cat file | sort | uniq      # Chain commands
ls -l | wc -l              # Count files
```

## 💡 Tips and Tricks

### Command History
```bash
history                     # Show command history
!100                        # Run command #100
!!                          # Run last command
!string                     # Run last command starting with string
Ctrl+R                      # Reverse search history
```

### Keyboard Shortcuts
```
Ctrl+C                      # Kill current command
Ctrl+Z                      # Suspend current command
Ctrl+D                      # Exit shell/EOF
Ctrl+L                      # Clear screen
Ctrl+A                      # Beginning of line
Ctrl+E                      # End of line
Ctrl+U                      # Delete to beginning
Ctrl+K                      # Delete to end
Ctrl+W                      # Delete previous word
Alt+.                       # Insert last argument
```

### Aliases
```bash
alias ll='ls -lah'          # Create alias
alias gs='git status'       # Git alias
unalias ll                  # Remove alias
alias                       # List all aliases
```

### Environment Variables
```bash
echo $PATH                  # View PATH
export VAR=value            # Set variable
env                         # List all variables
printenv                    # Print environment
source ~/.bashrc            # Reload bashrc
```

---

**Note**: This cheatsheet covers commands from all modules. Some commands may require sudo privileges or additional packages to be installed.

**Emergency Commands**:
- `Ctrl+Alt+F1` - Switch to TTY1 (if GUI freezes)
- `Alt+SysRq+REISUB` - Safe reboot when system frozen
- `sudo !!` - Run previous command as sudo
