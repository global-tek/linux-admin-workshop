# Linux System Architecture Diagrams

This directory contains architecture diagrams and visual representations of key Linux concepts.

## Available Diagrams

1. **linux-architecture.md** - Overall Linux system architecture
2. **network-stack.md** - TCP/IP network stack layers
3. **boot-process.md** - Linux boot sequence
4. **memory-management.md** - Memory management architecture
5. **process-lifecycle.md** - Process lifecycle and states

---

## Linux System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     User Applications                        │
│  (bash, vim, firefox, custom programs, etc.)                │
└─────────────────────────┬───────────────────────────────────┘
                          │
┌─────────────────────────┴───────────────────────────────────┐
│                    System Libraries                          │
│  (glibc, libssl, libpthread, etc.)                          │
└─────────────────────────┬───────────────────────────────────┘
                          │
┌─────────────────────────┴───────────────────────────────────┐
│                    System Call Interface                     │
│  (open, read, write, fork, exec, etc.)                      │
└─────────────────────────┬───────────────────────────────────┘
                          │
┌─────────────────────────┴───────────────────────────────────┐
│                      Kernel Space                            │
│  ┌──────────────────────────────────────────────────────┐  │
│  │            Process Management                         │  │
│  │  scheduler, signals, IPC, threads                     │  │
│  └──────────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │            Memory Management                          │  │
│  │  virtual memory, page tables, swap                    │  │
│  └──────────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │            VFS (Virtual File System)                  │  │
│  │  file operations, inode cache, dentry cache           │  │
│  └──────────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │            Network Stack                              │  │
│  │  TCP/IP, sockets, routing, firewalling               │  │
│  └──────────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │            Device Drivers                             │  │
│  │  block devices, character devices, network devices    │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────┬───────────────────────────────────┘
                          │
┌─────────────────────────┴───────────────────────────────────┐
│                      Hardware Layer                          │
│  (CPU, Memory, Storage, Network Cards, etc.)                │
└─────────────────────────────────────────────────────────────┘
```

---

## User Space vs Kernel Space

```
┌─────────────────────────────────────────────┐
│           User Space (Unprivileged)         │
├─────────────────────────────────────────────┤
│  Applications (PID 1000+)                   │
│  - Web browsers                             │
│  - Text editors                             │
│  - User programs                            │
│                                             │
│  System Daemons                             │
│  - sshd, httpd, mysqld                      │
│  - User-level services                      │
│                                             │
│  Libraries                                  │
│  - glibc, shared libraries                  │
│                                             │
├─────────────────────────────────────────────┤
│       System Call Interface (boundary)       │
│  open() read() write() fork() exec()        │
├═════════════════════════════════════════════┤
│         Kernel Space (Privileged)            │
├─────────────────────────────────────────────┤
│  Kernel Core                                │
│  - System call handlers                     │
│  - Process scheduler                        │
│  - Memory manager                           │
│  - File system                              │
│  - Network stack                            │
│                                             │
│  Kernel Modules                             │
│  - Device drivers                           │
│  - File system drivers                      │
│  - Network protocols                        │
│                                             │
│  Hardware Abstraction                       │
│  - Interrupt handlers                       │
│  - Device I/O                               │
│                                             │
├─────────────────────────────────────────────┤
│            Hardware                          │
│  CPU | Memory | Devices | Network           │
└─────────────────────────────────────────────┘
```

---

## Process Hierarchy

```
┌──────────────┐
│  systemd     │  PID 1 (init process)
│   (PID 1)    │
└──────┬───────┘
       │
       ├─────┬──────────────────────────┐
       │     │                          │
       ▼     ▼                          ▼
   ┌──────┐ ┌────────────┐      ┌──────────────┐
   │ sshd │ │ networkd   │      │ journald     │
   └──┬───┘ └────────────┘      └──────────────┘
      │
      ├─────┬─────────┐
      │     │         │
      ▼     ▼         ▼
   ┌────┐ ┌────┐  ┌────┐
   │sshd│ │sshd│  │sshd│  SSH sessions
   └─┬──┘ └─┬──┘  └─┬──┘
     │      │       │
     ▼      ▼       ▼
   ┌────┐ ┌────┐ ┌────┐
   │bash│ │bash│ │bash│  User shells
   └─┬──┘ └────┘ └────┘
     │
     ├──────┬──────┐
     │      │      │
     ▼      ▼      ▼
   ┌────┐ ┌────┐ ┌────┐
   │ ls │ │vim │ │grep│  User programs
   └────┘ └────┘ └────┘
```

---

## File System Structure

```
                    / (root)
                    │
    ┌───────────────┼───────────────┬──────────────┐
    │               │               │              │
  /bin            /etc            /home          /var
 (binaries)   (configuration)  (user data)   (variable)
    │               │               │              │
    │               ├─────────┐     ├────────┐     ├──────────┐
    │               │         │     │        │     │          │
    │            passwd    fstab   user1   user2  log      lib
    │            shadow    hosts            │     │          │
    │                                       │     │          │
    │                                    .bashrc  │      databases
    │                                    .ssh/    │
    │                                             │
    ├────────────┬────────────┐              messages
    │            │            │              syslog
   bash         ls           cp              auth.log
   sh           cat          mv
   
    
Additional important directories:
    
    /usr              /tmp           /dev           /proc
  (programs)      (temporary)    (devices)    (processes)
      │                              │             │
  ┌───┼────┐                     ┌──┴───┐     ┌──┴──┐
  │   │    │                     │      │     │     │
 bin lib share                  sda   tty    1234  self
                                sdb   pts   (PIDs)
```

---

## Permission Model

```
┌────────────────────────────────────────────────────┐
│  File Permission String: -rwxr-xr--                 │
│                          │││││││││                  │
│                          │││└┴┴┴┴┴─── Other (r--)  │
│                          ││└────────── Group (r-x)  │
│                          │└─────────── User (rwx)   │
│                          └──────────── File type    │
│                                                      │
│  File Types:                                        │
│  - : regular file                                   │
│  d : directory                                      │
│  l : symbolic link                                  │
│  c : character device                               │
│  b : block device                                   │
│  s : socket                                         │
│  p : pipe (FIFO)                                    │
│                                                      │
│  Permission Bits:                                   │
│  r (4) : read                                       │
│  w (2) : write                                      │
│  x (1) : execute                                    │
│                                                      │
│  Special Permissions:                               │
│  SUID (4000) : rwsrwxrwx - run as owner            │
│  SGID (2000) : rwxrwsrwx - run as group            │
│  Sticky (1000) : rwxrwxrwt - only owner can delete │
└────────────────────────────────────────────────────┘
```

---

## Service Management Flow (systemd)

```
┌────────────────────────────────────────┐
│        systemctl start myapp           │
└───────────────┬────────────────────────┘
                │
                ▼
┌────────────────────────────────────────┐
│   systemd Manager (PID 1)              │
│   1. Parse unit file                   │
│   2. Check dependencies                │
│   3. Start dependencies first          │
│   4. Execute ExecStartPre commands     │
│   5. Execute ExecStart command         │
│   6. Execute ExecStartPost commands    │
└───────────────┬────────────────────────┘
                │
                ▼
┌────────────────────────────────────────┐
│   Service Process Started              │
│   - PID assigned                       │
│   - Resources allocated                │
│   - Cgroups applied                    │
│   - Logs to journald                   │
└───────────────┬────────────────────────┘
                │
                ▼
┌────────────────────────────────────────┐
│   Service Running State                │
│   - Monitoring health                  │
│   - Restart on failure (if configured) │
│   - Resource limits enforced           │
└────────────────────────────────────────┘
```

---

## Container vs VM Architecture

```
┌──────────────────────────────────┐  ┌──────────────────────────────────┐
│      Virtual Machine              │  │         Container                 │
├──────────────────────────────────┤  ├──────────────────────────────────┤
│  ┌────────────────────────────┐  │  │  ┌────────┐  ┌────────┐          │
│  │       Application           │  │  │  │  App1  │  │  App2  │          │
│  └────────────────────────────┘  │  │  └────────┘  └────────┘          │
│  ┌────────────────────────────┐  │  │  ┌──────────────────────┐        │
│  │       Libraries             │  │  │  │      Libraries        │        │
│  └────────────────────────────┘  │  │  └──────────────────────┘        │
│  ┌────────────────────────────┐  │  ├──────────────────────────────────┤
│  │      Guest OS (Full)        │  │  │     Container Runtime            │
│  │   (Kernel + Services)       │  │  │  (Docker, containerd, etc.)     │
│  └────────────────────────────┘  │  ├──────────────────────────────────┤
├──────────────────────────────────┤  │       Shared Host Kernel          │
│       Hypervisor (KVM)           │  ├──────────────────────────────────┤
├──────────────────────────────────┤  │         Host OS                   │
│         Host OS                   │  ├──────────────────────────────────┤
├──────────────────────────────────┤  │         Hardware                  │
│         Hardware                  │  └──────────────────────────────────┘
└──────────────────────────────────┘
                                      
   Pros: Full isolation, any OS       Pros: Lightweight, fast startup
   Cons: Heavy, slow startup          Cons: Shared kernel, Linux only
```

---

These diagrams are provided in ASCII format for easy viewing in text editors and terminals. For more detailed visual diagrams, consider using tools like Graphviz, PlantUML, or Mermaid to render them.
