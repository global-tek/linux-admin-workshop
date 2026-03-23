# Git Cheatsheet

## Initial Configuration

```bash
# Set user information
git config --global user.name "Your Name"
git config --global user.email "your@email.com"

# Set default editor
git config --global core.editor vim

# Set default branch name
git config --global init.defaultBranch main

# Enable color
git config --global color.ui auto

# View configuration
git config --list
git config user.name

# Configuration files
# ~/.gitconfig (global)
# .git/config (repository local)
```

## Creating Repositories

```bash
# Initialize new repository
git init
git init project-name

# Clone existing repository
git clone https://github.com/user/repo.git
git clone https://github.com/user/repo.git new-name
git clone --depth 1 url              # Shallow clone (faster)
```

## Basic Workflow

```bash
# Check status
git status
git status -s                        # Short format

# Add files to staging
git add file.txt                     # Single file
git add .                            # All files
git add *.js                         # Pattern
git add -A                           # All changes
git add -p                           # Interactive staging

# Commit changes
git commit -m "Commit message"
git commit -am "Message"             # Add and commit tracked files
git commit --amend                   # Modify last commit

# View changes
git diff                             # Unstaged changes
git diff --staged                    # Staged changes
git diff HEAD                        # All changes since last commit
git diff branch1 branch2             # Between branches
```

## Branching

```bash
# List branches
git branch                           # Local branches
git branch -r                        # Remote branches
git branch -a                        # All branches

# Create branch
git branch branch-name
git checkout -b branch-name          # Create and switch
git switch -c branch-name            # Modern alternative

# Switch branches
git checkout branch-name
git switch branch-name               # Modern alternative

# Delete branch
git branch -d branch-name            # Safe delete
git branch -D branch-name            # Force delete
git push origin --delete branch-name # Delete remote branch

# Rename branch
git branch -m old-name new-name
git branch -m new-name               # Rename current branch
```

## Merging

```bash
# Merge branch into current
git merge branch-name

# Merge with message
git merge branch-name -m "Merge message"

# Abort merge
git merge --abort

# Squash merge (combine commits)
git merge --squash branch-name
```

## Rebasing

```bash
# Rebase current branch
git rebase main

# Interactive rebase (last 3 commits)
git rebase -i HEAD~3
git rebase -i main

# Continue after resolving conflicts
git rebase --continue

# Abort rebase
git rebase --abort

# Rebase options in interactive mode:
# pick = use commit
# reword = use commit, edit message
# edit = use commit, stop for amending
# squash = combine with previous commit
# fixup = like squash, discard message
# drop = remove commit
```

## Remote Repositories

```bash
# List remotes
git remote
git remote -v                        # Show URLs

# Add remote
git remote add origin url

# Remove remote
git remote remove origin

# Rename remote
git remote rename old-name new-name

# Fetch from remote
git fetch origin
git fetch --all                      # Fetch all remotes

# Pull (fetch + merge)
git pull origin main
git pull --rebase origin main        # Fetch and rebase

# Push to remote
git push origin main
git push -u origin main              # Set upstream
git push --force                     # Force push (dangerous!)
git push --force-with-lease          # Safer force push
```

## Viewing History

```bash
# View commit history
git log
git log --oneline                    # Compact view
git log --graph                      # Graph view
git log --all --decorate --oneline --graph  # Detailed graph
git log -p                           # Show diffs
git log --since="2 weeks ago"
git log --author="Name"
git log --grep="search term"

# Show specific commit
git show commit-hash
git show HEAD                        # Latest commit
git show HEAD~2                      # 2 commits ago

# Show file history
git log --follow file.txt
git log -p file.txt                  # With diffs

# Blame (who changed what)
git blame file.txt
git blame -L 10,20 file.txt         # Specific lines
```

## Undoing Changes

```bash
# Discard unstaged changes
git checkout -- file.txt
git restore file.txt                 # Modern alternative

# Unstage file
git reset HEAD file.txt
git restore --staged file.txt        # Modern alternative

# Undo last commit (keep changes)
git reset --soft HEAD~1

# Undo last commit (discard changes)
git reset --hard HEAD~1

# Revert commit (creates new commit)
git revert commit-hash

# Reset to specific commit
git reset --hard commit-hash         # Discard changes
git reset --soft commit-hash         # Keep changes staged
git reset --mixed commit-hash        # Keep changes unstaged
```

## Stashing

```bash
# Stash current changes
git stash
git stash save "Description"

# List stashes
git stash list

# Apply stash
git stash apply                      # Apply latest
git stash apply stash@{2}           # Apply specific

# Apply and remove
git stash pop

# Drop stash
git stash drop stash@{0}

# Clear all stashes
git stash clear

# Show stash contents
git stash show
git stash show -p                    # With diff
```

## Tags

```bash
# List tags
git tag
git tag -l "v1.*"                   # Pattern match

# Create lightweight tag
git tag v1.0.0

# Create annotated tag
git tag -a v1.0.0 -m "Version 1.0.0"

# Tag specific commit
git tag -a v1.0.0 commit-hash -m "Message"

# Delete tag
git tag -d v1.0.0

# Push tags to remote
git push origin v1.0.0
git push origin --tags              # All tags

# Delete remote tag
git push origin --delete v1.0.0

# Checkout tag
git checkout v1.0.0
```

## Cherry-picking

```bash
# Apply specific commit to current branch
git cherry-pick commit-hash

# Cherry-pick multiple commits
git cherry-pick hash1 hash2 hash3

# Continue after conflict
git cherry-pick --continue

# Abort cherry-pick
git cherry-pick --abort
```

## Searching

```bash
# Search in files
git grep "search term"
git grep -n "search term"           # Show line numbers
git grep -c "search term"           # Count matches

# Search across commits
git rev-list --all | xargs git grep "search term"

# Find commits that changed specific code
git log -S "function_name"
git log -G "regex pattern"
```

## Submodules

```bash
# Add submodule
git submodule add https://github.com/user/repo.git path

# Initialize submodules after clone
git submodule init
git submodule update

# Or do both
git submodule update --init --recursive

# Update submodules
git submodule update --remote

# Remove submodule
git submodule deinit path
git rm path
rm -rf .git/modules/path
```

## Advanced Commands

```bash
# Bisect (binary search for bug)
git bisect start
git bisect bad                       # Current is bad
git bisect good commit-hash         # Mark good commit
# Git checks out commits to test
git bisect good/bad                 # Mark each
git bisect reset                    # When done

# Reflog (recover lost commits)
git reflog
git checkout HEAD@{2}               # Go to specific state

# Clean untracked files
git clean -n                        # Dry run
git clean -f                        # Remove files
git clean -fd                       # Remove files and directories
git clean -fdx                      # Include ignored files

# Archive repository
git archive --format=zip --output=project.zip main
git archive main | gzip > project.tar.gz
```

## .gitignore

```bash
# Create .gitignore file
# Patterns:
*.log                               # All .log files
!important.log                      # Except this one
/build                              # Directory in root
build/                              # Any directory named build
**/logs                             # logs in any subdirectory
*.py[cod]                           # Python compiled files
.env                                # Environment files
node_modules/                       # Dependencies
```

## Git Hooks

```bash
# Hooks location
.git/hooks/

# Common hooks
pre-commit                          # Before commit
prepare-commit-msg                  # Before commit message editor
commit-msg                          # Validate commit message
post-commit                         # After commit
pre-push                            # Before push
post-merge                          # After merge

# Make hook executable
chmod +x .git/hooks/pre-commit

# Example pre-commit hook
#!/bin/sh
# Run tests before commit
npm test
if [ $? -ne 0 ]; then
    echo "Tests failed, commit aborted"
    exit 1
fi
```

## Useful Aliases

```bash
# Add to ~/.gitconfig
[alias]
    st = status
    co = checkout
    br = branch
    ci = commit
    unstage = reset HEAD --
    last = log -1 HEAD
    visual = log --all --decorate --oneline --graph
    amend = commit --amend --no-edit
    undo = reset --soft HEAD~1

# Use alias
git st
git co branch-name
git visual
```

## GitHub Flow

```bash
# 1. Create feature branch
git checkout -b feature-name

# 2. Make changes and commit
git add .
git commit -m "Add feature"

# 3. Push to remote
git push -u origin feature-name

# 4. Create pull request on GitHub
# 5. Review and merge
# 6. Pull latest main
git checkout main
git pull origin main

# 7. Delete feature branch
git branch -d feature-name
git push origin --delete feature-name
```

## GitFlow

```bash
# Main branches
main (or master)                    # Production
develop                             # Integration

# Supporting branches
feature/*                           # New features
release/*                           # Release preparation
hotfix/*                            # Production fixes

# Start feature
git checkout -b feature/login develop

# Finish feature
git checkout develop
git merge --no-ff feature/login
git branch -d feature/login

# Start release
git checkout -b release/1.0.0 develop

# Finish release
git checkout main
git merge --no-ff release/1.0.0
git tag -a 1.0.0
git checkout develop
git merge --no-ff release/1.0.0
git branch -d release/1.0.0
```

## Troubleshooting

```bash
# Resolve merge conflicts
# 1. Edit conflicted files
# 2. Mark as resolved
git add conflicted-file
# 3. Complete merge
git commit

# Undo commit that's already pushed
git revert commit-hash
git push

# Recover deleted branch (if commits exist)
git reflog
git checkout -b recovered-branch commit-hash

# Fix "detached HEAD"
git checkout branch-name
# Or create new branch from current state
git checkout -b new-branch-name

# Large file issues
git filter-branch --tree-filter 'rm -rf path' HEAD
# Or use BFG Repo-Cleaner

# Authentication issues (HTTPS)
git config --global credential.helper cache
git config --global credential.helper 'cache --timeout=3600'
```

## Best Practices

1. **Commit often**, commit early
2. **Write meaningful commit messages**
3. **Keep commits atomic** (one logical change per commit)
4. **Pull before push** to avoid conflicts
5. **Use branches** for features and fixes
6. **Never rewrite public history**
7. **Review changes** before committing (`git diff`)
8. **Use `.gitignore`** to exclude unnecessary files
9. **Tag releases** for easy reference
10. **Keep main/master stable** and deployable

## Commit Message Guidelines

```
<type>: <subject>

<body>

<footer>

Types:
feat: New feature
fix: Bug fix
docs: Documentation
style: Formatting
refactor: Code restructuring
test: Adding tests
chore: Maintenance

Example:
feat: Add user authentication

Implement JWT-based authentication with login and logout functionality.
Includes password hashing and session management.

Closes #123
```

---

**Remember**: Git is powerful but can be dangerous - always review before committing or pushing!
