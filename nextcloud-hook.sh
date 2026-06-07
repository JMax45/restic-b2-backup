#!/bin/bash
# Example pre-backup hook for Nextcloud
# Put the Nextcloud instance in maintenance mode and dump the database.
#
# Usage: set PRE_BACKUP_SCRIPT=/path/to/nextcloud-hook.sh in restic-b2.env
#
# Required env vars (set in restic-b2.env alongside this):
#   NC_COMPOSE_DIR  - path to the docker-compose directory
#   NC_COMPOSE_FILE - compose file name (default: docker-compose.yml)
#   NC_DB_USER      - database user
#   NC_DB_PASS      - database password
#   NC_DB_NAME      - database name
#   NC_DB_DUMP_PATH - where to write the SQL dump (added to BACKUP_DIRS automatically)

set -euo pipefail

COMPOSE_DIR="${NC_COMPOSE_DIR:?NC_COMPOSE_DIR must be set}"
COMPOSE_FILE="${NC_COMPOSE_FILE:-docker-compose.yml}"
COMPOSE_PATH="${COMPOSE_DIR}/${COMPOSE_FILE}"

DB_USER="${NC_DB_USER:?NC_DB_USER must be set}"
DB_PASS="${NC_DB_PASS:?NC_DB_PASS must be set}"
DB_NAME="${NC_DB_NAME:?NC_DB_NAME must be set}"
DB_DUMP="${NC_DB_DUMP_PATH:?NC_DB_DUMP_PATH must be set}"

echo "Enabling Nextcloud maintenance mode..."
docker compose -f "$COMPOSE_PATH" exec -T app php occ maintenance:mode --on

echo "Dumping database to ${DB_DUMP}..."
docker compose -f "$COMPOSE_PATH" exec -T db \
    mariadb-dump \
    -u"$DB_USER" \
    -p"$DB_PASS" \
    "$DB_NAME" > "$DB_DUMP"

echo "Nextcloud pre-backup hook completed."
