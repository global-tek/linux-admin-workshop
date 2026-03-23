# Lab 03: Encryption and Cryptography

## Objectives
- Understand Linux encryption technologies
- Implement LUKS disk encryption
- Use GPG for file encryption
- Configure encrypted filesystems
- Manage encryption keys

## Prerequisites
- Root/sudo access
- Understanding of filesystems
- Backup important data before testing

## Estimated Time
80 minutes

## Part 1: LUKS Disk Encryption

### 1.1 Understanding LUKS

```bash
# Create lab directory
mkdir -p ~/encryption-lab
cd ~/encryption-lab

# Check cryptsetup availability
cat > check-crypto.sh << 'EOF'
#!/bin/bash

echo "=== Cryptography Tools Status ==="

echo "1. cryptsetup (LUKS):"
cryptsetup --version 2>/dev/null || echo "Not installed: sudo apt-get install cryptsetup"

echo -e "\n2. GPG:"
gpg --version | head -3

echo -e "\n3. OpenSSL:"
openssl version

echo -e "\n4. Kernel crypto modules:"
lsmod | grep -E "dm_crypt|aes" || echo "Modules not loaded"

echo -e "\n5. Available ciphers:"
cat /proc/crypto | grep "name" | head -10

EOF

chmod +x check-crypto.sh
./check-crypto.sh
```

### 1.2 Creating Encrypted Volume

```bash
cat > create-encrypted-volume.sh << 'EOF'
#!/bin/bash

echo "=== Creating LUKS Encrypted Volume ==="

# Create a file to use as encrypted container
dd if=/dev/zero of=encrypted.img bs=1M count=100 2>/dev/null

echo "1. Created 100MB file: encrypted.img"

echo -e "\n2. Initialize LUKS (use password: testpass123):"
echo "  sudo cryptsetup luksFormat encrypted.img"

echo -e "\n3. Open the encrypted volume:"
echo "  sudo cryptsetup luksOpen encrypted.img myencrypted"

echo -e "\n4. Create filesystem:"
echo "  sudo mkfs.ext4 /dev/mapper/myencrypted"

echo -e "\n5. Mount:"
echo "  sudo mkdir -p /mnt/encrypted"
echo "  sudo mount /dev/mapper/myencrypted /mnt/encrypted"

echo -e "\n6. Use it:"
echo "  echo 'secret data' | sudo tee /mnt/encrypted/secret.txt"

echo -e "\n7. Unmount and close:"
echo "  sudo umount /mnt/encrypted"
echo "  sudo cryptsetup luksClose myencrypted"

cat << 'SCRIPT' > quick-setup.sh
#!/bin/bash
# Quick automated setup (NON-INTERACTIVE - for demo only)
dd if=/dev/zero of=encrypted.img bs=1M count=100 2>/dev/null
echo -n "testpass123" | sudo cryptsetup luksFormat encrypted.img -
echo -n "testpass123" | sudo cryptsetup luksOpen encrypted.img myencrypted -
sudo mkfs.ext4 -q /dev/mapper/myencrypted
sudo mkdir -p /mnt/encrypted
sudo mount /dev/mapper/myencrypted /mnt/encrypted
echo "Setup complete. Encrypted volume mounted at /mnt/encrypted"
SCRIPT

chmod +x quick-setup.sh
echo -e "\nRun quick-setup.sh for automated demo setup"

EOF

chmod +x create-encrypted-volume.sh
./create-encrypted-volume.sh
```

### 1.3 Managing LUKS Keys

```bash
cat > manage-luks-keys.sh << 'EOF'
#!/bin/bash

cat << 'INFO'
=== LUKS Key Management ===

LUKS supports up to 8 key slots:

1. View key slots:
   sudo cryptsetup luksDump encrypted.img

2. Add a new key:
   sudo cryptsetup luksAddKey encrypted.img
   (Enter existing passphrase, then new passphrase)

3. Remove a key:
   sudo cryptsetup luksRemoveKey encrypted.img
   (Enter the passphrase to remove)

4. Change a key:
   sudo cryptsetup luksChangeKey encrypted.img

5. Kill a specific slot:
   sudo cryptsetup luksKillSlot encrypted.img 1

6. Backup header:
   sudo cryptsetup luksHeaderBackup encrypted.img --header-backup-file header.img

7. Restore header:
   sudo cryptsetup luksHeaderRestore encrypted.img --header-backup-file header.img

INFO

if [ -f encrypted.img ]; then
    echo "Current LUKS header:"
    sudo cryptsetup luksDump encrypted.img
fi

EOF

chmod +x manage-luks-keys.sh
./manage-luks-keys.sh
```

## Part 2: GPG Encryption

### 2.1 GPG Key Generation

```bash
cat > gpg-setup.sh << 'EOF'
#!/bin/bash

echo "=== GPG Key Management ==="

echo "1. Generate new key (interactive):"
echo "  gpg --full-generate-key"

echo -e "\n2. List keys:"
gpg --list-keys

echo -e "\n3. List secret keys:"
gpg --list-secret-keys

echo -e "\n4. Generate key non-interactively:"
cat > key-params << 'PARAMS'
%echo Generating test key
Key-Type: RSA
Key-Length: 2048
Subkey-Type: RSA
Subkey-Length: 2048
Name-Real: Test User
Name-Email: test@example.com
Expire-Date: 1y
Passphrase: testpass123
%commit
%echo Key generation complete
PARAMS

echo "  gpg --batch --generate-key key-params"

EOF

chmod +x gpg-setup.sh
./gpg-setup.sh
```

### 2.2 File Encryption with GPG

```bash
cat > gpg-encrypt-files.sh << 'EOF'
#!/bin/bash

echo "=== GPG File Encryption ==="

# Create test file
echo "This is sensitive information" > sensitive.txt
echo "Account: 1234-5678-9012" >> sensitive.txt

echo "1. Symmetric encryption (password-based):"
gpg --symmetric --cipher-algo AES256 sensitive.txt
echo "  Created: sensitive.txt.gpg"

echo -e "\n2. Decrypt:"
echo "  gpg --decrypt sensitive.txt.gpg > decrypted.txt"

echo -e "\n3. Public key encryption (if you have a key):"
echo "  gpg --encrypt --recipient test@example.com sensitive.txt"

echo -e "\n4. Sign and encrypt:"
echo "  gpg --encrypt --sign --recipient test@example.com sensitive.txt"

echo -e "\n5. Decrypt and verify:"
echo "  gpg --decrypt sensitive.txt.gpg"

# Create practical example
cat > encrypt.sh << 'SCRIPT'
#!/bin/bash
FILE=$1
if [ -z "$FILE" ]; then
    echo "Usage: $0 <file>"
    exit 1
fi

gpg --symmetric --cipher-algo AES256 "$FILE"
if [ $? -eq 0 ]; then
    echo "Encrypted: ${FILE}.gpg"
    echo "Remove original? (y/n)"
    read -r answer
    if [ "$answer" = "y" ]; then
        shred -u "$FILE"
        echo "Original securely deleted"
    fi
fi
SCRIPT

chmod +x encrypt.sh
echo -e "\nCreated encrypt.sh helper script"

EOF

chmod +x gpg-encrypt-files.sh
./gpg-encrypt-files.sh
```

### 2.3 GPG Key Management

```bash
cat > gpg-key-management.sh << 'EOF'
#!/bin/bash

cat << 'GUIDE'
=== GPG Key Operations ===

Export Keys:
  gpg --export --armor user@example.com > public.key
  gpg --export-secret-keys --armor user@example.com > private.key

Import Keys:
  gpg --import public.key
  gpg --import private.key

Trust Keys:
  gpg --edit-key user@example.com
  > trust
  > 5 (ultimate)
  > quit

Delete Keys:
  gpg --delete-keys user@example.com        # Public
  gpg --delete-secret-keys user@example.com # Secret

List Keys:
  gpg --list-keys
  gpg --list-secret-keys
  gpg --list-sigs

Keyserver Operations:
  gpg --keyserver keys.gnupg.net --send-keys KEY_ID
  gpg --keyserver keys.gnupg.net --recv-keys KEY_ID
  gpg --keyserver keys.gnupg.net --search-keys user@example.com

GUIDE

EOF

chmod +x gpg-key-management.sh
./gpg-key-management.sh
```

## Part 3: Encrypted Filesystems

### 3.1 eCryptfs for Home Directory

```bash
cat > ecryptfs-demo.sh << 'EOF'
#!/bin/bash

echo "=== eCryptfs Encrypted Filesystem ==="

if ! command -v ecryptfs-setup-private &> /dev/null; then
    echo "Install: sudo apt-get install ecryptfs-utils"
    exit 1
fi

cat << 'INFO'
eCryptfs encrypts individual directories transparently:

1. Setup encrypted home:
   ecryptfs-setup-private

2. Mount encrypted directory:
   ecryptfs-mount-private

3. Unmount:
   ecryptfs-umount-private

4. Migrate existing home:
   sudo ecryptfs-migrate-home -u username

Advantages:
- Per-file encryption
- Transparent to applications
- No need for separate partition

Use cases:
- User home directories
- Sensitive data folders

INFO

EOF

chmod +x ecryptfs-demo.sh
./ecryptfs-demo.sh
```

### 3.2 Using encfs

```bash
cat > encfs-demo.sh << 'EOF'
#!/bin/bash

echo "=== EncFS Encrypted Filesystem ==="

if ! command -v encfs &> /dev/null; then
    echo "Install: sudo apt-get install encfs"
    exit 1
fi

cat << 'DEMO'
EncFS provides encrypted overlay filesystem:

1. Create encrypted directory:
   mkdir ~/encrypted
   mkdir ~/decrypted
   encfs ~/encrypted ~/decrypted

2. Use the mounted directory:
   echo "secret" > ~/decrypted/file.txt
   # File is stored encrypted in ~/encrypted

3. Unmount:
   fusermount -u ~/decrypted

4. Remount:
   encfs ~/encrypted ~/decrypted

5. View encrypted data:
   ls ~/encrypted
   cat ~/encrypted/*  # Gibberish

Example script:

DEMO

cat > use-encfs.sh << 'SCRIPT'
#!/bin/bash

ENCRYPTED_DIR="$HOME/my-encrypted"
MOUNT_POINT="$HOME/my-decrypted"

case "$1" in
    mount)
        mkdir -p "$ENCRYPTED_DIR" "$MOUNT_POINT"
        encfs "$ENCRYPTED_DIR" "$MOUNT_POINT"
        ;;
    umount)
        fusermount -u "$MOUNT_POINT"
        ;;
    status)
        mount | grep encfs
        ;;
    *)
        echo "Usage: $0 {mount|umount|status}"
        ;;
esac
SCRIPT

chmod +x use-encfs.sh
echo "Created use-encfs.sh helper"

EOF

chmod +x encfs-demo.sh
./encfs-demo.sh
```

## Part 4: OpenSSL Encryption

### 4.1 File Encryption with OpenSSL

```bash
cat > openssl-encrypt.sh << 'EOF'
#!/bin/bash

echo "=== OpenSSL File Encryption ==="

# Create test data
echo "Confidential Information" > data.txt
echo "Password: secretpass" >> data.txt

echo "1. Encrypt file with AES-256-CBC:"
openssl enc -aes-256-cbc -salt -in data.txt -out data.txt.enc -pass pass:mypassword
echo "  Created: data.txt.enc"

echo -e "\n2. Decrypt file:"
openssl enc -d -aes-256-cbc -in data.txt.enc -out data-decrypted.txt -pass pass:mypassword
echo "  Created: data-decrypted.txt"

echo -e "\n3. Verify:"
diff data.txt data-decrypted.txt && echo "  Files match!" || echo "  Files differ!"

echo -e "\n4. Using base64 encoding:"
openssl enc -aes-256-cbc -salt -in data.txt -a -out data-base64.enc -pass pass:mypassword

echo -e "\n5. Available ciphers:"
openssl enc -ciphers | head -3

# Create encryption script
cat > ssl-encrypt.sh << 'SCRIPT'
#!/bin/bash

encrypt_file() {
    local file=$1
    local password=$2
    
    if [ ! -f "$file" ]; then
        echo "File not found: $file"
        return 1
    fi
    
    openssl enc -aes-256-cbc -salt -pbkdf2 \
        -in "$file" -out "${file}.enc" -pass "pass:$password"
    
    if [ $? -eq 0 ]; then
        echo "Encrypted: ${file}.enc"
    fi
}

decrypt_file() {
    local file=$1
    local password=$2
    local outfile="${file%.enc}"
    
    openssl enc -d -aes-256-cbc -pbkdf2 \
        -in "$file" -out "$outfile" -pass "pass:$password"
    
    if [ $? -eq 0 ]; then
        echo "Decrypted: $outfile"
    fi
}

case "$1" in
    enc)
        encrypt_file "$2" "$3"
        ;;
    dec)
        decrypt_file "$2" "$3"
        ;;
    *)
        echo "Usage: $0 {enc|dec} <file> <password>"
        ;;
esac
SCRIPT

chmod +x ssl-encrypt.sh
echo -e "\nCreated ssl-encrypt.sh helper"

EOF

chmod +x openssl-encrypt.sh
./openssl-encrypt.sh
```

### 4.2 Certificate and Key Generation

```bash
cat > openssl-certs.sh << 'EOF'
#!/bin/bash

echo "=== OpenSSL Certificates and Keys ==="

echo "1. Generate RSA private key:"
openssl genrsa -out private.key 2048
echo "  Created: private.key"

echo -e "\n2. Generate public key from private:"
openssl rsa -in private.key -pubout -out public.key
echo "  Created: public.key"

echo -e "\n3. Generate self-signed certificate:"
openssl req -new -x509 -key private.key -out certificate.crt -days 365 \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=example.com"
echo "  Created: certificate.crt"

echo -e "\n4. View certificate:"
openssl x509 -in certificate.crt -text -noout | head -20

echo -e "\n5. Encrypt with public key:"
echo "Secret message" > message.txt
openssl rsautl -encrypt -pubin -inkey public.key -in message.txt -out message.enc

echo -e "\n6. Decrypt with private key:"
openssl rsautl -decrypt -inkey private.key -in message.enc -out message-dec.txt
cat message-dec.txt

EOF

chmod +x openssl-certs.sh
./openssl-certs.sh
```

## Challenge Exercises

### Challenge 1: Encrypted Backup System

Create automated encrypted backup:

**Task:**
1. Create backup script
2. Encrypt backup with GPG
3. Rotate old backups
4. Test restore procedure

<details>
<summary>Solution</summary>

```bash
#!/bin/bash
BACKUP_DIR="/backup"
SOURCE="/var/data"
DATE=$(date +%Y%m%d)
BACKUP_FILE="backup-$DATE.tar.gz"

# Create backup
tar czf "/tmp/$BACKUP_FILE" "$SOURCE"

# Encrypt
gpg --symmetric --cipher-algo AES256 \
    "/tmp/$BACKUP_FILE"

# Move to backup location
mv "/tmp/${BACKUP_FILE}.gpg" "$BACKUP_DIR/"

# Remove temp
rm "/tmp/$BACKUP_FILE"

# Rotate (keep 7 days)
find "$BACKUP_DIR" -name "backup-*.tar.gz.gpg" -mtime +7 -delete
```
</details>

### Challenge 2: Encrypted Communication

Implement secure file transfer:

**Task:**
1. Setup GPG keys on two systems
2. Exchange public keys
3. Encrypt and send file
4. Decrypt and verify

<details>
<summary>Solution</summary>

```bash
# System A:
gpg --generate-key
gpg --export --armor alice@example.com > alice-pub.key
scp alice-pub.key bob@systemb:

# System B:
gpg --import alice-pub.key
gpg --sign-key alice@example.com

# Encrypt file:
gpg --encrypt --sign --recipient alice@example.com secret.txt
scp secret.txt.gpg alice@systema:

# System A decrypt:
gpg --decrypt secret.txt.gpg > secret.txt
```
</details>

### Challenge 3: Full Disk Encryption

Configure encrypted root filesystem:

**Task:**
1. Plan partition layout
2. Setup LUKS on root
3. Configure initramfs
4. Test boot process

<details>
<summary>Hint</summary>

```bash
# During installation or:
cryptsetup luksFormat /dev/sda2
cryptsetup luksOpen /dev/sda2 cryptroot
mkfs.ext4 /dev/mapper/cryptroot

# Update /etc/crypttab:
cryptroot UUID=<uuid> none luks

# Update /etc/fstab:
/dev/mapper/cryptroot / ext4 defaults 0 1

# Update initramfs:
update-initramfs -u
```
</details>

## Verification Checklist

- [ ] Create LUKS encrypted volume
- [ ] Mount and use encrypted filesystem
- [ ] Manage LUKS keys
- [ ] Encrypt files with GPG
- [ ] Use OpenSSL for encryption
- [ ] Backup and restore encrypted data

## Quick Reference

```bash
# LUKS
cryptsetup luksFormat device
cryptsetup luksOpen device name
cryptsetup luksClose name
cryptsetup luksDump device

# GPG
gpg --symmetric file
gpg --decrypt file.gpg
gpg --encrypt --recipient user@example.com file
gpg --list-keys

# OpenSSL
openssl enc -aes-256-cbc -in file -out file.enc
openssl enc -d -aes-256-cbc -in file.enc -out file
openssl genrsa -out key.pem 2048
```

## Cleanup

```bash
cd ~/encryption-lab

# Close encrypted volumes
sudo umount /mnt/encrypted 2>/dev/null
sudo cryptsetup luksClose myencrypted 2>/dev/null

# Remove test files
rm -f encrypted.img *.txt *.enc *.gpg *.key *.crt

# Remove GPG test keys if created
# gpg --delete-secret-keys test@example.com
# gpg --delete-keys test@example.com
```

## Additional Resources

- LUKS: https://gitlab.com/cryptsetup/cryptsetup
- GPG Handbook: https://www.gnupg.org/gph/en/manual.html
- OpenSSL Documentation: https://www.openssl.org/docs/
- Linux Encryption HOWTO

---

**Next Lab:** [Lab 04: Auditing](lab04-auditing.md)
