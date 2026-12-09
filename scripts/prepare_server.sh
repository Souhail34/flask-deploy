#!/bin/bash
# ------------------------------------------------------------
# prepare_server.sh  -  draait OP DE LINUX-SERVER (ubuntu-te)
# Maakt de server klaar voor deployment:
#   - controleert python3 en openssl
#   - installeert git/python3-venv/openssl met apt ALS er internet is
#   - maakt de map ~/apps
#   - maakt een self-signed certificaat voor de login-app (HTTPS)
# Mag meerdere keren uitgevoerd worden (idempotent).
# ------------------------------------------------------------
set -e
APPS_DIR="$HOME/apps"
CERT_DIR="$APPS_DIR/certs"

echo "=== [prepare] Server: $(hostname)  gebruiker: $(whoami)"

# 1. Software installeren als er internet is (in de sandbox is er geen)
if timeout 5 bash -c 'exec 3<>/dev/tcp/archive.ubuntu.com/80' 2>/dev/null; then
    echo "=== [prepare] Internet OK -> apt install git python3-venv openssl"
    sudo apt-get update -y
    sudo apt-get install -y git python3 python3-venv openssl curl
else
    echo "=== [prepare] Geen internet -> apt overgeslagen (offline deployment via LABVM)"
fi

# 2. Controleren wat er nodig is
for cmd in python3 openssl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "FOUT: $cmd ontbreekt op deze server"; exit 1
    fi
    echo "=== [prepare] $cmd gevonden: $(command -v $cmd)"
done
python3 --version

# 3. Mappen
mkdir -p "$APPS_DIR" "$CERT_DIR"

# 4. Self-signed certificaat voor HTTPS (login-app)
if [ ! -f "$CERT_DIR/cert.pem" ]; then
    echo "=== [prepare] Certificaat maken"
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
        -keyout "$CERT_DIR/key.pem" -out "$CERT_DIR/cert.pem" \
        -subj "/C=BE/O=InfraCloud/CN=$(hostname)" 2>/dev/null
else
    echo "=== [prepare] Certificaat bestaat al"
fi
ls -l "$CERT_DIR"
echo "=== [prepare] Klaar"
