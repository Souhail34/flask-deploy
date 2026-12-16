#!/bin/bash
# ------------------------------------------------------------
# deploy_docker.sh  -  draait OP DE LINUX-SERVER (ubuntu-te)
# Laadt de images en start de containers.
#   flask_app        container 5050  -> server 5051
#   flask_app_login  container 5555  -> server 5556  (HTTPS, data in volume)
# Mag meerdere keren uitgevoerd worden: oude containers worden vervangen.
# Gebruik: bash deploy_docker.sh <map-met-images.tar.gz>
# ------------------------------------------------------------
set -e
PKG_DIR="${1:-$HOME/deploy_docker}"
DATA_DIR="$HOME/docker_data/flask_app_login"   # certificaat
SHARED_DIR="$HOME/persistent_data"              # gedeelde database (ook gebruikt door de venv-app)
mkdir -p "$SHARED_DIR"

if [ -f "$PKG_DIR/images.tar.gz" ]; then
    echo "=== [deploy-docker] Images laden"
    gunzip -c "$PKG_DIR/images.tar.gz" | sudo docker load
    rm -f "$PKG_DIR/images.tar.gz"
fi

echo "=== [deploy-docker] Oude containers verwijderen (als ze bestaan)"
sudo docker rm -f flask_app flask_app_login 2>/dev/null || true

echo "=== [deploy-docker] Containers starten"
sudo docker run -d --name flask_app --restart unless-stopped \
    -p 5051:5050 flask_app:latest
# --user: de container schrijft als gebruiker cisco, zodat de venv-app
#         het databasebestand ook kan lezen en schrijven
sudo docker run -d --name flask_app_login --restart unless-stopped \
    --user "$(id -u):$(id -g)" \
    -p 5556:5555 -v "$DATA_DIR":/data \
    -v "$SHARED_DIR":/shared -e DB_PATH=/shared/user.db \
    flask_app_login:latest

sleep 3
sudo docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
sudo docker image prune -f >/dev/null
echo "=== [deploy-docker] Klaar"
