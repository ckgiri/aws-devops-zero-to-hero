#!/bin/bash
# mount-data-volume.sh: format (if empty) and mount the first unused disk at /data.
# Safe to run twice: it never formats a disk that already has a file system.
set -euo pipefail

MOUNT_POINT=/data

# Disks (not partitions) with no partitions, no file system and no mount point
DEVICE=$(lsblk -dpno NAME,TYPE | awk '$2 == "disk" {print $1}' | while read -r dev; do
  if [ "$(lsblk -no NAME "$dev" | wc -l)" -eq 1 ] && [ -z "$(lsblk -no FSTYPE "$dev")" ]; then
    echo "$dev"
  fi
done | head -n 1)

if [ -z "$DEVICE" ]; then
  echo "No empty disk found. Already mounted?"
  df -h "$MOUNT_POINT" 2>/dev/null || true
  exit 0
fi

echo "Formatting $DEVICE as ext4"
mkfs.ext4 -q "$DEVICE"
mkdir -p "$MOUNT_POINT"

UUID=$(blkid -s UUID -o value "$DEVICE")
# nofail: the instance still boots if this disk is missing
echo "UUID=$UUID $MOUNT_POINT ext4 defaults,nofail 0 2" >> /etc/fstab
mount -a

df -h "$MOUNT_POINT"
