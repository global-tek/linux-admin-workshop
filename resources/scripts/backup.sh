#!/bin/bash

###############################################################################
# Automated Backup Script
# 
# Description: Backs up specified directories with compression and rotation
# Usage: ./backup.sh [-c config_file]
# Author: Linux Admin Workshop
# Version: 1.0
###############################################################################

set -euo pipefail

# Default configuration
BACKUP_SOURCES=("/etc" "/home")
BACKUP_DEST="/backup"
BACKUP_NAME="system-backup"
RETENTION_DAYS=7
COMPRESSION="gzip"     # Options: gzip, bzip2, xz
LOG_FILE="/var/log/backup.log"
NOTIFICATION_EMAIL=""

# Load configuration file if provided
CONFIG_FILE="${1:-/etc/backup.conf}"

if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

# Variables
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DEST}/${BACKUP_NAME}_${TIMESTAMP}"
TEMP_DIR="/tmp/backup_$$"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Logging function
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local log_entry="[$timestamp] [$level] $message"
    
    echo -e "$log_entry" | tee -a "$LOG_FILE"
    
    case $level in
        ERROR)
            echo -e "${RED}$log_entry${NC}" >&2
            ;;
        SUCCESS)
            echo -e "${GREEN}$log_entry${NC}"
            ;;
        WARNING)
            echo -e "${YELLOW}$log_entry${NC}"
            ;;
    esac
}

# Check prerequisites
check_prerequisites() {
    log INFO "Checking prerequisites..."
    
    # Check if running as root
    if [ "$EUID" -ne 0 ]; then
        log WARNING "Not running as root. Some files may not be backed up."
    fi
    
    # Check backup destination
    if [ ! -d "$BACKUP_DEST" ]; then
        log INFO "Creating backup destination: $BACKUP_DEST"
        mkdir -p "$BACKUP_DEST" || {
            log ERROR "Failed to create backup destination"
            exit 1
        }
    fi
    
    # Check available disk space
    local required_space=1048576  # 1GB in KB
    local available_space=$(df "$BACKUP_DEST" | awk 'NR==2 {print $4}')
    
    if [ "$available_space" -lt "$required_space" ]; then
        log ERROR "Insufficient disk space. Required: ${required_space}KB, Available: ${available_space}KB"
        exit 1
    fi
    
    # Check compression tool
    case $COMPRESSION in
        gzip)
            if ! command -v gzip &>/dev/null; then
                log ERROR "gzip not found"
                exit 1
            fi
            COMPRESS_EXT="gz"
            COMPRESS_CMD="gzip"
            ;;
        bzip2)
            if ! command -v bzip2 &>/dev/null; then
                log ERROR "bzip2 not found"
                exit 1
            fi
            COMPRESS_EXT="bz2"
            COMPRESS_CMD="bzip2"
            ;;
        xz)
            if ! command -v xz &>/dev/null; then
                log ERROR "xz not found"
                exit 1
            fi
            COMPRESS_EXT="xz"
            COMPRESS_CMD="xz"
            ;;
        *)
            log ERROR "Unknown compression method: $COMPRESSION"
            exit 1
            ;;
    esac
    
    log SUCCESS "Prerequisites check passed"
}

# Create backup
create_backup() {
    log INFO "Starting backup process..."
    
    # Create temporary directory
    mkdir -p "$TEMP_DIR"
    
    local total_size=0
    local file_count=0
    
    # Create tar archive
    log INFO "Creating archive: ${BACKUP_FILE}.tar.${COMPRESS_EXT}"
    
    tar -czf "${BACKUP_FILE}.tar.${COMPRESS_EXT}" \
        --exclude='*.tmp' \
        --exclude='*~' \
        --exclude='/tmp/*' \
        --exclude='/var/tmp/*' \
        --exclude='/var/cache/*' \
        "${BACKUP_SOURCES[@]}" 2>&1 | tee -a "$LOG_FILE" || {
        log ERROR "Backup creation failed"
        cleanup
        exit 1
    }
    
    # Calculate backup size
    local backup_size=$(du -h "${BACKUP_FILE}.tar.${COMPRESS_EXT}" | cut -f1)
    
    log SUCCESS "Backup created successfully: ${BACKUP_FILE}.tar.${COMPRESS_EXT}"
    log INFO "Backup size: $backup_size"
    
    # Create checksum
    log INFO "Creating checksum..."
    cd "$BACKUP_DEST"
    sha256sum "$(basename ${BACKUP_FILE}.tar.${COMPRESS_EXT})" > "${BACKUP_FILE}.sha256"
    
    log SUCCESS "Checksum created: ${BACKUP_FILE}.sha256"
}

# Rotate old backups
rotate_backups() {
    log INFO "Rotating old backups (retention: ${RETENTION_DAYS} days)..."
    
    local deleted_count=0
    
    # Find and delete old backups
    find "$BACKUP_DEST" -name "${BACKUP_NAME}_*.tar.${COMPRESS_EXT}" -type f -mtime +${RETENTION_DAYS} -print | while read -r old_backup; do
        log INFO "Deleting old backup: $old_backup"
        rm -f "$old_backup"
        rm -f "${old_backup%.tar.${COMPRESS_EXT}}.sha256"
        ((deleted_count++))
    done
    
    if [ $deleted_count -gt 0 ]; then
        log SUCCESS "Deleted $deleted_count old backup(s)"
    else
        log INFO "No old backups to delete"
    fi
}

# Cleanup temporary files
cleanup() {
    if [ -d "$TEMP_DIR" ]; then
        log INFO "Cleaning up temporary files..."
        rm -rf "$TEMP_DIR"
    fi
}

# Send notification
send_notification() {
    local status=$1
    local message=$2
    
    if [ -n "$NOTIFICATION_EMAIL" ]; then
        echo "$message" | mail -s "Backup $status: $(hostname)" "$NOTIFICATION_EMAIL"
        log INFO "Notification sent to $NOTIFICATION_EMAIL"
    fi
}

# Verify backup integrity
verify_backup() {
    log INFO "Verifying backup integrity..."
    
    if [ -f "${BACKUP_FILE}.sha256" ]; then
        cd "$BACKUP_DEST"
        if sha256sum -c "${BACKUP_FILE}.sha256" &>/dev/null; then
            log SUCCESS "Backup integrity verified"
            return 0
        else
            log ERROR "Backup integrity check failed!"
            return 1
        fi
    else
        log WARNING "Checksum file not found, skipping verification"
        return 0
    fi
}

# List existing backups
list_backups() {
    log INFO "Existing backups:"
    echo "----------------------------------------"
    
    find "$BACKUP_DEST" -name "${BACKUP_NAME}_*.tar.${COMPRESS_EXT}" -type f -printf "%T+ %p %s\n" | sort -r | while read -r date file size; do
        local human_size=$(numfmt --to=iec-i --suffix=B $size 2>/dev/null || echo "$size bytes")
        echo "$(basename $file) - $human_size - $date"
    done
    
    echo "----------------------------------------"
}

# Main execution
main() {
    local start_time=$(date +%s)
    
    log INFO "=========================================="
    log INFO "Backup Started: $(date)"
    log INFO "=========================================="
    log INFO "Backup sources: ${BACKUP_SOURCES[*]}"
    log INFO "Backup destination: $BACKUP_DEST"
    log INFO "Compression: $COMPRESSION"
    
    # Trap to ensure cleanup on exit
    trap cleanup EXIT INT TERM
    
    # Execute backup steps
    check_prerequisites
    create_backup
    
    if verify_backup; then
        rotate_backups
        
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))
        
        log INFO "=========================================="
        log SUCCESS "Backup Completed Successfully!"
        log INFO "Duration: ${duration} seconds"
        log INFO "=========================================="
        
        list_backups
        
        send_notification "SUCCESS" "Backup completed successfully in ${duration} seconds."
        exit 0
    else
        log ERROR "=========================================="
        log ERROR "Backup Failed - Integrity Check Failed"
        log ERROR "=========================================="
        
        send_notification "FAILED" "Backup integrity check failed!"
        exit 1
    fi
}

# Handle command-line arguments
case "${1:-}" in
    --list)
        list_backups
        exit 0
        ;;
    --verify)
        if [ -z "${2:-}" ]; then
            echo "Usage: $0 --verify <backup_file>"
            exit 1
        fi
        BACKUP_FILE="${2%.tar.${COMPRESS_EXT}}"
        verify_backup
        exit $?
        ;;
    --help|-h)
        cat <<EOF
Backup Script Usage:
  $0                    Run backup with default or configured settings
  $0 -c <config>       Run backup with specified config file
  $0 --list            List existing backups
  $0 --verify <file>   Verify specific backup file
  $0 --help            Show this help message

Configuration file format (/etc/backup.conf):
  BACKUP_SOURCES=("/etc" "/home")
  BACKUP_DEST="/backup"
  BACKUP_NAME="system-backup"
  RETENTION_DAYS=7
  COMPRESSION="gzip"
  NOTIFICATION_EMAIL="admin@example.com"
EOF
        exit 0
        ;;
    *)
        main "$@"
        ;;
esac
