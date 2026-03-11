# Module 15: Git Internals & Version Control Mastery

**Duration**: 1-2 weeks | **Difficulty**: Advanced | **Track**: Expert

## 📋 Module Overview

Master Git from the ground up by understanding its internal architecture, object model, and plumbing commands. Learn advanced workflows, branching strategies, and how Git really works under the hood.

## 🎯 Learning Objectives

By completing this module, you will:

- Understand Git's content-addressable filesystem
- Master Git's object model (blob, tree, commit, tag)
- Differentiate between porcelain and plumbing commands
- Understand Git's storage and compression mechanisms
- Master advanced branching and merging strategies
- Use rebase effectively
- Implement Git hooks for automation
- Troubleshoot Git issues at a deep level

## 📚 Topics Covered

### 1. Git as a Content-Addressable Filesystem

Git is fundamentally a **key-value datastore** with a VCS interface on top.

#### Core Concept:
```
Content → Algorithm → Hash (Key)
  ↓
Store content with hash as filename
  ↓
Retrieve content using hash
```

**Hash Algorithm**: SHA-1 (40 hex characters, 160 bits)

```bash
# Generate SHA-1 hash
echo "hello" | git hash-object --stdin
# Output: ce013625030ba8dba906f756967f9e9ca394464a

# The same content always produces the same hash!
```

### 2. The .git Directory Structure

```
.git/
├── HEAD              # Points to current branch
├── config            # Repository configuration
├── description       # For GitWeb
├── hooks/            # Custom scripts
├── index             # Staging area (binary)
├── info/             # Global exclude file
├── objects/          # Object database
│   ├── 00/
│   ├── 01/
│   ├── ...
│   ├── pack/         # Packed objects
│   └── info/
└── refs/             # References (pointers)
    ├── heads/        # Branches
    ├── tags/         # Tags
    └── remotes/      # Remote branches
```

**Essential Files:**
```bash
# What branch am I on?
cat .git/HEAD
# Output: ref: refs/heads/main

# Where does 'main' point?
cat .git/refs/heads/main
# Output: <commit-hash>

# Repository config
cat .git/config
```

### 3. Git Object Types

Git has **four** object types:

```
┌──────────────────────────────────────┐
│         Git Objects                  │
├──────────────────────────────────────┤
│  1. Blob     = File contents         │
│  2. Tree     = Directory listing     │
│  3. Commit   = Snapshot + metadata   │
│  4. Tag      = Named reference       │
└──────────────────────────────────────┘
```

#### 1. Blob (Binary Large Object)

Stores **file contents only** (no filename, no metadata).

```bash
# Create a blob manually
echo "Hello, Git!" | git hash-object -w --stdin
# Returns: hash (e.g., 8ab686eafeb1f44702738c8b0f24f2567c36da6d)

# View blob content
git cat-file -p 8ab686eafeb1f44702738c8b0f24f2567c36da6d
# Output: Hello, Git!

# Check size
git cat-file -s 8ab686eafeb1f44702738c8b0f24f2567c36da6d

# Check type
git cat-file -t 8ab686eafeb1f44702738c8b0f24f2567c36da6d
# Output: blob
```

#### 2. Tree (Directory)

Stores directory structure and filenames.

```
Tree Object:
├── 100644 blob 8ab686ea... README.md
├── 100644 blob 5c1b14a1... LICENSE
└── 040000 tree 9c3c5e85... src/
```

**Permissions:**
- `100644` = Regular file
- `100755` = Executable file
- `040000` = Directory (subtree)
- `120000` = Symlink

```bash
# View tree
git cat-file -p <tree-hash>

# Create a tree from staging area
git write-tree
```

#### 3. Commit

Snapshot with **metadata**:
- Tree (root of project)
- Parent commit(s)
- Author
- Committer
-Commit message
- Timestamp

```bash
# View commit
git cat-file -p <commit-hash>

# Output:
# tree 9c3c5e85...
# parent a1b2c3d4...
# author John Doe <john@example.com> 1234567890 +0000
# committer John Doe <john@example.com> 1234567890 +0000
#
# Commit message here
```

**Commits are immutable!** (Cannot change without changing hash)

#### 4. Annotated Tag

Named, optionally signed reference:

```bash
# Create annotated tag
git tag -a v1.0 -m "Version 1.0 release"

# View tag object
git cat-file -p v1.0
```

### 4. Git Compression (zlib)

Git uses **zlib** compression (DEFLATE algorithm, same as gzip):

```bash
# View raw object (compressed)
cat .git/objects/8a/b686eafeb1f44702738c8b0f24f2567c36da6d

# Decompress manually
ruby -r zlib -e '
  print Zlib::Inflate.new.inflate(STDIN.read)
' < .git/objects/8a/b686eafeb1f44702738c8b0f24f2567c36da6d
```

**Object Storage:**
```
Object = Header + Content
Header = "<type> <size>\0"
Content = actual data
Final = zlib_compress(Header + Content)
```

### 5. Porcelain vs Plumbing Commands

#### Porcelain (User-friendly):
```bash
git add
git commit
git push
git pull
git merge
git rebase
git log
git status
```

These are ~15% of Git commands, but 90% of what you use.

#### Plumbing (Low-level):
```bash
git hash-object    # Create object
git cat-file       # View object
git update-index   # Modify staging area
git write-tree     # Create tree from index
git commit-tree    # Create commit
git update-ref     # Update reference
```

These are 85% of Git commands, used for advanced operations.

### 6. Creating a Commit from Scratch

#### Using Plumbing Commands:

```bash
# 1. Initialize repo
git init

# 2. Create a blob
echo "file contents" | git hash-object -w --stdin
# Returns: <blob-hash>

# 3. Add to staging area
git update-index --add --cacheinfo 100644 <blob-hash> myfile.txt

# 4. Create tree from staging
TREE=$(git write-tree)
echo $TREE  # <tree-hash>

# 5. Create commit
COMMIT=$(echo "My commit message" | git commit-tree $TREE)
echo $COMMIT  # <commit-hash>

# 6. Update branch to point to commit
git update-ref refs/heads/main $COMMIT

# Now porcelain commands work!
git log
git show
```

### 7. Branches are Just Pointers

A branch is simply a **file containing a commit hash**:

```bash
# Create branch manually
echo <commit-hash> > .git/refs/heads/feature-branch

# This is what 'git branch feature-branch' does!

# View branch pointer
cat .git/refs/heads/main
```

**HEAD**: Symbolic reference to current branch

```bash
# HEAD points to a branch (usually)
cat .git/HEAD
# Output: ref: refs/heads/main

# Detached HEAD state
cat .git/HEAD
# Output: <commit-hash> (not a ref)
```

### 8. Merge vs Rebase

#### Merge

Creates a **merge commit** with two parents:

```
Before:
    main:  A---B---C
           \
  feature:  \---D---E

After merge:
    main:  A---B---C-------F (merge commit)
           \             /
  feature:  \---D---E---/
```

```bash
git checkout main
git merge feature
# Creates merge commit F
```

**Pros**: Preserves history  
**Cons**: Clutters history with merge commits

#### Rebase

**Replays** commits on new base:

```
Before:
    main:  A---B---C
           \
  feature:  \---D---E

After rebase:
    main:  A---B---C
                   \
  feature:          \---D'---E'
                    (new commits, different hashes)
```

```bash
git checkout feature
git rebase main
# Commits D and E are "replayed" on top of C
# Creates new commits D' and E' (different hashes!)
```

**Pros**: Linear history  
**Cons**: Rewrites history (dangerous on shared branches)

**Golden Rule**: Never rebase commits that have been pushed to shared branches!

### 9. Interactive Rebase

Powerful tool for rewriting history:

```bash
# Rebase last 5 commits
git rebase -i HEAD~5

# Editor opens:
pick abc1234 First commit
pick def5678 Second commit
pick ghi9012 Third commit
pick jkl3456 Fourth commit
pick mno7890 Fifth commit

# Commands:
# p, pick   = use commit
# r, reword = use commit, but edit message
# e, edit   = use commit, but stop for amending
# s, squash = meld into previous commit
# f, fixup  = like squash, but discard message
# d, drop   = remove commit
```

**Common Use Cases:**

```bash
# Squash last 3 commits into one
git rebase -i HEAD~3
# Change to:
pick abc1234
squash def5678
squash ghi9012

# Reorder commits
pick ghi9012
pick abc1234
pick def5678

# Edit old commit
pick abc1234
edit def5678  # <- Will pause here
pick ghi9012

# When paused:
# Make changes
git add .
git commit --amend
git rebase --continue
```

### 10. Git Reflog - Your Safety Net

Reflog records **all** HEAD movements:

```bash
# View reflog
git reflog

# Output:
# abc1234 HEAD@{0}: commit: Latest commit
# def5678 HEAD@{1}: commit: Previous commit
# ghi9012 HEAD@{2}: rebase: ...
# jkl3456 HEAD@{3}: checkout: ...

# Recover "lost" commit
git checkout HEAD@{2}
git branch recovery HEAD@{2}

# Undo rebase
git reset --hard HEAD@{1}
```

Reflog is your **time machine** for Git mistakes!

### 11. Git Hooks

Custom scripts triggered by Git events:

**Hook Location**: `.git/hooks/`

```bash
# View example hooks
ls .git/hooks/
# pre-commit.sample
# post-commit.sample
# pre-push.sample
# ...
```

#### Client-Side Hooks:

- `pre-commit` - Before commit
- `prepare-commit-msg` - Before commit message editor
- `commit-msg` - Validate commit message
- `post-commit` - After commit
- `pre-rebase` - Before rebase
- `post-checkout` - After checkout
- `pre-push` - Before push

#### Server-Side Hooks:

- `pre-receive` - Before accepting push
- `update` - Per branch being pushed
- `post-receive` - After push accepted

**Example: pre-commit hook**

```bash
#!/bin/bash
# .git/hooks/pre-commit

# Run tests before commit
npm test
if [ $? -ne 0 ]; then
    echo "Tests failed! Commit aborted."
    exit 1
fi

# Check code formatting
npm run lint
if [ $? -ne 0 ]; then
    echo "Linting failed! Fix errors before committing."
    exit 1
fi

exit 0
```

Make executable:
```bash
chmod +x .git/hooks/pre-commit
```

### 12. Advanced Git Techniques

#### Cherry-Pick

Apply specific commit to current branch:

```bash
git cherry-pick <commit-hash>
```

#### Bisect

Binary search for bug introduction:

```bash
# Start bisect
git bisect start

# Mark current as bad
git bisect bad

# Mark known good commit
git bisect good <commit-hash>

# Git checks out middle commit
# Test it, then mark:
git bisect good   # or
git bisect bad

# Repeat until bug found

# Reset
git bisect reset
```

#### Cleaning and Garbage Collection

```bash
# Remove untracked files
git clean -fd

# Optimize repository
git gc

# Aggressive optimization
git gc --aggressive --prune=now

# View object count
git count-objects -v
```

#### Worktrees

Multiple working directories from one repo:

```bash
# Create worktree
git worktree add ../feature-branch feature-branch

# List worktrees
git worktree list

# Remove worktree
git worktree remove ../feature-branch
```

## 🔧 Hands-On Labs

### Lab 1: Build Git Repo from Scratch

```bash
# Create empty repo
mkdir my-repo
cd my-repo
git init

# Create blob
echo "Hello Git" > file.txt
BLOB=$(git hash-object -w file.txt)
echo "Blob: $BLOB"

# Create tree
git update-index --add file.txt
TREE=$(git write-tree)
echo "Tree: $TREE"

# View tree
git cat-file -p $TREE

# Create commit
COMMIT=$(echo "First commit" | git commit-tree $TREE)
echo "Commit: $COMMIT"

# Update master
echo $COMMIT > .git/refs/heads/master

# Verify
git log
git show
```

### Lab 2: Visualize Git Objects

```bash
# Create some commits
git init
echo "file1" > file1.txt
git add file1.txt
git commit -m "Add file1"

echo "file2" > file2.txt
git add file2.txt
git commit -m "Add file2"

# Explore objects
find .git/objects -type f

# Visualize with graph
git log --graph --oneline --all --decorate

# Create alias for pretty log
git config --global alias.lol "log --oneline --graph --all --decorate"
git lol
```

### Lab 3: Practice Rebasing

```bash
# Setup
git checkout -b feature
echo "feature work" >> file.txt
git commit -am "Feature commit 1"
echo "more work" >> file.txt
git commit -am "Feature commit 2"

git checkout main
echo "main work" >> other.txt
git commit -am "Main commit"

# View graph
git lol

# Rebase feature onto main
git checkout feature
git rebase main

# View result
git lol
```

### Lab 4: Create Custom Hook

```bash
# Create pre-commit hook
cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash

# Reject commits with "TODO" in code
if git grep -n "TODO" -- './*' ':!.git'; then
    echo "Error: Remove TODO comments before committing"
    exit 1
fi

echo "Pre-commit checks passed"
exit 0
EOF

chmod +x .git/hooks/pre-commit

# Test it
echo "// TODO: fix this" > test.js
git add test.js
git commit -m "Test"  # Should fail
```

### Lab 5: Recover Lost Commit

```bash
# Create a commit
echo "important" > important.txt
git add important.txt
git commit -m "Important work"

# Note the hash
git log -1

# Accidentally reset
git reset --hard HEAD~1

# Lost! But can recover:
git reflog

# Find the commit
git checkout <commit-hash>

# Restore to branch
git checkout -b recovered
```

## ✅ Knowledge Check

1. What are the four Git object types?
2. What's the difference between a blob and a tree?
3. What algorithm does Git use for hashing?
4. Where are branches stored in .git/?
5. What's the difference between porcelain and plumbing commands?
6. Why are commits immutable?
7. What does git rebase do differently than git merge?
8. What is git reflog used for?
9. What are Git hooks?
10. How is Git a content-addressable filesystem?

## 🚀 Advanced Challenges

1. **Git from Scratch**: Implement basic Git commands in a script
2. **Custom Merge Driver**: Create a custom merge strategy for specific files
3. **Git Server**: Set up a bare Git repository as a server
4. **Automated Workflow**: Create a complete CI/CD pipeline using Git hooks
5. **Git Internals Explorer**: Build a tool to visualize Git object database

## 📖 Additional Resources

- [Pro Git Book](https://git-scm.com/book/en/v2) (Free)
- [Git Internals PDF](https://github.com/pluralsight/git-internals-pdf)
- [Git from the Bottom Up](https://jwiegley.github.io/git-from-the-bottom-up/)
- [Git Plumbing Commands](https://git-scm.com/book/en/v2/Git-Internals-Plumbing-and-Porcelain)

## 📋 Module Checklist

- [ ] Understand Git object model
- [ ] Differentiate blob/tree/commit/tag
- [ ] Use plumbing commands
- [ ] Master branching strategies
- [ ] Understand merge vs rebase
- [ ] Use interactive rebase
- [ ] Utilize git reflog
- [ ] Create Git hooks
- [ ] Complete all labs
- [ ] Pass knowledge check

---

**Next Module**: [16: Capstone Project](../16-capstone-project/README.md)

**Previous Module**: [14: Security & Hardening](../14-security/README.md)
