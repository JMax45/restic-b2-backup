# restic-b2-backup

Automated encrypted backups to Backblaze B2 using [Restic](https://restic.net/), with optional Telegram notifications and pre/post hook scripts. Runs as a systemd timer.

## Quick start

1. **Install restic**:
   ```bash
   apt install restic   # Debian/Ubuntu
   ```

2. **Copy files to the server**:
   ```bash
   cp restic-backup.sh /usr/local/bin/restic-backup.sh
   chmod +x /usr/local/bin/restic-backup.sh
   cp restic-b2.env.example /etc/restic-b2.env
   chmod 600 /etc/restic-b2.env
   ```

3. **Edit `/etc/restic-b2.env`** with your credentials and backup directories:
   ```ini
   export B2_ACCOUNT_ID="your-b2-key-id"
   export B2_ACCOUNT_KEY="your-b2-application-key"
   export RESTIC_PASSWORD="your-encryption-password"
   export RESTIC_REPO="b2:my-bucket:my-repo"
   export BACKUP_DIRS="/var/lib/docker/volumes /home/user/data"
   ```

4. **Install systemd timer**:
   ```bash
   cp restic-backup.service /etc/systemd/system/
   cp restic-backup.timer /etc/systemd/system/
   systemctl daemon-reload
   systemctl enable --now restic-backup.timer
   ```

5. **Test manually**:
   ```bash
   /usr/local/bin/restic-backup.sh
   ```

## Configuration

All settings live in `restic-b2.env.example` (copy to `/etc/restic-b2.env`):

| Variable | Required | Description |
|---|---|---|
| `B2_ACCOUNT_ID` | Yes | Backblaze B2 key ID |
| `B2_ACCOUNT_KEY` | Yes | Backblaze B2 application key |
| `RESTIC_PASSWORD` | Yes | Encryption password for the restic repo |
| `RESTIC_REPO` | Yes | Restic repository path (e.g. `b2:bucket:repo`) |
| `BACKUP_DIRS` | Yes | Space-separated list of directories to back up |
| `RETENTION_DAILY` | No | Daily snapshots to keep (default: 14) |
| `RETENTION_WEEKLY` | No | Weekly snapshots to keep (default: 8) |
| `RETENTION_MONTHLY` | No | Monthly snapshots to keep (default: 12) |
| `TG_BOT_TOKEN` | No | Telegram bot token for notifications |
| `TG_CHAT_ID` | No | Telegram chat ID for notifications |
| `HOST_LABEL` | No | Label in notifications (default: system hostname) |
| `PRE_BACKUP_SCRIPT` | No | Script to run before backup (e.g. database dump) |
| `POST_BACKUP_SCRIPT` | No | Script to run after backup (always runs, even on failure) |

## Hooks

Use `PRE_BACKUP_SCRIPT` and `POST_BACKUP_SCRIPT` to run custom logic around the backup.

### Example: Nextcloud

See `nextcloud-hook.sh` — it puts Nextcloud in maintenance mode and dumps the database before the backup runs. Add this to `/etc/restic-b2.env`:

```ini
export PRE_BACKUP_SCRIPT="/usr/local/bin/nextcloud-hook.sh"
export POST_BACKUP_SCRIPT="/usr/local/bin/nextcloud-cleanup.sh"

export NC_COMPOSE_DIR="/home/user/nextcloud"
export NC_COMPOSE_FILE="docker-compose.yml"
export NC_DB_USER="nextcloud"
export NC_DB_PASS="your-password"
export NC_DB_NAME="nextcloud"
export NC_DB_DUMP_PATH="/tmp/nextcloud-db.sql"
```

Then add `/tmp/nextcloud-db.sql` to `BACKUP_DIRS` (it gets cleaned up by the post-backup hook).

## License

MIT
