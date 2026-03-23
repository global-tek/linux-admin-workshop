# Lab 05: Advanced Scripting Techniques

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn advanced shell scripting techniques including error handling, debugging, signal trapping, script options parsing, and best practices for writing robust, maintainable scripts.

## Prerequisites  
- Completion of Labs 01-04
- Strong understanding of functions, arrays, and control flow
- Familiarity with exit codes and signals

## Part 1: Error Handling

### 1.1 Exit on Error

```bash
cat > error-handling.sh << 'EOF'
#!/bin/bash

# Default behavior: script continues after errors
echo "Without set -e:"
ls /nonexistent 2>/dev/null
echo "Script continues after error"
echo ""

# Exit immediately on error
echo "With set -e:"
set -e
echo "Before error..."
# ls /nonexistent  # Uncomment: script would exit here
echo "After error (won't print if error occurs)"

# Turn off exit-on-error
set +e
ls /nonexistent 2>/dev/null
echo "Script continues (set +e)"
EOF

chmod +x error-handling.sh
./error-handling.sh
```

**Question:** When should you use `set -e` and when shouldn't you?

### 1.2 Error Detection and Handling

```bash
cat > check-errors.sh << 'EOF'
#!/bin/bash

# Check command success
create_directory() {
    local dir=$1
    
    if mkdir "$dir" 2>/dev/null; then
        echo "✓ Created: $dir"
        return 0
    else
        echo "✗ Failed to create: $dir"
        return 1
    fi
}

# Test the function
create_directory "/tmp/test-dir-$$"
create_directory "/tmp/test-dir-$$"  # Will fail (already exists)

# Cleanup
rmdir "/tmp/test-dir-$$"

# Using || for error handling
echo ""
echo "Using || operator:"
mkdir "/tmp/another-test-$$" || {
    echo "Failed to create directory"
    exit 1
}

echo "Directory created successfully"
rmdir "/tmp/another-test-$$"

# Using && for success chains
echo ""
echo "Chaining commands:"
mkdir "/tmp/chain-test-$$" && \
    cd "/tmp/chain-test-$$" && \
    touch file.txt && \
    echo "All commands succeeded" || \
    echo "One or more commands failed"

cd - > /dev/null
rm -rf "/tmp/chain-test-$$"
EOF

chmod +x check-errors.sh
./check-errors.sh
```

### 1.3 Custom Error Messages

```bash
cat > error-messages.sh << 'EOF'
#!/bin/bash

# Error message function
error_exit() {
    echo "ERROR: $1" >&2
    exit "${2:-1}"  # Exit with code (default 1)
}

# Warning function
warn() {
    echo "WARNING: $1" >&2
}

# Info function
info() {
    echo "INFO: $1"
}

# Usage example
FILE="/etc/passwd"

info "Checking file: $FILE"

if [ ! -f "$FILE" ]; then
    error_exit "File not found: $FILE" 2
fi

if [ ! -r "$FILE" ]; then
    error_exit "File not readable: $FILE" 3
fi

if [ ! -w "$FILE" ]; then
    warn "File is not writable: $FILE"
fi

info "File checks completed"
EOF

chmod +x error-messages.sh
./error-messages.sh
```

### 1.4 The ERR Trap

```bash
cat > err-trap.sh << 'EOF'
#!/bin/bash

# Function called on error
error_handler() {
    local line=$1
    echo "Error occurred in script at line: $line"
    # Can add cleanup or logging here
}

# Set error trap
trap 'error_handler $LINENO' ERR

# Enable exit on error
set -e

echo "Starting script..."

# This will trigger the error handler
mkdir /tmp/test-trap-$$
cd /tmp/test-trap-$$

# This line will cause an error
# ls /nonexistent-directory

echo "Script completed (won't reach here if error occurs)"

# Cleanup
cd -  > /dev/null
rmdir /tmp/test-trap-$$
EOF

chmod +x err-trap.sh
./err-trap.sh
```

## Part 2: Debugging Techniques

### 2.1 Debug Output

```bash
cat > debug-output.sh << 'EOF'
#!/bin/bash

# Debug mode flag
DEBUG=${DEBUG:-0}

# Debug function
debug() {
    if [ "$DEBUG" = "1" ]; then
        echo "[DEBUG] $*" >&2
    fi
}

# Regular script logic
debug "Script started"

NAME="Alice"
AGE=30

debug "Variables set: NAME=$NAME, AGE=$AGE"

echo "Hello, $NAME!"

debug "About to perform calculation"
RESULT=$((AGE * 2))

echo "Result: $RESULT"

debug "Script finished"
EOF

chmod +x debug-output.sh

# Run normally
echo "Normal run:"
./debug-output.sh

# Run with debug
echo -e "\nWith DEBUG=1:"
DEBUG=1 ./debug-output.sh
```

### 2.2 Set Options for Debugging

```bash
cat > set-options.sh << 'EOF'
#!/bin/bash

# -x: Print commands as they execute
# -v: Print shell input lines as read  
# -e: Exit on error
# -u: Treat unset variables as error
# -o pipefail: Return error if any command in pipe fails

echo "=== Demonstrating -x (xtrace) ==="
set -x
NAME="Alice"
echo "Hello, $NAME"
set +x

echo ""
echo "=== Demonstrating -u (nounset) ==="
set -u
DEFINED="value"
echo "Defined: $DEFINED"

# This would cause error:
# echo "Undefined: $UNDEFINED"

set +u

echo ""
echo "=== Demonstrating -o pipefail ==="
set -o pipefail

# Without pipefail
false | echo "This succeeds"
echo "Exit code without pipefail: $?"

# With pipefail (already set above)
false | echo "This actually fails"
echo "Exit code with pipefail: $?"

set +o pipefail
EOF

chmod +x set-options.sh
./set-options.sh
```

### 2.3 Using PS4 for Better Debug Output

```bash
cat > ps4-debug.sh << 'EOF'
#!/bin/bash

# Default PS4
set -x
echo "Default PS4"
set +x

# Custom PS4 with more info
export PS4='+(${BASH_SOURCE}:${LINENO}): ${FUNCNAME[0]:+${FUNCNAME[0]}(): }'

set -x
echo "Custom PS4"

my_function() {
    local var="test"
    echo "In function: $var"
}

my_function

set +x
EOF

chmod +x ps4-debug.sh
./ps4-debug.sh
```

## Part 3: Signal Handling

### 3.1 Trap Command

```bash
cat > trap-signals.sh << 'EOF'
#!/bin/bash

# Cleanup function
cleanup() {
    echo ""
    echo "Cleaning up..."
    rm -f /tmp/tempfile-$$
    echo "Cleanup complete"
    exit 0
}

# Trap signals
trap cleanup INT TERM EXIT

# Create temp file
touch /tmp/tempfile-$$
echo "Created temp file: /tmp/tempfile-$$"

echo "Press Ctrl+C to trigger cleanup, or wait 5 seconds..."

# Simulate work
for i in {1..5}; do
    echo "Working... $i"
    sleep 1
done

echo "Work completed normally"
EOF

chmod +x trap-signals.sh
# Run and try Ctrl+C:
# ./trap-signals.sh
```

### 3.2 Handling Multiple Signals

```bash
cat > multi-trap.sh << 'EOF'
#!/bin/bash

# Different handlers for different signals
handle_sigint() {
    echo ""
    echo "Caught SIGINT (Ctrl+C)"
    echo "Use Ctrl+\\ to force quit or wait for completion"
}

handle_sigterm() {
    echo ""
    echo "Caught SIGTERM"
    cleanup_and_exit
}

cleanup_and_exit() {
    echo "Performing cleanup..."
    rm -f /tmp/work-file-$$
    echo "Exiting"
    exit 0
}

# Set up traps
trap handle_sigint INT
trap handle_sigterm TERM
trap cleanup_and_exit EXIT

# Do work
touch /tmp/work-file-$$
echo "Working... (Ctrl+C to interrupt)"

for i in {1..10}; do
    echo "Step $i of 10"
    sleep 1
done

echo "Completed"
EOF

chmod +x multi-trap.sh
# ./multi-trap.sh
```

### 3.3 Ignoring Signals

```bash
cat > ignore-signals.sh << 'EOF'
#!/bin/bash

# Ignore SIGINT temporarily
trap '' INT

echo "Ctrl+C is disabled for 5 seconds..."
for i in {1..5}; do
    echo "$i..."
    sleep 1
done

# Re-enable SIGINT
trap - INT

echo "Ctrl+C is now enabled again"
echo "Press Ctrl+C in the next 5 seconds..."

for i in {1..5}; do
    echo "$i..."
    sleep 1
done

echo "Done"
EOF

chmod +x ignore-signals.sh
# ./ignore-signals.sh
```

## Part 4: Option Parsing

### 4.1 Manual Option Parsing

```bash
cat > manual-opts.sh << 'EOF'
#!/bin/bash

# Default values
VERBOSE=0
OUTPUT=""
INPUT=""

# Parse options
while [ $# -gt 0 ]; do
    case "$1" in
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        -o|--output)
            OUTPUT="$2"
            shift 2
            ;;
        -i|--input)
            INPUT="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [-v] [-o output] [-i input]"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Display parsed options
echo "Verbose: $VERBOSE"
echo "Output: ${OUTPUT:-not set}"
echo "Input: ${INPUT:-not set}"
EOF

chmod +x manual-opts.sh
./manual-opts.sh -v -i input.txt -o output.txt
```

### 4.2 Using getopts

```bash
cat > getopts-demo.sh << 'EOF'
#!/bin/bash

# Default values
VERBOSE=0
OUTPUT=""

# Usage function
usage() {
    echo "Usage: $0 [-v] [-o output] [-h] file..."
    exit 1
}

# Parse options with getopts
while getopts "vo:h" opt; do
    case "$opt" in
        v)
            VERBOSE=1
            ;;
        o)
            OUTPUT="$OPTARG"
            ;;
        h)
            usage
            ;;
        \?)
            echo "Invalid option: -$OPTARG"
            usage
            ;;
        :)
            echo "Option -$OPTARG requires an argument"
            usage
            ;;
    esac
done

# Shift past  the options
shift $((OPTIND-1))

# Remaining arguments
FILES="$@"

echo "Verbose: $VERBOSE"
echo "Output: ${OUTPUT:-stdout}"
echo "Files: $FILES"

# Process files
if [ $VERBOSE -eq 1 ]; then
    for file in $FILES; do
        echo "  Processing: $file"
    done
fi
EOF

chmod +x getopts-demo.sh
./getopts-demo.sh -v -o output.txt file1.txt file2.txt
```

### 4.3 Long Options with getopt

```bash
cat > getopt-demo.sh << 'EOF'
#!/bin/bash

# Parse long options (requires getopt utility)
OPTIONS=$(getopt -o vho: --long verbose,help,output: -n "$0" -- "$@")

# Check parsing success
if [ $? != 0 ]; then
    echo "Error parsing options"
    exit 1
fi

# Reset positional parameters
eval set -- "$OPTIONS"

# Default values
VERBOSE=0
OUTPUT=""

# Parse
while true; do
    case "$1" in
        -v|--verbose)
            VERBOSE=1
            shift
            ;;
        -o|--output)
            OUTPUT="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--verbose] [--output FILE] file..."
            exit 0
            ;;
        --)
            shift
            break
            ;;
        *)
            echo "Internal error"
            exit 1
            ;;
    esac
done

# Remaining arguments
FILES="$@"

echo "Verbose: $VERBOSE"
echo "Output: ${OUTPUT:-not set}"
echo "Files: $FILES"
EOF

chmod +x getopt-demo.sh
./getopt-demo.sh --verbose --output out.txt file1 file2
```

## Part 5: Best Practices

### 5.1 Strict Mode

```bash
cat > strict-mode.sh << 'EOF'
#!/bin/bash

# Strict mode (unofficial bash strict mode)
set -euo pipefail
IFS=$'\n\t'

# -e: Exit on error
# -u: Error on undefined variable
# -o pipefail: Pipe fails if any command fails
# IFS: Safer internal field separator

echo "Running in strict mode"

# This would fail (undefined variable):
# echo "$UNDEFINED_VAR"

# This would fail (command error):
# ls /nonexistent

# Define variables properly
DEFINED="value"
echo "Defined: $DEFINED"

# Use ${VAR:-default} for optional variables
OPTIONAL=${OPTIONAL:-"default value"}
echo "Optional: $OPTIONAL"

echo "Script completed"
EOF

chmod +x strict-mode.sh
./strict-mode.sh
```

### 5.2 Logging

```bash
cat > logging.sh << 'EOF'
#!/bin/bash

# Logging configuration
LOG_FILE="/tmp/script-$$.log"
LOG_LEVEL=${LOG_LEVEL:-INFO}  # DEBUG, INFO, WARN, ERROR

# Log levels
declare -A LOG_LEVELS=([DEBUG]=0 [INFO]=1 [WARN]=2 [ERROR]=3)

# Logging function
log() {
    local level=$1
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Check if should log
    if [ ${LOG_LEVELS[$level]} -ge ${LOG_LEVELS[$LOG_LEVEL]} ]; then
        echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
    fi
}

# Convenience functions
debug() { log DEBUG "$@"; }
info() { log INFO "$@"; }
warn() { log WARN "$@"; }
error() { log ERROR "$@"; }

# Usage
debug "This is a debug message"
info "Script started"
info "Processing data..."
warn "This is a warning"
error "This is an error"

info "Log file: $LOG_FILE"

# View log
cat "$LOG_FILE"

# Cleanup
rm "$LOG_FILE"
EOF

chmod +x logging.sh
./logging.sh
LOG_LEVEL=DEBUG ./logging.sh
```

### 5.3 Configuration Files

```bash
# Create config file
cat > app.conf << 'EOF'
# Application Configuration
APP_NAME="MyApp"
APP_VERSION="1.0.0"
APP_PORT=8080

# Database
DB_HOST="localhost"
DB_PORT=5432
DB_NAME="mydb"

# Logging
LOG_LEVEL="INFO"
LOG_FILE="/var/log/myapp.log"
EOF

# Create script that reads config
cat > use-config.sh << 'EOF'
#!/bin/bash

CONFIG_FILE="./app.conf"

# Source config file
if [ -f "$CONFIG_FILE" ]; then
    # Source only if file is safe (basic check)
    source "$CONFIG_FILE"
else
    echo "Error: Config file not found: $CONFIG_FILE"
    exit 1
fi

# Use configuration
echo "=== Application Configuration ==="
echo "Name: $APP_NAME"
echo "Version: $APP_VERSION"
echo "Port: $APP_PORT"
echo ""
echo "Database: $DB_HOST:$DB_PORT/$DB_NAME"
echo "Logging: $LOG_LEVEL to $LOG_FILE"
EOF

chmod +x use-config.sh
./use-config.sh

# Cleanup
rm app.conf
```

### 5.4 Script Template

```bash
cat > template.sh << 'EOF'
#!/bin/bash
#
# Script Name: template.sh
# Description: A well-structured script template  
# Author: Your Name
# Date: 2024-01-15
# Version: 1.0.0
#

# Strict mode
set -euo pipefail
IFS=$'\n\t'

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_NAME="$(basename "$0")"

# Configuration
readonly VERSION="1.0.0"
readonly LOG_FILE="/tmp/${SCRIPT_NAME%.sh}.log"

# Global variables
VERBOSE=0
DRY_RUN=0

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly NC='\033[0m'  # No Color

# Cleanup function
cleanup() {
    local exit_code=$?
    # Perform cleanup here
    [ -f "$LOG_FILE" ] && echo "Log: $LOG_FILE"
    exit $exit_code
}

# Error handler
error_exit() {
    echo -e "${RED}ERROR: $1${NC}" >&2
    exit "${2:-1}"
}

# Logging functions
log_info() {
    echo -e "${GREEN}INFO:${NC} $*" | tee -a "$LOG_FILE"
}

log_warn() {
    echo -e "${YELLOW}WARN:${NC} $*" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}ERROR:${NC} $*" | tee -a "$LOG_FILE" >&2
}

# Usage information
usage() {
    cat << USAGE
Usage: $SCRIPT_NAME [OPTIONS] arguments

Description:
    Template for well-structured bash scripts

Options:
    -v, --verbose    Enable verbose output
    -n, --dry-run    Dry run mode
    -h, --help       Show this help message
    -V, --version    Show version

Examples:
    $SCRIPT_NAME -v file.txt
    $SCRIPT_NAME --dry-run --verbose

USAGE
    exit 0
}

# Version information
version() {
    echo "$SCRIPT_NAME version $VERSION"
    exit 0
}

# Parse command line options
parse_options() {
    while [ $# -gt 0 ]; do
        case "$1" in
            -v|--verbose)
                VERBOSE=1
                shift
                ;;
            -n|--dry-run)
                DRY_RUN=1
                shift
                ;;
            -h|--help)
                usage
                ;;
            -V|--version)
                version
                ;;
            --)
                shift
                break
                ;;
            -*)
                error_exit "Unknown option: $1"
                ;;
            *)
                break
                ;;
        esac
    done
    
    # Store remaining  arguments
    ARGS=("$@")
}

# Main function
main() {
    parse_options "$@"
    
    # Set up cleanup
    trap cleanup EXIT INT TERM
    
    log_info "Script started"
    
    [ $VERBOSE -eq 1 ] && log_info "Verbose mode enabled"
    [ $DRY_RUN -eq 1 ] && log_warn "Dry run mode - no changes will be made"
    
    # Your main script logic here
    log_info "Processing ${#ARGS[@]} arguments"
    
    for arg in "${ARGS[@]}"; do
        log_info "Processing: $arg"
        # Do work here
    done
    
    log_info "Script completed successfully"
}

# Run main function
main "$@"
EOF

chmod +x template.sh
./template.sh --verbose --dry-run arg1 arg2
```

## Challenge Exercises

### Challenge 1: Robust File Processor

Create a script with proper error handling:

**Task:**
1. Process multiple files
2. Handle missing files gracefully
3. Log all operations
4. Support dry-run mode
5. Provide detailed error messages

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# file-processor.sh

set -euo pipefail

LOG_FILE="/tmp/file-processor.log"
DRY_RUN=0
VERBOSE=0
ERROR_COUNT=0
SUCCESS_COUNT=0

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" | tee -a "$LOG_FILE" >&2
    ((ERROR_COUNT++))
}

process_file() {
    local file=$1
    
    [ $VERBOSE -eq 1 ] && log "Processing: $file"
    
    # Check file exists
    if [ ! -f "$file" ]; then
        error "File not found: $file"
        return 1
    fi
    
    # Check readable
    if [ ! -r "$file" ]; then
        error "File not readable: $file"
        return 1
    fi
    
    # Process file
    local line_count=$(wc -l < "$file")
    
    if [ $DRY_RUN -eq 1 ]; then
        log "[DRY-RUN] Would process $file ($line_count lines)"
    else
        # Actual processing would go here
        log "Processed $file ($line_count lines)"
    fi
    
    ((SUCCESS_COUNT++))
    return 0
}

# Parse options
while getopts "vnh" opt; do
    case "$opt" in
        v) VERBOSE=1 ;;
        n) DRY_RUN=1 ;;
        h)
            echo "Usage: $0 [-v] [-n] file..."
            exit 0
            ;;
    esac
done

shift $((OPTIND-1))

# Check arguments
if [ $# -eq 0 ]; then
    error "No files specified"
    exit 1
fi

log "File processor started"
[ $DRY_RUN -eq 1 ] && log "DRY RUN MODE"

# Process all files
for file in "$@"; do
    process_file "$file" || true  # Continue on error
done

# Summary
log "=== Summary ==="
log "Successful: $SUCCESS_COUNT"
log "Errors: $ERROR_COUNT"
log "Log file: $LOG_FILE"

exit $ERROR_COUNT
```
</details>

### Challenge 2: Service Manager Script

Build a service management script:

**Task:**
1. Start/stop/restart/status commands
2. PID file management
3. Signal handling
4. Proper locking
5. Logging

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# service-manager.sh

set -euo pipefail

readonly SERVICE_NAME="myservice"
readonly PID_FILE="/tmp/${SERVICE_NAME}.pid"
readonly LOG_FILE="/tmp/${SERVICE_NAME}.log"
readonly LOCK_FILE="/tmp/${SERVICE_NAME}.lock"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

acquire_lock() {
    exec 200>"$LOCK_FILE"
    flock -n 200 || {
        echo "Another instance is running"
        exit 1
    }
}

release_lock() {
    flock -u 200
    rm -f "$LOCK_FILE"
}

is_running() {
    if [ -f "$PID_FILE" ]; then
        local pid=$(cat "$PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            return 0
        else
            rm -f "$PID_FILE"
            return 1
        fi
    fi
    return 1
}

do_start() {
    if is_running; then
        echo "Service is already running (PID: $(cat "$PID_FILE"))"
        return 0
    fi
    
    log "Starting $SERVICE_NAME"
    
    # Start service (simulated with sleep)
    ( 
        trap "rm -f '$PID_FILE'; log 'Service stopped'; exit 0" TERM INT
        echo $BASHPID > "$PID_FILE"
        log "Service started (PID: $BASHPID)"
        
        while true; do
            sleep 1
        done
    ) &
    
    sleep 1
    
    if is_running; then
        echo "Service started successfully (PID: $(cat "$PID_FILE"))"
    else
        echo "Failed to start service"
        return 1
    fi
}

do_stop() {
    if ! is_running; then
        echo "Service is not running"
        return 0
    fi
    
    local pid=$(cat "$PID_FILE")
    log "Stopping $SERVICE_NAME (PID: $pid)"
    
    kill "$pid"
    
    # Wait for process to stop
    local timeout=10
    while [ $timeout -gt 0 ] && kill -0 "$pid" 2>/dev/null; do
        sleep 1
        ((timeout--))
    done
    
    if kill -0 "$pid" 2>/dev/null; then
        log "Force killing service"
        kill -9 "$pid"
    fi
    
    rm -f "$PID_FILE"
    echo "Service stopped"
}

do_restart() {
    do_stop
    sleep 1
    do_start
}

do_status() {
    if is_running; then
        echo "Service is running (PID: $(cat "$PID_FILE"))"
        return 0
    else
        echo "Service is not running"
        return 1
    fi
}

# Main
case "${1:-}" in
    start)
        acquire_lock
        do_start
        release_lock
        ;;
    stop)
        acquire_lock
        do_stop
        release_lock
        ;;
    restart)
        acquire_lock
        do_restart
        release_lock
        ;;
    status)
        do_status
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|status}"
        exit 1
        ;;
esac
```

Test it:
```bash
chmod +x service-manager.sh
./service-manager.sh start
./service-manager.sh status
./service-manager.sh stop
```
</details>

### Challenge 3: Backup Script with All Best Practices

**Task:**
1. Full error handling and logging 
2. Configuration file support
3. Dry-run mode
4. Signal handling with cleanup
5. Progress reporting
6. Rotation of old backups

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
# backup-advanced.sh

set -euo pipefail
IFS=$'\n\t'

# Configuration
readonly SCRIPT_NAME=$(basename "$0")
readonly VERSION="1.0.0"
readonly CONFIG_FILE="${BACKUP_CONF:-./backup.conf}"
readonly LOG_FILE="/var/log/backup.log"

# Defaults (can be overridden in config)
BACKUP_DIR="/backup"
SOURCE_DIRS=("/etc" "/home")
RETENTION_DAYS=7
DRY_RUN=0
VERBOSE=0

# State
TEMP_FILES=()

# Load configuration
load_config() {
    if [ -f "$CONFIG_FILE" ]; then
        source "$CONFIG_FILE"
        log_info "Loaded config from $CONFIG_FILE"
    fi
}

# Logging
log_info() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $*" | tee -a "$LOG_FILE"
}

log_error() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $*" | tee -a "$LOG_FILE" >&2
}

# Cleanup
cleanup() {
    local exit_code=$?
    log_info "Cleaning up..."
    
    for temp in "${TEMP_FILES[@]}"; do
        [ -f "$temp" ] && rm -f "$temp"
    done
    
    exit $exit_code
}

# Signal handling
handle_signal() {
    log_error "Received signal, aborting backup"
    exit 130
}

# Create backup
create_backup() {
    local timestamp=$(date '+%Y%m%d-%H%M%S')
    local backup_file="$BACKUP_DIR/backup-${timestamp}.tar.gz"
    
    if [ $DRY_RUN -eq 1 ]; then
        log_info "[DRY-RUN] Would create: $backup_file"
        return 0
    fi
    
    log_info "Creating backup: $backup_file"
    
    # Create backup directory
    mkdir -p "$BACKUP_DIR"
    
    # Create archive
    if tar czf "$backup_file" "${SOURCE_DIRS[@]}" 2>/dev/null; then
        local size=$(du -h "$backup_file" | cut -f1)
        log_info "Backup created successfully ($size)"
    else
        log_error "Backup creation failed"
        return 1
    fi
}

# Rotate old backups
rotate_backups() {
    if [ $DRY_RUN -eq 1 ]; then
        log_info "[DRY-RUN] Would rotate backups older than $RETENTION_DAYS  days"
        find "$BACKUP_DIR" -name "backup-*.tar.gz" -mtime +$RETENTION_DAYS 2>/dev/null || true
        return 0
    fi
    
    log_info "Rotating backups older than $RETENTION_DAYS days"
    
    local count=0
    while IFS= read -r file; do
        log_info "Removing old backup: $(basename "$file")"
        rm -f "$file"
        ((count++))
    done < <(find "$BACKUP_DIR" -name "backup-*.tar.gz" -mtime +$RETENTION_DAYS 2>/dev/null || true)
    
    log_info "Removed $count old backup(s)"
}

# Main
main() {
    # Parse options
    while getopts "nvh" opt; do
        case "$opt" in
            n) DRY_RUN=1 ;;
            v) VERBOSE=1 ;;
            h)
                echo "Usage: $SCRIPT_NAME [-n] [-v]"
                exit 0
                ;;
        esac
    done
    
    # Setup
    trap cleanup EXIT
    trap handle_signal INT TERM
    
    # Load config
    load_config
    
    # Log start
    log_info "Backup started (version $VERSION)"
    [ $DRY_RUN -eq 1 ] && log_info "DRY RUN MODE"
    
    # Create backup
    create_backup
    
    # Rotate old backups
    rotate_backups
    
    log_info "Backup completed successfully"
}

main "$@"
```
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Implement proper error handling with set -e and error checking
- [ ] Create custom error messages and logging functions
- [ ] Use traps for cleanup and signal handling
- [ ] Debug scripts with set -x and custom PS4
- [ ] Parse command-line options with getopts
- [ ] Implement strict mode for safer scripts
- [ ] Create logging systems with different log levels
- [ ] Use configuration files
- [ ] Write well-structured scripts from templates
- [ ] Handle signals gracefully (INT, TERM, etc.)
- [ ] Implement locking mechanisms
- [ ] Create production-ready scripts with all best practices

## Quick Reference

```bash
# Error handling
set -e                  # Exit on error
set +e                  # Disable exit on error
set -u                  # Error on undefined variable
set -o pipefail         # Pipe error propagation
command || error_exit "Message"

# Debugging
set -x                  # Print commands
set -v                  # Print input lines
set +x                  # Disable command printing

# Traps
trap 'command' EXIT     # Run on script exit
trap 'command' INT      # Run on Ctrl+C
trap 'command' ERR      # Run on error
trap - SIGNAL           # Remove trap

# Option parsing
while getopts "abc:" opt; do
    case "$opt" in
        a) flag=1 ;;
        b) flag=2 ;;
        c) value="$OPTARG" ;;
    esac
done
shift $((OPTIND-1))

# Logging
log() { echo "[$( date)] $*" >> "$LOG_FILE"; }

# Strict mode template
set -euo pipefail
IFS=$'\n\t'
```

## Cleanup

```bash
# Remove all scripts
rm -f error-handling.sh check-errors.sh error-messages.sh err-trap.sh
rm -f debug-output.sh set-options.sh ps4-debug.sh
rm -f trap-signals.sh multi-trap.sh ignore-signals.sh
rm -f manual-opts.sh getopts-demo.sh getopt-demo.sh
rm -f strict-mode.sh logging.sh use-config.sh template.sh
rm -f file-processor.sh service-manager.sh backup-advanced.sh

# Remove any temp files
rm -f /tmp/script-*.log /tmp/myservice.* /tmp/backup-test.*
```

## Additional Resources

- `man bash` - SHELL BUILTIN COMMANDS section
- Advanced Bash-Scripting Guide - Error handling and debugging chapters
- [Bash Strict Mode](http://redsymbol.net/articles/unofficial-bash-strict-mode/)
- [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)
- ShellCheck - Shell script analysis tool

---

**Module Complete!** Return to [Module 08 Overview](../08-shell-scripting/README.md)
