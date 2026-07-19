# Swapfile Migration Plan

We will move your massive 64GB swapfile into a dedicated Btrfs subvolume so `snapper` can snapshot your system without complaining, while ensuring your hibernation still works flawlessly.

> [!CAUTION]
> This process involves temporarily turning off your swap. If your RAM is currently 100% full, this could cause apps to crash. Please **save your work and close heavy applications** before we begin.

## Open Questions
- Do you have enough free space on your drive to temporarily hold *two* 64GB swapfiles? We will create the new one before deleting the old one for safety. If not, we will need to delete the old one first.

## Proposed Changes

We will create a bash script for you to run with `sudo` that safely automates this entire process, as my background agent cannot type your password. 

The script will perform the following steps:

### 1. Create Dedicated Subvolume
Create a new Btrfs subvolume specifically for swap.
- Create `/swap` subvolume.
- Disable Copy-on-Write (CoW) on the directory (CRITICAL for swapfiles).

### 2. Create and Enable New Swapfile
- `fallocate` a new 64GB file at `/swap/swapfile`.
- Format it with `mkswap` and enable it with `swapon`.

### 3. Calculate New Resume Offset
Use Btrfs native tools (`btrfs inspect-internal map-swapfile`) to calculate the exact physical block offset of the new swapfile so your computer knows where to wake up from hibernation.

### 4. Update System Configurations
- **[MODIFY]** `/etc/fstab`: Update the swap path from `/swapfile` to `/swap/swapfile`.
- **[MODIFY]** `/etc/default/grub`: Update `resume_offset=` to the new calculated number.
- Rebuild GRUB config to apply the changes to the bootloader.

### 5. Cleanup
- Turn off the old swapfile and delete it to free up the 64GB of space.

## Verification Plan
After the script completes, you can verify it worked by:
1. Running `swapon --show` to confirm `/swap/swapfile` is active.
2. Running `sudo snapper create -c timeline -d "test"` to confirm Snapper now works without error!
3. Performing a test hibernation to ensure it wakes up successfully.
