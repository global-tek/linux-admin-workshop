# Lab 04: Advanced Git Techniques

## Objectives
- Master advanced Git operations
- Use Git hooks for automation
- Understand Git internals
- Implement custom workflows
- Optimize Git performance

## Prerequisites
- Completed Lab 01-03
- Proficiency with Git basics
- Shell scripting knowledge

## Estimated Time
70 minutes

## Part 1: Git Hooks

### 1.1 Client-Side Hooks

```bash
# Create practice repository
mkdir -p ~/git-advanced
cd ~/git-advanced
git init

# Explore hooks directory
ls -la .git/hooks/

# Create pre-commit hook
cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash
# Pre-commit hook: Check for common issues

echo "Running pre-commit checks..."

# Check for debug statements
if git diff --cached | grep -E "console\.log|debugger|TODO|FIXME"; then
    echo "WARNING: Found debug statements or TODO markers"
    echo "Remove or commit anyway? (y/n)"
    read -r response
    if [ "$response" != "y" ]; then
        exit 1
    fi
fi

# Check for large files
for file in $(git diff --cached --name-only); do
    if [ -f "$file" ]; then
        size=$(wc -c < "$file")
        if [ $size -gt 1048576 ]; then
            echo "ERROR: File $file is larger than 1MB ($size bytes)"
            exit 1
        fi
    fi
done

echo "Pre-commit checks passed"
exit 0
EOF

chmod +x .git/hooks/pre-commit

# Create commit-msg hook
cat > .git/hooks/commit-msg << 'EOF'
#!/bin/bash
# Enforce commit message format

commit_msg=$(cat "$1")

# Check for minimum length
if [ ${#commit_msg} -lt 10 ]; then
    echo "ERROR: Commit message too short (min 10 characters)"
    exit 1
fi

# Check for conventional commits format
if ! echo "$commit_msg" | grep -qE "^(feat|fix|docs|style|refactor|test|chore)(\(.+\))?: .+"; then
    echo "WARNING: Consider using conventional commits format:"
    echo "  type(scope): description"
    echo "  Example: feat(auth): add login functionality"
fi

exit 0
EOF

chmod +x .git/hooks/commit-msg

echo "Git hooks created"
```

### 1.2 Server-Side Hooks

```bash
cat > server-hooks-demo.sh << 'EOF'
#!/bin/bash

echo "=== Server-Side Hooks Demo ==="

cat << 'INFO'
Server-side hooks run on Git server:

1. pre-receive: Runs before any refs are updated
   - Enforce policies
   - Run tests
   - Check permissions

2. update: Runs for each ref being updated
   - Per-branch policies
   - Specific checks

3. post-receive: Runs after all refs are updated
   - Notifications
   - Deployments
   - CI/CD triggers

Example pre-receive hook:

#!/bin/bash
# Reject force pushes to main

while read oldrev newrev refname; do
    if [ "$refname" = "refs/heads/main" ]; then
        if [ "$oldrev" != "0000000000000000000000000000000000000000" ]; then
            # Check if it's a force push
            merge_base=$(git merge-base $oldrev $newrev)
            if [ "$merge_base" != "$oldrev" ]; then
                echo "ERROR: Force push to main branch is not allowed"
                exit 1
            fi
        fi
    fi
done

Example post-receive hook:

#!/bin/bash
# Deploy on push to main

while read oldrev newrev refname; do
    if [ "$refname" = "refs/heads/main" ]; then
        echo "Deploying to production..."
        ssh deploy@server "cd /var/www && git pull"
        echo "Deployment complete"
    fi
done

INFO

EOF

chmod +x server-hooks-demo.sh
./server-hooks-demo.sh
```

## Part 2: Git Internals

### 2.1 Understanding Git Objects

```bash
cat > git-objects.sh << 'EOF'
#!/bin/bash

echo "=== Git Objects Exploration ==="

cd ~/git-advanced

# Create a file and add it
echo "Hello Git" > test.txt
git add test.txt

# View the blob object
BLOB_HASH=$(git hash-object test.txt)
echo "Blob hash: $BLOB_HASH"

# View object type
git cat-file -t $BLOB_HASH

# View object content
git cat-file -p $BLOB_HASH

# Create a commit
git commit -m "Add test file"
COMMIT_HASH=$(git rev-parse HEAD)
echo "Commit hash: $COMMIT_HASH"

# View commit object
git cat-file -p $COMMIT_HASH

# View tree object
TREE_HASH=$(git cat-file -p $COMMIT_HASH | grep tree | awk '{print $2}')
echo "Tree hash: $TREE_HASH"
git cat-file -p $TREE_HASH

# Explore .git directory
echo -e "\n=== .git Directory Structure ==="
tree .git -L 2 -I 'hooks|info' 2>/dev/null || find .git -maxdepth 2 -type d

# View packed objects
echo -e "\n=== Object Database ==="
find .git/objects -type f

EOF

chmod +x git-objects.sh
./git-objects.sh
```

### 2.2 Reflog and Recovery

```bash
cat > reflog-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git Reflog and Recovery ==="

cd ~/git-advanced

# Create some commits
for i in {1..5}; do
    echo "Content $i" > file$i.txt
    git add file$i.txt
    git commit -m "Commit $i"
done

# View reflog
echo "=== Reflog ==="
git reflog

# Reset hard (lose commits)
git reset --hard HEAD~3
echo -e "\n=== After reset ==="
git log --oneline

# Recover using reflog
LOST_COMMIT=$(git reflog | grep "Commit 5" | awk '{print $1}')
echo -e "\n=== Recovering lost commit ==="
git cherry-pick $LOST_COMMIT

# View recovered state
git log --oneline

cat << 'INFO'

Reflog uses:
1. Recover lost commits
2. Find recent HEAD positions
3. Undo destructive operations
4. Track branch movements

Commands:
  git reflog                    # View reflog
  git reflog show branch        # Reflog for branch
  git reset --hard HEAD@{2}     # Reset to 2 moves ago
  git checkout HEAD@{1}         # Checkout previous position
  git reflog expire --expire=30.days.ago --all  # Clean old entries

INFO

EOF

chmod +x reflog-demo.sh
./reflog-demo.sh
```

## Part 3: Advanced Operations

### 3.1 Filter-Branch and BFG

```bash
cat > filter-branch-demo.sh << 'EOF'
#!/bin/bash

echo "=== Rewriting History ==="

cat << 'INFO'
Caution: These operations rewrite history!

1. Remove file from all history:
   git filter-branch --tree-filter 'rm -f passwords.txt' HEAD
   
   # Better: use BFG Repo Cleaner
   bfg --delete-files passwords.txt
   git reflog expire --expire=now --all
   git gc --prune=now --aggressive

2. Change author information:
   git filter-branch --env-filter '
   if [ "$GIT_COMMITTER_EMAIL" = "old@email.com" ]; then
       export GIT_COMMITTER_EMAIL="new@email.com"
       export GIT_COMMITTER_NAME="New Name"
       export GIT_AUTHOR_EMAIL="new@email.com"
       export GIT_AUTHOR_NAME="New Name"
   fi' HEAD

3. Extract subdirectory:
   git filter-branch --subdirectory-filter subdir HEAD

4. Remove large files:
   git rev-list --objects --all |
     git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' |
     awk '/^blob/ {print substr($0,6)}' |
     sort --numeric-sort --key=2 |
     tail -10

Modern alternative: git filter-repo
  pip3 install git-filter-repo
  git filter-repo --path wanted-file.txt --invert-paths

INFO

# Demo removing sensitive data
cd ~/git-advanced
cat > sensitive-demo.sh << 'DEMO'
#!/bin/bash

# Create repo with sensitive data
mkdir -p /tmp/filter-demo
cd /tmp/filter-demo
git init

echo "public data" > public.txt
git add public.txt
git commit -m "Add public data"

echo "password123" > passwords.txt
git add passwords.txt
git commit -m "Add passwords (OOPS!)"

echo "more public" >> public.txt
git add public.txt
git commit -m "Update public data"

# Remove passwords.txt from history
git filter-branch --force --index-filter \
  'git rm --cached --ignore-unmatch passwords.txt' \
  --prune-empty --tag-name-filter cat -- --all

# Force push (if remote exists)
# git push origin --force --all

echo "passwords.txt removed from history"
DEMO

chmod +x sensitive-demo.sh
echo "Created sensitive-demo.sh"

EOF

chmod +x filter-branch-demo.sh
./filter-branch-demo.sh
```

### 3.2 Worktrees

```bash
cat > worktree-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git Worktrees ==="

cd ~/git-advanced

# Create worktree for different branch
git worktree add ../git-advanced-feature feature/new-work

# List worktrees
git worktree list

# Work in different worktree
echo "Feature work" > ../git-advanced-feature/feature.txt
cd ../git-advanced-feature
git add feature.txt
git commit -m "Work on feature"

# Return to main worktree
cd ~/git-advanced

# Remove worktree
git worktree remove ../git-advanced-feature

cat << 'INFO'

Worktree benefits:
- Work on multiple branches simultaneously
- No need to stash
- Independent working directories
- Shared Git history

Commands:
  git worktree add path branch    # Add worktree
  git worktree list                # List worktrees
  git worktree remove path         # Remove worktree
  git worktree prune               # Clean up refs

INFO

EOF

chmod +x worktree-demo.sh
./worktree-demo.sh
```

## Part 4: Performance Optimization

### 4.1 Repository Maintenance

```bash
cat > git-maintenance.sh << 'EOF'
#!/bin/bash

echo "=== Git Repository Maintenance ==="

cd ~/git-advanced

cat << 'MAINT'
Maintenance operations:

1. Garbage collection:
   git gc                        # Basic GC
   git gc --aggressive           # Deep GC
   git gc --auto                 # Auto GC

2. Verify repository:
   git fsck                      # Check integrity
   git fsck --full               # Full check

3. Optimize repository:
   git repack -a -d              # Repack objects
   git prune                     # Remove unreachable objects

4. Clean working directory:
   git clean -n                  # Dry run
   git clean -fd                 # Remove untracked files/dirs
   git clean -fdx                # Include ignored files

5. Repository size:
   git count-objects -vH         # Show size info

6. Maintenance schedule:
   git maintenance start         # Enable background maintenance
   git maintenance run           # Manual run

MAINT

# Run maintenance
echo "=== Running maintenance ==="
git gc --auto
git count-objects -vH

EOF

chmod +x git-maintenance.sh
./git-maintenance.sh
```

### 4.2 Large File Storage (LFS)

```bash
cat > git-lfs-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git LFS (Large File Storage) ==="

cat << 'INFO'
Git LFS for large binary files:

1. Install Git LFS:
   apt-get install git-lfs
   git lfs install

2. Track large files:
   git lfs track "*.psd"
   git lfs track "*.zip"
   git lfs track "videos/*"

3. View tracked patterns:
   git lfs track
   cat .gitattributes

4. Add and commit:
   git add file.psd
   git commit -m "Add design file"

5. Push LFS objects:
   git lfs push origin main

6. Clone with LFS:
   git clone repo-url
   cd repo
   git lfs pull

7. Migrate existing files:
   git lfs migrate import --include="*.zip"

8. View LFS files:
   git lfs ls-files

Example .gitattributes:
  *.psd filter=lfs diff=lfs merge=lfs -text
  *.ai filter=lfs diff=lfs merge=lfs -text
  *.zip filter=lfs diff=lfs merge=lfs -text

INFO

EOF

chmod +x git-lfs-demo.sh
./git-lfs-demo.sh
```

## Part 5: Custom Workflows

### 5.1 Release Management

```bash
cat > release-workflow.sh << 'EOF'
#!/bin/bash

echo "=== Release Management Workflow ==="

cat > create-release.sh << 'RELEASE'
#!/bin/bash
# Automated release creation

VERSION=$1

if [ -z "$VERSION" ]; then
    echo "Usage: $0 <version>"
    exit 1
fi

# Validate version format
if ! echo "$VERSION" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "ERROR: Version must be in format X.Y.Z"
    exit 1
fi

# Create release branch
git checkout -b "release/v$VERSION" develop

# Update version files
echo "$VERSION" > VERSION
sed -i "s/version = .*/version = '$VERSION'/" setup.py

# Commit version bump
git add VERSION setup.py
git commit -m "Bump version to $VERSION"

# Run tests
if ! ./run-tests.sh; then
    echo "ERROR: Tests failed"
    git checkout develop
    git branch -D "release/v$VERSION"
    exit 1
fi

# Merge to main
git checkout main
git merge --no-ff "release/v$VERSION" -m "Release version $VERSION"

# Tag release
git tag -a "v$VERSION" -m "Release version $VERSION"

# Merge back to develop
git checkout develop
git merge --no-ff "release/v$VERSION" -m "Merge release $VERSION"

# Clean up release branch
git branch -d "release/v$VERSION"

# Push everything
git push origin main develop --tags

echo "Release $VERSION created successfully"
RELEASE

chmod +x create-release.sh
echo "Created create-release.sh"

EOF

chmod +x release-workflow.sh
./release-workflow.sh
```

### 5.2 Automation Scripts

```bash
cat > automation-scripts.sh << 'EOF'
#!/bin/bash

echo "=== Git Automation Scripts ==="

# Cleanup merged branches
cat > cleanup-branches.sh << 'CLEANUP'
#!/bin/bash
# Remove merged branches

git checkout main
git pull

# List merged branches
echo "Merged branches:"
git branch --merged | grep -v "^\* main$" | grep -v "main$"

# Delete merged branches
git branch --merged | grep -v "^\* main$" | grep -v "main$" | xargs -n 1 git branch -d

# Prune remote branches
git fetch --prune
CLEANUP

# Sync all branches
cat > sync-all.sh << 'SYNC'
#!/bin/bash
# Sync all branches with remote

for branch in $(git branch | sed 's/^[* ] //'); do
    echo "Syncing $branch..."
    git checkout "$branch"
    git pull origin "$branch" || echo "Could not sync $branch"
done

git checkout main
SYNC

# Generate changelog
cat > generate-changelog.sh << 'CHANGELOG'
#!/bin/bash
# Generate changelog from git log

LAST_TAG=$(git describe --tags --abbrev=0 2>/dev/null || echo "")

if [ -z "$LAST_TAG" ]; then
    git log --pretty=format:"- %s (%h)" > CHANGELOG.md
else
    echo "Changes since $LAST_TAG:" > CHANGELOG.md
    git log $LAST_TAG..HEAD --pretty=format:"- %s (%h)" >> CHANGELOG.md
fi

echo "Changelog generated"
CHANGELOG

chmod +x cleanup-branches.sh sync-all.sh generate-changelog.sh
echo "Created automation scripts"

EOF

chmod +x automation-scripts.sh
./automation-scripts.sh
```

## Challenge Exercises

### Challenge 1: Custom Hook System

Build comprehensive hook system:

**Task:**
1. Pre-commit: lint, format check
2. Commit-msg: enforce format
3. Pre-push: run tests
4. Post-merge: update dependencies

<details>
<summary>Solution</summary>

```bash
# .git/hooks/pre-commit
#!/bin/bash
eslint . || exit 1
prettier --check . || exit 1

# .git/hooks/commit-msg
#!/bin/bash
grep -qE "^(feat|fix|docs):" "$1" || exit 1

# .git/hooks/pre-push
#!/bin/bash
npm test || exit 1

# .git/hooks/post-merge
#!/bin/bash
npm install
```
</details>

### Challenge 2: Repository Cleanup

Clean up large repository:

**Task:**
1. Find large files
2. Remove from history
3. Gc and repack
4. Reduce size by 50%+

<details>
<summary>Solution</summary>

```bash
# Find large files
git rev-list --objects --all | \
  git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' | \
  awk '/^blob/ {print substr($0,6)}' | sort -k2nr | head -20

# Remove with BFG
bfg --strip-blobs-bigger-than 10M
git reflog expire --expire=now --all
git gc --prune=now --aggressive
```
</details>

### Challenge 3: Monorepo Management

Setup monorepo workflow:

**Task:**
1. Multiple projects in one repo
2. Sparse checkout
3. Submodule alternatives
4. Build only changed projects

<details>
<summary>Solution</summary>

```bash
# Sparse checkout
git sparse-checkout init
git sparse-checkout set project-a project-b

# Detect changes
git diff --name-only HEAD~1 | grep "^project-a/" && \
  echo "Build project-a"
```
</details>

## Verification Checklist

- [ ] Create and use Git hooks
- [ ] Understand Git objects
- [ ] Use reflog for recovery
- [ ] Rewrite history safely
- [ ] Optimize repository
- [ ] Implement custom workflows

## Quick Reference

```bash
# Hooks
.git/hooks/pre-commit
.git/hooks/commit-msg
.git/hooks/pre-push

# Internals
git cat-file -t <hash>
git cat-file -p <hash>
git hash-object file

# Reflog
git reflog
git reset --hard HEAD@{2}

# Maintenance
git gc --aggressive
git fsck
git clean -fdx

# Worktrees
git worktree add path branch
git worktree list
git worktree remove path

# LFS
git lfs track "*.zip"
git lfs ls-files
```

## Cleanup

```bash
cd ~/git-advanced
# Keep for practice or remove
```

## Additional Resources

- Pro Git Book - Git Internals chapter
- Git Hooks Documentation
- Git LFS Guide
- Git Performance best practices

---

**Module Completed!** Continue to [Module 16: Capstone Project](../../16-capstone-project/README.md)
