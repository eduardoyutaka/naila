#!/bin/sh
# Daily logical backup of the production database to the Hetzner Storage Box.
#
# Runs inside the `backup` Kamal accessory (see config/deploy.yml), scheduled by
# script/backup/entrypoint.sh. Can also be run by hand:
#
#   kamal accessory exec backup --reuse "sh /backup/pg_backup.sh"
#
# Layout on the Storage Box:
#   naila/daily/naila_production-YYYY-MM-DD.dump    last 7 kept
#   naila/weekly/naila_production-YYYY-MM-DD.dump   Sundays, last 4 kept
#
# Restore (custom format):
#   pg_restore --clean --if-exists --no-owner -d naila_production FILE.dump
set -eu

DATABASE="${BACKUP_DATABASE:-naila_production}"
REMOTE="${STORAGE_BOX:?STORAGE_BOX (user@host) is required}"
REMOTE_DIR="${BACKUP_REMOTE_DIR:-naila}"
KEEP_DAILY="${BACKUP_KEEP_DAILY:-7}"
KEEP_WEEKLY="${BACKUP_KEEP_WEEKLY:-4}"
SSH_KEY=/root/.ssh/storage_box
KNOWN_HOSTS=/backup/storage_box_known_hosts

log() { echo "[backup $(date -u +%Y-%m-%dT%H:%M:%SZ)] $*"; }

sftp_batch() {
  sftp -b - -P 23 -i "$SSH_KEY" \
    -o BatchMode=yes -o UserKnownHostsFile="$KNOWN_HOSTS" -o StrictHostKeyChecking=yes \
    "$REMOTE"
}

# Keep the newest $2 files in remote dir $1 (names sort by date).
prune() {
  dir=$1 keep=$2
  old=$(echo "ls -1 $REMOTE_DIR/$dir" | sftp_batch 2>/dev/null \
    | grep "${DATABASE}-.*\.dump$" | sed 's|.*/||' | sort -r | tail -n "+$((keep + 1))")
  for name in $old; do
    log "removing $dir/$name"
    echo "rm $REMOTE_DIR/$dir/$name" | sftp_batch >/dev/null
  done
}

# The private key arrives base64-encoded in an env var (a single line survives
# Kamal's secrets file); write it where ssh expects it.
mkdir -p /root/.ssh && chmod 700 /root/.ssh
echo "${BACKUP_SSH_KEY_B64:?BACKUP_SSH_KEY_B64 is required}" | base64 -d > "$SSH_KEY"
chmod 600 "$SSH_KEY"

stamp=$(date -u +%Y-%m-%d)
file="/tmp/${DATABASE}-${stamp}.dump"
trap 'rm -f "$file"' EXIT

log "dumping $DATABASE from ${PGHOST:-localhost}"
pg_dump --format=custom --no-owner --file="$file" "$DATABASE"
pg_restore --list "$file" >/dev/null # fails on a truncated or corrupt dump
size=$(du -h "$file" | cut -f1)

log "uploading $size to $REMOTE:$REMOTE_DIR/daily/"
# Create the folders on first run; "already exists" errors are expected.
printf -- '-mkdir %s\n' "$REMOTE_DIR" "$REMOTE_DIR/daily" "$REMOTE_DIR/weekly" | sftp_batch >/dev/null 2>&1 || true
{
  echo "put $file $REMOTE_DIR/daily/"
  if [ "$(date -u +%u)" = 7 ]; then echo "put $file $REMOTE_DIR/weekly/"; fi
} | sftp_batch >/dev/null

prune daily "$KEEP_DAILY"
prune weekly "$KEEP_WEEKLY"

log "done: ${DATABASE}-${stamp}.dump ($size)"
