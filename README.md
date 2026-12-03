# Minecraft Server Automation

This repo sets up a lightweight Minecraft Bedrock server stack for an Ubuntu 22.04 AWS EC2 box:

- official Bedrock Dedicated Server install
- automatic update checks against the official Minecraft Bedrock download page
- a small local web admin for editing config files and running common actions
- browser access to the Minecraft console through `ttyd`
- `systemd` services and timers so it survives reboot

## What this is optimized for

This stack is intentionally lighter than a full game-hosting panel so it has a better chance of fitting on a free-tier style EC2 instance. It is still a tight fit on a `t2.micro` or `t3.micro`, so expect this to work best for a small Bedrock world with a handful of players.

## Server layout

- Bedrock install: `/opt/bedrock`
- Web admin: `http://127.0.0.1:8080`
- Web console (`ttyd`): `http://127.0.0.1:7681`
- Backups: `/var/backups/bedrock`
- Update state: `/var/lib/mc-admin/last-update.json`

By default the admin UI and console bind only to localhost. The safest way to use them is through SSH port forwarding:

```bash
ssh -L 8080:127.0.0.1:8080 -L 7681:127.0.0.1:7681 ubuntu@YOUR_EC2_PUBLIC_IP
```

Then open:

- `http://127.0.0.1:8080`
- `http://127.0.0.1:7681`

## AWS security group

Minimum inbound rules:

- `UDP 19132` from the players who should reach Bedrock
- `TCP 22` from your IP for SSH

Optional if you later put the admin behind a reverse proxy:

- `TCP 80`
- `TCP 443`

Do not expose `8080` or `7681` publicly unless you put them behind authentication and IP restrictions.

## Install on Ubuntu 22.04

Clone this repo onto the EC2 instance, then run:

```bash
chmod +x scripts/*.sh
sudo ./scripts/install.sh
```

The installer will:

- install system packages (`curl`, `unzip`, `rsync`, `tmux`, `python3-venv`, `ttyd`)
- create the `minecraft` service user
- install the latest Bedrock Linux server
- install the Flask admin app
- register the `systemd` services and the daily update timer

## Services

```bash
sudo systemctl status bedrock.service
sudo systemctl status mc-admin.service
sudo systemctl status bedrock-console.service
sudo systemctl status bedrock-update.timer
```

## Common commands

```bash
sudo /usr/local/bin/mcctl status
sudo /usr/local/bin/mcctl start
sudo /usr/local/bin/mcctl stop
sudo /usr/local/bin/mcctl restart
sudo /usr/local/bin/mcctl backup
sudo /usr/local/bin/mcctl update
sudo /usr/local/bin/mcctl command "say Server maintenance in 5 minutes"
```

## Optional reverse proxy

If you want the admin reachable without SSH port forwarding, use a reverse proxy and add authentication. A starter Caddy config is included at `deploy/Caddyfile.example`.

Recommended pattern:

1. point a domain or subdomain at the EC2 instance
2. restrict admin access at the AWS security group to your IP
3. front the admin with Caddy basic auth

## Notes

- Bedrock updates are checked daily by `bedrock-update.timer`.
- The updater preserves worlds and restores your edited config files after each upgrade.
- The web console uses `tmux` through `ttyd`, so you can detach and reconnect.
- If you expose this publicly, put real auth in front of it first.


[Buy me a coffee](https://buymeacoffee.com/dhooksterm)

Donate with crypto — Solana (SOL): `G7UcLGoFL8fMuJk1D2eHBCtX8sLYedLZygg4kmK9Kwuw`
