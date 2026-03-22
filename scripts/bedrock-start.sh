#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="/opt/bedrock"
SESSION_NAME="bedrock"
LOG_DIR="${INSTALL_DIR}/logs"
LOG_FILE="${LOG_DIR}/console.log"

mkdir -p "${LOG_DIR}"
touch "${LOG_FILE}"
chown -R minecraft:minecraft "${LOG_DIR}"

if tmux has-session -t "${SESSION_NAME}" 2>/dev/null; then
  echo "Bedrock tmux session already exists."
  exit 0
fi

cd "${INSTALL_DIR}"
tmux new-session -d -s "${SESSION_NAME}" "bash -lc 'set -o pipefail; export LD_LIBRARY_PATH=. ; ./bedrock_server 2>&1 | tee -a ${LOG_FILE}'"

