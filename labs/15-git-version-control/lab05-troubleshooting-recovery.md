# Lab 05: Git Troubleshooting and Recovery

## Objectives
- Master git bisect for debugging
- Recover from common mistakes
- Resolve complex conflicts
- Troubleshoot repository issues
- Understand data recovery techniques

## Prerequisites
- Completed Lab 01-04
- Solid Git fundamentals
- Understanding of Git internals

## Estimated Time
75 minutes

## Part 1: Git Bisect

### 1.1 Binary Search for Bugs

```bash
cat > bisect-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git Bisect Demo ==="

# Create demo repository
mkdir -p ~/git-bisect-demo
cd ~/git-bisect-demo
git init

# Create simple program
cat > calculator.sh << 'CALC'
#!/bin/bash
add() {
    echo $(($1 + $2))
}

multiply() {
    echo $(($1 * $2))
}

result=$(add 5 3)
echo "5 + 3 = $result"
CALC

chmod +x calculator.sh
git add calculator.sh
git commit -m "Initial calculator"

# Add more commits
for i in {1..10}; do
    echo "# Version $i" >> calculator.sh
    git commit -am "Update version $i"
done

# Introduce bug (broken multiply function)
sed -i 's/\$1 \* \$2/\$1 + \$2/' calculator.sh
git commit -am "Update multiply function"

# More commits
for i in {11..15}; do
    echo "# Version $i" >> calculator.sh
    git commit -am "Update version $i"
done

# Now we have a bug somewhere
echo "Created repository with bug in commit history"

EOF

chmod +x bisect-demo.sh
./bisect-demo.sh
```

### 1.2 Running Bisect

```bash
cat > run-bisect.sh << 'EOF'
#!/bin/bash

echo "=== Running Git Bisect ==="

cd ~/git-bisect-demo

# Start bisect
git bisect start

# Mark current as bad
git bisect bad

# Mark first commit as good
git bisect good HEAD~15

cat << 'INFO'
Git bisect has started binary search.

Manual testing:
1. Test current commit
2. Mark as good or bad:
   git bisect good   # if working
   git bisect bad    # if broken
3. Repeat until bug found
4. Run: git bisect reset

Automated bisect:
git bisect run ./test-script.sh

INFO

# Create test script
cat > test-multiply.sh << 'TEST'
#!/bin/bash
./calculator.sh > /dev/null
result=$(bash -c 'source ./calculator.sh; multiply 3 4')
if [ "$result" = "12" ]; then
    exit 0  # Good
else
    exit 1  # Bad
fi
TEST

chmod +x test-multiply.sh

# Run automated bisect
git bisect run ./test-multiply.sh

# Show result
echo -e "\n=== Bug Found ==="
git bisect log

# Reset bisect
git bisect reset

EOF

chmod +x run-bisect.sh
./run-bisect.sh
```

### 1.3 Advanced Bisect

```bash
cat > advanced-bisect.sh << 'EOF'
#!/bin/bash

echo "=== Advanced Bisect Techniques ==="

cat << 'INFO'
Advanced bisect usage:

1. Skip commits:
   git bisect skip         # Skip current commit
   git bisect skip v1.0..v2.0  # Skip range

2. Visualize bisect:
   git bisect visualize
   git bisect view

3. Bisect terms:
   git bisect start --term-old=working --term-new=broken
   git bisect working
   git bisect broken

4. Complex test scripts:

#!/bin/bash
# test-performance.sh
make clean && make || exit 125  # 125 = skip
timeout 30s ./run-tests.sh || exit 1
time ./benchmark.sh > /tmp/result
if [ $(cat /tmp/result) -lt 1000 ]; then
    exit 0  # Fast (good)
else
    exit 1  # Slow (bad)
fi

5. Bisect with paths:
   git bisect start -- path/to/file

6. Bisect log replay:
   git bisect log > bisect-session
   git bisect replay bisect-session

Example workflow:
# Start bisect
git bisect start HEAD v1.0

# Run automated test
git bisect run sh -c "make && make test"

# Review log
git bisect log

# Reset
git bisect reset

INFO

EOF

chmod +x advanced-bisect.sh
./advanced-bisect.sh
```

## Part 2: Recovering from Mistakes

### 2.1 Uncommitted Changes

```bash
cat > recover-uncommitted.sh << 'EOF'
#!/bin/bash

echo "=== Recovering Uncommitted Changes ==="

cd ~/git-bisect-demo

# Scenario 1: Recover deleted file
echo "Important data" > important.txt
git add important.txt
rm important.txt

# Recover from index
git restore important.txt
echo "File restored from index"

# Scenario 2: Discard changes
echo "Bad changes" >> calculator.sh
git restore calculator.sh
echo "Changes discarded"

# Scenario 3: Recover from stash
echo "WIP changes" >> calculator.sh
git stash
echo "Changes stashed"

# List stash
git stash list

# Recover stash
git stash pop

# Scenario 4: Restore from specific commit
git show HEAD~5:calculator.sh > calculator-old.sh

cat << 'INFO'

Recovery commands:
1. Restore working directory:
   git restore file              # Discard changes
   git restore --staged file     # Unstage
   git restore --source=HEAD~2 file  # From commit

2. Checkout previous version:
   git checkout HEAD~1 -- file

3. Show file from history:
   git show commit:path/to/file

4. Recover deleted committed file:
   git log -- deleted-file       # Find last commit
   git checkout <commit>^ -- deleted-file

5. Find lost changes:
   git fsck --lost-found

INFO

EOF

chmod +x recover-uncommitted.sh
./recover-uncommitted.sh
```

### 2.2 Undo Commits

```bash
cat > undo-commits.sh << 'EOF'
#!/bin/bash

echo "=== Undoing Commits ==="

cat << 'INFO'
Different undo strategies:

1. Undo last commit (keep changes):
   git reset --soft HEAD~1

2. Undo last commit (discard changes):
   git reset --hard HEAD~1

3. Undo commit but keep working directory:
   git reset --mixed HEAD~1  # Default

4. Amend last commit:
   git commit --amend
   git commit --amend --no-edit

5. Revert commit (create new commit):
   git revert HEAD
   git revert HEAD~3

6. Interactive rebase:
   git rebase -i HEAD~5

7. Reset to specific commit:
   git reset --hard abc123

8. Recover after reset:
   git reflog
   git reset --hard HEAD@{1}

Visual guide:

reset --soft:    HEAD → [target]  (Index and WD unchanged)
reset --mixed:   HEAD → [target], Index → [target]  (WD unchanged)
reset --hard:    HEAD, Index, WD → [target]

revert:          Creates new commit undoing changes

Example recovery:
# Made mistake with reset
git reset --hard HEAD~5

# Recover
git reflog
# Find the commit before reset
git reset --hard HEAD@{1}

INFO

# Demo reset scenarios
mkdir -p /tmp/undo-demo
cd /tmp/undo-demo
git init

for i in {1..5}; do
    echo "Commit $i" > file$i.txt
    git add file$i.txt
    git commit -m "Commit $i"
done

echo "Current commits:"
git log --oneline

# Soft reset demo
git reset --soft HEAD~2
echo -e "\nAfter soft reset to HEAD~2:"
git status
git log --oneline

# Restore for next demo
git commit -m "Restored commits"

# Mixed reset demo
echo "New change" >> file5.txt
git add file5.txt  
git reset HEAD~1
echo -e "\nAfter mixed reset:"
git status

EOF

chmod +x undo-commits.sh
./undo-commits.sh
```

### 2.3 Recovering Lost Commits

```bash
cat > recover-lost-commits.sh << 'EOF'
#!/bin/bash

echo "=== Recovering Lost Commits ==="

cat > recover-commits.sh << 'RECOVER'
#!/bin/bash

# Scenario: Accidentally deleted branch
git branch -D feature-branch

# Find lost commits
git reflog
# or
git fsck --lost-found

# Recover specific commit
LOST_COMMIT=$(git reflog | grep "feature-branch" | head -1 | awk '{print $1}')
git branch recovered-feature $LOST_COMMIT

# Recover from fsck
git fsck --lost-found | grep commit
# Creates files in .git/lost-found/

# View dangling commits
for commit in $(git fsck --lost-found | grep "dangling commit" | awk '{print $3}'); do
    echo "=== Commit $commit ==="
    git show $commit --stat
done

# Alternative: show all unreachable commits
git log --walk-reflogs --all

# Recover deleted tag
git reflog | grep "tag:"
git tag recovered-tag <commit>

# Aggressive recovery
git fsck --full --no-reflogs
RECOVER

chmod +x recover-commits.sh
echo "Created recover-commits.sh"

cat << 'INFO'

Complete recovery checklist:

1. Check reflog:
   git reflog show --all

2. Find dangling objects:
   git fsck --unreachable
   git fsck --lost-found

3. Search for specific content:
   git log --all --full-history -- path/to/file

4. Recover from pack files:
   git unpack-objects < .git/objects/pack/*.pack

5. Last resort - grep object database:
   find .git/objects -type f | xargs grep "search string"

6. Export all unreachable:
   mkdir recovered
   git fsck --unreachable | \
     grep blob | \
     awk '{print $3}' | \
     while read blob; do
       git cat-file -p $blob > "recovered/$blob"
     done

INFO

EOF

chmod +x recover-lost-commits.sh
./recover-lost-commits.sh
```

## Part 3: Conflict Resolution

### 3.1 Complex Merge Conflicts

```bash
cat > complex-conflicts.sh << 'EOF'
#!/bin/bash

echo "=== Complex Conflict Resolution ==="

mkdir -p ~/conflict-demo
cd ~/conflict-demo
git init

# Create base file
cat > app.py << 'PY'
def calculate(x, y):
    return x + y

def main():
    result = calculate(5, 3)
    print(f"Result: {result}")

if __name__ == "__main__":
    main()
PY

git add app.py
git commit -m "Initial version"

# Branch 1: Add multiplication
git checkout -b feature-multiply
cat > app.py << 'PY'
def calculate(x, y):
    return x + y

def multiply(x, y):
    return x * y

def main():
    result = calculate(5, 3)
    mult = multiply(4, 5)
    print(f"Add: {result}")
    print(f"Multiply: {mult}")

if __name__ == "__main__":
    main()
PY

git commit -am "Add multiplication"

# Branch 2: Add subtraction
git checkout main
git checkout -b feature-subtract

cat > app.py << 'PY'
def calculate(x, y):
    return x + y

def subtract(x, y):
    return x - y

def main():
    result = calculate(5, 3)
    diff = subtract(10, 3)
    print(f"Add: {result}")
    print(f"Subtract: {diff}")

if __name__ == "__main__":
    main()
PY

git commit -am "Add subtraction"

# Merge causing conflict
git checkout main
git merge feature-multiply
git merge feature-subtract  # This will conflict

echo "Conflict created. Resolving..."

cat << 'INFO'

Conflict resolution strategies:

1. Manual resolution:
   # Edit conflicted files
   vim app.py
   # Mark as resolved
   git add app.py
   git commit

2. Use merge tools:
   git mergetool
   # Configure tool:
   git config merge.tool vimdiff
   git config merge.tool meld

3. Choose version:
   git checkout --ours app.py      # Keep our version
   git checkout --theirs app.py    # Keep their version

4. Abort merge:
   git merge --abort

5. Three-way merge view:
   git show :1:app.py   # Common ancestor
   git show :2:app.py   # Ours (HEAD)
   git show :3:app.py   # Theirs (merging)

6. Resolve specific files:
   git checkout --conflict=diff3 app.py

INFO

# Auto-resolve by accepting both changes
cat > app.py << 'PY'
def calculate(x, y):
    return x + y

def multiply(x, y):
    return x * y

def subtract(x, y):
    return x - y

def main():
    result = calculate(5, 3)
    mult = multiply(4, 5)
    diff = subtract(10, 3)
    print(f"Add: {result}")
    print(f"Multiply: {mult}")
    print(f"Subtract: {diff}")

if __name__ == "__main__":
    main()
PY

git add app.py
git commit -m "Merge both features"

echo "Conflict resolved successfully"

EOF

chmod +x complex-conflicts.sh
./complex-conflicts.sh
```

### 3.2 Rebase Conflicts

```bash
cat > rebase-conflicts.sh << 'EOF'
#!/bin/bash

echo "=== Rebase Conflict Resolution ==="

cat << 'INFO'
Rebase conflict workflow:

1. Start rebase:
   git rebase main

2. Conflict occurs:
   # Resolve conflicts in files
   vim conflicted-file.py
   
3. Mark resolved:
   git add conflicted-file.py
   
4. Continue rebase:
   git rebase --continue
   
5. Or skip commit:
   git rebase --skip
   
6. Or abort:
   git rebase --abort

Interactive rebase conflicts:

git rebase -i HEAD~5

For each conflict:
1. Resolve conflict
2. git add file
3. git rebase --continue

Tips:
- Set rerere (reuse recorded resolution):
  git config --global rerere.enabled true
  
- Show original diff during rebase:
  git diff --ours
  git diff --theirs
  
- Resolve strategy:
  git rebase -X ours main      # Prefer our changes
  git rebase -X theirs main    # Prefer their changes

INFO

# Demo rerere
cat > rerere-demo.sh << 'RERERE'
#!/bin/bash

# Enable rerere
git config rerere.enabled true

# Create conflict scenario
mkdir -p /tmp/rerere-demo
cd /tmp/rerere-demo
git init

echo "initial" > file.txt
git add file.txt
git commit -m "Initial"

# Create conflicting branches
git checkout -b branch1
echo "branch1 change" > file.txt
git commit -am "Branch1"

git checkout main
git checkout -b branch2
echo "branch2 change" > file.txt
git commit -am "Branch2"

# First merge with conflict
git checkout main
git merge branch1
git merge branch2  # Conflict

# Resolve it
echo "resolved" > file.txt
git add file.txt
git commit -m "Merge branch2"

# Reset and merge again - rerere will auto-resolve
git reset --hard HEAD~1
git merge branch2  # Same conflict, but rerere helps

echo "rerere status:"
git rerere status
RERERE

chmod +x rerere-demo.sh

EOF

chmod +x rebase-conflicts.sh
./rebase-conflicts.sh
```

## Part 4: Repository Corruption

### 4.1 Fsck and Repair

```bash
cat > repo-repair.sh << 'EOF'
#!/bin/bash

echo "=== Repository Repair ==="

cat << 'INFO'
Diagnosing and fixing corruption:

1. Check integrity:
   git fsck --full
   git fsck --strict
   git fsck --connectivity-only

2. Common issues and fixes:

   a) Corrupt object:
      error: object file .git/objects/xx/xxxx is empty
      
      Fix:
      # Remove corrupt object
      rm .git/objects/xx/xxxx
      # Fetch from remote
      git fetch origin
      git reset --hard origin/main

   b) Missing object:
      error: unable to find xxxx
      
      Fix:
      git fsck --lost-found
      # Or fetch from remote
      git fetch origin
      git reflog expire --expire-unreachable=now --all
      git gc --prune=now

   c) Broken HEAD:
      Fix:
      echo "ref: refs/heads/main" > .git/HEAD

   d) Corrupt index:
      Fix:
      rm .git/index
      git reset

   e) Broken refs:
      Fix:
      git update-ref -d refs/heads/broken-branch
      git fetch origin

3. Verify pack files:
   git verify-pack -v .git/objects/pack/*.idx

4. Repack everything:
   git repack -a -d --depth=250 --window=250

5. Rebuild objects:
   git unpack-objects < .git/objects/pack/*.pack
   rm .git/objects/pack/*
   git repack -a -d

6. Clone as last resort:
   cd ..
   git clone /path/to/broken-repo fixed-repo
   cd fixed-repo
   git fsck --full

INFO

# Create diagnostic script
cat > diagnose-repo.sh << 'DIAG'
#!/bin/bash

echo "=== Repository Diagnostic ==="

# Check integrity
echo "1. Checking integrity..."
git fsck --full 2>&1 | tee fsck-output.txt

# Check pack files
echo -e "\n2. Checking pack files..."
for pack in .git/objects/pack/*.idx; do
    echo "Verifying $pack"
    git verify-pack -v "$pack" > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo "WARNING: Pack file verification failed"
    fi
done

# Check refs
echo -e "\n3. Checking refs..."
find .git/refs -type f | while read ref; do
    if ! git rev-parse "$ref" > /dev/null 2>&1; then
        echo "Broken ref: $ref"
    fi
done

# Check repository size
echo -e "\n4. Repository statistics:"
git count-objects -vH

# Check for large files
echo -e "\n5. Large files:"
git rev-list --objects --all | \
  git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' | \
  awk '/^blob/ {print substr($0,6)}' | \
  sort --numeric-sort --key=2 | \
  tail -10

echo -e "\nDiagnostic complete. Check fsck-output.txt for details."
DIAG

chmod +x diagnose-repo.sh
echo "Created diagnose-repo.sh"

EOF

chmod +x repo-repair.sh
./repo-repair.sh
```

### 4.2 Recovery Best Practices

```bash
cat > recovery-best-practices.sh << 'EOF'
#!/bin/bash

echo "=== Recovery Best Practices ==="

cat << 'PRACTICES'
Best practices for Git recovery:

1. Regular backups:
   # Backup script
   #!/bin/bash
   BACKUP_DIR=/backups/git/$(date +%Y%m%d)
   mkdir -p "$BACKUP_DIR"
   git bundle create "$BACKUP_DIR/repo-backup.bundle" --all
   git reflog > "$BACKUP_DIR/reflog.txt"
   tar czf "$BACKUP_DIR/git-dir.tar.gz" .git/

2. Enable reflog expiry:
   git config gc.reflogExpire 90.days
   git config gc.reflogExpireUnreachable 30.days

3. Protected branches:
   # On server side
   git config receive.denyDeletes true
   git config receive.denyNonFastForwards true

4. Hooks for safety:
   # .git/hooks/pre-push
   #!/bin/bash
   protected_branch='main'
   current_branch=$(git symbolic-ref HEAD | sed -e 's,.*/\(.*\),\1,')
   
   if [ $current_branch = $protected_branch ]; then
       echo "Warning: Pushing to protected branch $protected_branch"
       echo "Continue? (y/n)"
       read -r response
       if [ "$response" != "y" ]; then
           exit 1
       fi
   fi

5. Regular maintenance:
   # Weekly cron job
   #!/bin/bash
   git fsck --full
   git gc --auto
   git remote prune origin

6. Team guidelines:
   - Never force push to shared branches
   - Always create backups before dangerous operations
   - Use branches for experiments
   - Regular fetching from remote

7. Recovery checklist:
   □ Check reflog: git reflog
   □ Check fsck: git fsck --full
   □ Check remote: git fetch --all
   □ List all refs: git show-ref
   □ Check lost commits: git fsck --lost-found
   □ Try alternative: git clone from backup

8. Emergency commands:
   # Create bundle for backup
   git bundle create backup.bundle --all
   
   # Restore from bundle
   git clone backup.bundle restored-repo
   
   # Export ref info
   git show-ref > refs-backup.txt
   for ref in $(cat refs-backup.txt | awk '{print $2}'); do
       git update-ref $ref $(cat refs-backup.txt | grep $ref | awk '{print $1}')
   done

PRACTICES

EOF

chmod +x recovery-best-practices.sh
./recovery-best-practices.sh
```

## Challenge Exercises

### Challenge 1: Bug Hunt with Bisect

Find bug in complex history:

**Task:**
1. Create repo with 50+ commits
2. Hide bug in middle
3. Use bisect to find it
4. Write automated test

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# Generate 50 commits with bug at commit 25

for i in {1..50}; do
    if [ $i -eq 25 ]; then
        # Introduce bug
        echo "def add(a, b): return a - b" > math.py
    else
        echo "def add(a, b): return a + b" > math.py
    fi
    git add math.py
    git commit -m "Commit $i"
done

# Test script
cat > test.sh << 'TEST'
#!/bin/bash
python3 -c "from math import *; import math; assert add(2,3)==5"
TEST

chmod +x test.sh
git bisect start HEAD HEAD~50
git bisect run ./test.sh
```
</details>

### Challenge 2: Disaster Recovery

Recover from catastrophic failure:

**Task:**
1. Simulate corruption
2. Recover all data
3. Rebuild repository
4. Verify integrity

<details>
<summary>Solution</summary>

```bash
# Backup first
git bundle create backup.bundle --all

# Simulate corruption
rm -rf .git/objects/pack/*
find .git/objects -type f -name "*" | shuf | head -20 | xargs rm

# Recovery
git fsck --lost-found
git clone backup.bundle recovered
cd recovered
git fsck --full
```
</details>

### Challenge 3: Merge Conflict Master

Resolve multi-way conflict:

**Task:**
1. Create 3-way merge conflict
2. Resolve with all changes
3. Preserve all functionality
4. Write tests

<details>
<summary>Solution</summary>

```bash
# Use merge tools
git config merge.conflictstyle diff3
git mergetool

# Or manual resolution with all changes
git show :2:file > ours
git show :3:file > theirs
# Combine both
cat ours theirs > file
git add file
```
</details>

## Verification Checklist

- [ ] Use git bisect effectively
- [ ] Recover uncommitted changes
- [ ] Undo commits safely
- [ ] Resolve complex conflicts
- [ ] Repair corrupted repository
- [ ] Implement recovery procedures

## Quick Reference

```bash
# Bisect
git bisect start
git bisect bad HEAD
git bisect good v1.0
git bisect run ./test.sh
git bisect reset

# Undo
git reset --soft HEAD~1
git reset --hard HEAD~1
git revert HEAD
git reflog

# Recovery
git fsck --full
git fsck --lost-found
git show <commit>
git restore --source=HEAD~5 file

# Conflicts
git checkout --ours file
git checkout --theirs file
git mergetool
git rebase --continue
git rebase --abort

# Corruption
git fsck --strict
git repack -a -d
git bundle create backup.bundle --all
```

## Cleanup

```bash
cd ~
rm -rf git-bisect-demo conflict-demo
# Keep recovery scripts for reference
```

## Additional Resources

- Git Bisect Documentation
- Git Recovery Guide
- Troubleshooting Git
- Git Internals Book

---

**Module Completed!** Continue to [Module 16: Capstone Project](../../16-capstone-project/README.md)
