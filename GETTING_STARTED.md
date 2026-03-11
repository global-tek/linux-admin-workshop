# Getting Started with Linux Administration Workshop

Welcome to your journey from zero to hero in Linux system administration! This guide will help you set up your environment and begin your learning path.

## 🎯 Who This Workshop Is For

**Complete Beginners**: No prior Linux experience needed. Start from Module 01.

**Some Linux Experience**: Familiar with basic commands? Start from Module 05.

**Intermediate Users**: Know processes and networking basics? Jump to Module 09.

**Advanced**: Want deep kernel knowledge? Focus on Modules 10-14.

## 📋 Prerequisites

### Required
- A computer with at least 4GB RAM and 20GB free disk space
- Internet connection
- Curiosity and willingness to learn!

### Recommended
- Ubuntu 20.04 LTS or later (22.04 LTS recommended)
- Code editor (VS Code, Vim, or Nano)
- 8GB+ RAM for advanced modules
- Backup of important data before experimenting

## 🛠️ Environment Setup Options

### Option 1: Ubuntu on Physical Machine (Bare Metal)

**Best for**: Dedicated learning, best performance

**Steps**:
1. Download Ubuntu from [ubuntu.com](https://ubuntu.com/download/desktop)
2. Create bootable USB with [Rufus](https://rufus.ie/) (Windows) or `dd` (Linux/Mac)
3. Boot from USB and follow installation wizard
4. Choose "Install alongside" to dual-boot or "Erase disk" for dedicated system

**Pros**: Full hardware access, native performance
**Cons**: Requires repartitioning, risk to existing OS

### Option 2: VirtualBox (Recommended for Beginners)

**Best for**: Learning without risk, reversible mistakes

**Steps**:
1. Install [VirtualBox](https://www.virtualbox.org/)
2. Download Ubuntu ISO
3. Create new VM:
   - Name: "Ubuntu-Workshop"
   - Type: Linux
   - Version: Ubuntu (64-bit)
   - RAM: 4096MB (8192MB for advanced modules)
   - Disk: 25GB dynamically allocated
4. Attach ISO and install Ubuntu
5. Install Guest Additions for better performance

**Pros**: Safe sandbox, snapshots, easy rollback
**Cons**: Slower than bare metal, shared resources

### Option 3: WSL2 (Windows Subsystem for Linux)

**Best for**: Windows users wanting integrated Linux

**Steps**:
1. Open PowerShell as Administrator:
   ```powershell
   wsl --install -d Ubuntu-22.04
   ```
2. Restart computer
3. Set up username and password
4. Update system:
   ```bash
   sudo apt update && sudo apt upgrade -y
   ```

**Pros**: Integrated with Windows, fast, no reboot needed
**Cons**: No GUI by default, limited kernel access for some modules

### Option 4: Cloud Instance (AWS, DigitalOcean, etc.)

**Best for**: Accessing from anywhere, learning cloud

**Steps**:
1. Create account on cloud provider
2. Launch Ubuntu 22.04 instance
3. Choose t2.medium or equivalent (2 vCPU, 4GB RAM)
4. Configure SSH access
5. Connect via SSH

**Pros**: Professional environment, internet accessible
**Cons**: Costs money, requires internet, complexity

## ✅ Setup Verification

After installing Ubuntu, verify your environment:

```bash
# Check Ubuntu version
lsb_release -a
# Should show: Ubuntu 20.04 or later

# Check kernel version
uname -r
# Should show: 5.x or higher

# Check available disk space
df -h /
# Should show: 15GB+ available

# Check RAM
free -h
# Should show: 3.8Gi+ total

# Verify internet connection
ping -c 3 google.com
# Should show: 3 packets transmitted, 3 received

# Check if you have sudo access
sudo whoami
# Should show: root
```

All checks passed? You're ready to begin! 🎉

## 🚀 Workshop Structure

### Phase 1: Foundation (Weeks 1-4)
**Modules 01-04**: Command line, filesystem, users, packages

**Daily Commitment**: 1-2 hours
**Hands-On Labs**: ✅
**Assessment**: Quiz at end of each module

### Phase 2: Intermediate (Weeks 5-8)
**Modules 05-08**: Processes, memory, networking, scripting

**Daily Commitment**: 2-3 hours
**Hands-On Labs**: ✅✅
**Assessment**: Practical exercises + quiz

### Phase 3: Advanced (Weeks 9-12)
**Modules 09-12**: C programming, network stack, kernel, performance

**Daily Commitment**: 3-4 hours
**Hands-On Labs**: ✅✅✅
**Assessment**: Coding challenges + quiz

### Phase 4: Expert (Weeks 13-16)
**Modules 13-16**: Drivers, security, git, capstone project

**Daily Commitment**: 4-5 hours
**Hands-On Labs**: ✅✅✅✅
**Assessment**: Real-world project

## 📖 Learning Methodology

### 1. Read the Theory
Each module starts with conceptual explanations. **Don't skip this!**

### 2. Execute Examples
Type every command yourself. Don't copy-paste (yet).

### 3. Complete Exercises
Work through hands-on exercises in order.

### 4. Attempt Labs
Tackle practical labs. Get stuck? That's learning!

### 5. Test Knowledge
Take the knowledge check quiz.

### 6. Bonus Challenges
Try advanced challenges for deeper understanding.

### 7. Review and Reflect
Keep notes of what you learned and struggled with.

## 🔧 Essential Tools Installation

After installing Ubuntu, set up these tools:

```bash
# Update package list
sudo apt update

# Essential development tools
sudo apt install -y build-essential git vim curl wget

# Network tools
sudo apt install -y net-tools iproute2 traceroute nmap

# System monitoring
sudo apt install -y htop iotop sysstat

# Nice-to-have utilities
sudo apt install -y tree psmisc ncdu most

# For system programming modules
sudo apt install -y gcc gdb valgrind

# For network modules
sudo apt install -y tcpdump wireshark

# For convenience
sudo apt install -y bash-completion command-not-found
```

### Configure Git
```bash
git config --global user.name "Your Name"
git config --global user.email "your.email@example.com"
git config --global core.editor vim
git config --global init.defaultBranch main
```

### Set Up a Workspace
```bash
# Create workshop directory
mkdir -p ~/workshop/{labs,notes,scripts,projects}

# Clone materials (if available)
cd ~/workshop
git clone <workshop-repo-url>

# Verify
ls ~/workshop
```

## 📚 Study Tips

### ✅ Do's
- **Practice daily**: Even 30 minutes is valuable
- **Type commands**: Muscle memory matters
- **Use man pages**: `man command` is your best friend
- **Read error messages**: They're trying to help you!
- **Keep notes**: Document what you learn
- **Use snapshots**: In VMs, snapshot before risky operations
- **Join communities**: Ask questions, help others
- **Break things**: In VMs/practice environments, of course!

### ❌ Don'ts
- **Don't rush**: Depth over speed
- **Don't skip fundamentals**: They compound
- **Don't copy-paste blindly**: Understand first
- **Don't run `sudo rm -rf /`**: Ever. Seriously.
- **Don't feel overwhelmed**: Take breaks when needed
- **Don't compare**: Everyone learns at their own pace

## 🆘 When You Get Stuck

### Step 1: Read Error Messages
Most errors tell you exactly what's wrong.

### Step 2: Check Man Pages
```bash
man command
man 5 filename  # For config files
man -k keyword  # Search man pages
```

### Step 3: Use `--help`
```bash
command --help
command -h
```

### Step 4: Search Online
- [StackOverflow](https://stackoverflow.com/)
- [Unix & Linux Stack Exchange](https://unix.stackexchange.com/)
- [Ask Ubuntu](https://askubuntu.com/)

### Step 5: Ask the Community
- Reddit: r/linuxadmin, r/linux4noobs
- Discord: Linux servers
- IRC: #ubuntu on Libera.Chat

## 📅 Suggested Learning Schedule

### Beginner Path (16 weeks)
- **Weeks 1-4**: Modules 01-04 (Foundation)
- **Weeks 5-8**: Modules 05-08 (Intermediate)
- **Weeks 9-12**: Modules 09-12 (Advanced)
- **Weeks 13-16**: Modules 13-16 (Expert)

### Accelerated Path (8 weeks)
- **Weeks 1-2**: Modules 01-04
- **Weeks 3-4**: Modules 05-08
- **Weeks 5-6**: Modules 09-12
- **Weeks 7-8**: Modules 13-16

### Weekend Warrior (24 weeks)
- **2 modules every 3 weeks**
- Focus on weekends
- Review during weekdays

## 🎯 Your First Steps

### Day 1: Setup
1. ✅ Install Ubuntu (chosen method)
2. ✅ Complete setup verification
3. ✅ Install essential tools
4. ✅ Create workspace directory
5. ✅ Read Module 01 introduction

### Day 2: Begin Learning
1. ✅ Complete Module 01: Linux Basics
2. ✅ Try all command examples
3. ✅ Complete basic exercises
4. ✅ Start taking notes

### Day 3: Practice
1. ✅ Finish Module 01 labs
2. ✅ Take knowledge check quiz
3. ✅ Review anything unclear
4. ✅ Begin Module 02

## 📊 Tracking Progress

Use this template to track your journey:

```markdown
# My Linux Workshop Progress

## Week 1
- [x] Module 01: Linux Basics
  - [x] Theory reading
  - [x] Exercises
  - [x] Labs
  - [x] Knowledge check
  - [ ] Advanced challenges
- [ ] Module 02: Filesystem

## Notes
- Learned about pipes and redirection
- Struggled with find command
- Need to review regex patterns

## Questions
- How does tab completion work?
- What's the difference between hard and soft links?
```

## 🏆 Certification Path (Optional)

After completing this workshop, consider:

**Linux Foundation Certifications**:
- LFCS (Linux Foundation Certified System Administrator)
- LFCE (Linux Foundation Certified Engineer)

**Red Hat Certifications**:
- RHCSA (Red Hat Certified System Administrator)
- RHCE (Red Hat Certified Engineer)

**CompTIA**:
- Linux+ Certification

This workshop covers much of the knowledge needed for these certifications!

## 📞 Support and Resources

### Official Documentation
- [Ubuntu Documentation](https://help.ubuntu.com/)
- [Linux Man Pages](https://linux.die.net/man/)
- [GNU Coreutils Manual](https://www.gnu.org/software/coreutils/manual/)

### Online Learning
- [Linux Journey](https://linuxjourney.com/) - Beginner friendly
- [The Linux Documentation Project](https://tldp.org/)
- [Explain Shell](https://explainshell.com/) - Command explainer

### Books
- "The Linux Command Line" by William Shotts (Free)
- "Unix and Linux System Administration Handbook"
- "How Linux Works" by Brian Ward

### Practice Environments
- [OverTheWire: Bandit](https://overthewire.org/wargames/bandit/)
- [Linux Survival](https://linuxsurvival.com/)
- [Katacoda Scenarios](https://www.katacoda.com/courses/linux)

## ✨ Final Advice

**Remember**: Every Linux expert was once exactly where you are now. The difference isn't talent—it's persistence.

**You will**:
- Make mistakes (that's learning!)
- Break things (in safe environments)
- Feel confused (then it clicks!)
- Forget things (that's why we document)
- Succeed (one command at a time)

**Ready to begin your journey?**

```bash
cd ~/workshop/modules/01-linux-basics
cat README.md
```

**Let's go! 🚀**

---

**Questions?** Review this guide or jump straight to [Module 01](../modules/01-linux-basics/README.md).

**Feedback?** This workshop is designed to evolve with learner needs.
