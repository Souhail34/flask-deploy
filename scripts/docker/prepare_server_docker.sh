#!/bin/bash
# ------------------------------------------------------------
# prepare_server_docker.sh  -  draait OP DE LINUX-SERVER (ubuntu-te)
# Maakt de server klaar voor containers:
#   - installeert Docker OFFLINE uit docker-*.tgz (statische binaries)
#     als Docker nog niet aanwezig is (de server heeft geen internet)
#   - maakt een systemd-service docker.service (start bij boot)
#   - maakt de datamap + certificaat voor de login-container
# Gebruik: bash prepare_server_docker.sh <map-met-docker-tgz>
# ------------------------------------------------------------
set -e
PKG_DIR="${1:-$HOME/deploy_docker}"
DATA_DIR="$HOME/docker_data/flask_app_login"

echo "=== [prepare-docker] Server: $(hostname)"

if command -v docker >/dev/null 2>&1 && sudo docker info >/dev/null 2>&1; then
    echo "=== [prepare-docker] Docker is al geinstalleerd: $(docker --version)"
else
    TGZ=$(ls "$PKG_DIR"/docker-*.tgz 2>/dev/null | head -1)
    [ -n "$TGZ" ] || { echo "FOUT: geen docker-*.tgz in $PKG_DIR"; exit 1; }
    command -v iptables >/dev/null || echo "WAARSCHUWING: iptables ontbreekt"
    echo "=== [prepare-docker] Docker installeren uit $(basename $TGZ)"
    sudo tar -xzf "$TGZ" -C /usr/local/bin --strip-components=1
    sudo groupadd -f docker
    sudo tee /etc/systemd/system/docker.service >/dev/null <<UNIT
[Unit]
Description=Docker Engine (offline geinstalleerd)
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/dockerd
Restart=always
LimitNOFILE=infinity
Delegate=yes
KillMode=process

[Install]
WantedBy=multi-user.target
UNIT
    sudo systemctl daemon-reload
    sudo systemctl enable --now docker
    for i in $(seq 1 20); do sudo docker info >/dev/null 2>&1 && break; sleep 1; done
    rm -f "$TGZ"    # ruimte vrijmaken op de kleine schijf
fi
sudo docker version --format 'Client {{.Client.Version}} / Server {{.Server.Version}}'

# datamap + certificaat voor de login-container
mkdir -p "$DATA_DIR"
if [ ! -f "$DATA_DIR/cert.pem" ]; then
    echo "=== [prepare-docker] Certificaat maken"
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
        -keyout "$DATA_DIR/key.pem" -out "$DATA_DIR/cert.pem" \
        -subj "/C=BE/O=InfraCloud/CN=$(hostname)" 2>/dev/null
fi
ls -l "$DATA_DIR"
echo "=== [prepare-docker] Klaar"
