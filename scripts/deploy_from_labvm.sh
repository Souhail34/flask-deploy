#!/bin/bash
# deploy_from_labvm.sh - draait OP DE LABVM
# Volledige deployment met EEN commando:
#   1. repo clonen/updaten van GitHub
#   2. Flask + pip als wheels downloaden (de server heeft geen internet)
#   3. alles inpakken en via SSH (router poort 2222) naar de server sturen
#   4. op de server prepare_server.sh en deploy.sh uitvoeren
set -e
REPO_URL="${REPO_URL:-https://github.com/Souhail34/flask-deploy.git}"
SERVER="${SERVER:-10.10.20.1}"      # buitenkant router-1 in de sandbox
SSH_PORT="${SSH_PORT:-2222}"         # NAT-forward naar ubuntu-te:22
SSH_USER="${SSH_USER:-cisco}"
WORK="$HOME/deploy_build"

echo "=== [labvm] 1. Code ophalen van GitHub: $REPO_URL"
mkdir -p "$WORK"
if [ -d "$WORK/flask-deploy/.git" ]; then
    git -C "$WORK/flask-deploy" pull
else
    git clone "$REPO_URL" "$WORK/flask-deploy"
fi
git -C "$WORK/flask-deploy" log --oneline -1

PYVER=$(ssh -p "$SSH_PORT" "$SSH_USER@$SERVER" \
    "python3 -c 'import sys; print(\"%d.%d\" % sys.version_info[:2])'")
echo "=== [labvm] 2. Wheels downloaden voor python $PYVER (versie op de server)"
rm -rf "$WORK/wheels" && mkdir -p "$WORK/wheels"
# eigen venv met een recente pip (oude pip op de LABVM kent de nieuwe wheel-namen niet)
[ -x "$WORK/pipvenv/bin/pip" ] || python3 -m venv "$WORK/pipvenv"
"$WORK/pipvenv/bin/pip" install --quiet --upgrade pip
"$WORK/pipvenv/bin/pip" download --quiet -d "$WORK/wheels" --only-binary=:all: \
    --python-version "$PYVER" --implementation cp \
    --platform manylinux2014_x86_64 --platform manylinux_2_17_x86_64 \
    --platform manylinux_2_28_x86_64 \
    -r "$WORK/flask-deploy/requirements.txt" pip
ls "$WORK/wheels"

echo "=== [labvm] 3. Inpakken en versturen naar $SSH_USER@$SERVER:$SSH_PORT"
tar -czf "$WORK/deploy.tgz" -C "$WORK" --exclude=.git flask-deploy wheels
ssh -p "$SSH_PORT" "$SSH_USER@$SERVER" "rm -rf ~/deploy && mkdir -p ~/deploy"
scp -P "$SSH_PORT" "$WORK/deploy.tgz" "$SSH_USER@$SERVER:deploy/"

echo "=== [labvm] 4. Op de server: uitpakken, prepare en deploy"
ssh -t -p "$SSH_PORT" "$SSH_USER@$SERVER" \
    "cd ~/deploy && tar -xzf deploy.tgz && \
     bash flask-deploy/scripts/prepare_server.sh && \
     bash flask-deploy/scripts/deploy.sh ~/deploy/flask-deploy ~/deploy/wheels"

echo "=== [labvm] Deployment klaar. Test met: bash $WORK/flask-deploy/scripts/e2e_test.sh"
