#!/bin/bash
# ------------------------------------------------------------
# deploy_docker_from_labvm.sh  -  draait OP DE LABVM
# Volledige Docker-deployment met EEN commando:
#   1. repo clonen/updaten van GitHub
#   2. de twee images bouwen met de Dockerfiles uit de repo
#   3. images opslaan als bestand (docker save) - server heeft geen internet
#   4. Docker zelf downloaden (statische binaries), enkel als de server het nog niet heeft
#   5. alles via SSH (router poort 2222) naar de server sturen
#   6. op de server prepare_server_docker.sh en deploy_docker.sh uitvoeren
# ------------------------------------------------------------
set -e
REPO_URL="${REPO_URL:-https://github.com/Souhail34/flask-deploy.git}"
SERVER="${SERVER:-10.10.20.1}"
SSH_PORT="${SSH_PORT:-2222}"
SSH_USER="${SSH_USER:-cisco}"
DOCKER_VERSION="${DOCKER_VERSION:-27.5.1}"
WORK="$HOME/deploy_build_docker"
SSH="ssh -p $SSH_PORT $SSH_USER@$SERVER"

echo "=== [labvm] 1. Code ophalen van GitHub: $REPO_URL"
mkdir -p "$WORK/pkg"
if [ -d "$WORK/flask-deploy/.git" ]; then
    git -C "$WORK/flask-deploy" pull
else
    git clone "$REPO_URL" "$WORK/flask-deploy"
fi
git -C "$WORK/flask-deploy" log --oneline -1
cd "$WORK/flask-deploy"

echo "=== [labvm] 2. Images bouwen"
docker build -f flask_app/Dockerfile       -t flask_app:latest .
docker build -f flask_app_login/Dockerfile -t flask_app_login:latest .
docker images | grep -E "^REPOSITORY|^flask_app"

echo "=== [labvm] 3. Images opslaan"
rm -f "$WORK/pkg/"*
docker save flask_app:latest flask_app_login:latest | gzip > "$WORK/pkg/images.tar.gz"
ls -lh "$WORK/pkg/images.tar.gz"

echo "=== [labvm] 4. Docker op de server?"
if $SSH "command -v docker" >/dev/null 2>&1; then
    echo "    Docker staat al op de server, niet opnieuw versturen"
else
    TGZ="$HOME/docker-$DOCKER_VERSION.tgz"
    [ -f "$TGZ" ] || wget -q --show-progress -O "$TGZ" \
        "https://download.docker.com/linux/static/stable/x86_64/docker-$DOCKER_VERSION.tgz"
    cp "$TGZ" "$WORK/pkg/"
fi

echo "=== [labvm] 5. Versturen naar $SSH_USER@$SERVER:$SSH_PORT (even geduld)"
$SSH "mkdir -p ~/deploy_docker/scripts"
scp -P "$SSH_PORT" scripts/docker/prepare_server_docker.sh scripts/docker/deploy_docker.sh \
    "$SSH_USER@$SERVER:deploy_docker/scripts/"
scp -P "$SSH_PORT" "$WORK/pkg/"* "$SSH_USER@$SERVER:deploy_docker/"

echo "=== [labvm] 6. Op de server: prepare en deploy"
ssh -t -p "$SSH_PORT" "$SSH_USER@$SERVER" \
    "bash ~/deploy_docker/scripts/prepare_server_docker.sh ~/deploy_docker && \
     bash ~/deploy_docker/scripts/deploy_docker.sh ~/deploy_docker"

echo "=== [labvm] Klaar. Test met: bash scripts/docker/e2e_test_docker.sh"
