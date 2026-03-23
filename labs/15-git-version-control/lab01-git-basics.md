# Lab 1: Git Basics and Version Control

## Objective
Learn fundamental Git concepts and commands for version control.

## Prerequisites
- Completion of Module 01
- Git installed (`sudo apt install git`)
- Text editor familiarity

## Estimated Time
60 minutes

---

## Part 1: Git Configuration

### Exercise 1.1: Initial Setup

```bash
# Check if git is installed
git --version

# Configure your identity
git config --global user.name "Your Name"
git config --global user.email "your.email@example.com"

# Set default branch name
git config --global init.defaultBranch main

# Set default editor
git config --global core.editor "vim"
# Or use nano:
# git config --global core.editor "nano"

# Enable colored output
git config --global color.ui auto

# View all configuration
git config --list

# View specific config
git config user.name
git config user.email

# View where config is stored
git config --list --show-origin
```

### Exercise 1.2: Global vs Local Configuration

```bash
# Create test directory
mkdir -p ~/workshop/git-lab
cd ~/workshop/git-lab

# Initialize repository
git init

# Set local config (only for this repo)
git config --local user.name "Local Name"
git config --local user.email "local@example.com"

# Compare
echo "Global name: $(git config --global user.name)"
echo "Local name: $(git config --local user.name)"

# View all config scopes
git config --list --show-scope
```

---

## Part 2: Creating and Initializing Repositories

### Exercise 2.1: Initialize a New Repository

```bash
cd ~/workshop
mkdir myproject
cd myproject

# Initialize git repository
git init

# Verify
ls -la
# You should see .git directory

# Check repository status
git status

# View .git directory structure
ls -la .git
tree .git -L 2 2>/dev/null || find .git -maxdepth 2 -type d
```

### Exercise 2.2: Cloning an Existing Repository

```bash
cd ~/workshop

# Clone a repository
git clone https://github.com/torvalds/linux.git linux-kernel-readonly
cd linux-kernel-readonly

# View repository info
git status
git log --oneline -10
git remote -v

# Clone with different directory name
cd ~/workshop
git clone https://github.com/torvalds/linux.git my-linux-copy

cd ~/workshop/myproject
```

---

## Part 3: Basic Git Workflow

### Exercise 3.1: Adding and Committing Files

```bash
cd ~/workshop/myproject

# Create a file
echo "# My Project" > README.md

# Check status
git status

# Add file to staging area
git add README.md

# Check status again
git status

# Commit the file
git commit -m "Initial commit: Add README"

# View commit history
git log

# Create more files
echo "print('Hello, World!')" > main.py
echo "# TODO list" > TODO.txt

# Add all files
git add .

# Check what's staged
git status

# Commit
git commit -m "Add main.py and TODO.txt"

# View log
git log --oneline
```

### Exercise 3.2: Viewing Changes

```bash
# Modify a file
echo "- Task 1: Learn Git" >> TODO.txt

# View unstaged changes
git diff

# Stage the change
git add TODO.txt

# View staged changes
git diff --staged

# Commit
git commit -m "Add first task to TODO"

# View full log
git log

# View compact log
git log --oneline

# View log with graph
git log --oneline --graph --all

# View specific commit
git show HEAD
```

---

## Part 4: Working with Staging Area

### Exercise 4.1: Selective Staging

```bash
# Create multiple changes
echo "- Task 2: Practice commits" >> TODO.txt
echo -e "\n## Installation\nRun: pip install ." >> README.md
echo "def greet():\n    print('Hello')" >> main.py

# View all changes
git diff

# Add only specific file
git add README.md

# Check status
git status

# View what's staged vs not staged
git diff                  # Unstaged changes
git diff --staged         # Staged changes

# Add specific lines interactively
git add -p TODO.txt
# Press 'y' to stage, 'n' to skip, 's' to split, '?' for help

# Commit staged changes
git commit -m "Update README with installation instructions"

# Add remaining changes
git add .
git commit -m "Add TODO task and greet function"
```

### Exercise 4.2: Unstaging Changes

```bash
# Make a change
echo "- Task 3: Master branching" >> TODO.txt

# Stage it
git add TODO.txt

# Check status
git status

# Unstage
git restore --staged TODO.txt
# Or use: git reset HEAD TODO.txt

# Verify
git status

# The change is still in working directory
cat TODO.txt

# To discard working directory changes
git restore TODO.txt
# Or use: git checkout -- TODO.txt

# Verify file reverted
cat TODO.txt
```

---

## Part 5: Viewing History

### Exercise 5.1: Git Log Options

```bash
# Standard log
git log

# One line per commit
git log --oneline

# With file changes
git log --stat

# With actual changes
git log -p

# Last N commits
git log -3

# Graph view
git log --oneline --graph --all --decorate

# Filter by author
git log --author="Your Name"

# Filter by date
git log --since="2 days ago"
git log --after="2026-01-01" --before="2026-12-31"

# Filter by commit message
git log --grep="TODO"

# Show commits affecting specific file
git log -- README.md

# Show commits with file changes
git log --name-status
```

### Exercise 5.2: Viewing Specific Commits

```bash
# View specific commit
git show HEAD

# View previous commit
git show HEAD~1

# View commit by hash (use actual hash from your log)
git log --oneline
# Copy a hash and use:
# git show <hash>

# Compare two commits
git diff HEAD~2 HEAD

# Compare specific files
git diff HEAD~1 HEAD -- README.md

# Show what changed in last commit
git show HEAD --stat
```

---

## Part 6: Branching Basics

### Exercise 6.1: Creating and Switching Branches

```bash
# View current branch
git branch

# Create new branch
git branch feature-comments

# List all branches
git branch

# Switch to new branch
git checkout feature-comments
# Or use: git switch feature-comments

# Verify current branch
git branch
git status

# Create and switch in one command
git checkout -b feature-logging
# Or use: git switch -c feature-logging

# View all branches with latest commit
git branch -v
```

### Exercise 6.2: Working with Branches

```bash
# On feature-logging branch, make changes
echo "import logging" >> main.py
echo "# Logging section" >> README.md

# Commit changes
git add .
git commit -m "Add logging imports"

# Switch back to main
git checkout main

# Verify README doesn't have logging section
cat README.md

# View branch differences
git diff main feature-logging

# List all branches with commit info
git branch -vv
```

---

## Part 7: Merging Branches

### Exercise 7.1: Fast-Forward Merge

```bash
# Ensure you're on main
git checkout main

# Merge feature branch
git merge feature-logging

# View result
git log --oneline --graph

# Delete merged branch
git branch -d feature-logging

# Verify
git branch
```

### Exercise 7.2: Three-Way Merge

```bash
# Create new branch from main
git checkout -b feature-docs

# Make changes on feature branch
echo "## Documentation" >> README.md
echo "See docs/ folder for details" >> README.md

git add README.md
git commit -m "Add documentation section"

# Switch back to main
git checkout main

# Make different changes on main
echo "- Task 4: Learn merging" >> TODO.txt
git add TODO.txt
git commit -m "Add merging task"

# View diverged history
git log --oneline --graph --all

# Merge feature branch into main
git merge feature-docs

# View merge commit
git log --oneline --graph --all

# Delete merged branch
git branch -d feature-docs
```

---

## Part 8: Handling Merge Conflicts

### Exercise 8.1: Creating and Resolving Conflicts

```bash
# Create two branches with conflicting changes
git checkout -b branch-a
echo "Version A of this line" >> conflict.txt
git add conflict.txt
git commit -m "Add version A"

git checkout main
git checkout -b branch-b
echo "Version B of this line" >> conflict.txt
git add conflict.txt
git commit -m "Add version B"

# Try to merge branch-a into branch-b
git merge branch-a

# Conflict! View status
git status

# View conflict markers
cat conflict.txt

# Resolve conflict by editing file
cat > conflict.txt << 'EOF'
Version A and B combined
This resolves the conflict
EOF

# Stage resolved file
git add conflict.txt

# Complete the merge
git commit -m "Merge branch-a: Resolve conflict"

# View result
git log --oneline --graph --all

# Clean up
git checkout main
git merge branch-b
git branch -d branch-a branch-b
```

---

## Challenge Exercises

### Challenge 1: Git Workflow Practice

Create a project with:
1. Initial README
2. Two feature branches with different changes
3. Merge both into main
4. Create annotated tags for v1.0

<details>
<summary>Solution</summary>

```bash
cd ~/workshop
mkdir git-practice
cd git-practice

git init
echo "# Practice Project" > README.md
git add README.md
git commit -m "Initial commit"

# Feature 1
git checkout -b feature-1
echo "Feature 1 content" > feature1.txt
git add feature1.txt
git commit -m "Add feature 1"

# Feature 2
git checkout main
git checkout -b feature-2
echo "Feature 2 content" > feature2.txt
git add feature2.txt
git commit -m "Add feature 2"

# Merge both
git checkout main
git merge feature-1
git merge feature-2

# Tag version
git tag -a v1.0 -m "Version 1.0 release"

# Verify
git log --oneline --graph --all
git tag -l
```
</details>

### Challenge 2: History Explorer

Write a script that generates a summary of a Git repository:
- Total commits
- Number of contributors
- Most active files
- Recent activity

<details>
<summary>Solution</summary>

```bash
cat > git_summary.sh << 'EOF'
#!/bin/bash

if [ ! -d .git ]; then
    echo "Not a git repository"
    exit 1
fi

echo "=== Git Repository Summary ==="
echo ""

echo "Total Commits: $(git rev-list --count HEAD)"
echo "Number of Branches: $(git branch -a | wc -l)"
echo "Number of Tags: $(git tag | wc -l)"
echo ""

echo "Contributors:"
git shortlog -s -n | head -5
echo ""

echo "Most Modified Files:"
git log --pretty=format: --name-only | sort | uniq -c | sort -rg | head -10
echo ""

echo "Recent Commits:"
git log --oneline -5
echo ""

echo "Repository Size:"
du -sh .git
EOF

chmod +x git_summary.sh
```
</details>

---

## Verification Checklist

- [ ] Configured Git with name and email
- [ ] Initialized a new repository
- [ ] Cloned an existing repository
- [ ] Added and committed files
- [ ] Viewed diffs and logs
- [ ] Created and switched branches
- [ ] Merged branches
- [ ] Resolved merge conflicts
- [ ] Used git status, diff, and log effectively
- [ ] Completed at least one challenge

---

## Quick Reference

```bash
# Configuration
git config --global user.name "Name"
git config --global user.email "email"

# Repository
git init                    # Initialize repository
git clone URL              # Clone repository

# Basic workflow
git status                  # Check status
git add FILE               # Stage file
git add .                  # Stage all changes
git commit -m "message"    # Commit staged changes

# Viewing changes
git diff                   # Unstaged changes
git diff --staged          # Staged changes
git log                    # View history
git log --oneline          # Compact history

# Branching
git branch                 # List branches
git branch NAME            # Create branch
git checkout NAME          # Switch branch
git checkout -b NAME       # Create and switch
git merge NAME             # Merge branch
git branch -d NAME         # Delete branch

# Undoing
git restore FILE           # Discard working changes
git restore --staged FILE  # Unstage file
git reset HEAD~1           # Undo last commit (keep changes)
```

---

## Cleanup

```bash
cd ~
rm -rf ~/workshop/myproject
rm -rf ~/workshop/git-practice
rm -rf ~/workshop/linux-kernel-readonly
rm -rf ~/workshop/my-linux-copy

echo "Git lab cleanup complete"
```

---

## Next Steps

Proceed to **Lab 2: Branching Strategies and Collaboration** to learn advanced Git workflows.

---

**Congratulations! You've completed Lab 1: Git Basics and Version Control!** 🌿
