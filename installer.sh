#!/bin/bash

# Multiboot USB Installer Script
# This script allows users to create a multiboot USB drive with multiple ISO images.
# WARNING: This script will erase all data on the specified USB drive.

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Check for root privileges
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Please run as root${NC}"
    exit 1
fi

# Function to display messages
print_step() {
    echo -e "${GREEN}[STEP]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Function to list available USB drives
list_devices() {
    echo "Available devices:"
    lsblk -d -o NAME,SIZE,TYPE,VENDOR,MODEL | grep 'disk'
}

# Function to completely clean the device
clean_device() {
    local device=$1
    
    print_step "Cleaning device $device completely..."
    
    # Unmount all partitions
    print_info "Unmounting all partitions..."
    for part in ${device}*[0-9]; do
        umount $part 2>/dev/null || true
        swapoff $part 2>/dev/null || true
    done
    
    # Kill processes using the device
    fuser -km ${device} 2>/dev/null || true
    sleep 1
    
    # Remove device mapper mappings
    dmsetup remove_all 2>/dev/null || true
    
    # Remove partition mappings
    partx -d $device 2>/dev/null || true
    sleep 1
    
    # Wipe filesystem signatures
    print_info "Wiping filesystem signatures..."
    wipefs -a -f $device 2>/dev/null || true
    
    # Zero out the beginning of the disk
    print_info "Zeroing out partition table..."
    dd if=/dev/zero of=$device bs=1M count=100 status=progress 2>/dev/null || true
    sync
    
    # Flush buffers
    blockdev --flushbufs $device 2>/dev/null || true
    
    # Final cleanup
    partx -d $device 2>/dev/null || true
    sleep 2
}

# Function to wait for partitions to appear
wait_for_partitions() {
    local device=$1
    local expected_count=$2
    local max_wait=30
    local count=0
    
    print_info "Waiting for partitions to be recognized..."
    
    while [ $count -lt $max_wait ]; do
        partprobe $device 2>/dev/null || true
        udevadm settle --timeout=5 2>/dev/null || true
        
        local part_count=$(ls ${device}*[0-9] 2>/dev/null | wc -l)
        
        if [ "$part_count" -ge "$expected_count" ]; then
            print_info "All partitions detected!"
            sleep 2
            return 0
        fi
        
        sleep 1
        count=$((count + 1))
    done
    
    print_warning "Timeout waiting for partitions, continuing anyway..."
    return 1
}

# Main installation function
install_multiboot() {
    local device=$1
    
    # Complete device cleanup
    clean_device $device
    
    print_step "Creating new GPT partition table on $device"
    parted -s $device mklabel gpt
    sync
    sleep 2
    
    # Partition 1: BIOS Boot Partition - 2MB
    print_step "Creating BIOS Boot Partition (2MB)"
    parted -s $device mkpart primary 1MiB 3MiB
    parted -s $device set 1 bios_grub on
    sync
    
    # Partition 2: EFI System Partition - 512MB (augmenté pour plus de stabilité)
    print_step "Creating EFI System Partition (512MB)"
    parted -s $device mkpart primary fat32 3MiB 515MiB
    parted -s $device set 2 esp on
    sync
    
    # Partition 3: Data Partition - Remaining space
    print_step "Creating Data Partition (remaining space)"
    parted -s $device mkpart primary 515MiB 100%
    sync
    
    # Wait for kernel to recognize partitions
    wait_for_partitions $device 3
    
    # Show created partitions
    print_info "Partition table created:"
    parted -s $device print
    echo ""
    
    # Format partitions
    print_step "Formatting EFI System Partition (FAT32)"
    # Wait for partition device to exist
    local retry=0
    while [ ! -b "${device}2" ] && [ $retry -lt 10 ]; do
        sleep 1
        retry=$((retry + 1))
    done
    
    if [ -b "${device}2" ]; then
        mkfs.vfat -F 32 -n "MBOOT_EFI" ${device}2
    else
        print_error "Partition ${device}2 not found!"
        exit 1
    fi
    
    print_step "Formatting Data Partition (exFAT)"
    retry=0
    while [ ! -b "${device}3" ] && [ $retry -lt 10 ]; do
        sleep 1
        retry=$((retry + 1))
    done
    
    if [ -b "${device}3" ]; then
        mkfs.exfat -n "MBOOT_DATA" ${device}3
    else
        print_error "Partition ${device}3 not found!"
        exit 1
    fi
    
    # Final sync and partition table refresh
    print_step "Finalizing..."
    sync
    partprobe $device
    udevadm settle
    sleep 3
    
    print_step "Partitioning completed successfully!"
    echo ""
    echo "Final structure:"
    lsblk $device
    echo ""
    parted -s $device print
}

# Main program
echo "==================================================="
echo "     Multiboot USB Installer - CORRECTED"
echo "==================================================="
echo ""

# Check for required tools
for tool in parted mkfs.vfat mkfs.exfat wipefs; do
    if ! command -v $tool &> /dev/null; then
        print_error "Required tool '$tool' is not installed"
        exit 1
    fi
done

list_devices
echo ""

read -p "Enter the device path (e.g., /dev/sdb): " usb_device

# Validation
if [ ! -b "$usb_device" ]; then
    print_error "The specified device does not exist."
    exit 1
fi

# Check if it's not a system disk
if echo "$usb_device" | grep -qE "sda|nvme0n1"; then
    print_warning "You selected what appears to be a system disk!"
    read -p "Are you ABSOLUTELY sure? Type 'YES I AM SURE': " confirm_sys
    if [ "$confirm_sys" != "YES I AM SURE" ]; then
        echo "Operation cancelled for safety."
        exit 0
    fi
fi

# Final confirmation
print_warning "ALL DATA ON $usb_device WILL BE PERMANENTLY ERASED!"
echo "Current device info:"
lsblk $usb_device
echo ""
read -p "Type 'DELETE ALL DATA' to continue: " confirmation

if [ "$confirmation" != "DELETE ALL DATA" ]; then
    echo "Operation cancelled."
    exit 0
fi

# Run installation
install_multiboot "$usb_device"

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Installation completed successfully!     ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════╝${NC}"
echo ""
echo "Next step: Run the GRUB installer script"
echo "Example: sudo ./grub_installer.sh $usb_device"