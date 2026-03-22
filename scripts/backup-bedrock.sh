#!/usr/bin/env bash
set -euo pipefail

BACKUP_ROOT="/var/backups/bedrock"
INSTALL_DIR="/opt/bedrock"
STAMP="$(date -u +"%Y%m%dT%H%M%SZ")"
ARCHIVE="${BACKUP_ROOT}/bedrock-${STAMP}.tar.gz"

mkdir -p "${BACKUP_ROOT}"

tar -C "${INSTALL_DIR}" -czf "${ARCHIVE}" \
  worlds \
  server.properties \
  allowlist.json \
  permissions.json \
  valid_known_packs.json \
  logs/console.log 2>/dev/null || true

chown minecraft:minecraft "${ARCHIVE}" 2>/dev/null || true
echo "Created backup ${ARCHIVE}"

