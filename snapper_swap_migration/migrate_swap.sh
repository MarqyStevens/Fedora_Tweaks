#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

echo "==========================================="
echo " Starting Btrfs Swap Migration"
echo "==========================================="

echo "1. Disabling old swapfile..."
swapoff /swapfile || true

echo "2. Deleting old swapfile to safely free up 64GB of space..."
rm -f /swapfile

echo "3. Creating dedicated /swap Btrfs subvolume..."
# Ignore error if it already exists
btrfs subvolume create /swap || true

echo "4. Disabling Copy-on-Write (CoW) for the new swap directory..."
chattr +C /swap

echo "5. Creating new 64GB swapfile (this may take a minute)..."
fallocate -l 64G /swap/swapfile
chmod 600 /swap/swapfile

echo "6. Formatting and enabling the new swapfile..."
mkswap /swap/swapfile
swapon /swap/swapfile

echo "7. Calculating new physical resume offset for hibernation..."
NEW_OFFSET=$(btrfs inspect-internal map-swapfile -r /swap/swapfile)
if [ -z "$NEW_OFFSET" ]; then
    echo "ERROR: Failed to calculate resume offset!"
    exit 1
fi
echo "New resume offset calculated: $NEW_OFFSET"

echo "8. Updating /etc/fstab..."
# Replace the exact mount path
sed -i 's|^/swapfile |/swap/swapfile |' /etc/fstab

echo "9. Updating /etc/default/grub with new resume offset..."
sed -i "s|resume_offset=[0-9]*|resume_offset=${NEW_OFFSET}|g" /etc/default/grub

echo "10. Rebuilding GRUB configuration..."
grub2-mkconfig -o /boot/grub2/grub.cfg

echo "==========================================="
echo " Done! Swap migration is complete."
echo "==========================================="
