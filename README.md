# Multiboot USB Creator

A powerful command-line tool to create a multiboot USB drive that can boot multiple ISO images from a single USB device. Supports both UEFI and Legacy BIOS systems.

## Table of Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Detailed Usage](#detailed-usage)
- [Supported Distributions](#supported-distributions)
- [Partition Structure](#partition-structure)
- [Troubleshooting](#troubleshooting)
- [Advanced Usage](#advanced-usage)
- [Safety Notes](#safety-notes)
- [FAQ](#faq)
- [Contributing](#contributing)

---

## Features

✅ **Dual Boot Support**: Works with both UEFI and Legacy BIOS systems  
✅ **Multiple ISOs**: Boot multiple operating systems from one USB drive  
✅ **Auto-detection**: Automatically detects and configures different Linux distributions  
✅ **Easy to Use**: Simple two-step installation process  
✅ **Flexible Storage**: Uses exFAT for large file support (>4GB ISOs)  
✅ **Organized**: Supports subdirectories for ISO organization  

---

## Requirements

### System Requirements

- Linux-based operating system (Ubuntu, Debian, Fedora, Arch, etc.)
- Root/sudo privileges
- USB drive (minimum 8GB recommended)

### Software Dependencies

```bash
# For Debian/Ubuntu-based systems
sudo apt-get update
sudo apt-get install parted grub2 grub-efi-amd64-bin grub-pc-bin \
                     exfat-utils exfat-fuse dosfstools

# For Fedora/RHEL-based systems
sudo dnf install parted grub2 grub2-efi-x64 grub2-pc \
                 exfat-utils fuse-exfat dosfstools

# For Arch Linux
sudo pacman -S parted grub dosfstools exfat-utils
```

---

## Installation

### Step 1: Download the Scripts

Clone or download the repository:

```bash
git clone https://github.com/yourusername/multiboot-usb-creator.git
cd multiboot-usb-creator
```

Or download the files manually:
- `installer.sh` - Partitioning and formatting script
- `grub_installer.sh` - GRUB bootloader installation script

### Step 2: Make Scripts Executable

```bash
chmod +x installer.sh grub_installer.sh
```

---

## Quick Start

### Complete Installation (3 Steps)

```bash
# 1. Identify your USB drive
lsblk

# 2. Run the installer (WARNING: This will erase all data!)
sudo ./installer.sh

# 3. Install GRUB bootloader
sudo ./grub_installer.sh /dev/sdX  # Replace X with your device letter
```

### Add ISO Files

```bash
# Mount the data partition
sudo mount /dev/sdX3 /mnt

# Copy ISO files
sudo cp ubuntu-22.04.iso /mnt/ISOs/
sudo cp fedora-39.iso /mnt/ISOs/linux/

# Unmount safely
sudo umount /mnt
sudo eject /dev/sdX
```

---

## Detailed Usage

### Phase 1: USB Drive Preparation

The `installer.sh` script performs the following operations:

1. **Device Selection**: Lists all available storage devices
2. **Confirmation**: Requires explicit confirmation to prevent accidental data loss
3. **Cleaning**: Completely wipes the selected device
4. **Partitioning**: Creates three partitions:
   - BIOS Boot Partition (2MB)
   - EFI System Partition (512MB)
   - Data Partition (remaining space)
5. **Formatting**: Formats partitions with appropriate filesystems

#### Running the Installer

```bash
sudo ./installer.sh
```

**Interactive Prompts:**

```
Available devices:
NAME   SIZE   TYPE VENDOR   MODEL
sdb    29.3G  disk SanDisk  Ultra
sdc    7.5G   disk Kingston DT101

Enter the device path (e.g., /dev/sdb): /dev/sdb

ALL DATA ON /dev/sdb WILL BE PERMANENTLY ERASED!
Current device info:
[device information displayed]

Type 'DELETE ALL DATA' to continue: DELETE ALL DATA
```

**Safety Features:**
- Requires typing exact confirmation phrase
- Extra confirmation for system disks (sda, nvme0n1)
- Shows device information before proceeding

### Phase 2: GRUB Installation

The `grub_installer.sh` script installs the bootloader:

1. **Validation**: Checks for existing partitions
2. **Mounting**: Mounts EFI and Data partitions
3. **GRUB Installation**: Installs GRUB for both UEFI and BIOS
4. **Configuration**: Creates GRUB menu with ISO auto-detection
5. **Directory Structure**: Creates organized folder structure

#### Running GRUB Installer

```bash
sudo ./grub_installer.sh /dev/sdX
```

Replace `/dev/sdX` with your actual device (e.g., `/dev/sdb`).

**Expected Output:**

```
[STEP] Creating mount points
[STEP] Mounting EFI System Partition (/dev/sdb2)
[STEP] Mounting Data Partition (/dev/sdb3)
[STEP] Creating directory structure
[STEP] Installing GRUB for UEFI (x86_64-efi)
[STEP] Installing GRUB for BIOS Legacy (i386-pc)
[STEP] Creating GRUB configuration file
[STEP] Synchronizing disks
[STEP] Unmounting partitions

╔════════════════════════════════════════════╗
║  GRUB installation completed successfully!║
╚════════════════════════════════════════════╝
```

### Phase 3: Adding ISO Files

#### Method 1: Direct Copy (Recommended)

```bash
# Mount the data partition
sudo mount /dev/sdX3 /mnt

# Copy ISOs
sudo cp /path/to/ubuntu.iso /mnt/ISOs/
sudo cp /path/to/fedora.iso /mnt/ISOs/linux/

# Unmount
sudo umount /mnt
```

#### Method 2: File Manager

1. Insert USB drive
2. Open file manager
3. Navigate to the USB drive
4. Copy ISO files to the `ISOs` folder

#### Directory Organization (Optional)

The `ISOs` folder supports subdirectories:

```
ISOs/
├── ubuntu-22.04.iso
├── linux/
│   ├── fedora-39.iso
│   ├── debian-12.iso
│   └── arch-2024.iso
├── tools/
│   ├── gparted-live.iso
│   └── clonezilla.iso
└── windows/
    └── Win11.iso
```

All subdirectories are automatically scanned.

---

## Supported Distributions

### Fully Supported (Tested)

| Distribution | Versions | Notes |
|-------------|----------|-------|
| Ubuntu | 18.04+ | Includes flavors (Kubuntu, Xubuntu, etc.) |
| Linux Mint | 19+ | All editions |
| Debian | 10+ | Live images work best |
| Fedora | 35+ | Workstation and Server |
| CentOS | 8+ | Stream and traditional |
| Arch Linux | Rolling | Official ISOs |
| Manjaro | All | All editions |
| Pop!_OS | 20.04+ | All versions |

### Partially Supported

| Distribution | Status | Workaround |
|-------------|--------|------------|
| Windows | Limited | May require manual configuration |
| FreeBSD | Experimental | Use chainloader method |
| OpenSUSE | Works | Some versions need tweaks |

### Detection Methods

The bootloader uses multiple detection strategies:

1. **Ubuntu/Debian Family** (casper)
   - Detects: `casper/vmlinuz`
   - Boot method: Casper live system

2. **Fedora/RHEL Family** (isolinux)
   - Detects: `isolinux/vmlinuz`
   - Boot method: Live image boot

3. **Arch Linux**
   - Detects: `arch/boot/x86_64/vmlinuz-linux`
   - Boot method: Arch-specific parameters

4. **Generic Fallback**
   - Method: Chainloader
   - For unknown ISO types

---

## Partition Structure

### Overview

```
USB Drive (/dev/sdX)
├── /dev/sdX1 - BIOS Boot (2MB, unformatted)
├── /dev/sdX2 - EFI System (512MB, FAT32, label: MBOOT_EFI)
└── /dev/sdX3 - Data (remaining, exFAT, label: MBOOT_DATA)
```

### Partition Details

#### Partition 1: BIOS Boot
- **Size**: 2MB
- **Type**: BIOS Boot Partition
- **Flag**: `bios_grub`
- **Purpose**: Stores GRUB core for Legacy BIOS systems
- **Filesystem**: None (raw GRUB data)

#### Partition 2: EFI System Partition (ESP)
- **Size**: 512MB
- **Type**: EFI System Partition
- **Flag**: `esp`
- **Filesystem**: FAT32
- **Label**: MBOOT_EFI
- **Purpose**: 
  - UEFI bootloader files
  - GRUB configuration
  - Boot directory structure

**Contents:**
```
/dev/sdX2 (MBOOT_EFI)
├── EFI/
│   └── BOOT/
│       ├── BOOTX64.EFI
│       └── grubx64.efi
└── boot/
    └── grub/
        ├── grub.cfg
        ├── i386-pc/
        └── x86_64-efi/
```

#### Partition 3: Data Partition
- **Size**: Remaining space (typically 7-500GB+)
- **Type**: Microsoft basic data
- **Filesystem**: exFAT
- **Label**: MBOOT_DATA
- **Purpose**: Store ISO files

**Contents:**
```
/dev/sdX3 (MBOOT_DATA)
├── ISOs/
│   ├── *.iso files
│   ├── linux/
│   ├── tools/
│   └── windows/
├── README.txt
└── INSTALLATION_INFO.txt
```

---

## Troubleshooting

### Common Issues

#### Issue: "Device not found" Error

**Problem**: Script cannot find the specified device.

**Solution**:
```bash
# List all block devices
lsblk

# Verify device exists
ls -l /dev/sd*

# Check device name (might be /dev/sdc instead of /dev/sdb)
```

#### Issue: Partitions Not Created

**Problem**: After running installer, partitions don't appear.

**Solutions**:
```bash
# Manually trigger partition table reload
sudo partprobe /dev/sdX
sudo udevadm settle

# Check kernel messages
dmesg | tail -20

# Verify partition table
sudo parted /dev/sdX print
```

#### Issue: "Cannot mount" Error

**Problem**: GRUB installer fails to mount partitions.

**Diagnostic**:
```bash
# Check if partitions exist
lsblk /dev/sdX

# Check filesystem type
sudo blkid /dev/sdX2
sudo blkid /dev/sdX3

# Try manual mount
sudo mount /dev/sdX2 /mnt
```

**Solution**:
```bash
# Reformat if corrupted
sudo mkfs.vfat -F 32 /dev/sdX2
sudo mkfs.exfat /dev/sdX3
```

#### Issue: USB Won't Boot

**Problem**: System doesn't recognize USB as bootable.

**Checklist**:
1. **BIOS/UEFI Settings**:
   - Enable USB boot in BIOS
   - Disable Secure Boot (if using UEFI)
   - Check boot order

2. **Boot Method**:
   - Try both UEFI and Legacy mode
   - Some systems need explicit boot device selection (F12, F11, ESC)

3. **Verification**:
```bash
# Check if GRUB was installed correctly
sudo mount /dev/sdX2 /mnt
ls -la /mnt/EFI/BOOT/
ls -la /mnt/boot/grub/
sudo umount /mnt
```

#### Issue: ISO Doesn't Boot

**Problem**: GRUB menu shows ISO but won't boot.

**Diagnosis**:
1. Check ISO integrity:
```bash
md5sum your-iso-file.iso
# Compare with official MD5 hash
```

2. Verify ISO is in correct location:
```bash
sudo mount /dev/sdX3 /mnt
ls -lh /mnt/ISOs/
sudo umount /mnt
```

3. Test with known-good ISO (Ubuntu 22.04)

**Solutions**:
- Use official ISO downloads only
- Some ISOs require specific boot parameters
- Try a different distribution

#### Issue: "No ISOs found" Message

**Problem**: GRUB shows "No ISOs found in /ISOs/".

**Checks**:
```bash
# Mount and verify
sudo mount /dev/sdX3 /mnt
ls -R /mnt/ISOs/
# Ensure files have .iso extension (lowercase)
sudo umount /mnt
```

**Fix**:
```bash
# ISOs must have .iso extension
mv myfile.ISO myfile.iso  # Rename if needed
```

### Advanced Troubleshooting

#### Completely Reset USB Drive

If everything fails, completely wipe and restart:

```bash
# WARNING: This erases ALL data on the device!
sudo dd if=/dev/zero of=/dev/sdX bs=1M count=100 status=progress
sudo partprobe /dev/sdX

# Then restart from step 1
sudo ./installer.sh
```

#### Manual Partition Creation

If the script fails, create partitions manually:

```bash
sudo parted /dev/sdX
  (parted) mklabel gpt
  (parted) mkpart primary 1MiB 3MiB
  (parted) set 1 bios_grub on
  (parted) mkpart primary fat32 3MiB 515MiB
  (parted) set 2 esp on
  (parted) mkpart primary 515MiB 100%
  (parted) quit

sudo mkfs.vfat -F 32 -n "MBOOT_EFI" /dev/sdX2
sudo mkfs.exfat -n "MBOOT_DATA" /dev/sdX3
```

#### Check GRUB Installation

```bash
# Verify GRUB files exist
sudo mount /dev/sdX2 /mnt

# Check UEFI GRUB
test -f /mnt/EFI/BOOT/BOOTX64.EFI && echo "UEFI OK" || echo "UEFI MISSING"

# Check Legacy GRUB
test -f /mnt/boot/grub/i386-pc/core.img && echo "BIOS OK" || echo "BIOS MISSING"

# Check configuration
cat /mnt/boot/grub/grub.cfg

sudo umount /mnt
```

---

## Advanced Usage

### Custom GRUB Configuration

Edit the GRUB configuration for custom entries:

```bash
# Mount EFI partition
sudo mount /dev/sdX2 /mnt

# Edit grub.cfg
sudo nano /mnt/boot/grub/grub.cfg

# Add custom entry (example)
menuentry "My Custom Entry" {
    set root=(hd0,gpt3)
    linux /path/to/vmlinuz root=/dev/sda1
    initrd /path/to/initrd.img
}

# Save and unmount
sudo umount /mnt
```

### Add Persistence to Ubuntu Live

For Ubuntu ISOs with persistent storage:

1. Create persistence file on data partition:
```bash
sudo mount /dev/sdX3 /mnt
sudo dd if=/dev/zero of=/mnt/casper-rw bs=1M count=4096
sudo mkfs.ext4 -L casper-rw /mnt/casper-rw
sudo umount /mnt
```

2. Modify GRUB entry to include persistence.

### Windows ISO Support (Experimental)

Windows ISOs require additional steps:

```bash
# Extract Windows ISO to a folder
mkdir /tmp/win
sudo mount -o loop Windows11.iso /tmp/win
sudo cp -r /tmp/win/* /mnt/windows11/

# Add custom GRUB entry for Windows
```

Note: Windows boot is complex and may not work in all cases.

### Using Different Filesystem

Replace exFAT with FAT32 for better compatibility:

```bash
# Edit installer.sh, replace:
mkfs.exfat -n "MBOOT_DATA" ${device}3

# With:
mkfs.vfat -F 32 -n "MBOOT_DATA" ${device}3
```

**Trade-off**: FAT32 has 4GB file size limit.

### Script Customization

#### Change Partition Sizes

Edit `installer.sh`:

```bash
# Default:
parted -s $device mkpart primary fat32 3MiB 515MiB  # 512MB EFI

# Custom (1GB EFI):
parted -s $device mkpart primary fat32 3MiB 1027MiB  # 1GB EFI
parted -s $device mkpart primary 1027MiB 100%
```

#### Change Labels

```bash
# In installer.sh
mkfs.vfat -F 32 -n "MY_EFI" ${device}2
mkfs.exfat -n "MY_DATA" ${device}3

# In grub_installer.sh, update:
search --no-floppy --set=datapart --label MY_DATA
```

---

## Safety Notes

### ⚠️ Critical Warnings

1. **Data Loss**: These scripts will PERMANENTLY ERASE all data on the target device
2. **Device Selection**: Double-check device name before proceeding
3. **System Disk**: Never use these scripts on your system disk (usually /dev/sda or /dev/nvme0n1)
4. **Backups**: Always backup important data before proceeding

### Best Practices

✅ **Always verify device name**:
```bash
lsblk
# Confirm device is your USB, not your hard drive
```

✅ **Eject properly**:
```bash
sudo eject /dev/sdX
# Wait for "OK to remove" before unplugging
```

✅ **Test ISOs**: Download from official sources only

✅ **Keep original ISOs**: Don't delete source ISOs after copying

### System Requirements Verification

Before using the USB:
- Check if target system supports USB boot
- Verify BIOS/UEFI boot settings
- Disable Secure Boot if using UEFI
- Some systems require specific key (F12, F11, ESC, DEL) to access boot menu

---

## FAQ

### General Questions

**Q: How many ISOs can I store?**  
A: Limited only by USB capacity. A 32GB USB can hold 5-10 ISOs typically.

**Q: Can I use this on Windows?**  
A: No, these scripts require Linux. Consider using Windows tools like Rufus or Ventoy.

**Q: Does this work on Mac?**  
A: macOS is not supported. Use macOS-specific tools or run Linux in a VM.

**Q: Will this damage my USB drive?**  
A: No, normal USB wear and tear only. Frequent rewrites reduce lifespan over time.

### Technical Questions

**Q: What's the difference between UEFI and BIOS?**  
A: UEFI is newer firmware (2010+), BIOS is older (pre-2010). This tool supports both.

**Q: Why exFAT instead of NTFS?**  
A: Better Linux compatibility and no 4GB file limit like FAT32.

**Q: Can I boot Windows ISOs?**  
A: Limited support. Windows ISOs are complex and may require manual configuration.

**Q: Do I need to reinstall GRUB when adding new ISOs?**  
A: No! GRUB automatically detects new ISOs. Just copy and reboot.

**Q: Can I still use the USB for regular file storage?**  
A: Yes! The data partition (MBOOT_DATA) can store any files alongside ISOs.

### Troubleshooting Questions

**Q: Why isn't my USB bootable?**  
A: Check BIOS settings, try both UEFI and Legacy mode, ensure Secure Boot is disabled.

**Q: GRUB shows but ISOs won't boot?**  
A: Verify ISO integrity, try a different ISO, check if distribution is supported.

**Q: Can I recover a failed installation?**  
A: Yes, just run `installer.sh` again to start fresh.

**Q: My USB is now smaller capacity?**  
A: Windows may only see the first partition. Use Disk Management or diskpart to access full capacity.

---

## Contributing

Contributions are welcome! Here's how:

### Reporting Issues

1. Check existing issues first
2. Provide detailed information:
   - Operating system and version
   - USB drive model and capacity
   - Complete error messages
   - Steps to reproduce

### Submitting Changes

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

### Testing

Before submitting:
- Test on multiple distributions
- Verify both UEFI and BIOS boot
- Check with various USB drive sizes
- Ensure backward compatibility

---

## License

This project is released under the MIT License.

## Acknowledgments

- GRUB development team
- Linux community
- Inspired by Ventoy project

---

## Support

- **Issues**: [GitHub Issues](https://github.com/codinggoline/multiboot-usb-creator/issues)
- **Discussions**: [GitHub Discussions](https://github.com/codinggoline/multiboot-usb-creator/discussions)
- **Documentation**: This README

---

## Version History

### v1.0.0 (Current)
- Initial release
- Support for Ubuntu, Fedora, Arch
- Dual UEFI/BIOS support
- Automatic ISO detection

---

**Created with ❤️ for the Linux community**