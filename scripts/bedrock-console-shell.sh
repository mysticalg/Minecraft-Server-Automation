#!/usr/bin/env bash
set -euo pipefail

SESSION_NAME="bedrock"

if tmux has-session -t "${SESSION_NAME}" 2>/dev/null; then
  exec tmux attach -t "${SESSION_NAME}"
fi

echo "The Bedrock server is offline. Start it first, then reconnect."
sleep 5

