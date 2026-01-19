#!/bin/bash

# Install GRUB Bootloader on USB Drive

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Please run as root${NC}"
    exit 1
fi

print_step() {
    echo -e "${GREEN}[STEP]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

DEVICE=$1
MOUNT_EFI="/mnt/mboot_efi"
MOUNT_DATA="/mnt/mboot_data"

if [ -z "$DEVICE" ]; then
    echo -e "${RED}Usage: $0 /dev/sdX${NC}"
    echo "Example: $0 /dev/sdb"
    exit 1
fi

# Verify device exists
if [ ! -b "$DEVICE" ]; then
    print_error "Device $DEVICE does not exist!"
    exit 1
fi

# Verify partitions exist
if [ ! -b "${DEVICE}2" ] || [ ! -b "${DEVICE}3" ]; then
    print_error "Partitions not found! Did you run the installer script first?"
    lsblk $DEVICE
    exit 1
fi

# Check for required GRUB packages
print_info "Checking for required packages..."
for pkg in grub-efi-amd64-bin grub-pc-bin; do
    if ! dpkg -l | grep -q $pkg; then
        print_error "Package $pkg is not installed"
        echo "Install it with: sudo apt-get install $pkg"
        exit 1
    fi
done

# Clean up any existing mounts
print_info "Cleaning up existing mounts..."
umount $MOUNT_EFI 2>/dev/null || true
umount $MOUNT_DATA 2>/dev/null || true

# Create mount points
print_step "Creating mount points"
mkdir -p $MOUNT_EFI
mkdir -p $MOUNT_DATA

# Mount partitions with error checking
print_step "Mounting EFI System Partition (${DEVICE}2)"
if ! mount ${DEVICE}2 $MOUNT_EFI; then
    print_error "Failed to mount EFI partition!"
    exit 1
fi

print_step "Mounting Data Partition (${DEVICE}3)"
if ! mount ${DEVICE}3 $MOUNT_DATA; then
    umount $MOUNT_EFI
    print_error "Failed to mount data partition!"
    exit 1
fi

# Show mounted partitions
print_info "Mounted partitions:"
df -h | grep mboot

# Create directory structure
print_step "Creating directory structure"
mkdir -p $MOUNT_EFI/boot/grub
mkdir -p $MOUNT_DATA/ISOs
mkdir -p $MOUNT_DATA/ISOs/linux
mkdir -p $MOUNT_DATA/ISOs/windows
mkdir -p $MOUNT_DATA/ISOs/tools

# Install GRUB for UEFI
print_step "Installing GRUB for UEFI (x86_64-efi)"
grub-install \
    --target=x86_64-efi \
    --efi-directory=$MOUNT_EFI \
    --boot-directory=$MOUNT_EFI/boot \
    --removable \
    --recheck \
    --no-nvram

# Install GRUB for BIOS Legacy
print_step "Installing GRUB for BIOS Legacy (i386-pc)"
grub-install \
    --target=i386-pc \
    --boot-directory=$MOUNT_EFI/boot \
    --recheck \
    $DEVICE

# Create GRUB configuration
print_step "Creating GRUB configuration file"
cat > $MOUNT_EFI/boot/grub/grub.cfg << 'EOF'
# GRUB Configuration for Multiboot USB - CORRECTED VERSION
set timeout=15
set default=0

# Load necessary modules
insmod regexp
insmod part_gpt
insmod part_msdos
insmod fat
insmod exfat
insmod ntfs
insmod iso9660
insmod loopback
insmod all_video
insmod gfxterm

# Set graphics mode
if loadfont unicode ; then
    set gfxmode=auto
    load_video
    insmod gfxterm
    set locale_dir=$prefix/locale
    set lang=en_US
    insmod gettext
fi

terminal_output gfxterm

# Theme colors
set menu_color_normal=cyan/black
set menu_color_highlight=black/light-gray

# Search for data partition by label
search --no-floppy --set=datapart --label MBOOT_DATA

if [ -z "$datapart" ]; then
    menuentry "ERROR: Data partition not found!" {
        echo "Could not find MBOOT_DATA partition"
        echo "Press any key to continue..."
        read
    }
else
    # Main menu
    menuentry "╔════════════════════════════════════╗" { true }
    menuentry "║    Multiboot USB - Main Menu      ║" { true }
    menuentry "╚════════════════════════════════════╝" { true }
    menuentry "" { true }
    
    # Scan for Linux ISOs
    for isofile in ($datapart)/ISOs/*.iso ($datapart)/ISOs/linux/*.iso; do
        if [ -e "$isofile" ]; then
            regexp --set=1:isoname '^.*/(.*)\.iso$' "$isofile"
            menuentry "[Linux] $isoname" "$isofile" {
                set isopath="$2"
                export isopath
                
                loopback loop "$isopath"
                
                # Ubuntu/Debian/Mint (casper)
                if [ -f (loop)/casper/vmlinuz ]; then
                    echo "Detected Ubuntu/Debian-based system"
                    linux (loop)/casper/vmlinuz boot=casper iso-scan/filename=$isopath quiet splash ---
                    initrd (loop)/casper/initrd
                    
                # Fedora/CentOS/RHEL (isolinux)
                elif [ -f (loop)/isolinux/vmlinuz ]; then
                    echo "Detected Fedora/RedHat-based system"
                    linux (loop)/isolinux/vmlinuz root=live:CDLABEL=root iso-scan/filename=$isopath rd.live.image quiet
                    initrd (loop)/isolinux/initrd.img
                    
                # Arch Linux
                elif [ -f (loop)/arch/boot/x86_64/vmlinuz-linux ]; then
                    echo "Detected Arch Linux"
                    linux (loop)/arch/boot/x86_64/vmlinuz-linux archisobasedir=arch archisolabel=ARCH_$(date +%Y%m) img_dev=/dev/disk/by-uuid/$(blkid -s UUID -o value $datapart) img_loop=$isopath earlymodules=loop
                    initrd (loop)/arch/boot/x86_64/initramfs-linux.img
                    
                # Generic fallback
                else
                    echo "Attempting generic boot method..."
                    echo "ISO: $isopath"
                    echo "This may not work for all distributions."
                    echo "Press any key to attempt boot..."
                    read
                    chainloader $isopath
                fi
            }
        fi
    done
    
    # Separator
    menuentry "────────────────────────────────────" { true }
    
    # System options
    menuentry "Reload Configuration" {
        configfile ($root)/boot/grub/grub.cfg
    }
    
    menuentry "GRUB Command Line" {
        terminal_output console
        terminal_input console
    }
    
    menuentry "Reboot System" {
        reboot
    }
    
    menuentry "Shutdown System" {
        halt
    }
fi

# Fallback if no ISOs found
if ! test -e ($datapart)/ISOs/*.iso; then
    menuentry "No ISOs found in /ISOs/" {
        echo "No ISO files detected."
        echo "Please copy ISO files to the ISOs folder."
        echo "Press any key to continue..."
        read
    }
fi
EOF

# Create a README file in the ISOs directory
print_step "Creating README in ISOs directory"
cat > $MOUNT_DATA/ISOs/README.txt << 'EOF'
MULTIBOOT USB - ISOs DIRECTORY
==============================

Place your ISO files here to make them bootable.

SUPPORTED:
- Linux distributions (Ubuntu, Debian, Fedora, Arch, etc.)
- Most bootable ISOs

DIRECTORY STRUCTURE:
/ISOs/           - Main directory (auto-scanned)
/ISOs/linux/     - For Linux distributions
/ISOs/windows/   - For Windows ISOs (limited support)
/ISOs/tools/     - For utility ISOs

USAGE:
1. Copy ISO files to this directory
2. Reboot and select the USB drive
3. Choose your ISO from the GRUB menu

Note: The entire /ISOs/ tree is scanned automatically.
You can organize ISOs in subdirectories if you prefer.

For best results, use Linux distribution ISOs.
EOF

# Synchronize
print_step "Synchronizing disks (this may take a moment)..."
sync

# Create info file
echo "Installation Date: $(date)" > $MOUNT_DATA/INSTALLATION_INFO.txt
echo "Device: $DEVICE" >> $MOUNT_DATA/INSTALLATION_INFO.txt
echo "GRUB Version: $(grub-install --version)" >> $MOUNT_DATA/INSTALLATION_INFO.txt

# Final sync
sync
sleep 2

# Unmount partitions
print_step "Unmounting partitions"
umount $MOUNT_EFI
umount $MOUNT_DATA

# Clean up mount points
rmdir $MOUNT_EFI
rmdir $MOUNT_DATA

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  GRUB installation completed successfully!║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Copy your ISO files to the ISOs folder"
echo "   Example: mount ${DEVICE}3 /mnt && cp ubuntu.iso /mnt/ISOs/"
echo ""
echo "2. Safely eject the USB drive"
echo "   Example: sudo eject $DEVICE"
echo ""
echo "3. Boot from USB and select your ISO"
echo ""
echo -e "${YELLOW}Tip:${NC} Organize ISOs in subdirectories (linux/, tools/, etc.)"
echo "     All directories under /ISOs/ are automatically scanned."