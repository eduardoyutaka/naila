#!/bin/sh
# Entrypoint of the `backup` Kamal accessory: installs the PostgreSQL 17 client
# and OpenSSH, then runs pg_backup.sh every day at 06:30 UTC (03:30 in
# São Paulo, after the 03:00 sensor-reading partition job).
set -eu

apk add --no-cache postgresql17-client openssh-client >/dev/null

# crond starts jobs with an empty environment; hand the container's env over.
export -p | grep -E '^export (PG|STORAGE_BOX|BACKUP_)' > /backup/env.sh
chmod 600 /backup/env.sh

echo '30 6 * * * . /backup/env.sh && sh /backup/pg_backup.sh >> /proc/1/fd/1 2>&1' | crontab -

echo "[backup] scheduled daily at 06:30 UTC"
exec crond -f -l 8
