#!/bin/bash
# Example post-backup hook for Nextcloud
# Takes Nextcloud out of maintenance mode and removes the DB dump.
#
# Usage: set POST_BACKUP_SCRIPT=/path/to/nextcloud-cleanup.sh in restic-b2.env
#
# Uses the same NC_* env vars as nextcloud-hook.sh (set in restic-b2.env).

set -euo pipefail

COMPOSE_DIR="${NC_COMPOSE_DIR:?NC_COMPOSE_DIR must be set}"
COMPOSE_FILE="${NC_COMPOSE_FILE:-docker-compose.yml}"
COMPOSE_PATH="${COMPOSE_DIR}/${COMPOSE_FILE}"

DB_DUMP="${NC_DB_DUMP_PATH:?NC_DB_DUMP_PATH must be set}"

echo "Disabling Nextcloud maintenance mode..."
docker compose -f "$COMPOSE_PATH" exec -T app php occ maintenance:mode --off || true

echo "Removing database dump..."
rm -f "$DB_DUMP"

echo "Nextcloud post-backup cleanup completed."
