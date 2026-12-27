#!/bin/sh
#
# Installs the FsServerMon agent as a systemd service.
# Run: sudo sh install.sh
set -eu

cd "$(dirname "$0")"
install -m 755 agent.py /usr/local/bin/fsservermon-agent
if [ ! -f /etc/fsservermon.env ]; then
  (umask 077; echo "TOKEN=$(od -An -N5 -tx1 /dev/urandom | tr -d ' \n')" > /etc/fsservermon.env)
fi
cat > /etc/systemd/system/fsservermon.service <<UNIT
[Unit]
Description=Server Monitor agent ~ By Adam
After=network.target

[Service]
EnvironmentFile=/etc/fsservermon.env
ExecStart=/usr/local/bin/fsservermon-agent
Restart=on-failure
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable fsservermon
systemctl restart fsservermon
cat /etc/fsservermon.env
