# Lab 02: Git Branching and Merging

## Objectives
- Understand Git branching strategies
- Create and manage branches
- Merge and resolve conflicts
- Use rebasing effectively

## Prerequisites
- Completed Lab 01
- Git configured
- Basic Git knowledge

## Estimated Time
65 minutes

## Part 1: Branch Basics

### 1.1 Creating and Switching Branches

```bash
# Create practice repository
mkdir -p ~/git-branching
cd ~/git-branching
git init

# Create initial content
cat > README.md << 'EOF'
# Git Branching Practice

This project demonstrates Git branching strategies.
EOF

git add README.md
git commit -m "Initial commit"

# Create and list branches
echo "=== Branch Operations ==="

# Create new branch
git branch feature/user-auth

# List branches
git branch

# Switch to branch
git checkout feature/user-auth
# Or with newer syntax:
# git switch feature/user-auth

# Create and switch in one command
git checkout -b feature/api-integration
# Or:
# git switch -c feature/api-integration

# List all branches including remote
git branch -a

# Show branch with last commit
git branch -v
```

### 1.2 Working with Branches

```bash
# Create feature branch
git checkout -b feature/add-login

# Make changes
cat > login.py << 'EOF'
def login(username, password):
    # Login implementation
    print(f"Logging in {username}")
    return True
EOF

git add login.py
git commit -m "Add login function"

# Create another commit
cat >> login.py << 'EOF'

def logout(username):
    print(f"Logging out {username}")
    return True
EOF

git add login.py
git commit -m "Add logout function"

# View branch history
git log --oneline --graph --all

# Return to main branch
git checkout main
```

## Part 2: Merging Strategies

### 2.1 Fast-Forward Merge

```bash
cat > merge-demo.sh << 'EOF'
#!/bin/bash

echo "=== Fast-Forward Merge Demo ==="

# Setup
cd ~/git-branching
git checkout main

# Create feature branch
git checkout -b feature/quickfix

# Make changes
echo "# Quick Fix" >> README.md
git add README.md
git commit -m "Quick documentation fix"

# Merge (fast-forward)
git checkout main
git merge feature/quickfix

# View result
git log --oneline --graph

# Clean up branch
git branch -d feature/quickfix

echo "Fast-forward merge complete"
EOF

chmod +x merge-demo.sh
./merge-demo.sh
```

### 2.2 Three-Way Merge

```bash
cat > three-way-merge.sh << 'EOF'
#!/bin/bash

echo "=== Three-Way Merge Demo ==="

cd ~/git-branching
git checkout main

# Create commit on main
echo "Main branch update" >> README.md
git add README.md
git commit -m "Update README on main"

# Create feature branch (from before main commit)
git checkout HEAD~1
git checkout -b feature/docs

# Make changes on feature
cat >> docs.md << 'DOC'
# Documentation

## Installation
Run: pip install requirements
DOC

git add docs.md
git commit -m "Add documentation"

# Merge into main (creates merge commit)
git checkout main
git merge feature/docs -m "Merge documentation feature"

# View merge commit
git log --oneline --graph --all

echo "Three-way merge complete"
EOF

chmod +x three-way-merge.sh
./three-way-merge.sh
```

### 2.3 Resolving Conflicts

```bash
cat > conflict-demo.sh << 'EOF'
#!/bin/bash

echo "=== Conflict Resolution Demo ==="

cd ~/git-branching
git checkout main

# Create conflicting branches
git checkout -b feature/version-a
echo "Version A implementation" > feature.txt
git add feature.txt
git commit -m "Implement version A"

git checkout main
git checkout -b feature/version-b
echo "Version B implementation" > feature.txt
git add feature.txt
git commit -m "Implement version B"

# Try to merge (will conflict)
git checkout main
git merge feature/version-a
echo "Merged version A successfully"

git merge feature/version-b || echo "Conflict detected!"

# Show conflict
echo -e "\n=== Conflict in feature.txt ==="
cat feature.txt

# Resolve manually
cat > feature.txt << 'RESOLVED'
Combined implementation from both versions:
- Version A features
- Version B features
RESOLVED

git add feature.txt
git commit -m "Resolve merge conflict"

echo "Conflict resolved"
EOF

chmod +x conflict-demo.sh
./conflict-demo.sh
```

## Part 3: Rebasing

### 3.1 Basic Rebase

```bash
cat > rebase-demo.sh << 'EOF'
#!/bin/bash

echo "=== Rebase Demo ==="

cd ~/git-branching
git checkout main

# Create base commits
echo "Base 1" >> base.txt
git add base.txt
git commit -m "Base commit 1"

echo "Base 2" >> base.txt
git add base.txt
git commit -m "Base commit 2"

# Create feature branch from earlier point
git checkout HEAD~2
git checkout -b feature/rebase-test

# Add feature commits
echo "Feature 1" >> feature-rebase.txt
git add feature-rebase.txt
git commit -m "Feature commit 1"

echo "Feature 2" >> feature-rebase.txt
git add feature-rebase.txt
git commit -m "Feature commit 2"

# Rebase onto main
git rebase main

# View clean history
git log --oneline --graph --all

echo "Rebase complete"
EOF

chmod +x rebase-demo.sh
./rebase-demo.sh
```

### 3.2 Interactive Rebase

```bash
cat > interactive-rebase-demo.sh << 'EOF'
#!/bin/bash

echo "=== Interactive Rebase Demo ==="

cd ~/git-branching
git checkout -b feature/interactive

# Create multiple commits
for i in {1..5}; do
    echo "Commit $i" >> interactive.txt
    git add interactive.txt
    git commit -m "Commit $i"
done

echo "Created 5 commits"
git log --oneline

# Interactive rebase (manual step)
cat << 'INFO'

To use interactive rebase:

git rebase -i HEAD~5

Commands:
  pick   - use commit
  reword - use commit, edit message
  edit   - use commit, stop for amending
  squash - combine with previous commit
  fixup  - like squash, discard message
  drop   - remove commit

Example:
  pick abc123 Commit 1
  squash def456 Commit 2
  squash  ghi789 Commit 3
  pick jkl012 Commit 4
  pick mno345 Commit 5

This squashes commits 2-3 into commit 1.
INFO

EOF

chmod +x interactive-rebase-demo.sh
./interactive-rebase-demo.sh
```

## Part 4: Branching Strategies

### 4.1 Git Flow

```bash
cat > git-flow-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git Flow Strategy Demo ==="

cd ~/git-branching

# Initialize Git Flow structure
git checkout -b develop main

# Create feature branch
git checkout -b feature/new-feature develop

# Work on feature
echo "New feature code" > new-feature.py
git add new-feature.py
git commit -m "Implement new feature"

# Merge feature to develop
git checkout develop
git merge --no-ff feature/new-feature -m "Merge feature/new-feature"
git branch -d feature/new-feature

# Create release branch
git checkout -b release/1.0.0 develop

# Prepare release
echo "version = '1.0.0'" > version.py
git add version.py
git commit -m "Bump version to 1.0.0"

# Merge to main
git checkout main
git merge --no-ff release/1.0.0 -m "Release 1.0.0"
git tag -a v1.0.0 -m "Version 1.0.0"

# Merge back to develop
git checkout develop
git merge --no-ff release/1.0.0 -m "Merge release changes"
git branch -d release/1.0.0

# Hotfix example
git checkout -b hotfix/1.0.1 main

echo "Critical fix" > hotfix.py
git add hotfix.py
git commit -m "Critical security fix"

git checkout main
git merge --no-ff hotfix/1.0.1 -m "Hotfix 1.0.1"
git tag -a v1.0.1 -m "Version 1.0.1"

git checkout develop
git merge --no-ff hotfix/1.0.1 -m "Merge hotfix"
git branch -d hotfix/1.0.1

echo "Git Flow example complete"
git log --oneline --graph --all

EOF

chmod +x git-flow-demo.sh
./git-flow-demo.sh
```

### 4.2 GitHub Flow

```bash
cat > github-flow-demo.sh << 'EOF'
#!/bin/bash

echo "=== GitHub Flow Strategy Demo ==="

# GitHub Flow: simple branching model
# - main branch is always deployable
# - create feature branches for work
# - merge via pull requests

cd ~/git-branching
git checkout main

# Work on feature
git checkout -b add-feature
echo "Feature implementation" > github-feature.py
git add github-feature.py
git commit -m "Add new feature"

# Push to remote (if configured)
# git push origin add-feature

# Create pull request (on GitHub)
echo "Now create pull request on GitHub"

# After review, merge
git checkout main
git merge --no-ff add-feature -m "Merge pull request #1"
git branch -d add-feature

# Deploy main
echo "main branch is now deployed"

git log --oneline --graph

EOF

chmod +x github-flow-demo.sh
./github-flow-demo.sh
```

## Part 5: Advanced Operations

### 5.1 Cherry-Pick

```bash
cat > cherry-pick-demo.sh << 'EOF'
#!/bin/bash

echo "=== Cherry-Pick Demo ==="

cd ~/git-branching
git checkout main

# Create feature branch with multiple commits
git checkout -b feature/multiple
echo "Change 1" > file1.txt && git add file1.txt && git commit -m "Change 1"
echo "Change 2" > file2.txt && git add file2.txt && git commit -m "Change 2"
echo "Change 3" > file3.txt && git add file3.txt && git commit -m "Change 3"

# Get commit hash of "Change 2"
COMMIT_HASH=$(git log --oneline | grep "Change 2" | awk '{print $1}')

# Cherry-pick specific commit to main
git checkout main
git cherry-pick $COMMIT_HASH

echo "Cherry-picked commit: $COMMIT_HASH"
git log --oneline

EOF

chmod +x cherry-pick-demo.sh
./cherry-pick-demo.sh
```

### 5.2 Stash

```bash
cat > stash-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git Stash Demo ==="

cd ~/git-branching
git checkout main

# Make uncommitted changes
echo "Work in progress" > wip.txt

# Stash changes
git add wip.txt
git stash save "WIP: new feature"

# List stashes
echo "Stashed changes:"
git stash list

# Apply stash
git stash apply

# Or pop stash (apply and remove)
# git stash pop

# Drop stash
git stash drop

EOF

chmod +x stash-demo.sh
./stash-demo.sh
```

## Challenge Exercises

### Challenge 1: Complex Merge

Practice complex merge scenario:

**Task:**
1. Create 3 feature branches
2. Make overlapping changes
3. Merge all to develop
4. Resolve conflicts

<details>
<summary>Solution</summary>

```bash
git checkout -b feature/a
echo "Feature A" > shared.txt
git add shared.txt && git commit -m "Feature A"

git checkout main
git checkout -b feature/b
echo "Feature B" > shared.txt
git add shared.txt && git commit -m "Feature B"

git checkout main
git merge feature/a
git merge feature/b  # Resolve conflict
```
</details>

### Challenge 2: Rebase Workflow

Implement rebase workflow:

**Task:**
1. Create feature branch
2. Make commits
3. Main branch advances
4. Rebase feature onto main

<details>
<summary>Solution</summary>

```bash
git checkout -b feature/rebase
# Make commits
git checkout main
# Make more commits
git checkout feature/rebase
git rebase main
git checkout main
git merge feature/rebase
```
</details>

### Challenge 3: Git Flow Project

Complete Git Flow cycle:

**Task:**
1. Setup Git Flow structure
2. Create feature
3. Create release
4. Create hotfix
5. Maintain version tags

<details>
<summary>Solution</summary>

```bash
git flow init
git flow feature start myfeature
# Work on feature
git flow feature finish myfeature
git flow release start 1.0.0
git flow release finish 1.0.0
git flow hotfix start 1.0.1
git flow hotfix finish 1.0.1
```
</details>

## Verification Checklist

- [ ] Create and switch branches
- [ ] Perform fast-forward merge
- [ ] Perform three-way merge
- [ ] Resolve merge conflicts
- [ ] Use rebase
- [ ] Apply branching strategy
- [ ] Use cherry-pick and stash

## Quick Reference

```bash
# Branches
git branch name
git checkout name
git switch name
git branch -d name
git branch -D name (force)

# Merging
git merge branch
git merge --no-ff branch
git merge --squash branch

# Rebasing
git rebase branch
git rebase -i HEAD~n
git rebase --continue/--abort

# Stash
git stash
git stash list
git stash apply
git stash pop
git stash drop

# Cherry-pick
git cherry-pick <commit>
```

## Cleanup

```bash
cd ~/git-branching
# rm -rf .git to reset or keep for practice
```

## Additional Resources

- Pro Git Book: https://git-scm.com/book
- Git Branching Model: https://nvie.com/posts/a-successful-git-branching-model/
- GitHub Flow: https://guides.github.com/introduction/flow/

---

**Next Lab:** [Lab 03: Remote Repositories](lab03-remote-repos.md)
