#!/usr/bin/env bash
set -euo pipefail

SESSION_NAME="bedrock"

usage() {
  cat <<'EOF'
Usage:
  mcctl status
  mcctl start
  mcctl stop
  mcctl restart
  mcctl backup
  mcctl update
  mcctl command "say Hello"
EOF
}

case "${1:-}" in
  status)
    systemctl status bedrock.service --no-pager
    ;;
  start)
    systemctl start bedrock.service
    ;;
  stop)
    systemctl stop bedrock.service
    ;;
  restart)
    systemctl restart bedrock.service
    ;;
  backup)
    /usr/local/bin/backup-bedrock
    ;;
  update)
    /usr/local/bin/update-bedrock
    ;;
  command)
    shift
    if [[ $# -eq 0 ]]; then
      echo "Provide a command string."
      exit 1
    fi
    tmux send-keys -t "${SESSION_NAME}" "$*" C-m
    ;;
  *)
    usage
    exit 1
    ;;
esac

