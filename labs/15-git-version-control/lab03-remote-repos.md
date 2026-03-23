# Lab 03: Remote Repositories and Collaboration

## Objectives
- Work with remote repositories
- Push and pull changes
- Manage remote branches
- Collaborate with teams
- Handle pull requests

## Prerequisites
- Completed Lab 01-02
- GitHub/GitLab account
- SSH keys configured

## Estimated Time
60 minutes

## Part 1: Remote Repository Setup

### 1.1 Connecting to Remote

```bash
# Create local repository
mkdir -p ~/git-remote
cd ~/git-remote
git init

# Create initial content
cat > README.md << 'EOF'
# Remote Repository Practice

Learning to work with remote Git repositories.
EOF

git add README.md
git commit -m "Initial commit"

# Add remote repository
# Replace with your actual repository URL
git remote add origin git@github.com:username/repo.git

# Or for HTTPS:
# git remote add origin https://github.com/username/repo.git

# View remotes
git remote -v

# Rename remote
git remote rename origin upstream

# Remove remote
git remote remove upstream

# Add it back
git remote add origin git@github.com:username/repo.git
```

### 1.2 SSH Keys Setup

```bash
cat > setup-ssh-keys.sh << 'EOF'
#!/bin/bash

echo "=== SSH Keys Setup for Git ==="

# Check for existing keys
if [ -f ~/.ssh/id_ed25519.pub ];then
    echo "SSH key already exists:"
    cat ~/.ssh/id_ed25519.pub
else
    echo "Generating new SSH key..."
    ssh-keygen -t ed25519 -C "your_email@example.com"
fi

# Start ssh-agent
eval "$(ssh-agent -s)"

# Add key to agent
ssh-add ~/.ssh/id_ed25519

# Display public key
echo -e "\n=== Your Public SSH Key ==="
cat ~/.ssh/id_ed25519.pub

echo -e "\n=== Next Steps ==="
echo "1. Copy the public key above"
echo "2. Go to GitHub/GitLab Settings → SSH Keys"
echo "3. Add the key"
echo "4. Test: ssh -T git@github.com"

EOF

chmod +x setup-ssh-keys.sh
./setup-ssh-keys.sh
```

## Part 2: Push and Pull Operations

### 2.1 Pushing Changes

```bash
cat > push-demo.sh << 'EOF'
#!/bin/bash

echo "=== Pushing to Remote ==="

cd ~/git-remote

# Make some changes
echo "New content" >> file.txt
git add file.txt
git commit -m "Add new content"

# Push to remote
echo "Push to remote:"
echo "  git push origin main"

# Push all branches
echo "  git push --all origin"

# Push tags
echo "  git push --tags"

# Force push (use carefully!)
echo "  git push --force origin main"

# Set upstream and push
echo "  git push -u origin main"
echo "  (then just: git push)"

EOF

chmod +x push-demo.sh
./push-demo.sh
```

### 2.2 Pulling Changes

```bash
cat > pull-demo.sh << 'EOF'
#!/bin/bash

echo "=== Pulling from Remote ==="

cd ~/git-remote

# Fetch changes without merging
echo "1. Fetch only:"
echo "  git fetch origin"

# Pull changes (fetch + merge)
echo -e "\n2. Pull (fetch + merge):"
echo "  git pull origin main"

# Pull with rebase
echo -e "\n3. Pull with rebase:"
echo "  git pull --rebase origin main"

# Pull all branches
echo -e "\n4. Pull all:"
echo "  git pull --all"

# View what would be pulled
echo -e "\n5. Check before pulling:"
echo "  git fetch origin"
echo "  git log HEAD..origin/main"
echo "  git diff HEAD origin/main"

EOF

chmod +x pull-demo.sh
./pull-demo.sh
```

## Part 3: Remote Branches

### 3.1 Working with Remote Branches

```bash
cat > remote-branches.sh << 'EOF'
#!/bin/bash

echo "=== Remote Branch Operations ==="

cd ~/git-remote

# List remote branches
echo "1. List remote branches:"
echo "  git branch -r"

# List all branches
echo -e "\n2. List all (local + remote):"
echo "  git branch -a"

# Create and push branch
git checkout -b feature/new-feature
echo "Feature work" > feature.txt
git add feature.txt
git commit -m "Add feature"

echo -e "\n3. Push new branch:"
echo "  git push -u origin feature/new-feature"

# Track remote branch
echo -e "\n4. Track remote branch:"
echo "  git checkout -b local-name origin/remote-branch"
echo "  or:"
echo "  git checkout --track origin/remote-branch"

# Delete remote branch
echo -e "\n5. Delete remote branch:"
echo "  git push origin --delete feature/old-feature"

# Prune deleted remote branches
echo -e "\n6. Clean up remote tracking:"
echo "  git fetch --prune"
echo "  git remote prune origin"

EOF

chmod +x remote-branches.sh
./remote-branches.sh
```

### 3.2 Syncing Forks

```bash
cat > sync-fork.sh << 'EOF'
#!/bin/bash

echo "=== Syncing Forked Repository ==="

cat << 'INFO'
Workflow for maintaining a fork:

1. Add upstream remote:
   git remote add upstream git@github.com:original/repo.git

2. Fetch upstream changes:
   git fetch upstream

3. Merge upstream into your fork:
   git checkout main
   git merge upstream/main

4. Push to your fork:
   git push origin main

5. Create feature branch:
   git checkout -b feature/my-feature upstream/main

6. Work and push:
   git push -u origin feature/my-feature

7. Create pull request on GitHub

8. After PR merged, sync again:
   git fetch upstream
   git checkout main
   git merge upstream/main
   git push origin main
   git branch -d feature/my-feature

INFO

# Create sync script
cat > sync-upstream.sh << 'SYNC'
#!/bin/bash

echo "Syncing with upstream..."

git fetch upstream
git checkout main
git merge upstream/main
git push origin main

echo "Sync complete"
SYNC

chmod +x sync-upstream.sh
echo "Created sync-upstream.sh"

EOF

chmod +x sync-fork.sh
./sync-fork.sh
```

## Part 4: Collaboration Workflows

### 4.1 Pull Request Workflow

```bash
cat > pr-workflow.sh << 'EOF'
#!/bin/bash

echo "=== Pull Request Workflow ==="

cat << 'WORKFLOW'
Standard PR Workflow:

1. Fork repository on GitHub

2. Clone your fork:
   git clone git@github.com:your-username/repo.git
   cd repo

3. Add upstream:
   git remote add upstream git@github.com:original/repo.git

4. Create feature branch:
   git checkout -b feature/my-contribution

5. Make changes and commit:
   git add .
   git commit -m "Descriptive message"

6. Keep updated with upstream:
   git fetch upstream
   git rebase upstream/main

7. Push to your fork:
   git push -u origin feature/my-contribution

8. Create pull request on GitHub:
   - Go to your fork on GitHub
   - Click "Pull Request"
   - Select your branch
   - Fill in description
   - Submit

9. Respond to review comments:
   # Make changes
   git add .
   git commit -m "Address review comments"
   git push origin feature/my-contribution

10. After merge, clean up:
    git checkout main
    git pull upstream main
    git push origin main
    git branch -d feature/my-contribution

WORKFLOW

EOF

chmod +x pr-workflow.sh
./pr-workflow.sh
```

### 4.2 Code Review Process

```bash
cat > code-review.sh << 'EOF'
#!/bin/bash

echo "=== Code Review Process ==="

cat << 'REVIEW'
Reviewing Pull Requests:

1. Fetch PR locally:
   git fetch origin pull/123/head:pr-123
   git checkout pr-123

2. Test changes:
   # Run tests, check functionality

3. Review code:
   git log --oneline origin/main..pr-123
   git diff origin/main..pr-123

4. Leave feedback on GitHub

5. If approved, merge:
   git checkout main
   git merge --no-ff pr-123
   git push origin main

Merge Strategies:
- Merge commit: Preserves history
- Squash: Clean single commit
- Rebase: Linear history

REVIEW

EOF

chmod  +x code-review.sh
./code-review.sh
```

## Part 5: Advanced Remote Operations

### 5.1 Working with Multiple Remotes

```bash
cat > multiple-remotes.sh << 'EOF'
#!/bin/bash

echo "=== Multiple Remotes ==="

cat << 'INFO'
Managing multiple remotes:

1. Add multiple remotes:
   git remote add origin git@github.com:user/repo.git
   git remote add gitlab git@gitlab.com:user/repo.git
   git remote add backup git@backup-server:repo.git

2. Push to multiple remotes:
   git push origin main
   git push gitlab main
   git push backup main

3. Create alias for pushing to all:
   git remote add all git@github.com:user/repo.git
   git remote set-url --add --push all git@github.com:user/repo.git
   git remote set-url --add --push all git@gitlab.com:user/repo.git
   
   # Now:
   git push all main

4. Pull from specific remote:
   git pull origin main
   git pull gitlab main

5. View all remotes:
   git remote -v

INFO

EOF

chmod +x multiple-remotes.sh
./multiple-remotes.sh
```

### 5.2 Submodules

```bash
cat > submodules-demo.sh << 'EOF'
#!/bin/bash

echo "=== Git Submodules ==="

cat << 'INFO'
Using submodules for dependencies:

1. Add submodule:
   git submodule add git@github.com:user/lib.git libs/lib

2. Clone repository with submodules:
   git clone --recurse-submodules git@github.com:user/repo.git
   
   # Or after cloning:
   git submodule init
   git submodule update

3. Update submodules:
   git submodule update --remote

4. Work in submodule:
   cd libs/lib
   git checkout main
   # Make changes
   git add .
   git commit -m "Update library"
   git push
   cd ../..
   git add libs/lib
   git commit -m "Update submodule reference"

5. Remove submodule:
   git submodule deinit libs/lib
   git rm libs/lib
   rm -rf .git/modules/libs/lib

INFO

EOF

chmod +x submodules-demo.sh
./submodules-demo.sh
```

## Challenge Exercises

### Challenge 1: Contribute to Open Source

Make first open source contribution:

**Task:**
1. Find project on GitHub
2. Fork repository
3. Create feature branch
4. Make improvement
5. Submit pull request

<details>
<summary>Solution</summary>

```bash
# Fork on GitHub UI
git clone git@github.com:your-username/project.git
cd project
git remote add upstream git@github.com:original/project.git
git checkout -b fix/typo
# Fix typo
git commit -am "Fix typo in README"
git push -u origin fix/typo
# Create PR on GitHub
```
</details>

### Challenge 2: Team Collaboration

Simulate team workflow:

**Task:**
1. Create shared repository
2. Add collaborators
3. Work on separate features
4. Review each other's PRs
5. Merge collaboratively

<details>
<summary>Solution</summary>

```bash
# Person A:
git checkout -b feature/a
# Work and push
git push -u origin feature/a
# Create PR

# Person B:
git checkout -b feature/b
# Work and push
git push -u origin feature/b
# Create PR

# Review each other's code
# Merge after approval
```
</details>

### Challenge 3: Maintain a Fork

Keep fork synchronized:

**Task:**
1. Fork popular repository
2. Setup upstream
3. Make local changes
4. Sync with upstream
5. Handle conflicts

<details>
<summary>Solution</summary>

```bash
git remote add upstream git@github.com:original/repo.git
git fetch upstream
git checkout main
git merge upstream/main
# Resolve conflicts if any
git push origin main
```
</details>

## Verification Checklist

- [ ] Setup SSH keys for Git
- [ ] Connect to remote repository
- [ ] Push and pull changes
- [ ] Work with remote branches
- [ ] Create pull request
- [ ] Review code
- [ ] Sync forked repository

## Quick Reference

```bash
# Remotes
git remote add name url
git remote -v
git remote remove name

# Push/Pull
git push origin branch
git push -u origin branch
git pull origin branch
git pull --rebase

# Remote Branches
git push -u origin branch
git push origin --delete branch
git checkout --track origin/branch
git fetch --prune

# Submodules
git submodule add url path
git submodule update --init
git submodule update --remote
```

## Cleanup

```bash
cd ~/git-remote
# Keep for remote practice
```

## Additional Resources

- GitHub Guides: https://guides.github.com/
- GitLab Documentation: https://docs.gitlab.com/
- Pull Request Best Practices
- Git Remote Documentation

---

**Next Lab:** [Lab 04: Git Workflows](lab04-git-workflows.md)
