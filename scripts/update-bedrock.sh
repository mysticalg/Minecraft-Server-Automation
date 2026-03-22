#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="/opt/bedrock"
STATE_FILE="/var/lib/mc-admin/last-update.json"
VERSION_FILE="${INSTALL_DIR}/.installed-version"
TMP_DIR="$(mktemp -d)"
TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

write_state() {
  local result="$1"
  local message="$2"
  local installed_version=""
  installed_version="$(cat "${VERSION_FILE}" 2>/dev/null || true)"

  cat > "${STATE_FILE}" <<EOF
{
  "checked_at": "${TIMESTAMP}",
  "result": "${result}",
  "message": "${message}",
  "installed_version": "${installed_version}"
}
EOF
}

fetch_latest_url() {
  curl -fsSL https://www.minecraft.net/en-us/download/server/bedrock \
    | tr '"' '\n' \
    | grep -E '^https://www\.minecraft\.net/bedrockdedicatedserver/bin-linux/.+\.zip$' \
    | head -n 1
}

LATEST_URL="$(fetch_latest_url || true)"
if [[ -z "${LATEST_URL}" ]]; then
  write_state "error" "Could not discover the latest Bedrock Linux download URL."
  echo "Unable to locate the latest Bedrock release."
  exit 1
fi

LATEST_VERSION="$(basename "${LATEST_URL}" .zip)"
CURRENT_VERSION="$(cat "${VERSION_FILE}" 2>/dev/null || true)"

if [[ "${LATEST_VERSION}" == "${CURRENT_VERSION}" ]]; then
  write_state "noop" "Already on ${CURRENT_VERSION}."
  echo "Bedrock is already up to date (${CURRENT_VERSION})."
  exit 0
fi

ZIP_PATH="${TMP_DIR}/bedrock.zip"
BACKUP_DIR="${TMP_DIR}/preserve"
mkdir -p "${BACKUP_DIR}"

for path in server.properties allowlist.json permissions.json valid_known_packs.json worlds resource_packs behavior_packs; do
  if [[ -e "${INSTALL_DIR}/${path}" ]]; then
    cp -a "${INSTALL_DIR}/${path}" "${BACKUP_DIR}/"
  fi
done

/usr/local/bin/backup-bedrock
systemctl stop bedrock.service

curl -fL "${LATEST_URL}" -o "${ZIP_PATH}"
unzip -oq "${ZIP_PATH}" -d "${TMP_DIR}/extracted"
rsync -a "${TMP_DIR}/extracted/" "${INSTALL_DIR}/"

for path in server.properties allowlist.json permissions.json valid_known_packs.json worlds resource_packs behavior_packs; do
  if [[ -e "${BACKUP_DIR}/${path}" ]]; then
    rm -rf "${INSTALL_DIR:?}/${path}"
    cp -a "${BACKUP_DIR}/${path}" "${INSTALL_DIR}/"
  fi
done

chmod +x "${INSTALL_DIR}/bedrock_server"
chown -R minecraft:minecraft "${INSTALL_DIR}"
printf '%s\n' "${LATEST_VERSION}" > "${VERSION_FILE}"
chown minecraft:minecraft "${VERSION_FILE}"

systemctl start bedrock.service

write_state "updated" "Updated from ${CURRENT_VERSION:-unknown} to ${LATEST_VERSION}."
echo "Updated Bedrock from ${CURRENT_VERSION:-unknown} to ${LATEST_VERSION}."

