#!/usr/bin/env bash
set -euo pipefail

SESSION_NAME="bedrock"

if ! tmux has-session -t "${SESSION_NAME}" 2>/dev/null; then
  echo "Bedrock tmux session is not running."
  exit 0
fi

tmux send-keys -t "${SESSION_NAME}" "stop" C-m

for _ in $(seq 1 30); do
  if ! tmux has-session -t "${SESSION_NAME}" 2>/dev/null; then
    exit 0
  fi
  sleep 1
done

tmux kill-session -t "${SESSION_NAME}"

