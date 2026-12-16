#!/bin/bash
# ------------------------------------------------------------
# deploy.sh  -  draait OP DE LINUX-SERVER (ubuntu-te)
# Gebruik:  bash deploy.sh <map-met-repo> <map-met-wheels>
# Voor elke app:
#   - code kopieren naar ~/apps/<app>   (user.db blijft bewaard)
#   - venv maken in ~/apps/<app>/venv
#   - Flask installeren uit de wheels (offline, geen internet nodig)
#   - starten als systemd-service (of met nohup als sudo niet lukt)
# ------------------------------------------------------------
set -e
SRC="${1:-$HOME/deploy/flask-deploy}"
WHEELS="${2:-$HOME/deploy/wheels}"
APPS_DIR="$HOME/apps"
CERT_DIR="$APPS_DIR/certs"
APPS="flask_app flask_app_login"
SHARED_DIR="$HOME/persistent_data"          # gedeelde database voor venv en Docker

echo "=== [deploy] Bron: $SRC   wheels: $WHEELS"
[ -d "$SRC/flask_app" ] || { echo "FOUT: $SRC/flask_app niet gevonden"; exit 1; }

# pip zit als wheel in de wheels-map; daarmee installeren we in de venv
PIP_WHL=$(ls "$WHEELS"/pip-*.whl 2>/dev/null | head -1)

for APP in $APPS; do
    DEST="$APPS_DIR/$APP"
    echo "=== [deploy] $APP -> $DEST"
    mkdir -p "$DEST"
    # code kopieren (venv en database niet overschrijven)
    cp -r "$SRC/$APP/." "$DEST/"
    cp "$SRC/requirements.txt" "$DEST/requirements.txt"

    # venv maken (zonder pip: werkt ook zonder python3-venv/ensurepip)
    if [ ! -x "$DEST/venv/bin/python" ]; then
        python3 -m venv --without-pip "$DEST/venv" || python3 -m venv "$DEST/venv"
    fi

    # pakketten installeren uit de lokale wheels
    if [ -n "$PIP_WHL" ]; then
        "$DEST/venv/bin/python" "$PIP_WHL/pip" install --quiet --no-index \
            --find-links "$WHEELS" -r "$DEST/requirements.txt"
    else
        "$DEST/venv/bin/python" -m pip install --quiet -r "$DEST/requirements.txt"
    fi
    "$DEST/venv/bin/python" -c "import flask, importlib.metadata as m; print('    flask', m.version('flask'), 'in', flask.__file__)"
done

# gedeelde database-map (bestaande database van de login-app eenmalig overnemen)
mkdir -p "$SHARED_DIR"
if [ ! -f "$SHARED_DIR/user.db" ] && [ -f "$APPS_DIR/flask_app_login/user.db" ]; then
    cp "$APPS_DIR/flask_app_login/user.db" "$SHARED_DIR/user.db"
fi
echo "=== [deploy] Gedeelde database: $SHARED_DIR/user.db"

# certificaat bij de login-app zetten
cp "$CERT_DIR/cert.pem" "$CERT_DIR/key.pem" "$APPS_DIR/flask_app_login/"

# ---------- starten ----------
start_systemd() {
    for APP in $APPS; do
        sudo tee /etc/systemd/system/$APP.service >/dev/null <<UNIT
[Unit]
Description=Flask app $APP
After=network.target

[Service]
User=$(whoami)
WorkingDirectory=$APPS_DIR/$APP
Environment=DB_PATH=$SHARED_DIR/user.db
ExecStart=$APPS_DIR/$APP/venv/bin/python app.py
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
    done
    sudo systemctl daemon-reload
    for APP in $APPS; do
        sudo systemctl enable $APP >/dev/null 2>&1
        sudo systemctl restart $APP
    done
}

start_nohup() {
    for APP in $APPS; do
        pkill -f "$APPS_DIR/$APP/venv/bin/python app.py" || true
        cd "$APPS_DIR/$APP"
        DB_PATH="$SHARED_DIR/user.db" nohup "$APPS_DIR/$APP/venv/bin/python" app.py > "$APPS_DIR/$APP.log" 2>&1 &
        cd - >/dev/null
    done
}

if [ -d /run/systemd/system ] && sudo -v 2>/dev/null; then
    echo "=== [deploy] Starten als systemd-services"
    start_systemd
    sleep 3
    systemctl --no-pager --lines=0 status flask_app flask_app_login || true
else
    echo "=== [deploy] Geen sudo/systemd -> starten met nohup"
    start_nohup
    sleep 3
fi

echo "=== [deploy] Luisterende poorten:"
ss -tlnp 2>/dev/null | grep -E ':5050|:5555' || echo "    (nog niets? kijk in de logs)"
echo "=== [deploy] Klaar"
