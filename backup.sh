#!/bin/bash
# Usage: ./backup.sh <source_folder> <backup_folder>
set -u

if [ "$#" -ne 2 ]; then
  echo "Usage: ./backup.sh <source_folder> <backup_folder>"
  exit 1
fi

SRC="$1"
DEST="$2"

if [ ! -d "$SRC" ]; then
  echo "Error: source folder not found: $SRC"
  exit 1
fi

# 3. Make the timestamp and the backup folder
STAMP=$(date +%Y-%m-%d_%H%M)
mkdir -p "$DEST"
FILE="$DEST/backup-$STAMP.tar.gz"

# 4. Make the backup, and report if it failed
if tar -czf "$FILE" -C "$(dirname "$SRC")" "$(basename "$SRC")"; then
  echo "Backup created: $FILE"
else
  echo "Error: backup failed"
  exit 1
fi

# 5. Keep only the newest 5 backups
ls -1 "$DEST"/backup-*.tar.gz | sort -r | tail -n +6 | xargs -r rm

echo "Backups kept:"
ls -1 "$DEST"