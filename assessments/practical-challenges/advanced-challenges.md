# Advanced Track - Practical Challenges
**Modules 09-12: Systems Programming through Kernel Internals**

---

## Challenge 1: Systems Programming - Process Management
**Time**: 90 minutes  
**Difficulty**: Advanced  
**Modules**: 09

### Scenario
Create a process manager daemon that monitors and controls child processes.

### Requirements

1. **Parent-Child Process Management** (30 minutes)
   ```c
   // Create program: proc_manager.c
   // 1. Parent process forks multiple worker children
   // 2. Each child executes a specified task
   // 3. Parent monitors child exit status
   // 4. Parent restarts children if they crash
   // 5. Implement graceful shutdown on SIGTERM
   // 6. Use proper signal handling
   ```

2. **Inter-Process Communication** (30 minutes)
   - Implement communication via pipes
   - Use shared memory for status information
   - Implement semaphores for synchronization
   - Create message queue for task distribution

3. **Error Handling and Logging** (20 minutes)
   - Proper error checking for all syscalls
   - Comprehensive logging to syslog
   - Resource cleanup on errors
   - Memory leak detection (use valgrind)

4. **Testing** (10 minutes)
   - Test with 10 concurrent children
   - Test child crash recovery
   - Test graceful shutdown
   - Verify no resource leaks

### Deliverables
- Complete C source code with comments
- Makefile for compilation
- Test results including valgrind output
- Documentation of IPC mechanisms used

### Success Criteria
- ✅ Compiles without warnings (-Wall -Wextra)
- ✅ No memory leaks detected
- ✅ Children restart automatically on crash
- ✅ Clean shutdown releases all resources

---

## Challenge 2: Network Programming - High-Performance Server
**Time**: 120 minutes  
**Difficulty**: Advanced  
**Modules**: 09, 10

### Scenario
Build a high-performance TCP server that handles multiple clients using epoll.

### Requirements

1. **Server Architecture** (40 minutes)
   ```c
   // Create: epoll_server.c
   // 1. Create TCP listening socket
   // 2. Use epoll for event-driven I/O
   // 3. Handle multiple simultaneous connections
   // 4. Non-blocking socket operations
   // 5. Implement client protocol (echo or simple HTTP)
   // 6. Graceful connection handling
   ```

2. **Performance Optimization** (30 minutes)
   - Set socket options (SO_REUSEADDR, TCP_NODELAY)
   - Optimize buffer sizes
   - Implement connection pooling
   - Use sendfile() for file transfers
   - Minimize memory allocations

3. **Statistics and Monitoring** (25 minutes)
   - Track connections per second
   - Monitor bytes sent/received
   - Calculate response times
   - Export metrics to shared memory
   - Create monitoring client

4. **Load Testing** (25 minutes)
   - Create client load tester
   - Test with 1000+ concurrent connections
   - Measure throughput and latency
   - Profile with perf

### Deliverables
- Server source code
- Client load tester
- Performance benchmarks
- perf profiling results
- Optimization documentation

### Success Criteria
- ✅ Handles 1000+ concurrent connections
- ✅ < 1ms average latency
- ✅ No memory leaks under load
- ✅ Graceful handling of client disconnects

---

## Challenge 3: Memory Management - Custom Allocator
**Time**: 90 minutes  
**Difficulty**: Advanced  
**Modules**: 06, 09

### Scenario
Implement a custom memory allocator for performance-critical applications.

### Requirements

1. **Basic Allocator** (40 minutes)
   ```c
   // Create: custom_malloc.c
   // void* my_malloc(size_t size);
   // void my_free(void* ptr);
   // void* my_realloc(void* ptr, size_t size);
   // 
   // Use mmap() for large allocations
   // Implement free list for small allocations
   // Coalesce adjacent free blocks
   // Add boundary tags for allocated blocks
   ```

2. **Performance Features** (30 minutes)
   - Thread-local caches
   - Size-class segregation
   - Fast path for common sizes
   - Minimize fragmentation
   - Lazy coalescing

3. **Debugging Features** (15 minutes)
   - Detect double-free
   - Detect use-after-free
   - Track allocation statistics
   - Memory leak detection
   - Buffer overflow detection

4. **Benchmarking** (5 minutes)
   - Compare against glibc malloc
   - Test various allocation patterns
   - Measure fragmentation
   - Profile performance

### Deliverables
- Allocator implementation
- Comprehensive test suite
- Benchmark results vs glibc
- Performance analysis document

### Success Criteria
- ✅ Passes all tests including edge cases
- ✅ Detects common memory errors
- ✅ Performance competitive with glibc
- ✅ Low fragmentation under realistic workloads

---

## Challenge 4: Kernel Module Development
**Time**: 120 minutes  
**Difficulty**: Advanced  
**Modules**: 12

### Scenario
Create a Linux kernel module that provides system information via procfs.

### Requirements

1. **Basic Kernel Module** (30 minutes)
   ```c
   // Create: sysinfo_module.c
   // 1. Module initialization and cleanup
   // 2. Create /proc/sysinfo entry
   // 3. Implement read handler
   // 4. Display system information
   // 5. Proper kernel logging
   // 6. Handle errors gracefully
   ```

2. **Advanced Features** (45 minutes)
   - Create /proc/sysinfo/stats for real-time stats
   - Implement write handler for configuration
   - Use kernel timers for periodic updates
   - Export information via sysfs
   - Add ioctl interface

3. **Kernel Programming Best Practices** (25 minutes)
   - Use kernel APIs correctly
   - Proper locking (spinlocks, mutexes)
   - Handle preemption correctly
   - Memory allocation in kernel
   - Error handling without panic

4. **Testing and Debugging** (20 minutes)
   - Test module load/unload cycles
   - Verify no memory leaks (kmemleak)
   - Use printk and kernel logging
   - Test on multiple kernel versions
   - Create user-space test program

### Deliverables
- Kernel module source code
- Makefile for building
- User-space test program
- Test results and kernel logs
- Documentation of kernel APIs used

### Success Criteria
- ✅ Loads and unloads cleanly
- ✅ No kernel panics or oops
- ✅ Proper locking, no race conditions
- ✅ Conforms to kernel coding style

---

## Challenge 5: Network Stack Deep Dive
**Time**: 90 minutes  
**Difficulty**: Advanced  
**Modules**: 10, 12

### Scenario
Implement packet capture and analysis tool using raw sockets and packet filtering.

### Requirements

1. **Packet Capture** (35 minutes)
   ```c
   // Create: packet_sniffer.c
   // 1. Create raw socket
   // 2. Capture all ethernet frames
   // 3. Parse ethernet, IP, TCP/UDP headers
   // 4. Extract payload data
   // 5. Implement BPF filtering
   // 6. Write packets to pcap file
   ```

2. **Protocol Analysis** (30 minutes)
   - Decode common protocols (HTTP, DNS, etc.)
   - Track TCP connections (state machine)
   - Calculate statistics (packets, bytes per connection)
   - Detect anomalies (port scans, SYN floods)
   - Generate traffic summary

3. **Performance** (15 minutes)
   - Use packet mmap (PACKET_RX_RING)
   - Zero-copy packet processing
   - Multi-threaded capture
   - Minimize packet drops

4. **Visualization** (10 minutes)
   - Export data in JSON format
   - Create summary statistics
   - Generate traffic graphs
   - Real-time console display

### Deliverables
- Packet capture tool source code
- Sample pcap files
- Analysis output and statistics
- Performance measurements
- Documentation of packet formats

### Success Criteria
- ✅ Captures packets without root (capabilities)
- ✅ Correctly parses common protocols
- ✅ Minimal packet drops under load
- ✅ Useful analysis and statistics

---

## Challenge 6: File System Operations
**Time**: 75 minutes  
**Difficulty**: Advanced  
**Modules**: 02, 09

### Scenario
Create a file synchronization tool similar to rsync using syscalls.

### Requirements

1. **Core Functionality** (35 minutes)
   ```c
   // Create: fsync.c
   // 1. Compare source and destination directories
   // 2. Detect new, modified, deleted files
   // 3. Use stat() for file metadata comparison
   // 4. Copy only changed files
   // 5. Preserve permissions and timestamps
   // 6. Handle symbolic links correctly
   ```

2. **Optimization** (20 minutes)
   - Use sendfile() for efficient copying
   - Parallel file transfers
   - Incremental updates
   - Skip identical files (checksum comparison)
   - Resume interrupted transfers

3. **Advanced Features** (15 minutes)
   - Watch for file changes (inotify)
   - Real-time synchronization mode
   - Conflict resolution strategy
   - Exclude patterns (.gitignore style)
   - Bandwidth limiting

4. **Testing** (5 minutes)
   - Test with large directory trees
   - Verify correctness of sync
   - Test edge cases (symlinks, special files)
   - Performance benchmarks

### Deliverables
- Complete sync tool implementation
- Test suite with various scenarios
- Performance comparison with rsync
- User documentation

### Success Criteria
- ✅ Correctly synchronizes all file types
- ✅ Preserves all metadata
- ✅ Efficient for large datasets
- ✅ Handles errors gracefully

---

## Grading Rubric

### Each Challenge Scored Out of 100

**Implementation (50 points)**
- Complete, robust implementation: 50
- Good with minor issues: 40
- Basic functionality: 30
- Minimal functionality: 20

**Performance (20 points)**
- Optimized, efficient: 20
- Good performance: 15
- Acceptable: 10
- Poor performance: 5

**Code Quality (15 points)**
- Professional, clean code: 15
- Good quality: 11
- Acceptable: 7
- Poor quality: 3

**Documentation (15 points)**
- Comprehensive docs: 15
- Good documentation: 11
- Basic docs: 7
- Minimal: 3

### Overall Track Score

**Average all 6 challenges**:
- 90-100%: Expert systems programming skills
- 80-89%: Strong advanced skills, ready for expert
- 70-79%: Pass, more practice needed
- Below 70%: Review advanced modules

---

**Completion**: Finish all 6 challenges before advancing to Expert Track (Modules 13-16)
