#!/bin/bash

set -euo pipefail

ENV_FILE="${RESTIC_ENV_FILE:-/etc/restic-b2.env}"

if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: env file not found at $ENV_FILE" >&2
    exit 1
fi

source "$ENV_FILE"

HOST_LABEL="${HOST_LABEL:-$(hostname)}"

send_telegram() {
    if [[ -n "${TG_BOT_TOKEN:-}" && -n "${TG_CHAT_ID:-}" ]]; then
        curl -s \
          -X POST \
          "https://api.telegram.org/bot${TG_BOT_TOKEN}/sendMessage" \
          -d chat_id="${TG_CHAT_ID}" \
          -d text="$1" >/dev/null 2>&1 || true
    fi
}

cleanup() {
    if [[ -n "${POST_BACKUP_SCRIPT:-}" && -x "$POST_BACKUP_SCRIPT" ]]; then
        "$POST_BACKUP_SCRIPT" || true
    fi
}

on_error() {
    local exit_code=$?
    cleanup

    send_telegram "❌ BACKUP FAILED

Host: ${HOST_LABEL}
Time: $(date)

Backup script exited with code ${exit_code}.
Check logs:

journalctl -u restic-backup.service -n 100"

    exit "$exit_code"
}

trap on_error ERR

echo "===== $(date) BACKUP START [${HOST_LABEL}] ====="

if [[ -n "${TG_BOT_TOKEN:-}" && -n "${TG_CHAT_ID:-}" ]]; then
    send_telegram "🔄 Backup started

Host: ${HOST_LABEL}
Time: $(date)"
fi

START_TIME=$(date +%s)

if [[ -n "${PRE_BACKUP_SCRIPT:-}" ]]; then
    if [[ -x "$PRE_BACKUP_SCRIPT" ]]; then
        echo "Running pre-backup script: $PRE_BACKUP_SCRIPT"
        "$PRE_BACKUP_SCRIPT"
    else
        echo "ERROR: PRE_BACKUP_SCRIPT is set but not executable: $PRE_BACKUP_SCRIPT" >&2
        exit 1
    fi
fi

restic -r "$RESTIC_REPO" backup $BACKUP_DIRS

restic -r "$RESTIC_REPO" forget \
    --keep-daily "${RETENTION_DAILY:-14}" \
    --keep-weekly "${RETENTION_WEEKLY:-8}" \
    --keep-monthly "${RETENTION_MONTHLY:-12}" \
    --prune

SNAPSHOT_INFO=$(restic -r "$RESTIC_REPO" snapshots --latest 1 --compact)

SNAPSHOT_ID=$(echo "$SNAPSHOT_INFO" | awk 'NR==3 {print $1}')
SNAPSHOT_TIME=$(echo "$SNAPSHOT_INFO" | awk 'NR==3 {print $2" "$3}')
SNAPSHOT_SIZE=$(echo "$SNAPSHOT_INFO" | awk 'NR==3 {print $(NF-1)" "$(NF)}')

cleanup

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

send_telegram "✅ BACKUP COMPLETED

Host: ${HOST_LABEL}

Snapshot: ${SNAPSHOT_ID}
Date: ${SNAPSHOT_TIME}
Size: ${SNAPSHOT_SIZE}

Duration: ${DURATION} seconds

Repository:
${RESTIC_REPO}"

echo "===== $(date) BACKUP END [${HOST_LABEL}] ====="
