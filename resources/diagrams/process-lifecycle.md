# Process Lifecycle and Management Diagrams

Visual representations of process states, lifecycle, and management in Linux.

---

## Process States

```
┌──────────────────────────────────────────────────────────┐
│                    Process States                        │
└──────────────────────────────────────────────────────────┘

                    ┌─────────────┐
                    │   Created   │
                    │  (fork())   │
                    └──────┬──────┘
                           │
                           ▼
                    ┌─────────────┐
                    │   READY     │◀──────────┐
                    │   (Runnable)│           │
                    └──────┬──────┘           │
                           │                  │
                           │ Scheduler        │ Preemption
                           │ selects          │ (time slice
                           ▼                  │  expired)
    ┌────────────┐  ┌─────────────┐          │
    │  Zombie    │◀─│   RUNNING   │──────────┘
    │  (Exit)    │  │  (Executing)│
    └──────┬─────┘  └──────┬──────┘
           │               │
 wait()    │               │ I/O request
 by parent │               │ sleep()
           │               │ wait for resource
           ▼               ▼
    ┌─────────────┐ ┌─────────────────────┐
    │   Reaped    │ │  WAITING (Blocked)  │
    │  (Removed)  │ │                     │
    └─────────────┘ │  Interruptible (S)  │
                    │  Uninterruptible(D) │
                    │  Stopped (T)        │
                    └──────┬──────────────┘
                           │
                           │ I/O complete
                           │ Signal received
                           │ Resource available
                           │
                           └──────────────────┐
                                             │
                                             ▼
                                      ┌─────────────┐
                                      │   READY     │
                                      └─────────────┘

State Codes (from ps/top):
R  Running or runnable (on run queue)
S  Interruptible sleep (waiting for event)
D  Uninterruptible sleep (usually I/O)
T  Stopped (by job control signal)
Z  Zombie (terminated but not reaped)
X  Dead (should never be seen)
```

---

## Process Creation (fork + exec)

```
                    Parent Process
                    PID: 1234
                    Code executing...
                          │
                          │ fork() system call
                          ▼
            ┌─────────────────────────────┐
            │   Kernel creates new task   │
            │   - Allocate new PID (1235) │
            │   - Copy page tables        │
            │   - Copy file descriptors   │
            │   - Copy signal handlers    │
            │   - COW (Copy-On-Write)     │
            └─────────────┬───────────────┘
                          │
                          │ Returns to both processes
                          │
        ┌─────────────────┴─────────────────┐
        │                                   │
        ▼                                   ▼
┌───────────────┐                 ┌───────────────┐
│ Parent (1234) │                 │ Child (1235)  │
│ fork() = 1235 │                 │ fork() = 0    │
│ (child PID)   │                 │               │
└───────┬───────┘                 └───────┬───────┘
        │                                 │
        │ wait()                          │
        │ for child                       │
        │                                 │
        ▼                                 ▼
┌───────────────┐                 ┌───────────────┐
│   Waiting     │                 │   exec()      │
│   (Blocked)   │                 │   system call │
└───────────────┘                 └───────┬───────┘
                                          │
                                          ▼
                          ┌───────────────────────────┐
                          │ Replace process image     │
                          │ - Load new binary         │
                          │ - Replace code segment    │
                          │ - Reset data/stack        │
                          │ - Keep PID (1235)         │
                          │ - Keep open files         │
                          │ - Start execution at main│
                          └───────────┬───────────────┘
                                      │
                                      ▼
                              ┌───────────────┐
                              │ New Program   │
                              │ Running       │
                              │ PID: 1235     │
                              └───────┬───────┘
                                      │
                                      │ exit()
                                      ▼
                              ┌───────────────┐
                              │   Zombie      │
                              │   (Wait for   │
                              │    parent)    │
                              └───────┬───────┘
                                      │
                    ┌─────────────────┘
                    │ Parent calls wait()
                    ▼
            ┌───────────────┐
            │  Parent gets  │
            │  exit status  │
            │  Child reaped │
            └───────────────┘
```

---

## Process Memory Layout

```
High Memory  0xFFFFFFFF
┌────────────────────────┐
│    Kernel Space        │  Not accessible from user space
│  (1 GB on 32-bit)      │  Contains kernel code/data
├────────────────────────┤  0xC0000000 (typical)
│                        │
│   Stack                │  ← ESP/RSP (Stack Pointer)
│   (grows downward)     │    Local variables
│   │                    │    Function call frames
│   │                    │    Return addresses
│   ▼                    │
├────────────────────────┤
│                        │
│   Unused Address Space │
│   (protected)          │
│                        │
├────────────────────────┤
│   Memory Mapped Region │
│   (shared libraries)   │
│   - libc.so            │
│   - libssl.so          │
│   - libpthread.so      │
├────────────────────────┤
│                        │
│   ▲                    │
│   │                    │
│   Heap                 │  ← BRK (managed by malloc)
│   (grows upward)       │    Dynamically allocated
│                        │    malloc(), new, calloc()
├────────────────────────┤
│   BSS Segment          │  Uninitialized data
│   (Block Started       │  Zero-initialized globals
│    by Symbol)          │  static int x;
├────────────────────────┤
│   Data Segment         │  Initialized data
│   (.data)              │  Global/static variables
│                        │  int x = 10;
├────────────────────────┤
│   Text Segment         │  Program code (read-only)
│   (.text)              │  Executable instructions
│                        │  Shared if multiple instances
├────────────────────────┤  0x08048000 (typical start)
│   Reserved             │
└────────────────────────┘  0x00000000
Low Memory

Example for a simple program:

#include <stdio.h>
#include <stdlib.h>

int global_init = 42;      // → .data segment
int global_uninit;         // → .bss segment
const int constant = 100;  // → .rodata (read-only data)

void function(int param) { // → .text segment
    int local = 5;         // → Stack
    static int static_var; // → .bss segment
    int *heap = malloc(sizeof(int)); // → Heap
    
    printf("Address layout:\n");
    printf("Code:        %p\n", (void*)function);
    printf("Global init: %p\n", (void*)&global_init);
    printf("Global uninit: %p\n", (void*)&global_uninit);
    printf("Static var:  %p\n", (void*)&static_var);
    printf("Local var:   %p\n", (void*)&local);
    printf("Heap:        %p\n", (void*)heap);
    
    free(heap);
}
```

---

## Process Control Block (Task Struct)

```
┌───────────────────────────────────────────────────────┐
│  struct task_struct (in Linux kernel)                 │
├───────────────────────────────────────────────────────┤
│                                                       │
│  Process Identification                              │
│  ┌─────────────────────────────────────────────┐    │
│  │ pid_t pid            Process ID             │    │
│  │ pid_t tgid           Thread group ID        │    │
│  │ struct task_struct *parent   Parent process │    │
│  │ struct list_head children    Child list     │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  Process State                                       │
│  ┌─────────────────────────────────────────────┐    │
│  │ volatile long state    Current state (R/S/D)│    │
│  │ int exit_state         Exit state           │    │
│  │ int exit_code          Exit code            │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  Scheduling Information                              │
│  ┌─────────────────────────────────────────────┐    │
│  │ int prio               Priority              │    │
│  │ int static_prio        Static priority       │    │
│  │ int normal_prio        Normal priority       │    │
│  │ unsigned int policy    Scheduling policy     │    │
│  │ unsigned int time_slice  CPU time slice      │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  Memory Management                                   │
│  ┌─────────────────────────────────────────────┐    │
│  │ struct mm_struct *mm   Memory descriptor    │    │
│  │   - Page tables                             │    │
│  │   - VMA (Virtual Memory Areas)              │    │
│  │   - Code/data/stack boundaries              │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  File System Information                             │
│  ┌─────────────────────────────────────────────┐    │
│  │ struct fs_struct *fs   Filesystem info      │    │
│  │   - root directory                          │    │
│  │   - current working directory (cwd)         │    │
│  │ struct files_struct *files  Open files      │    │
│  │   - File descriptor table                   │    │
│  │   - stdin(0), stdout(1), stderr(2)          │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  Signal Handling                                     │
│  ┌─────────────────────────────────────────────┐    │
│  │ struct signal_struct *signal                │    │
│  │ sigset_t blocked       Blocked signals      │    │
│  │ sigset_t pending       Pending signals      │    │
│  │ struct sighand_struct *sighand  Handlers    │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  Credentials                                         │
│  ┌─────────────────────────────────────────────┐    │
│  │ uid_t uid              Real UID             │    │
│  │ uid_t euid             Effective UID        │    │
│  │ gid_t gid              Real GID             │    │
│  │ gid_t egid             Effective GID        │    │
│  │ kernel_cap_t cap       Capabilities         │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
│  CPU Context                                         │
│  ┌─────────────────────────────────────────────┐    │
│  │ struct thread_struct thread  CPU registers  │    │
│  │   - Program counter (PC)                    │    │
│  │   - Stack pointer (SP)                      │    │
│  │   - General purpose registers               │    │
│  └─────────────────────────────────────────────┘    │
│                                                       │
└───────────────────────────────────────────────────────┘
```

---

## Process Hierarchy (Tree)

```
                        systemd (PID 1)
                        PPID: 0
                             │
        ┌────────────────────┼───────────────────────┐
        │                    │                       │
        ▼                    ▼                       ▼
   systemd-udevd      systemd-journald        NetworkManager
   PID: 150           PID: 151                PID: 500
   PPID: 1            PPID: 1                 PPID: 1
                                                    │
                                                    │
        ┌────────────────────┼───────────────┐     │
        │                    │               │     │
        ▼                    ▼               ▼     ▼
     sshd (daemon)        cron           getty   dhclient
     PID: 800           PID: 850       PID: 900  PID: 520
     PPID: 1            PPID: 1        PPID: 1   PPID: 500
        │
        │ (accepting connections)
        │
        ├─────────────┬──────────────┐
        │             │              │
        ▼             ▼              ▼
     sshd (session) sshd          sshd
     PID: 1500      PID: 1600    PID: 1700
     PPID: 800      PPID: 800    PPID: 800
        │             │              │
        │             │              │
        ▼             ▼              ▼
       bash          bash           bash
     PID: 1501      PID: 1601     PID: 1701
     PPID: 1500     PPID: 1600    PPID: 1700
        │
        │ (user runs command)
        │
        ├─────────┬─────────┐
        │         │         │
        ▼         ▼         ▼
       vim       ls        grep
     PID: 1550  PID: 1560 PID: 1570
     PPID: 1501 PPID: 1501 PPID: 1501
                            │
                            │ (exits)
                            ▼
                          [Zombie]
                          (wait for parent wait())

Process Relationships:
- Parent Process ID (PPID): The PID of the parent
- Process Group ID (PGID): Group of related processes
- Session ID (SID): Collection of process groups
- Orphan Process: Parent dies before child
  → Adopted by init/systemd (PID 1)
- Daemon Process: Background process, PPID = 1
```

---

## Signals Flow

```
┌──────────────────────────────────────────────────────┐
│  Signal Delivery and Handling                        │
└──────────────────────────────────────────────────────┘

Process A (sender)              Process B (receiver)
  PID: 1000                       PID: 2000
     │                                 │
     │ kill(2000, SIGTERM)             │ Running normally
     │ (system call)                   │
     │                                 │
     └──────────────┐                  │
                    │                  │
                    ▼                  │
            ┌───────────────┐          │
            │    Kernel     │          │
            │               │          │
            │ 1. Check perms│          │
            │ 2. Mark signal│          │
            │    pending    │          │
            │ 3. Wake process         │
            └───────────────┴──────────┤
                                       │
                                       │ Signal delivered
                                       │ on next context switch
                                       ▼
                            ┌──────────────────┐
                            │ Check signal mask│
                            │ (blocked?)       │
                            └────────┬─────────┘
                                     │
                   ┌─────────────────┴────────────┐
                   │                              │
              Blocked                        Not Blocked
                   │                              │
                   ▼                              ▼
         ┌──────────────────┐        ┌───────────────────┐
         │ Queue signal     │        │ Execute handler   │
         │ Remain pending   │        │                   │
         └──────────────────┘        └─────────┬─────────┘
                                               │
                               ┌───────────────┼───────────────┐
                               │               │               │
                        Default Action    Custom Handler   Ignore
                               │               │               │
                    ┌──────────┴────┐          │               │
                    │               │          │               │
                    ▼               ▼          ▼               ▼
              ┌──────────┐   ┌──────────┐  ┌────────┐    ┌────────┐
              │ Terminate│   │   Stop   │  │ Run    │    │Continue│
              │ Process  │   │ Process  │  │Handler │    │        │
              └──────────┘   └──────────┘  └───┬────┘    └────────┘
                                                │
                                                │ Handler returns
                                                ▼
                                         ┌──────────────┐
                                         │Resume normal │
                                         │execution     │
                                         └──────────────┘

Common Signals:

Number  Name      Default Action   Description
──────────────────────────────────────────────────────────
1       SIGHUP    Terminate        Hangup (terminal closed)
2       SIGINT    Terminate        Interrupt (Ctrl+C)
3       SIGQUIT   Core dump        Quit (Ctrl+\)
9       SIGKILL   Terminate        Kill (cannot be caught)
11      SIGSEGV   Core dump        Segmentation fault
13      SIGPIPE   Terminate        Broken pipe
14      SIGALRM   Terminate        Timer alarm
15      SIGTERM   Terminate        Termination (graceful)
17      SIGCHLD   Ignore           Child process changed
18      SIGCONT   Continue         Continue if stopped
19      SIGSTOP   Stop             Stop (cannot be caught)
20      SIGTSTP   Stop             Terminal stop (Ctrl+Z)

Signal Handling Example:

#include <signal.h>
#include <stdio.h>

void handler(int signum) {
    printf("Received signal %d\n", signum);
    // Cleanup...
    exit(0);
}

int main() {
    signal(SIGTERM, handler);  // Register handler
    signal(SIGINT, SIG_IGN);   // Ignore signal
    signal(SIGHUP, SIG_DFL);   // Default action
    
    while(1) {
        // Do work...
    }
}
```

---

## Scheduler and Context Switch

```
┌────────────────────────────────────────────────────────┐
│  CPU Scheduler (Completely Fair Scheduler - CFS)      │
└────────────────────────────────────────────────────────┘

Run Queue (per CPU):
┌──────────────────────────────────────────────────┐
│  Ready Processes (ordered by vruntime)           │
│  Red-Black Tree                                  │
│                                                  │
│      ┌────────┐                                  │
│      │Process │ vruntime: 1000 (leftmost)        │
│      │   A    │                                  │
│      └────┬───┘                                  │
│           │                                      │
│      ┌────┴────┐                                 │
│      │         │                                 │
│  ┌───▼───┐ ┌──▼────┐                            │
│  │Proc B │ │Proc C │                            │
│  │vr:1200│ │vr:1500│                            │
│  └───────┘ └───────┘                            │
│                                                  │
│  Scheduler picks leftmost (lowest vruntime)      │
└──────────────────────────────────────────────────┘
              │
              │ Pick Process A
              ▼
┌──────────────────────────────────────────────────┐
│  Context Switch                                  │
│                                                  │
│  1. Save current process state (registers, PC)   │
│     to its task_struct                           │
│                                                  │
│  2. Update scheduler statistics                  │
│     - Update vruntime                            │
│     - Update CPU usage                           │
│                                                  │
│  3. Select next process (Process A)              │
│                                                  │
│  4. Load new process state from task_struct      │
│     - Restore registers                          │
│     - Switch page tables (CR3 register)          │
│     - Restore program counter                    │
│                                                  │
│  5. Jump to new process execution                │
│                                                  │
│  Overhead: ~1-10 microseconds                    │
└──────────────────────────────────────────────────┘

Timeline of Context Switch:

Time    CPU 0                      Memory
─────────────────────────────────────────────────────
0 µs    Process X running          Process X state
        (user mode)                in CPU registers

1 µs    Timer interrupt (tick)     
        → Kernel mode              
        
2 µs    Save Process X state       Process X state
        to kernel memory           → task_struct
        
3 µs    Run scheduler              
        Select Process A           
        
4 µs    Load Process A state       Process A state
        from kernel memory         → CPU registers
        
5 µs    Switch page tables         
        (TLB flush)                
        
6 µs    Return to user mode        
        Process A running          Process A state
                                   in CPU registers

Scheduling Classes (priorities):
┌──────────────────────────────────┐
│  RT FIFO/RR (Real-Time)          │ Highest priority
│  Priority: 0-99                  │ (SCHED_FIFO, SCHED_RR)
├──────────────────────────────────┤
│  CFS (Normal processes)          │ Normal priority
│  Nice: -20 to +19                │ (SCHED_NORMAL)
│  Default nice: 0                 │
├──────────────────────────────────┤
│  Idle                            │ Lowest priority
│  (runs when nothing else ready)  │ (SCHED_IDLE)
└──────────────────────────────────┘
```

---

## Process vs Thread

```
┌──────────────────────────────────────────────────────────┐
│                    Multi-Process                          │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  ┌────────────────────┐     ┌────────────────────┐      │
│  │  Process A         │     │  Process B         │      │
│  │  PID: 1000         │     │  PID: 2000         │      │
│  │  ┌──────────────┐  │     │  ┌──────────────┐  │      │
│  │  │  Code        │  │     │  │  Code        │  │      │
│  │  ├──────────────┤  │     │  ├──────────────┤  │      │
│  │  │  Data        │  │     │  │  Data        │  │      │
│  │  ├──────────────┤  │     │  ├──────────────┤  │      │
│  │  │  Heap        │  │     │  │  Heap        │  │      │
│  │  ├──────────────┤  │     │  ├──────────────┤  │      │
│  │  │  Stack       │  │     │  │  Stack       │  │      │
│  │  └──────────────┘  │     │  └──────────────┘  │      │
│  │  File Descriptors  │     │  File Descriptors  │      │
│  │  Signal Handlers   │     │  Signal Handlers   │      │
│  └────────────────────┘     └────────────────────┘      │
│           │                           │                  │
│           │    IPC (pipes, sockets,   │                  │
│           └──── shared memory) ───────┘                  │
│                                                          │
│  Pros: Isolation, stability (crash doesn't affect other)│
│  Cons: Higher memory usage, slower IPC                  │
└──────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────┐
│                    Multi-Thread                           │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  ┌────────────────────────────────────────────────────┐ │
│  │  Process PID: 1000                                 │ │
│  │                                                    │ │
│  │  ┌──────────────────────────────────────────────┐ │ │
│  │  │  Code (shared)                               │ │ │
│  │  ├──────────────────────────────────────────────┤ │ │
│  │  │  Data (shared)                               │ │ │
│  │  ├──────────────────────────────────────────────┤ │ │
│  │  │  Heap (shared)                               │ │ │
│  │  └──────────────────────────────────────────────┘ │ │
│  │                                                    │ │
│  │  Thread 1 (TID:1000)  Thread 2 (TID:1001)         │ │
│  │  ┌──────────────┐     ┌──────────────┐            │ │
│  │  │  Stack 1     │     │  Stack 2     │            │ │
│  │  │  Registers   │     │  Registers   │            │ │
│  │  │  PC, SP      │     │  PC, SP      │            │ │
│  │  └──────────────┘     └──────────────┘            │ │
│  │                                                    │ │
│  │  File Descriptors (shared)                        │ │
│  │  Signal Handlers (shared, but mask per-thread)    │ │
│  └────────────────────────────────────────────────────┘ │
│                                                          │
│  Pros: Lower memory usage, fast communication (shared)  │
│  Cons: Need synchronization, crash affects all threads │
└──────────────────────────────────────────────────────────┘
```

---

## Process Termination

```
                    Process Running
                          │
                          │
          ┌───────────────┼───────────────┐
          │               │               │
      Normal Exit    Kill Signal    Fatal Error
      exit(0)        SIGKILL/SIGTERM  Segfault
          │               │               │
          │               │               │
          └───────────────┴───────────────┘
                          │
                          ▼
              ┌───────────────────────┐
              │  Close file descriptors
              │  Release memory        │
              │  Send SIGCHLD to parent│
              └───────────┬───────────┘
                          │
                          ▼
              ┌───────────────────────┐
              │   Enter Zombie State  │
              │   - Retain PID        │
              │   - Retain exit code  │
              │   - Minimal resources │
              └───────────┬───────────┘
                          │
                          │ Wait for parent
                          │
          ┌───────────────┴──────────────┐
          │                              │
  Parent calls wait()           Parent already dead
  or waitpid()                   (orphan process)
          │                              │
          ▼                              ▼
  ┌───────────────┐          ┌───────────────────┐
  │ Parent reads  │          │ Adopted by init   │
  │ exit status   │          │ (PID 1)           │
  └───────┬───────┘          │ init calls wait() │
          │                  └─────────┬─────────┘
          │                            │
          └────────────────┬───────────┘
                           │
                           ▼
                  ┌────────────────┐
                  │  Process Reaped│
                  │  - PID freed   │
                  │  - Entry removed
                  │    from process
                  │    table       │
                  └────────────────┘

Zombie Example:

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>

int main() {
    pid_t pid = fork();
    
    if (pid == 0) {
        // Child process
        printf("Child (PID %d) exiting\n", getpid());
        exit(42);  // Exit with code 42
    } else {
        // Parent process
        printf("Parent (PID %d), child is %d\n", getpid(), pid);
        
        // Child becomes zombie here (not yet reaped)
        sleep(5);
        printf("Child is zombie for 5 seconds\n");
        
        // Reap child
        int status;
        wait(&status);
        printf("Child reaped, exit code: %d\n", 
               WEXITSTATUS(status));
    }
    return 0;
}
```

---

This comprehensive process lifecycle documentation covers all aspects of process management in Linux.
