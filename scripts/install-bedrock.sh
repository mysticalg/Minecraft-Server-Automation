#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="/opt/bedrock"
VERSION_FILE="${INSTALL_DIR}/.installed-version"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

fetch_latest_url() {
  curl -fsSL https://www.minecraft.net/en-us/download/server/bedrock \
    | tr '"' '\n' \
    | grep -E '^https://www\.minecraft\.net/bedrockdedicatedserver/bin-linux/.+\.zip$' \
    | head -n 1
}

LATEST_URL="$(fetch_latest_url)"
if [[ -z "${LATEST_URL}" ]]; then
  echo "Unable to find the latest Bedrock Linux download URL."
  exit 1
fi

LATEST_VERSION="$(basename "${LATEST_URL}" .zip)"
ZIP_PATH="${TMP_DIR}/bedrock.zip"

mkdir -p "${INSTALL_DIR}/logs"
curl -fL "${LATEST_URL}" -o "${ZIP_PATH}"
unzip -oq "${ZIP_PATH}" -d "${TMP_DIR}/extracted"
rsync -a "${TMP_DIR}/extracted/" "${INSTALL_DIR}/"

chown -R minecraft:minecraft "${INSTALL_DIR}"
chmod +x "${INSTALL_DIR}/bedrock_server"
printf '%s\n' "${LATEST_VERSION}" > "${VERSION_FILE}"
chown minecraft:minecraft "${VERSION_FILE}"

if [[ ! -f "${INSTALL_DIR}/allowlist.json" ]]; then
  cat > "${INSTALL_DIR}/allowlist.json" <<'EOF'
[]
EOF
fi

if [[ ! -f "${INSTALL_DIR}/permissions.json" ]]; then
  cat > "${INSTALL_DIR}/permissions.json" <<'EOF'
[]
EOF
fi

chown minecraft:minecraft "${INSTALL_DIR}/allowlist.json" "${INSTALL_DIR}/permissions.json"
