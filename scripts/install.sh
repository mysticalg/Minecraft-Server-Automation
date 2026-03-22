#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this installer with sudo."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y \
  curl \
  unzip \
  rsync \
  tmux \
  python3 \
  python3-venv \
  python3-pip \
  ttyd

id -u minecraft >/dev/null 2>&1 || useradd --system --home /opt/bedrock --create-home --shell /usr/sbin/nologin minecraft

mkdir -p /opt/bedrock/logs
mkdir -p /opt/mc-admin
mkdir -p /var/backups/bedrock
mkdir -p /var/lib/mc-admin

chown -R minecraft:minecraft /opt/bedrock
chown -R root:root /opt/mc-admin
chown -R minecraft:minecraft /var/backups/bedrock
chown -R root:root /var/lib/mc-admin

install -m 0755 "${REPO_ROOT}/scripts/install-bedrock.sh" /usr/local/bin/install-bedrock
install -m 0755 "${REPO_ROOT}/scripts/update-bedrock.sh" /usr/local/bin/update-bedrock
install -m 0755 "${REPO_ROOT}/scripts/backup-bedrock.sh" /usr/local/bin/backup-bedrock
install -m 0755 "${REPO_ROOT}/scripts/bedrock-start.sh" /usr/local/bin/bedrock-start
install -m 0755 "${REPO_ROOT}/scripts/bedrock-stop.sh" /usr/local/bin/bedrock-stop
install -m 0755 "${REPO_ROOT}/scripts/bedrock-console-shell.sh" /usr/local/bin/bedrock-console-shell
install -m 0755 "${REPO_ROOT}/scripts/mcctl.sh" /usr/local/bin/mcctl

rsync -a --delete "${REPO_ROOT}/admin/" /opt/mc-admin/

python3 -m venv /opt/mc-admin/.venv
/opt/mc-admin/.venv/bin/pip install --upgrade pip
/opt/mc-admin/.venv/bin/pip install -r /opt/mc-admin/requirements.txt

install -m 0644 "${REPO_ROOT}/systemd/bedrock.service" /etc/systemd/system/bedrock.service
install -m 0644 "${REPO_ROOT}/systemd/mc-admin.service" /etc/systemd/system/mc-admin.service
install -m 0644 "${REPO_ROOT}/systemd/bedrock-console.service" /etc/systemd/system/bedrock-console.service
install -m 0644 "${REPO_ROOT}/systemd/bedrock-update.service" /etc/systemd/system/bedrock-update.service
install -m 0644 "${REPO_ROOT}/systemd/bedrock-update.timer" /etc/systemd/system/bedrock-update.timer

systemctl daemon-reload

/usr/local/bin/install-bedrock

systemctl enable --now bedrock.service
systemctl enable --now mc-admin.service
systemctl enable --now bedrock-console.service
systemctl enable --now bedrock-update.timer

echo
echo "Install complete."
echo "Bedrock UDP port: 19132"
echo "Admin UI: use SSH tunnel to 127.0.0.1:8080"
echo "Console UI: use SSH tunnel to 127.0.0.1:7681"

