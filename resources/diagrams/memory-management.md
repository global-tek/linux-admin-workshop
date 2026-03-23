# Memory Management Diagrams

Visual representations of Linux memory architecture, virtual memory, paging, and memory allocation.

---

## Virtual Memory Architecture

```
┌────────────────────────────────────────────────────────────┐
│              Virtual to Physical Memory                    │
└────────────────────────────────────────────────────────────┘

Process Virtual Address Space          Physical Memory (RAM)
┌─────────────────────────┐            ┌─────────────────────┐
│ Stack (3GB-4GB)         │            │                     │
│ 0xFFFFFFFF              │            │  Physical Page 0    │
│   │                     │   ┌────────│  0x00000000         │
│   ▼                     │   │        ├─────────────────────┤
│ 0xC0000000              │   │        │  Physical Page 1    │
├─────────────────────────┤   │        │  0x00001000         │
│                         │   │        ├─────────────────────┤
│ Memory Mapped           │   │   ┌────│  Physical Page 2    │
│ (shared libs)           │───┼───┘    │  0x00002000         │
│                         │   │        ├─────────────────────┤
├─────────────────────────┤   │        │  Physical Page 3    │
│   ▲                     │   │        │  0x00003000         │
│   │                     │   │        ├─────────────────────┤
│ Heap                    │───┼────────│  Physical Page 4    │
│ (grows up)              │   │        │  0x00004000         │
├─────────────────────────┤   │        ├─────────────────────┤
│ BSS (uninit data)       │───┼────┐   │        ...          │
├─────────────────────────┤   │    │   │  (4GB total)        │
│ Data (init data)        │───┼────┼───│                     │
├─────────────────────────┤   │    │   ├─────────────────────┤
│ Text (code)             │───┘    └───│  Physical Page N    │
│ 0x08048000              │            │  0xFFFFFFFF         │
└─────────────────────────┘            └─────────────────────┘
     Virtual Addresses                   Physical Addresses
     (per process, 4GB)                  (shared, actual RAM)

                            │
                            │ Translation via
                            ▼
                    ┌───────────────┐
                    │   Page Tables │
                    │   (in RAM)    │
                    └───────────────┘
```

---

## Page Table Translation

```
Virtual Address (32-bit example)
┌──────────────┬──────────────┬─────────────────┐
│  Directory   │    Table     │     Offset      │
│   (10 bits)  │  (10 bits)   │   (12 bits)     │
└──────┬───────┴──────┬───────┴────────┬────────┘
       │              │                │
       │              │                │
       ▼              │                │
┌──────────────┐      │                │
│   Page       │      │                │
│  Directory   │      │                │
│ (1024 entries)      │                │
│              │      │                │
│ Entry[dir] ──┼──────┘                │
└──────────────┘      │                │
       │              ▼                │
       │      ┌──────────────┐         │
       │      │  Page Table  │         │
       │      │ (1024 entries)         │
       │      │              │         │
       └─────▶│ Entry[table] │         │
              └──────┬───────┘         │
                     │                 │
                     │ Physical Page # │
                     ▼                 │
              ┌──────────────┐         │
              │ Physical     │         │
              │ Page Base    │         │
              │ Address      │         │
              └──────┬───────┘         │
                     │                 │
                     │ + Offset        │
                     ▼                 ▼
              ┌────────────────────────┐
              │  Physical Address      │
              │  (actual RAM location) │
              └────────────────────────┘

x86-64 (4-level paging):

Virtual Address (48-bit)
┌────┬────┬────┬────┬──────────┐
│PML4│PDPT│ PD │ PT │  Offset  │
│ 9  │ 9  │ 9  │ 9  │    12    │
└─┬──┴─┬──┴─┬──┴─┬──┴────┬─────┘
  │    │    │    │       │
  ▼    │    │    │       │
┌─────┐│    │    │       │
│PML4 ││    │    │       │
│Table││    │    │       │
└──┬──┘│    │    │       │
   │   ▼    │    │       │
   │ ┌────┐│    │       │
   │ │PDPT││    │       │
   │ └──┬─┘│    │       │
   │    │  ▼    │       │
   │    │ ┌───┐│       │
   │    │ │PD ││       │
   │    │ └─┬─┘│       │
   │    │   │  ▼       │
   │    │   │ ┌──┐     │
   │    │   │ │PT│     │
   │    │   │ └─┬┘     │
   └────┴───┴──┴──┘    │
          │            │
          ▼            ▼
   Physical Page + Offset
```

---

## TLB (Translation Lookaside Buffer)

```
┌──────────────────────────────────────────────────────┐
│  Memory Access with TLB                              │
└──────────────────────────────────────────────────────┘

CPU generates virtual address
            │
            ▼
┌───────────────────────┐
│  Check TLB (cache)    │
│  - Small, fast cache  │
│  - Stores recent      │
│    translations       │
└───────┬───────────────┘
        │
   ┬────┴────┬
   │         │
TLB Hit   TLB Miss
   │         │
   │         ▼
   │    ┌───────────────────┐
   │    │ Page Table Walk   │
   │    │ (slow, RAM access)│
   │    │ - 4 memory accesses
   │    │   on x86-64       │
   │    └────────┬──────────┘
   │             │
   │             │ Update TLB
   │             ▼
   │    ┌───────────────────┐
   │    │ Add entry to TLB  │
   │    └────────┬──────────┘
   │             │
   └─────────────┘
        │
        ▼
Physical address available
        │
        ▼
Access memory

TLB Structure:

┌──────────────────────────────────────────┐
│  TLB (64-512 entries typically)          │
├────────────┬──────────────┬──────┬───────┤
│  Valid bit │ Virtual Page │ Phys │ Flags │
├────────────┼──────────────┼──────┼───────┤
│     1      │  0x08048     │ 0x12 │  R-X  │
│     1      │  0x0804A     │ 0xF3 │  R-X  │
│     1      │  0xBFFF      │ 0x45 │  RW-  │
│     0      │    ---       │ ---  │  ---  │
│    ...     │    ...       │ ...  │  ...  │
└────────────┴──────────────┴──────┴───────┘

Flags: R=Read, W=Write, X=Execute

TLB Performance:
- TLB hit: ~1 CPU cycle
- TLB miss: ~100-200 CPU cycles (page table walk)
- Hit rate: typically 99%+ for normal programs

Context Switch Impact:
- TLB must be flushed (process-specific mappings)
- Or use PCID (Process Context ID) on modern CPUs
```

---

## Memory Allocation (malloc/brk)

```
┌────────────────────────────────────────────────────────┐
│  Heap Memory Allocation                                │
└────────────────────────────────────────────────────────┘

Initial Heap:
┌─────────────────────────────────────────┐
│ Data Segment                            │
├─────────────────────────────────────────┤ ← program break (brk)
│ (unmapped)                              │
│                                         │
│                                         │
└─────────────────────────────────────────┘

After malloc(100):
┌─────────────────────────────────────────┐
│ Data Segment                            │
├─────────────────────────────────────────┤
│ Allocated (100 bytes)                   │
│ + metadata (size, magic, etc.)          │
├─────────────────────────────────────────┤ ← new brk (moved up)
│ (unmapped)                              │
└─────────────────────────────────────────┘

malloc() implementation (simplified):

void* malloc(size_t size) {
    // Round up to alignment
    size = ALIGN(size + METADATA_SIZE);
    
    // Try to reuse freed block
    block = find_free_block(size);
    if (block != NULL) {
        mark_allocated(block);
        return block;
    }
    
    // Need more memory from OS
    if (brk(current_brk + size) == -1) {
        return NULL;  // Out of memory
    }
    
    current_brk += size;
    block = setup_block(current_brk - size, size);
    return block;
}

free() implementation:

void free(void* ptr) {
    if (ptr == NULL) return;
    
    block = get_block_from_ptr(ptr);
    mark_free(block);
    
    // Coalesce with adjacent free blocks
    coalesce_free_blocks(block);
    
    // Optionally return memory to OS
    // (usually only for large allocations)
}

Free List structure:

┌────────────────────────────────────────────────────┐
│ Heap Memory                                        │
├────────────────────────────────────────────────────┤
│ ┌──────────────────┐                              │
│ │ Allocated (200)  │                              │
│ └──────────────────┘                              │
│ ┌──────────────────────────────┐ ← Free block 1   │
│ │ Free (300)                   │                  │
│ │ next: → ─────────────────────┼──┐               │
│ └──────────────────────────────┘  │               │
│ ┌──────────────────┐              │               │
│ │ Allocated (150)  │              │               │
│ └──────────────────┘              │               │
│ ┌──────────────────────┐ ← Free block 2           │
│ │ Free (200)           │◄─────────┘               │
│ │ next: NULL           │                          │
│ └──────────────────────┘                          │
│ ┌──────────────────┐                              │
│ │ Allocated (100)  │                              │
│ └──────────────────┘                              │
├────────────────────────────────────────────────────┤
│ (unmapped)                                         │
└────────────────────────────────────────────────────┘
```

---

## Buddy System Allocator

```
┌────────────────────────────────────────────────────────┐
│  Buddy System (Kernel uses this)                      │
└────────────────────────────────────────────────────────┘

Initial: 1MB free block

Level 0: [    1MB (free)    ]
         └─────────────────┘

Request 128KB allocation:
Split 1MB → 2 × 512KB
Split 512KB → 2 × 256KB  
Split 256KB → 2 × 128KB (allocate one, keep one free)

Level 0: [    1MB         ]
Level 1: [ 512KB ][ 512KB ]
Level 2: [256KB][256KB][ 512KB (free) ]
Level 3: [128KB][128KB (free)][256KB (free)][ 512KB (free) ]
          └─allocated

Request another 128KB:

Level 3: [128KB][128KB][256KB (free)][ 512KB (free) ]
          └─A1    └─A2

Free first 128KB:

Level 3: [128KB (free)][128KB][256KB (free)][ 512KB (free) ]
          
Coalesce buddies automatically:
(No coalescing yet, buddy still allocated)

Free second 128KB:

Level 3: [128KB (free)][128KB (free)][256KB (free)][ 512KB ]

Coalesce:
Level 2: [256KB (free)][256KB (free)][ 512KB (free) ]

Level 1: [ 512KB (free) ][ 512KB (free) ]

Level 0: [    1MB (free)    ]

Buddy relationship:
Block at address A has buddy at:
  A XOR size

Example: 0x1000 (size 128KB=0x20000)
  Buddy: 0x1000 XOR 0x20000 = 0x21000
```

---

## Slab Allocator

```
┌────────────────────────────────────────────────────────┐
│  Slab Allocator (for kernel objects)                  │
└────────────────────────────────────────────────────────┘

Cache for struct task_struct:

┌──────────────────────────────────────────┐
│  Slab Cache: task_struct                 │
│  Object size: 1024 bytes                 │
├──────────────────────────────────────────┤
│                                          │
│  Full Slabs (all objects allocated)      │
│  ┌────────────────────────────────────┐ │
│  │ Slab 1: [X][X][X][X][X][X][X][X]  │ │
│  └────────────────────────────────────┘ │
│                                          │
│  Partial Slabs (some free)               │
│  ┌────────────────────────────────────┐ │
│  │ Slab 2: [X][ ][X][ ][X][X][ ][X]  │ │
│  └────────────────────────────────────┘ │
│  ┌────────────────────────────────────┐ │
│  │ Slab 3: [X][X][ ][ ][ ][ ][ ][ ]  │ │
│  └────────────────────────────────────┘ │
│                                          │
│  Empty Slabs (all free, can be freed)   │
│  ┌────────────────────────────────────┐ │
│  │ Slab 4: [ ][ ][ ][ ][ ][ ][ ][ ]  │ │
│  └────────────────────────────────────┘ │
│                                          │
└──────────────────────────────────────────┘

Allocation flow:

kmem_cache_alloc(task_struct_cache)
        │
        ▼
Check partial slabs
        │
   ┬────┴────┬
   │         │
 Found    Not found
   │         │
   │         ▼
   │    Check empty slabs
   │         │
   │    ┬────┴────┬
   │    │         │
   │  Found   Not found
   │    │         │
   │    │         ▼
   │    │    Allocate new slab
   │    │    from buddy allocator
   │    │         │
   │    └─────────┘
   │         │
   └─────────┘
        │
        ▼
Allocate object from slab
Return pointer

Benefits:
1. Reduces fragmentation
2. Fast allocation (pre-allocated)
3. Cache-friendly (objects same size)
4. Constructor/destructor support
```

---

## Demand Paging and Page Faults

```
┌────────────────────────────────────────────────────────┐
│  Demand Paging                                         │
└────────────────────────────────────────────────────────┘

Process starts:
┌─────────────────────────────────────┐
│ Virtual Address Space               │
│ ┌─────────────────────────────────┐ │
│ │ Code (.text)                    │ │
│ │ Not loaded yet                  │ │
│ ├─────────────────────────────────┤ │
│ │ Data (.data)                    │ │
│ │ Not loaded yet                  │ │
│ ├─────────────────────────────────┤ │
│ │ Heap (empty)                    │ │
│ ├─────────────────────────────────┤ │
│ │ Stack (minimal)                 │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘

Process executes instruction at 0x08048000:

1. CPU tries to access virtual address
   │
   ▼
2. TLB lookup → Miss
   │
   ▼
3. Page table lookup
   │
   ▼
4. Page table entry: Valid bit = 0
   │
   ▼
5. ┌────────────────────────────────┐
   │  PAGE FAULT                    │
   │  CPU traps to kernel           │
   └───────────┬────────────────────┘
               │
               ▼
6. Kernel page fault handler
   │
   ▼
   Is this a valid access?
   │
   ├─ No → SIGSEGV (segmentation fault)
   │
   └─ Yes → Continue
      │
      ▼
7. Allocate physical page
   │
   ▼
8. Load page from disk (if backed by file)
   or zero-fill (if BSS/stack/heap)
   │
   ▼
9. Update page table entry
   - Physical address
   - Valid = 1
   - Permissions
   │
   ▼
10. Return from page fault
    │
    ▼
11. CPU retries instruction
    │
    ▼
12. Success! Page now in memory

Page Fault Types:

┌──────────────────────────────────────────────────┐
│ Minor Page Fault                                 │
│ - Page is in memory but not mapped               │
│ - Just update page table                         │
│ - Fast (no disk I/O)                             │
│                                                  │
│ Examples:                                        │
│ - First access to zero page                      │
│ - Copy-on-write page                             │
│ - Shared library already loaded                  │
└──────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────┐
│ Major Page Fault                                 │
│ - Page not in memory                             │
│ - Must load from disk                            │
│ - Slow (disk I/O required)                       │
│                                                  │
│ Examples:                                        │
│ - First access to code page                      │
│ - Access to swapped-out page                     │
│ - Memory-mapped file access                      │
└──────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────┐
│ Invalid Page Fault                               │
│ - Access to unmapped memory                      │
│ - Access violation (permissions)                 │
│ - Process receives SIGSEGV                       │
│                                                  │
│ Examples:                                        │
│ - Null pointer dereference                       │
│ - Buffer overflow                                │
│ - Use after free                                 │
└──────────────────────────────────────────────────┘
```

---

## Copy-On-Write (COW)

```
┌────────────────────────────────────────────────────────┐
│  Copy-On-Write Optimization                            │
└────────────────────────────────────────────────────────┘

Parent process before fork():

Virtual Memory              Physical Memory
┌─────────────┐            ┌─────────────┐
│ Page A (RW) │─────────────│ Page Frame 1│
│   data      │            │   data      │
└─────────────┘            └─────────────┘

After fork() - shared with COW:

Parent Virtual              Physical Memory
┌─────────────┐            ┌─────────────┐
│ Page A (R-) │─────────────│ Page Frame 1│───────┐
└─────────────┘   share    │   data      │       │
                            └─────────────┘       │
Child Virtual                                     │
┌─────────────┐                                  │
│ Page A (R-) │──────────────────────────────────┘
└─────────────┘   share
                  (marked read-only & COW)

Both processes share same physical page
Pages marked read-only in both processes
Pages marked COW in page table

Child attempts write to Page A:
   │
   ▼
┌────────────────────────────────┐
│  Write to read-only page       │
│  → Page Fault!                 │
└───────────┬────────────────────┘
            │
            ▼
Kernel COW handler:
1. Allocate new physical page
2. Copy data from shared page
3. Update child's page table
4. Mark new page read-write
5. Return from fault
   │
   ▼

Parent Virtual              Physical Memory
┌─────────────┐            ┌─────────────┐
│ Page A (RW) │─────────────│ Page Frame 1│
└─────────────┘            │   data      │
                            └─────────────┘

Child Virtual              
┌─────────────┐            ┌─────────────┐
│ Page A (RW) │─────────────│ Page Frame 2│ (new)
└─────────────┘            │ data (copy) │
                            └─────────────┘

Now separate physical pages

Benefits:
- Fast fork() (no copying)
- Memory efficient (share unmodified pages)
- Only copy when necessary
```

---

## Swap and Page Replacement

```
┌────────────────────────────────────────────────────────┐
│  Memory Under Pressure                                 │
└────────────────────────────────────────────────────────┘

Physical Memory (4GB):
┌──────────────────────────────────────┐
│ Kernel (256MB)                       │
├──────────────────────────────────────┤
│ Process A pages (1GB)                │
├──────────────────────────────────────┤
│ Process B pages (1GB)                │
├──────────────────────────────────────┤
│ Process C pages (1GB)                │
├──────────────────────────────────────┤
│ File cache (768MB)                   │
├──────────────────────────────────────┤
│ Free (256MB) → Running low!          │
└──────────────────────────────────────┘

Page Replacement Algorithm (LRU):

┌──────────────────────────────────────────────┐
│  Page Frame Table (simplified)               │
├─────┬──────────┬───────────┬─────────────────┤
│Frame│  Owner   │ Last Used │ Accessed Bit    │
├─────┼──────────┼───────────┼─────────────────┤
│  1  │Process A │ 5 sec ago │      0          │
│  2  │Process A │ 1 sec ago │      1          │← Recently used
│  3  │Process B │ 30 sec ago│      0          │← Victim!
│  4  │Process B │ 10 sec ago│      0          │
│  5  │Process C │ 2 sec ago │      1          │
│ ... │   ...    │    ...    │     ...         │
└─────┴──────────┴───────────┴─────────────────┘

Swap-out process:

1. Select victim page (LRU)
   │
   ▼
2. Check if dirty (modified)
   │
   ├─ Clean → Skip write
   │
   └─ Dirty → Write to swap
      │
      ▼
3. Write page to swap space
   /dev/sda3 (swap partition)
   │
   ▼
4. Update page table
   - Valid = 0
   - Swap offset stored
   │
   ▼
5. Free physical page
   │
   ▼
6. TLB invalidation

Later, process accesses swapped-out page:

1. Page fault (valid bit = 0)
   │
   ▼
2. Check page table
   - Contains swap offset
   │
   ▼
3. Allocate new physical page
   (may require another swap-out!)
   │
   ▼
4. Read from swap space
   │
   ▼
5. Update page table
   │
   ▼
6. Return to process

Swap Structure:

┌──────────────────────────────────────┐
│ Disk: /dev/sda3 (4GB swap)           │
├──────────────────────────────────────┤
│ Slot 0: Process A, page 0x1000       │
│ Slot 1: Process B, page 0x2000       │
│ Slot 2: Free                         │
│ Slot 3: Process C, page 0x3000       │
│ ...                                  │
└──────────────────────────────────────┘

Swappiness (/proc/sys/vm/swappiness):
- 0: Avoid swap, prefer reclaiming cache
- 60: Default balanced behavior
- 100: Prefer swap, keep cache
```

---

## Memory Zones

```
┌────────────────────────────────────────────────────────┐
│  Physical Memory Zones (x86)                           │
└────────────────────────────────────────────────────────┘

Physical Address Space:

0xFFFFFFFF   ┌──────────────────────────────┐
             │  ZONE_HIGHMEM (32-bit only)  │
             │  - Not permanently mapped     │
             │  - Requires kmap() to access  │
             │  - > 896MB                    │
0x38000000   ├──────────────────────────────┤
             │  ZONE_NORMAL                 │
             │  - Permanently mapped         │
             │  - Kernel can access directly │
             │  - 16MB - 896MB               │
0x01000000   ├──────────────────────────────┤
             │  ZONE_DMA                    │
             │  - Legacy DMA (ISA devices)   │
             │  - 0 - 16MB                   │
0x00000000   └──────────────────────────────┘

x86-64 Zones (simplified):

0xFFFFFFFF   ┌──────────────────────────────┐
             │  ZONE_NORMAL                 │
             │  - All memory directly mapped │
             │  - No highmem on 64-bit       │
             │  - 16MB - end of RAM          │
0x01000000   ├──────────────────────────────┤
             │  ZONE_DMA32                  │
             │  - DMA for 32-bit devices     │
             │  - 0 - 4GB                    │
0x01000000   ├──────────────────────────────┤
             │  ZONE_DMA                    │
             │  - Legacy 24-bit DMA          │
             │  - 0 - 16MB                   │
0x00000000   └──────────────────────────────┘

Allocation Preferences:

GFP_KERNEL:     Try NORMAL → HIGHMEM
GFP_DMA:        Must use DMA zone
GFP_DMA32:      Must use DMA32 zone
GFP_HIGHUSER:   Prefer HIGHMEM (user pages)
```

---

## NUMA (Non-Uniform Memory Access)

```
┌────────────────────────────────────────────────────────┐
│  NUMA Architecture                                     │
└────────────────────────────────────────────────────────┘

┌──────────────────────┐      ┌──────────────────────┐
│  Node 0              │      │  Node 1              │
│  ┌────────────────┐  │      │  ┌────────────────┐  │
│  │ CPU 0          │  │      │  │ CPU 1          │  │
│  │ Core 0-7       │  │      │  │ Core 8-15      │  │
│  │ L1, L2, L3     │  │      │  │ L1, L2, L3     │  │
│  └────────┬───────┘  │      │  └────────┬───────┘  │
│           │          │      │           │          │
│           ▼          │      │           ▼          │
│  ┌────────────────┐  │      │  ┌────────────────┐  │
│  │ Local Memory   │  │      │  │ Local Memory   │  │
│  │ (16GB)         │  │      │  │ (16GB)         │  │
│  │ Fast access    │  │      │  │ Fast access    │  │
│  └────────┬───────┘  │      │  └────────┬───────┘  │
└───────────┼──────────┘      └───────────┼──────────┘
            │                             │
            └─────────┬───────────────────┘
                      │
                  Interconnect
              (slow remote access)

Memory Access Latency:
- Local:  ~100 ns
- Remote: ~200-300 ns (2-3x slower)

NUMA-aware allocation:
┌────────────────────────────────────────┐
│ Process on CPU 2 (Node 0)              │
│ malloc() → allocates from Node 0 memory│
│ (local, fast)                          │
└────────────────────────────────────────┘

┌────────────────────────────────────────┐
│ Process migrates to CPU 10 (Node 1)    │
│ Memory still on Node 0                 │
│ → Remote access (slower)                │
└────────────────────────────────────────┘

NUMA policies (set_mempolicy):
- MPOL_DEFAULT:   Local allocation
- MPOL_BIND:      Specific nodes only
- MPOL_INTERLEAVE: Spread across nodes
- MPOL_PREFERRED: Prefer specific node

View NUMA info:
$ numactl --hardware
$ cat /proc/*/numa_maps
```

---

These comprehensive memory management diagrams illustrate the complexity and elegance of Linux's memory subsystem.
